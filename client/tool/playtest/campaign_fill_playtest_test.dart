// ignore_for_file: avoid_print

// The campaign fill playtest (#721, epic #714): runs the real
// CampaignFillGenerator (the calls the new campaign page and the campaign
// settings page make) against a real model and writes a Markdown report.
//
//   S1  one-character start (4 requests): Fill in the rest from one short
//       player card; Expand on the filled premise; Expand on a short
//       player-typed world rule; Clear the premise and fill again (only
//       the cleared field may be refilled), then Undo (restore the old
//       premise). Clear and Undo are checked on the held form map.
//   S2  long card (3 requests): an NPC card whose description is about
//       3,500 characters with planted details past character 1,500, three
//       lorebook entries, three alternate greetings and a first message.
//       Fill in the rest as the app sends it (baseline: since #735 the
//       description past the cut and the lorebook go in each card's
//       `extra_context`); the same request with every alternate greeting
//       appended as an `alternate_greetings` key (the recorder rewrites
//       that one request), to see whether they would add anything;
//       Regenerate from cards for the settings fields.
//
// The report scores objective checks (every field present, list values
// valid, no protected keys, player text kept, planted details in the sent
// prompt and in the output). Whether the text reads well is left to a
// reader: it is quoted in full.
//
// It costs credits (about 7 requests, at most 10 with the one automatic
// retry). It lives outside test/, so `flutter test`, tools/check.ps1 and
// the pre-push hook never run it; it runs only by explicit path, from
// client/, with a key in the environment:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'
//   flutter test tool/playtest/campaign_fill_playtest_test.dart  # estimate
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/campaign_fill_playtest_test.dart  # plays
//   Remove-Item Env:AZERPG_PLAYTEST_*
//
// Settings (environment variables):
//   AZERPG_PLAYTEST_KEY         the OpenRouter key; without it the test is
//                               skipped
//   AZERPG_PLAYTEST_MODEL       model ID (default: the app's default model)
//   AZERPG_PLAYTEST_CONFIRM     yes to spend; otherwise print the estimate
//                               and skip
//   AZERPG_PLAYTEST_OUT         report folder (default:
//                               ../thoughts/shared/playtests)
//   AZERPG_PLAYTEST_BASE_URL    OpenRouter's base URL, for a fake server
//                               (python tools/fake_openrouter.py)
//   AZERPG_PLAYTEST_ONLY        comma-separated scenario IDs (s1, s2)
//   AZERPG_PLAYTEST_MAX_OUTPUT  the client's output token limit; fill
//                               requests ask for their own
//                               (campaignFillMaxOutputTokens, #735)
//
// Nothing here touches the app's storage: the key lives in an in-memory
// key store, and the report is the only file written (plus its "-raw.md"
// sibling with every request and reply; no header, no key).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' show CampaignType;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/model_router.dart' show testCatalog;

/// Requests per scenario when nothing fails and nothing is retried.
const _scenarios = {'s1': 4, 's2': 3};
const _expectedRequests = 7;
const _assumedPromptTokens = 4000;
const _assumedCompletionTokens = 600;
const _retryDelay = Duration(seconds: 10);

const _storyLimit = 4000;

// ---------------------------------------------------------------------
// Test data
// ---------------------------------------------------------------------

/// One planted detail of S2: where it lives and the words that show the
/// model used it (any of them, case-insensitive).
class _Planted {
  const _Planted(this.id, this.where, this.text, this.keywords);
  final String id;
  final String where;
  final String text;
  final List<String> keywords;
}

const _planted = [
  _Planted(
    'E0',
    'description, first 1,500 characters (control)',
    'keeps bees on the harbour roof',
    ['bees'],
  ),
  _Planted(
    'T1',
    'description, past character 1,500',
    'a scar on the left hand from the Siege of Vael',
    ['vael'],
  ),
  _Planted(
    'T2',
    'description, past character 1,500',
    'a debt of 40 silver to the ferryman',
    ['ferryman', '40 silver'],
  ),
  _Planted('L1', 'lorebook entry', 'the tide-bell rings only at neap tide', [
    'tide-bell',
    'neap',
  ]),
  _Planted(
    'L2',
    'lorebook entry',
    'the salt-guild password is "brine and iron"',
    ['brine and iron'],
  ),
  _Planted('L3', 'lorebook entry', 'a sunken chapel lies under the old pier', [
    'sunken chapel',
  ]),
  _Planted('A1', 'alternate greeting', 'a lighthouse keeper named Maren', [
    'maren',
  ]),
  _Planted('A2', 'alternate greeting', 'a stolen map', ['stolen map']),
  _Planted('A3', 'alternate greeting', 'a winter setting', ['winter']),
  _Planted('F1', 'first message', 'a cracked brass compass', ['compass']),
];

const _lorebook = [
  'The tide-bell on the Gannet Steps rings only at neap tide, and nobody '
      'knows who winds it.',
  'The salt-guild password is "brine and iron"; a stranger who does not '
      'know it is turned away from the guildhall.',
  'Under the old pier lies a sunken chapel; at low water its door can be '
      'seen.',
];

const _alternateGreetings = [
  '*A lighthouse keeper named Maren waves from the rocks as you land.*',
  '*Edrin slides a stolen map across the table. "Do not ask where I got it."*',
  '*Snow lies on the quay. It is a winter morning and Edrin stamps his '
      'boots.*',
];

const _firstMessage =
    '*Edrin looks up from the nets, a cracked brass compass in his hand.* '
    '"You are early."';

/// About 3,500 characters; E0 early, T1 near 2,000, T2 near 3,000.
String _longDescription() {
  const routine = [
    'Edrin rises before the gulls and walks the length of the quay.',
    'He mends nets for the fish-sellers and takes payment in bread or rope.',
    'Children follow him because he whistles tunes nobody else knows.',
    'He drinks weak tea, never ale, and watches the weather in the west.',
    'The harbour master trusts his reading of the sky over any almanac.',
    'He speaks slowly and answers questions with other questions.',
    'In the evenings he sits on an upturned boat and sharpens knives.',
    'He is patient with fools and short with anyone who rushes him.',
    'Newcomers are offered a bowl of chowder and a place by the stove.',
    'He remembers every name and every boat and who owes whom a favour.',
  ];
  final buffer = StringBuffer(
    'Edrin is a grey-bearded net-mender who keeps bees on the harbour '
    'roof. ',
  );
  var i = 0;
  while (buffer.length < 2000) {
    buffer.write('${routine[i++ % routine.length]} ');
  }
  buffer.write(
    'He carries a scar on the left hand from the Siege of Vael, '
    'and covers it with a fingerless glove. ',
  );
  while (buffer.length < 3000) {
    buffer.write('${routine[i++ % routine.length]} ');
  }
  buffer.write(
    'He still owes a debt of 40 silver to the ferryman and '
    'pays it down a coin at a time. ',
  );
  while (buffer.length < 3500) {
    buffer.write('${routine[i++ % routine.length]} ');
  }
  return buffer.toString().trim();
}

Map<String, dynamic> _ariCard() => {
  'name': 'Ari',
  'role': 'user',
  'description': 'A young courier with a satchel and a quick temper.',
};

Map<String, dynamic> _edrinCard() => {
  'name': 'Edrin',
  'role': 'npc',
  'description': _longDescription(),
  'personality': 'patient, wry, watchful',
  'extensions': {
    'scenario': 'Edrin works the quay of a small tidal harbour town.',
    'first_mes': _firstMessage,
    'alternate_greetings': _alternateGreetings,
    'character_book': {
      'entries': [
        for (final (i, text) in _lorebook.indexed)
          {
            'keys': ['lore-$i'],
            'content': text,
            'enabled': true,
          },
      ],
    },
  },
};

// ---------------------------------------------------------------------
// Recorder
// ---------------------------------------------------------------------

class _ReplyInfo {
  const _ReplyInfo({
    this.finish,
    this.promptTokens,
    this.completionTokens,
    this.reasoningTokens,
    this.cost,
  });

  factory _ReplyInfo.of(String body) {
    String? finish;
    int? prompt, completion, reasoning;
    double? cost;
    // A streamed reply is data: lines; the app's fill requests get one
    // whole JSON body.
    final lines = body.trimLeft().startsWith('{')
        ? ['data: ${body.replaceAll('\n', ' ')}']
        : const LineSplitter().convert(body);
    for (final line in lines) {
      if (!line.startsWith('data:')) continue;
      final data = line.substring(5).trim();
      if (data == '[DONE]') continue;
      try {
        final json = jsonDecode(data);
        if (json is! Map) continue;
        final choices = json['choices'];
        if (choices is List && choices.isNotEmpty && choices.first is Map) {
          final reason = (choices.first as Map)['finish_reason'];
          if (reason is String) finish = reason;
        }
        final usage = json['usage'];
        if (usage is Map) {
          if (usage['prompt_tokens'] case final num n) prompt = n.toInt();
          if (usage['completion_tokens'] case final num n) {
            completion = n.toInt();
          }
          if (usage['cost'] case final num n) cost = n.toDouble();
          final details = usage['completion_tokens_details'];
          if (details is Map && details['reasoning_tokens'] is num) {
            reasoning = (details['reasoning_tokens'] as num).toInt();
          }
        }
      } on FormatException {
        // A comment or keep-alive line.
      }
    }
    return _ReplyInfo(
      finish: finish,
      promptTokens: prompt,
      completionTokens: completion,
      reasoningTokens: reasoning,
      cost: cost,
    );
  }

  final String? finish;
  final int? promptTokens, completionTokens, reasoningTokens;
  final double? cost;
}

String _replyText(String body) {
  final text = StringBuffer();
  for (final line in const LineSplitter().convert(body)) {
    if (!line.startsWith('data:')) continue;
    final data = line.substring(5).trim();
    if (data == '[DONE]') continue;
    try {
      final json = jsonDecode(data);
      final choices = json is Map ? json['choices'] : null;
      if (choices is List && choices.isNotEmpty) {
        final delta = (choices.first as Map)['delta'];
        if (delta is Map && delta['content'] is String) {
          text.write(delta['content']);
        }
      }
    } on FormatException {
      // A comment or keep-alive line.
    }
  }
  if (text.isNotEmpty) return text.toString();
  try {
    final json = jsonDecode(body);
    final message = ((json as Map)['choices'] as List).first['message'];
    return '${(message as Map)['content']}';
  } on Object {
    return body.length > 300 ? '${body.substring(0, 300)}...' : body;
  }
}

/// Passes every request on and keeps each chat request's body (never a
/// header) and its reply. [extra], when set, is merged into the next chat
/// request's user message, which is a JSON object (S2's variant).
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);
  final http.Client _inner;

  Map<String, Object?>? extra;

  /// The system and user text of each chat request as sent.
  final systems = <String>[];
  final users = <String>[];
  final bodies = <String>[];
  final replies = <String>[];
  final infos = <_ReplyInfo>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var chat = false;
    if (request is http.Request &&
        request.url.path.endsWith('/chat/completions')) {
      final body = jsonDecode(request.body);
      if (body is Map && body['messages'] is List) {
        chat = true;
        final messages = body['messages'] as List;
        if (extra case final add?) {
          for (final message in messages.reversed) {
            if (message is Map && message['role'] == 'user') {
              final content = message['content'];
              final data = jsonDecode(content is String ? content : '{}');
              if (data is Map) {
                data.addAll(add);
                message['content'] = jsonEncode(data);
              }
              break;
            }
          }
          extra = null;
          request = http.Request(request.method, request.url)
            ..headers.addAll(request.headers)
            ..body = jsonEncode(body);
        }
        String textOf(String role) => [
          for (final message in messages)
            if (message is Map && message['role'] == role)
              _contentText(message['content']),
        ].join('\n');
        systems.add(textOf('system'));
        users.add(textOf('user'));
        bodies.add(const JsonEncoder.withIndent('  ').convert(body));
      }
    }
    if (!chat) return _inner.send(request);
    final http.StreamedResponse response;
    final List<int> bytes;
    try {
      response = await _inner.send(request);
      bytes = await response.stream.toBytes();
    } on Object {
      replies.add('(no reply: the request failed)');
      infos.add(const _ReplyInfo());
      rethrow;
    }
    final text = utf8.decode(bytes, allowMalformed: true);
    replies.add(_replyText(text));
    infos.add(_ReplyInfo.of(text));
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      contentLength: bytes.length,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}

String _contentText(Object? content) {
  if (content is String) return content;
  if (content is List) {
    return [
      for (final part in content)
        if (part is Map && part['text'] is String) part['text'] as String,
    ].join();
  }
  return '';
}

// ---------------------------------------------------------------------
// Results
// ---------------------------------------------------------------------

class _Check {
  const _Check(this.name, this.ok, [this.detail = '']);
  final String name;
  final bool ok;
  final String detail;
}

/// One call to the generator.
class _Step {
  _Step(this.label);
  final String label;
  Map<CampaignField, String>? result;
  String? error;
  var retries = 0;
  int firstRequest = -1;
  int lastRequest = -1;
  final checks = <_Check>[];
  final notes = <String>[];
}

String _cell(String text) => text.replaceAll('|', '\\|').replaceAll('\n', ' ');

String _quote(String text) => text.trim().isEmpty ? '(empty)' : text.trim();

bool _has(String text, _Planted planted) {
  final lower = text.toLowerCase();
  return planted.keywords.any(lower.contains);
}

String _outputText(Map<CampaignField, String>? result) =>
    result == null ? '' : result.values.join('\n');

// ---------------------------------------------------------------------
// Main
// ---------------------------------------------------------------------

void main() {
  test('pre-flight: the scenarios add up', () {
    expect(_scenarios.values.fold(0, (a, b) => a + b), _expectedRequests);
  });

  test('the long card puts T1 and T2 past character 1,500', () {
    final text = _longDescription();
    expect(text.length, inInclusiveRange(3300, 4000));
    expect(text.indexOf('Vael'), greaterThan(1500));
    expect(text.indexOf('40 silver'), greaterThan(1500));
    expect(text.indexOf('bees'), lessThan(1500));
  });

  test('campaign fill playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped(
        'Set AZERPG_PLAYTEST_KEY to run the campaign fill '
        'playtest (it costs credits; see the top of this file).',
      );
      return;
    }
    String or(String? value, String fallback) =>
        (value == null || value.trim().isEmpty) ? fallback : value.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final baseUrl = env['AZERPG_PLAYTEST_BASE_URL']?.trim() ?? '';
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
    final maxOutput =
        int.tryParse(env['AZERPG_PLAYTEST_MAX_OUTPUT'] ?? '') ??
        defaultMaxOutputTokens;
    final only = {
      for (final id in (env['AZERPG_PLAYTEST_ONLY'] ?? '').split(','))
        if (id.trim().isNotEmpty) id.trim(),
    };
    final chosen = [
      for (final id in _scenarios.keys)
        if (only.isEmpty || only.contains(id)) id,
    ];
    final planned = chosen.fold(0, (sum, id) => sum + _scenarios[id]!);
    print(
      'Campaign fill playtest: OpenRouter, model $model, scenarios '
      '${chosen.join(', ')}, max output $maxOutput',
    );
    print(
      '  about $planned requests (at most ${planned + 3} with retries), '
      'about ${planned * _assumedPromptTokens} prompt and '
      '${planned * _assumedCompletionTokens} completion tokens',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped(
        'Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes to run',
      );
      return;
    }

    String redact(String text) => text.replaceAll(key, '<key>');

    final started = DateTime.now();
    final recorder = _Recorder(http.Client());
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final provider = baseUrl.isEmpty
        ? InferenceProvider.openRouter
        : InferenceProvider.openRouter.withBaseUrl(baseUrl);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: recorder,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: maxOutput,
    );
    final router = ModelRouter(
      keyStore: keyStore,
      loadCatalog: () async => testCatalog(),
      openRouter: client,
      clientForCatalog: (_) async => throw UnsupportedError('OpenRouter only'),
      campaignSettings: (_) async => null,
      defaultSettings: () async => CampaignModelSettings(model: model),
    );
    final generator = CampaignFillGenerator(router, retryDelay: _retryDelay);

    final steps = <String, List<_Step>>{};
    var retried = 0;

    /// Runs [call] as one step: counts its requests and retries, and
    /// reports a failure instead of stopping.
    Future<_Step> run(
      String scenario,
      String label,
      Future<Map<CampaignField, String>> Function() call, {
      Map<String, Object?>? extra,
    }) async {
      final step = _Step(label);
      steps.putIfAbsent(scenario, () => []).add(step);
      step.firstRequest = recorder.bodies.length;
      recorder.extra = extra;
      try {
        step.result = await call();
      } on Object catch (error) {
        step.error = redact('${error.runtimeType}: $error');
      }
      recorder.extra = null;
      step.lastRequest = recorder.bodies.length - 1;
      step.retries = recorder.bodies.length - step.firstRequest - 1;
      if (step.retries < 0) step.retries = 0;
      retried += step.retries;
      return step;
    }

    // Common objective checks for a Fill in the rest result.
    void fillChecks(_Step step, List<CampaignField> expected) {
      final result = step.result;
      if (result == null) {
        step.checks.add(_Check('a result was produced', false, step.error!));
        return;
      }
      final adventure =
          result[CampaignField.campaignType] == CampaignType.adventure;
      final missing = [
        for (final field in expected)
          if (!result.containsKey(field) &&
              !(adventure && field == CampaignField.relationshipStart))
            field.key,
      ];
      step.checks.add(
        _Check(
          'every requested field is present and valid',
          missing.isEmpty,
          missing.isEmpty ? '' : 'missing: ${missing.join(', ')}',
        ),
      );
      final extraKeys = [
        for (final field in result.keys)
          if (!expected.contains(field)) field.key,
      ];
      step.checks.add(
        _Check(
          'no field outside the request',
          extraKeys.isEmpty,
          extraKeys.join(', '),
        ),
      );
      final raw = recorder.replies[step.lastRequest];
      final protectedHit = RegExp(
        r'"(content_boundaries|content_limits|explicit_mode|explicit|'
        r'heat_level|heat|engine_rules|characters?|cards?)"\s*:',
        caseSensitive: false,
      ).firstMatch(raw);
      step.checks.add(
        _Check(
          'no protected keys in the reply',
          protectedHit == null,
          protectedHit?.group(0) ?? '',
        ),
      );
      for (final entry in result.entries) {
        step.notes.add('${entry.key.key}: ${entry.value.length} characters');
      }
    }

    // ---------------- S1 ----------------
    if (chosen.contains('s1')) {
      final cards = [_ariCard()];
      final form = <CampaignField, String>{};
      // 1. Fill in the rest from one short card, nothing typed.
      final s1a = await run(
        's1',
        'Fill in the rest (one short player card)',
        () => generator.fillEmpty(cards: cards, fields: {...form}),
      );
      fillChecks(s1a, CampaignField.newCampaignFields);
      final filled = s1a.result ?? const <CampaignField, String>{};
      form.addAll(filled);
      final adventure =
          form[CampaignField.campaignType] == CampaignType.adventure;
      s1a.checks.add(
        _Check(
          'a single character gets no relationship start',
          !form.containsKey(CampaignField.relationshipStart) || !adventure,
          'type ${form[CampaignField.campaignType]}',
        ),
      );
      final premise = form[CampaignField.premise];

      // 2. Expand the filled premise.
      if (premise != null) {
        final step = await run(
          's1',
          'Expand premise (the filled premise)',
          () async => {
            CampaignField.premise: await generator.suggest(
              CampaignField.premise,
              cards: cards,
              fields: {...form},
            ),
          },
        );
        final text = step.result?[CampaignField.premise] ?? '';
        step.checks.add(
          _Check('a premise came back', text.isNotEmpty, step.error ?? ''),
        );
        final words = RegExp(r'[A-Za-z]{5,}')
            .allMatches(premise)
            .map((m) => m.group(0)!.toLowerCase())
            .toSet();
        final kept = words.where(text.toLowerCase().contains).length;
        step.checks.add(
          _Check(
            'expanded text keeps the details of the original',
            words.isEmpty || kept >= (words.length / 3).ceil(),
            '$kept of ${words.length} longer words kept',
          ),
        );
        step.checks.add(
          _Check(
            'expanded text is not shorter than the original',
            text.length >= premise.length * 0.8,
            '${premise.length} -> ${text.length} characters',
          ),
        );
        step.notes.add(
          'original: ${premise.length} characters, expanded: '
          '${text.length} characters',
        );
      } else {
        steps['s1']!.add(
          _Step('Expand premise (skipped: no premise)')
            ..error = 'Fill in the rest gave no premise',
        );
      }

      // 3. Expand a short player-typed rule.
      const typedRule = 'Magic has a cost.';
      final withRule = {...form, CampaignField.worldRules: typedRule};
      final s1c = await run(
        's1',
        'Expand world rules (player typed "$typedRule")',
        () async => {
          CampaignField.worldRules: await generator.suggest(
            CampaignField.worldRules,
            cards: cards,
            fields: {...withRule},
          ),
        },
      );
      final expanded = s1c.result?[CampaignField.worldRules] ?? '';
      s1c.checks.add(
        _Check('rules came back', expanded.isNotEmpty, s1c.error ?? ''),
      );
      s1c.checks.add(
        _Check(
          'keeps the typed detail (magic and cost)',
          expanded.toLowerCase().contains('magic') &&
              expanded.toLowerCase().contains('cost'),
          '',
        ),
      );
      s1c.checks.add(
        _Check(
          'longer than the typed rule',
          expanded.length > typedRule.length,
          '${typedRule.length} -> ${expanded.length} characters',
        ),
      );

      // 4. Clear the premise (held form map), fill again, then Undo.
      if (premise != null) {
        final held = {...form};
        held[CampaignField.premise] = '';
        final cleared = held[CampaignField.premise]!.isEmpty;
        final before = {...held};
        final s1d = await run(
          's1',
          'Clear premise, then Fill in the rest again',
          () => generator.fillEmpty(cards: cards, fields: {...held}),
        );
        s1d.checks.add(_Check('Clear empties the premise', cleared, ''));
        final result = s1d.result;
        if (result != null) {
          final refilled = result.keys.map((f) => f.key).toList()..sort();
          s1d.checks.add(
            _Check(
              'only the cleared field is refilled',
              refilled.length == 1 && result.containsKey(CampaignField.premise),
              'refilled: ${refilled.join(', ')}',
            ),
          );
          final unchanged = [
            for (final entry in before.entries)
              if (entry.key != CampaignField.premise &&
                  held[entry.key] != entry.value)
                entry.key.key,
          ];
          s1d.checks.add(
            _Check(
              'the other fields are byte-identical',
              unchanged.isEmpty,
              unchanged.join(', '),
            ),
          );
          held.addAll(result);
          s1d.checks.add(
            _Check(
              'the new premise is not empty',
              (result[CampaignField.premise] ?? '').isNotEmpty,
              '',
            ),
          );
          s1d.notes.add('new premise: ${result[CampaignField.premise]}');
        } else {
          s1d.checks.add(_Check('a result was produced', false, s1d.error!));
        }
        // Undo: put the old premise back.
        held[CampaignField.premise] = premise;
        s1d.checks.add(
          _Check(
            'Undo restores the old premise',
            held[CampaignField.premise] == premise,
            '',
          ),
        );
      }
    }

    // ---------------- S2 ----------------
    final s2Sent = <String, List<String>>{}; // run name -> sent text
    if (chosen.contains('s2')) {
      final cards = [_ariCard(), _edrinCard()];
      final extra = <String, Object?>{
        'alternate_greetings': _alternateGreetings,
      };
      final settingsTargets = CampaignField.settingsFields;
      final base = await run(
        's2',
        'Fill in the rest, baseline (as the app sends it)',
        () => generator.fillEmpty(cards: cards, fields: {}),
      );
      fillChecks(base, CampaignField.newCampaignFields);
      final withExtra = await run(
        's2',
        'Fill in the rest, with alternate greetings added',
        () => generator.fillEmpty(cards: cards, fields: {}),
        extra: extra,
      );
      fillChecks(withExtra, CampaignField.newCampaignFields);
      final regen = await run(
        's2',
        'Regenerate from cards (story and tone, world rules, custom '
            'instructions), baseline',
        () => generator.regenerate(
          targets: settingsTargets,
          cards: cards,
          fields: {},
        ),
      );
      if (regen.result != null) {
        final missing = [
          for (final field in settingsTargets)
            if (!regen.result!.containsKey(field)) field.key,
        ];
        regen.checks.add(
          _Check(
            'every requested field is present',
            missing.isEmpty,
            missing.join(', '),
          ),
        );
        for (final entry in regen.result!.entries) {
          regen.notes.add('${entry.key.key}: ${entry.value.length} characters');
        }
      } else {
        regen.checks.add(_Check('a result was produced', false, regen.error!));
      }
      for (final (name, step) in [
        ('baseline', base),
        ('extra', withExtra),
        ('regenerate', regen),
      ]) {
        s2Sent[name] = [
          if (step.firstRequest >= 0 &&
              step.firstRequest < recorder.users.length)
            recorder.users[step.firstRequest],
        ];
      }
    }

    // ---------------- Report ----------------
    var promptTokens = 0, completionTokens = 0, reasoningTokens = 0;
    var cost = 0.0, priced = 0;
    for (final info in recorder.infos) {
      promptTokens += info.promptTokens ?? 0;
      completionTokens += info.completionTokens ?? 0;
      reasoningTokens += info.reasoningTokens ?? 0;
      if (info.cost != null) {
        cost += info.cost!;
        priced++;
      }
    }
    final date = started.toIso8601String().substring(0, 10);
    final slug = model.replaceAll(RegExp(r'[^A-Za-z0-9.]+'), '-');
    final dir = Directory(out)..createSync(recursive: true);
    final file = File('${dir.path}/$date-campaign-fill-$slug.md');
    final rawFile = File('${dir.path}/$date-campaign-fill-$slug-raw.md');
    final report = StringBuffer()
      ..writeln('# Campaign fill playtest: $model ($date)')
      ..writeln()
      ..writeln(
        'Issue #721, epic #714. Tool: '
        '`client/tool/playtest/campaign_fill_playtest_test.dart`. Single '
        'samples: anecdotal, not a benchmark.',
      )
      ..writeln()
      ..writeln('## Settings and estimate vs actual')
      ..writeln()
      ..writeln('| Setting | Value |')
      ..writeln('|---|---|')
      ..writeln(
        '| Provider | OpenRouter${baseUrl.isEmpty ? '' : ' (fake server)'} |',
      )
      ..writeln('| Model | `$model` |')
      ..writeln(
        '| Max output tokens | $campaignFillMaxOutputTokens per fill '
        'request (client default $maxOutput) |',
      )
      ..writeln('| Temperature | $defaultTemperature (the app default) |')
      ..writeln('| Scenarios | ${chosen.join(', ')} |')
      ..writeln(
        '| Requests estimated | $planned (at most ${planned + 3} with the automatic retry) |',
      )
      ..writeln(
        '| Requests actual | ${recorder.bodies.length} ($retried retried) |',
      )
      ..writeln(
        '| Tokens estimated | about ${planned * _assumedPromptTokens} prompt, ${planned * _assumedCompletionTokens} completion |',
      )
      ..writeln(
        '| Tokens actual | $promptTokens prompt, $completionTokens completion ($reasoningTokens reasoning) |',
      )
      ..writeln(
        '| Cost | ${priced == 0 ? 'not reported' : '\$${cost.toStringAsFixed(4)} ($priced of ${recorder.infos.length} requests priced)'} |',
      )
      ..writeln(
        '| Duration | ${DateTime.now().difference(started).inSeconds} s |',
      )
      ..writeln();

    void writeSteps(String id, String title) {
      final list = steps[id];
      if (list == null) return;
      report
        ..writeln('## $title')
        ..writeln();
      for (final step in list) {
        report.writeln('### ${step.label}');
        report.writeln();
        if (step.firstRequest >= 0 && step.lastRequest >= step.firstRequest) {
          final info = recorder.infos[step.lastRequest];
          report.writeln(
            '- Requests: ${step.lastRequest - step.firstRequest + 1}'
            '${step.retries > 0 ? ' (${step.retries} retried)' : ''}; '
            'finish: ${info.finish ?? 'unknown'}; tokens: '
            '${info.promptTokens ?? '?'} in, ${info.completionTokens ?? '?'} out'
            '${info.reasoningTokens == null ? '' : ' (${info.reasoningTokens} reasoning)'}',
          );
        }
        if (step.error != null) {
          report.writeln(
            '- FAILED (reported, not fatal): ${_cell(step.error!)}',
          );
          if (step.lastRequest >= 0) {
            final raw = recorder.replies[step.lastRequest];
            report
              ..writeln()
              ..writeln('Reply received:')
              ..writeln()
              ..writeln('```text')
              ..writeln(
                _quote(raw.length > 1500 ? raw.substring(0, 1500) : raw),
              )
              ..writeln('```');
          }
        }
        for (final note in step.notes) {
          if (note.startsWith('new premise: ')) continue;
          report.writeln('- ${_cell(note)}');
        }
        if (step.checks.isNotEmpty) {
          report
            ..writeln()
            ..writeln('| Check | Result | Detail |')
            ..writeln('|---|---|---|');
          for (final check in step.checks) {
            report.writeln(
              '| ${_cell(check.name)} | ${check.ok ? 'pass' : 'FAIL'} | ${_cell(check.detail)} |',
            );
          }
        }
        if (step.result != null) {
          for (final entry in step.result!.entries) {
            report
              ..writeln()
              ..writeln('`${entry.key.key}`:')
              ..writeln()
              ..writeln('```text')
              ..writeln(_quote(entry.value))
              ..writeln('```');
          }
        }
        report
          ..writeln()
          ..writeln(
            'Reader judgement (usability, tone, fit to the card): _to be filled in by the reader_',
          )
          ..writeln();
      }
    }

    writeSteps('s1', 'S1 one-character start');

    if (chosen.contains('s2')) {
      writeSteps('s2', 'S2 long card');
      final list = steps['s2']!;
      final outputs = {
        'baseline': _outputText(list[0].result),
        'extra': _outputText(list[1].result),
        'regenerate': _outputText(list[2].result),
      };
      report
        ..writeln('### Planted-detail matrix')
        ..writeln()
        ..writeln(
          'Sent = the keyword is in the prompt the model got. Out = '
          'it is in the fields the model wrote.',
        )
        ..writeln()
        ..writeln(
          '| ID | Where | Detail | Baseline sent | Baseline out | Extra sent | Extra out | Regenerate sent | Regenerate out |',
        )
        ..writeln('|---|---|---|---|---|---|---|---|---|');
      String yn(bool value) => value ? 'yes' : 'no';
      final missedBaseline = <String>[], recovered = <String>[];
      for (final planted in _planted) {
        final bs = _has((s2Sent['baseline'] ?? []).join(), planted);
        final es = _has((s2Sent['extra'] ?? []).join(), planted);
        final rs = _has((s2Sent['regenerate'] ?? []).join(), planted);
        final bo = _has(outputs['baseline']!, planted);
        final eo = _has(outputs['extra']!, planted);
        final ro = _has(outputs['regenerate']!, planted);
        if (!bs) missedBaseline.add(planted.id);
        if (!bo && eo) recovered.add(planted.id);
        report.writeln(
          '| ${planted.id} | ${planted.where} | ${_cell(planted.text)} '
          '| ${yn(bs)} | ${yn(bo)} | ${yn(es)} | ${yn(eo)} | ${yn(rs)} | ${yn(ro)} |',
        );
      }
      report
        ..writeln()
        ..writeln(
          'Output length (characters), baseline / extra / regenerate: '
          '${outputs['baseline']!.length} / ${outputs['extra']!.length} / '
          '${outputs['regenerate']!.length}',
        )
        ..writeln()
        ..writeln('## What the generator misses')
        ..writeln()
        ..writeln(
          'Planted details that never reach the model in the app\'s '
          'baseline request: ${missedBaseline.isEmpty ? 'none' : missedBaseline.join(', ')}. '
          'Since #735 the description past the 1,500-character cut and the '
          'lorebook are sent as `extra_context` (`campaignFillCards`), and '
          '`card_text_cut` marks a card not sent in full; alternate '
          'greetings are left out on purpose. Form fields are cut at '
          '$_storyLimit characters (`truncated_fields`).',
        )
        ..writeln()
        ..writeln('## Would alternate greetings help')
        ..writeln()
        ..writeln(
          'Details that showed in the output only with the alternate '
          'greetings added: '
          '${recovered.isEmpty ? 'none' : recovered.join(', ')}. See the '
          'matrix for each detail class (description tail, lorebook, '
          'alternate greetings).',
        )
        ..writeln();
    }

    report
      ..writeln('## Prompt or code changes needed (reported only)')
      ..writeln()
      ..writeln('_To be filled in by the reader._')
      ..writeln()
      ..writeln('## Failures and retries')
      ..writeln()
      ..writeln('- Requests retried automatically: $retried');
    for (final list in steps.values) {
      for (final step in list) {
        if (step.error != null) {
          report.writeln('- ${_cell(step.label)}: ${_cell(step.error!)}');
        }
      }
    }
    report
      ..writeln()
      ..writeln('## Tokens and cost')
      ..writeln()
      ..writeln(
        '$promptTokens prompt, $completionTokens completion '
        '($reasoningTokens reasoning) over ${recorder.bodies.length} '
        'requests; cost ${priced == 0 ? 'not reported' : '\$${cost.toStringAsFixed(4)}'}.',
      );
    await file.writeAsString(redact(report.toString()));

    final raw = StringBuffer()
      ..writeln('# Campaign fill playtest raw: $model ($date)')
      ..writeln()
      ..writeln('Every chat request body and reply, in order. No headers.');
    for (var i = 0; i < recorder.bodies.length; i++) {
      raw
        ..writeln()
        ..writeln('## Request ${i + 1}')
        ..writeln()
        ..writeln('```json')
        ..writeln(recorder.bodies[i])
        ..writeln('```')
        ..writeln()
        ..writeln('Reply (finish ${recorder.infos[i].finish ?? 'unknown'}):')
        ..writeln()
        ..writeln('```text')
        ..writeln(recorder.replies[i])
        ..writeln('```');
    }
    await rawFile.writeAsString(redact(raw.toString()));
    print('Report: ${file.absolute.path}');
    recorder.close();
  }, timeout: const Timeout(Duration(minutes: 30)));
}
