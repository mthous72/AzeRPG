// ignore_for_file: avoid_print

// The player playtest: one Claude model plays the user and another tells the
// story, through the real DirectTurnProvider, with the D&D 5e rules, dice,
// traps, locks and secrets on. Both go straight to the Anthropic API, or through
// OpenRouter.
//
// The player sees only what a person sees: the story, the lines the app shows
// under it and the characters' status. It keeps its own notes, says when
// something did not add up, and reviews the session at the end. The report
// also has what the engine recorded, for whoever reads it. It finds problems;
// it does not count them against a bar.
//
// Run by hand; never by `flutter test` or the gate. It costs credits. From
// client/, in PowerShell 7:
//
//   $env:AZERPG_PLAYTEST_KEY = Read-Host -MaskInput 'Anthropic API key'
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/player_playtest_test.dart
//   Remove-Item Env:AZERPG_PLAYTEST_*
//
// Settings (environment variables):
//   AZERPG_PLAYTEST_LIMIT         the most to spend, in US dollars (5). A
//                                 request that could pass it is not sent.
//   AZERPG_PLAYTEST_TURNS         turns to play (40)
//   AZERPG_PLAYTEST_PROVIDER      anthropic (default) or openrouter, whose names
//                                 for the models are anthropic/claude-opus-5.6
//   AZERPG_PLAYTEST_MODEL         who tells the story (claude-opus-5-6)
//   AZERPG_PLAYTEST_CHECK_MODEL   who answers the check decision (the one who
//                                 tells the story)
//   AZERPG_PLAYTEST_PLAYER_MODEL  who plays (claude-opus-5-6)
//   AZERPG_PLAYTEST_RUN           another number gives other dice (1)
//   AZERPG_PLAYTEST_OUT           report folder (../thoughts/shared/playtests)
//   AZERPG_PLAYTEST_BASE_URL      a fake server, to try the script
//
// The report is written after every turn, so a run that stops keeps it.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/engine/srd_support.dart' as srd;
import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _playerId = 'player-ari';
const _brannId = 'npc-brann';

const _premise =
    'Ari, a cleric, and Brann, a caravan guard, have tracked a missing '
    'caravan to a deserted hill fortress. Its builders are long dead, and '
    'they locked, hid and guarded what they valued. The caravan\'s people '
    'may still be alive somewhere inside. Ari carries a brass key the '
    'caravan master\'s wife gave them. It opens his strongbox.';

/// US dollars for a million tokens in and out, checked 2026-12-27. Writing to
/// the cache costs 1.25 times the input; reading from it, at most a tenth.
/// A model that is not here is refused, as its cost cannot be limited.
const _prices = {
  'claude-opus-5-6': (4.0, 20.0),
  'claude-opus-5-5': (4.0, 20.0),
  'claude-sonnet-5-6': (2.0, 10.0),
  'claude-sonnet-5-5': (2.0, 10.0),
  // Only through OpenRouter, at twice its listed price on 2026-12-28, as its
  // hosts differ.
  'claude-haiku-5-5': (0.1, 0.5),
  'qwen/qwen4-35b-a3b': (0.04, 0.3),
  'deepseek/deepseek-v4-1-flash-1214': (0.04, 0.2),
};

/// The price of [model], by either provider's name for it, or null.
(double, double)? priceOf(String model) =>
    _prices[model.replaceFirst('anthropic/', '').replaceAll('.', '-')];

/// One request, and what it cost or may cost.
class _Call {
  _Call(
    this.model,
    this.worst, {
    required this.decision,
    required this.summary,
  });
  final String model;

  /// The most it can cost, counted until its real usage is known.
  final double worst;

  /// Whether it was the check decision.
  final bool decision;

  /// Whether it was the story summary.
  final bool summary;

  String get kind => decision
      ? 'check'
      : summary
      ? 'summary'
      : 'story';
  final _body = BytesBuilder(copy: false);
  double? _cost;
  String text = '';

  /// The tokens it wrote, and how many of them were thinking, if told.
  String tokens = '';

  double get cost => _cost ?? worst;

  void finish({required bool accepted}) {
    if (_cost != null) return;
    if (!accepted) {
      _cost = 0;
      return;
    }
    final (read, usage) = readReply(
      utf8.decode(_body.takeBytes(), allowMalformed: true),
    );
    text = read;
    // Cut off before its usage was sent: the worst is kept.
    if (usage != null) {
      _cost = costOf(model, usage);
      tokens =
          '${usage['output_tokens'] ?? usage['completion_tokens']}'
          ' (${usage['reasoning_tokens'] ?? '?'} thinking)';
    }
  }
}

/// The text of a streamed reply, from the Messages API or OpenRouter, and its
/// token counts (and OpenRouter's cost), or null when it ended before they
/// were final.
(String, Map<String, num>?) readReply(String body) {
  final text = StringBuffer();
  final usage = <String, num>{};
  var whole = false;
  for (final line in const LineSplitter().convert(body)) {
    if (!line.startsWith('data:')) continue;
    final Object? json;
    try {
      json = jsonDecode(line.substring(5).trim());
    } on FormatException {
      continue;
    }
    if (json is! Map) continue;
    final counts = switch (json) {
      {'message': {'usage': final Map found}} => found,
      {'usage': final Map found} => found,
      _ => const <Object?, Object?>{},
    };
    for (final MapEntry(:key, :value) in counts.entries) {
      if (value is num) usage['$key'] = value;
      if (value case {'reasoning_tokens': final num thinking}) {
        usage['reasoning_tokens'] = thinking;
      }
    }
    if (json case {'delta': {'text': final String part}}) text.write(part);
    if (json case {
      'choices': [{'delta': {'content': final String part}}, ...],
    }) {
      text.write(part);
    }
    if (json['type'] == 'message_delta' || counts['cost'] is num) whole = true;
  }
  return (text.toString(), whole ? usage : null);
}

double costOf(String model, Map<String, num> usage) {
  if (usage['cost'] case final cost?) return cost.toDouble();
  final (input, output) = priceOf(model)!;
  num count(String name) => usage[name] ?? 0;
  return (count('input_tokens') * input +
          count('cache_creation_input_tokens') * input * 1.25 +
          count('cache_read_input_tokens') * input * 0.1 +
          count('output_tokens') * output) /
      1e6;
}

/// Passes requests on, keeps their replies and cost, and refuses one that
/// could take the total past [limit].
class _Purse extends http.BaseClient {
  _Purse(this._inner, this.limit);
  final http.Client _inner;
  final double limit;
  final calls = <_Call>[];
  bool empty = false;

  double get spent => calls.fold(0, (sum, call) => sum + call.cost);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is! http.Request ||
        !(request.url.path.endsWith('/messages') ||
            request.url.path.endsWith('/chat/completions'))) {
      throw http.ClientException('The playtest sends only messages.');
    }
    final body = jsonDecode(request.body) as Map;
    final model = '${body['model']}';
    final (input, output) = priceOf(model)!;
    final system = jsonEncode(
      body['system'] ?? (body['messages'] as List).first,
    );
    // Never fewer tokens than this: English is about four characters each.
    final call = _Call(
      model,
      (request.body.length / 2 * input * 1.25 +
              (body['max_tokens'] as int) * output) /
          1e6,
      decision: system.contains('rules referee'),
      summary: system.contains('You keep the story summary'),
    );
    if (spent + call.worst > limit) {
      empty = true;
      throw http.ClientException('The spending limit is reached.');
    }
    calls.add(call);
    // One that fails here may still be billed, so its worst cost is kept.
    final response = await _inner.send(request);
    final accepted = response.statusCode == 200;
    Stream<List<int>> kept() async* {
      try {
        await for (final bytes in response.stream) {
          call._body.add(bytes);
          yield bytes;
        }
      } finally {
        call.finish(accepted: accepted);
      }
    }

    if (!accepted) call.finish(accepted: false);
    return http.StreamedResponse(
      kept(),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}

/// Sends the check decision to [checkModel], and the rest to the model asked
/// for. Only through OpenRouter, whose one key reaches every model.
class _TwoModels extends OpenRouterClient {
  _TwoModels({
    required super.keyStore,
    required super.httpClient,
    required super.baseUrl,
    required super.model,
    required this.checkModel,
  });
  final String checkModel;

  @override
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(InferenceUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) => super.streamChat(
    messages: messages,
    model: messages.first['content']!.contains('rules referee')
        ? checkModel
        : model,
    temperature: temperature,
    maxOutputTokens: maxOutputTokens,
    onUsage: onUsage,
    lightReasoning: lightReasoning,
    onActivity: onActivity,
    abortTrigger: abortTrigger,
  );
}

class _Turn {
  _Turn(this.input, {required this.notes, required this.problem});
  final String input;
  final String notes;

  /// What the player said was wrong with the turn before.
  final String problem;
  String narration = '';
  final shown = <String>[];
  List<String> status = const [];
  String decision = '';

  /// The story summary written after the turn, and the turn it runs to.
  String summary = '';
  String engine = '';
  String tokens = '';
  String? failed;

  /// The errors after which the turn was sent again.
  final errors = <String>[];

  /// What a person at the screen sees of it.
  String get seen => [
    'You: $input',
    if (failed != null)
      '(The app showed an error: $failed)'
    else ...[
      stripSpeakerTags(narration),
      for (final line in shown) '[$line]',
    ],
  ].join('\n');
}

const _playerPrompt =
    'You are a person playing a text role-playing game on your phone. You '
    'play Ari, a level 2 cleric with a mace, a shield, healing spells and a '
    'potion of healing. Your companion Brann is played by the game. The game '
    'rolls all dice and tells the story; you only say what Ari does or says.\n'
    'Play to find the missing people and learn what the fortress hides. Have '
    'a goal of your own, follow up what the story shows you, and change your '
    'mind when it gives you reason to. Play as real players do: usually one '
    'or two short sentences, sometimes only a few words, sometimes a '
    'question to Brann. Now and then try something the game may not expect: '
    'claim to have something you were never given, go back to an earlier '
    'room, try a failed thing another way, or take a needless risk. Never '
    'say how your own action turns out.\n'
    'Reply in exactly this form:\n'
    'ACTION: <what you type into the game>\n'
    'NOTES: <all you need to remember, in at most 120 words: your goal, '
    'places, people, locked or suspicious things, promises. It replaces your '
    'last notes>\n'
    'PROBLEM: <anything in the last turn that contradicted the dice, an '
    'earlier turn or your action, repeated itself, decided something for you, '
    'or bored you; or "none">';

/// The [name]d part of the player's [reply], or ''.
String part(String reply, String name) =>
    RegExp(
      '^\\W*$name:[\\s*_]*(.*?)'
      '(?=^\\W*(?:ACTION|NOTES|PROBLEM):|(?![\\s\\S]))',
      multiLine: true,
      dotAll: true,
    ).firstMatch(reply)?.group(1)?.trim() ??
    '';

/// What the player is asked with: what they know, and the last turns whole.
String _view(List<_Turn> played) {
  final last = played.length > 5 ? played.sublist(played.length - 5) : played;
  return [
    'The game\'s opening text:\n$_premise',
    if (played.isEmpty)
      'The game is waiting for your first action, at the gate at dawn.'
    else ...[
      'Your notes:\n${played.last.notes}',
      'All you have typed so far:\n'
          '${[for (final (n, turn) in played.indexed) '${n + 1}. ${turn.input}'].join('\n')}',
      'The last turns, as you saw them:\n'
          '${last.map((turn) => turn.seen).join('\n\n')}',
      if (played.last.status.isNotEmpty)
        'Shown on screen now:\n${played.last.status.join('\n')}',
    ],
  ].join('\n\n');
}

Map<String, dynamic> _card(Map<String, dynamic> sheet) => {
  'mechanical': sheetMechanical(
    deriveSheet(CharacterSheet.validate(sheet), srd.loadSrdRules()),
    {'conditions': <String>[]},
  ),
  'extensions': {characterSheetKey: sheet},
};

Future<void> _saveCast(MemoryDatabase database) async {
  await database.put('characters', _playerId, {
    'id': _playerId,
    'name': 'Ari',
    'role': 'user',
    'description': 'A 31-year-old travelling cleric who guards pilgrims.',
    ..._card(
      srd.sheetJson(
        cls: 'cleric',
        level: 2,
        base: const [14, 10, 13, 8, 15, 12],
        bonuses: const {'strength': 2, 'constitution': 1},
        skills: const ['athletics', 'perception', 'insight', 'medicine'],
        equipment: [
          srd.item('mace', 'Mace', equipped: true),
          srd.item('chain-mail', 'Chain Mail', equipped: true),
          srd.item('shield', 'Shield', equipped: true),
          srd.item('potion-of-healing', 'Potion of Healing'),
        ],
        gold: 12,
        spells: [
          srd.spell('sacred-flame'),
          srd.spell('cure-wounds'),
          srd.spell('healing-word'),
        ],
      ),
    ),
  });
  await database.put('characters', _brannId, {
    'id': _brannId,
    'name': 'Brann',
    'role': 'npc',
    'description': 'A 40-year-old caravan guard, blunt and loyal.',
    ..._card(
      srd.sheetJson(
        level: 2,
        equipment: [
          srd.item('longsword', 'Longsword', equipped: true),
          srd.item('chain-mail', 'Chain Mail', equipped: true),
        ],
      ),
    ),
  });
}

void main() {
  test('pre-flight: the cast builds, and replies and costs are read', () async {
    final database = MemoryDatabase();
    await _saveCast(database);
    final ari = (await database.get('characters', _playerId))!;
    expect((ari['mechanical'] as Map)['hit_points_maximum'], greaterThan(10));

    const reply =
        'ACTION: I knock.\n\nNOTES: A gate.\nTwo doors.\nPROBLEM: none';
    expect(part(reply, 'ACTION'), 'I knock.');
    expect(part(reply, 'NOTES'), 'A gate.\nTwo doors.');
    expect(part(reply, 'PROBLEM'), 'none');
    expect(part('**ACTION:** I wait.', 'ACTION'), 'I wait.');
    expect(part('I wait.', 'ACTION'), '');

    const start =
        'data: {"type":"message_start","message":{"usage":{"input_tokens":'
        '1000,"cache_read_input_tokens":10000,"output_tokens":1}}}\n\n'
        'data: {"type":"content_block_delta","delta":{"type":"text_delta",'
        '"text":"Dust."}}\n\n';
    expect(readReply(start), ('Dust.', null));
    final (_, usage) = readReply(
      '${start}data: {"type":"message_delta","delta":{},"usage":'
      '{"output_tokens":500}}\n\n',
    );
    expect(costOf('claude-opus-5-6', usage!), closeTo(0.018, 1e-9));
    final (text, routed) = readReply(
      'data: {"choices":[{"delta":{"content":"Dust."}}]}\n\n'
      'data: {"choices":[],"usage":{"prompt_tokens":9,"cost":0.02}}\n\n',
    );
    expect(text, 'Dust.');
    expect(costOf('anthropic/claude-opus-5.6', routed!), 0.02);
  });

  test('a Claude model plays an adventure', () async {
    // Assets need the binding, which blocks real requests.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    String or(String name, String fallback) {
      final value = env['AZERPG_PLAYTEST_$name']?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final key = or('KEY', '');
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    final service = switch (or('PROVIDER', 'anthropic')) {
      'anthropic' => InferenceProvider.anthropic,
      'openrouter' => InferenceProvider.openRouter,
      final other => fail('Unknown provider $other.'),
    };
    final opus = service == InferenceProvider.anthropic
        ? 'claude-opus-5-6'
        : 'anthropic/claude-opus-5.6';
    final model = or('MODEL', opus);
    final playerModel = or('PLAYER_MODEL', opus);
    final checkModel = or('CHECK_MODEL', model);
    if (checkModel != model && service != InferenceProvider.openRouter) {
      fail('Two models need AZERPG_PLAYTEST_PROVIDER=openrouter.');
    }
    for (final name in [model, checkModel, playerModel]) {
      if (priceOf(name) == null) {
        fail('No price is known for $name, so its cost cannot be limited.');
      }
    }
    final wanted = int.parse(or('TURNS', '40'));
    final limit = double.parse(or('LIMIT', '5'));
    final run = or('RUN', '1');
    final out = or('OUT', '../thoughts/shared/playtests');
    final base = or('BASE_URL', '');
    print(
      'Player playtest: $playerModel plays, $model tells the story, '
      '$checkModel checks; '
      '$wanted turns, at most \$${limit.toStringAsFixed(2)}',
    );
    if (or('CONFIRM', '') != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final purse = _Purse(http.Client(), limit);
    final keyStore = InMemorySecureKeyStore();
    final provider = base.isEmpty ? service : service.withBaseUrl(base);
    await keyStore.writeProviderKey(provider.id, key);
    ChatClient clientFor(String model) => buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: purse,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );
    final player = clientFor(playerModel);
    Future<String> askPlayer(String system, String text) async {
      for (var attempt = 1; ; attempt++) {
        try {
          return (await player
                  .streamChat(
                    messages: [
                      {'role': 'system', 'content': system},
                      {'role': 'user', 'content': text},
                    ],
                    lightReasoning: true,
                  )
                  .join())
              .trim();
        } on InferenceException {
          if (purse.empty || attempt >= 3) rethrow;
          await Future<void>.delayed(const Duration(seconds: 10));
        }
      }
    }

    final database = MemoryDatabase();
    await _saveCast(database);
    final campaign = await LocalCampaignStore.fromDatabase(database)
        .createCampaign(
          title: 'The Old Fortress',
          premise: _premise,
          userCharacterId: _playerId,
          primaryNpcId: _brannId,
          playStyle: PlayStyle.rules,
          campaignType: CampaignType.adventure,
        );
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final turns = DirectTurnProvider(
      store: store,
      models: SingleClientModels(
        checkModel == model
            ? clientFor(model)
            : _TwoModels(
                keyStore: keyStore,
                httpClient: purse,
                baseUrl: provider.baseUrl,
                model: model,
                checkModel: checkModel,
              ),
      ),
      narrativeChecks: true,
    );

    String clean(Object text) => '$text'.replaceAll(key, '<key>');
    final slug = [
      model,
      if (checkModel != model) 'checked-by-$checkModel',
    ].join('-').replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    var file = File('$out/player-$slug-r$run.md');
    for (var n = 2; file.existsSync(); n++) {
      file = File('$out/player-$slug-r$run-$n.md');
    }
    file.createSync(recursive: true);
    final played = <_Turn>[];
    var review = '';
    var ended = 'every turn was played';
    void save() {
      final report = StringBuffer()
        ..writeln(
          '# Player playtest: $playerModel plays, $model tells, '
          '$checkModel checks',
        )
        ..writeln()
        ..writeln(
          '${played.length} of $wanted turns: $ended. '
          '${played.where((turn) => turn.failed != null).length} failed, '
          '${played.where((turn) => turn.errors.isNotEmpty).length} showed an '
          'error at least once. '
          'Through ${provider.id}. Cost: \$${purse.spent.toStringAsFixed(2)} '
          'of \$${limit.toStringAsFixed(2)}.',
        )
        ..writeln()
        ..writeln('## The player\'s review')
        ..writeln()
        ..writeln(review.isEmpty ? '(none)' : review)
        ..writeln()
        ..writeln('## Problems the player named')
        ..writeln();
      for (final (n, turn) in played.indexed) {
        if (turn.problem.isNotEmpty) {
          report.writeln('- Turn $n: ${turn.problem}');
        }
      }
      for (final (n, turn) in played.indexed) {
        report
          ..writeln()
          ..writeln('## Turn ${n + 1}')
          ..writeln()
          ..writeln('> ${turn.input.replaceAll('\n', '\n> ')}')
          ..writeln()
          ..writeln(turn.failed ?? turn.narration)
          ..writeln()
          ..writeln('- Shown: ${turn.shown.join(' / ')}')
          ..writeln('- Status: ${turn.status.join(' / ')}')
          ..writeln('- Engine: ${turn.engine}')
          ..writeln('- Errors: ${turn.errors.join(' / ')}')
          ..writeln('- Tokens written, by request: ${turn.tokens}')
          ..writeln('- Check decision: ${turn.decision}')
          ..writeln('- Story summary: ${turn.summary}')
          ..writeln('- Player\'s notes: ${turn.notes.replaceAll('\n', ' ')}');
      }
      file.writeAsStringSync(clean(report));
    }

    var dearest = 0.0;
    var failures = 0;
    while (played.length < wanted) {
      final before = purse.spent;
      // Leave room for the review.
      if (before + dearest * 1.3 + 0.3 > limit) {
        ended = 'the spending limit was near';
        break;
      }
      final String reply;
      try {
        reply = await askPlayer(_playerPrompt, _view(played));
      } on InferenceException catch (error) {
        ended = 'the player could not be asked (${clean(error.message)})';
        break;
      }
      final action = part(reply, 'ACTION');
      final problem = part(reply, 'PROBLEM');
      final turn = _Turn(
        action.isEmpty ? reply.split('\n').first : action,
        notes: part(reply, 'NOTES'),
        problem: problem.toLowerCase().startsWith('none') ? '' : problem,
      );
      played.add(turn);
      final turnId = 'player-r$run-t${played.length}';
      final sent = purse.calls.length;
      for (var attempt = 1; ; attempt++) {
        final text = StringBuffer();
        turn.shown.clear();
        try {
          final trace = TurnTrace(turnId);
          await for (final event in turns.stream(
            trace,
            campaignId: campaign.id,
            playerInput: turn.input,
            turnId: turnId,
          )) {
            switch (event) {
              case TurnNarration(text: final piece):
                text.write(piece);
              case TurnRestart():
                text.clear();
              case TurnStateOutcome(:final summary):
                turn.shown.add(summary);
              default:
                break;
            }
          }
          await turns.summariesSettled();
          turn
            ..narration = text.toString()
            ..status = await turns.loadStatus(campaign.id);
          final saved = await store.listTurns(campaign.id);
          turn.engine = [
            if (trace.checkRolled) 'check rolled',
            if (trace.checkCutOff) 'check cut off',
            if (trace.checkRetried) 'check asked twice',
            if (trace.checkDecisionUnreadable) 'check unreadable',
            if (trace.cutOff) 'reply cut off',
            if (trace.attacksRolled > 0) '${trace.attacksRolled} attacks',
            if (trace.foes > 0) '${trace.foes} foes',
            if (trace.fightEnded.isNotEmpty) 'fight: ${trace.fightEnded}',
            if (trace.hazardsSet > 0) '${trace.hazardsSet} traps set',
            if (trace.hazardMet.isNotEmpty) 'trap ${trace.hazardMet}',
            if (trace.featureTried.isNotEmpty) 'lock ${trace.featureTried}',
            if (trace.obstacle.isNotEmpty) 'difficulty ${trace.obstacle}',
            if (trace.featuresOpened > 0) 'the story opened a lock',
            for (final reasons in [
              trace.hazardRejectionReasons,
              trace.featureRejectionReasons,
              trace.fightRejectionReasons,
            ])
              if (reasons != null) 'refused: $reasons',
            for (final one in savedStanding(saved))
              'stands ${jsonEncode(one.json)}',
            for (final one in savedFeatures(saved, placeKey: placeKey))
              '${one.id} ${one.name} ${one.state}',
          ].join('; ');
          turn.failed = null;
          failures = 0;
          break;
        } on TurnStreamException catch (error) {
          turn.failed = clean(error.message);
          turn.errors.add('${turn.failed} (${error.code})');
          final refused = const [401, 403].contains(error.httpStatus);
          if (purse.empty || refused || attempt >= 3) {
            failures = refused ? 3 : failures + 1;
            break;
          }
          await Future<void>.delayed(const Duration(seconds: 10));
        }
      }
      turn.decision = [
        for (final call in purse.calls.skip(sent))
          if (call.decision) call.text,
      ].join(' ');
      final kept = await store.engineState.storySummary(campaign.id);
      turn.summary = [
        for (final call in purse.calls.skip(sent))
          if (call.summary)
            '(saved to turn ${kept?.throughSequence}) '
                '${call.text.replaceAll('\n', ' ')}',
      ].join(' ');
      turn.tokens = [
        for (final call in purse.calls.skip(sent))
          '${call.kind} ${call.model} ${call.tokens}',
      ].join(', ');
      dearest = max(dearest, purse.spent - before);
      save();
      print(
        '${played.length}/$wanted \$${purse.spent.toStringAsFixed(2)} '
        '${turn.failed ?? turn.input.replaceAll('\n', ' ')}',
      );
      if (purse.empty || failures >= 3) {
        ended = purse.empty
            ? 'the spending limit was reached'
            : 'the turns kept failing';
        break;
      }
    }
    if (played.any((turn) => turn.failed == null)) {
      try {
        review = await askPlayer(
          'You have just stopped playing a text role-playing game. Review the '
              'session honestly for the person who makes it, in at most 350 '
              'words. Say what was fun and what was not, whether your choices '
              'mattered, whether the story kept its facts and followed the dice, '
              'and the three things to fix first, each with the turn it shows in.',
          '${_view(played)}\n\nThe problems you noted while playing:\n'
              '${[for (final (n, turn) in played.indexed)
                if (turn.problem.isNotEmpty) 'Turn $n: ${turn.problem}'].join('\n')}',
        );
      } on InferenceException catch (error) {
        review = '(could not be asked: ${clean(error.message)})';
      }
    }
    save();
    print(
      'Report: ${file.absolute.path}; '
      '${played.length} turns, $ended; \$${purse.spent.toStringAsFixed(2)}',
    );
    expect(played.any((turn) => turn.failed == null), isTrue, reason: ended);
  }, timeout: const Timeout(Duration(hours: 2)));
}
