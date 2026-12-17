// ignore_for_file: avoid_print

// The game master 5e playtest (2026-12-17): plays game master stories under
// the D&D 5e rules play style (#784, #846 to #848) through the real
// DirectTurnProvider, LocalCampaignStore.createGameMasterStory and services
// and a real model, and writes a Markdown report:
//
//   1. Directions: "Teo tries to pick the lock", "Mara charges the guard", an
//      ordinary continue turn and one for the third NPC. Does the check
//      decision name the right NPC, does the engine roll for that NPC (the
//      state outcome and the saved rule_check payload `actor`), how often is
//      `check_actor_unknown` set.
//   2. Hit points: Mara takes damage, then is healed; her saved mechanical
//      state and the status lines follow.
//   3. Dying: an NPC at 0 hit points plays 3 turns, twice, with turn IDs
//      whose seeded dice fail every save in one story and pass every save in
//      the other: does a death save roll each turn for that NPC and do three
//      failures or successes end correctly.
//   4. Control: a Story (no dice) game master story for 2 turns: no checks,
//      no rolls.
//
// Every expectation is scored in one of two kinds, kept apart in the report:
//
//   engine  the app did what its own rules say, given what the model said
//           (a FAIL here is an engine bug);
//   model   the model followed the contract (named an NPC from the cast,
//           proposed the hit point change); a miss is the model's, not the
//           engine's.
//
// Whether the narration fits is left to a reader of the report, which quotes
// it. Each scenario is played on its own in-memory database, created as the
// game master creation page creates a story. The recorder keeps each chat
// request's messages and each reply's text, never a header.
//
// It costs credits (about 26 requests). It lives outside test/, so
// `flutter test`, tools/check.ps1 and the pre-push hook never run it; it
// runs only by explicit path, from client/, with a key in the environment:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'
//   flutter test tool/playtest/game_master_5e_playtest_test.dart   # estimate
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/game_master_5e_playtest_test.dart   # plays
//   Remove-Item Env:AZERPG_PLAYTEST_*
//
// Settings (environment variables):
//   AZERPG_PLAYTEST_KEY       the OpenRouter key; without it the test is
//                             skipped
//   AZERPG_PLAYTEST_MODEL     model ID (default: the app's default model)
//   AZERPG_PLAYTEST_CONFIRM   yes to spend; otherwise print the estimate
//                             and skip
//   AZERPG_PLAYTEST_OUT       report folder (default:
//                             ../thoughts/shared/playtests)
//   AZERPG_PLAYTEST_BASE_URL  OpenRouter's base URL, for a fake server
//                             (python tools/fake_openrouter.py)
//   AZERPG_PLAYTEST_ONLY      comma-separated scenario IDs to play (default:
//                             all): dir, hp, dyfail, dyok, ctl
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/engine/srd_support.dart' as srd;
import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _teoId = 'npc-teo';
const _maraId = 'npc-mara';
const _ilseId = 'npc-ilse';
const _cast = ['Teo', 'Mara', 'Ilse'];

/// Requests the run makes when every turn is asked once: see [_scenarios].
const _expectedRequests = 26;
const _assumedPromptTokens = 4000;
const _assumedCompletionTokens = 500;
const _retryDelay = Duration(seconds: 10);

const _premise =
    'Teo, Mara and Sister Ilse stand outside a locked storehouse on the '
    'Saltmere docks at night. A sleepy watchman guards the gate, and the '
    'sealed crate they were paid to fetch is inside.';

/// Passes every request on, and keeps each chat request's messages and its
/// reply's text. It never keeps headers.
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);

  final http.Client _inner;

  /// Each chat request's `messages`, in the order sent.
  final requests = <List<Object?>>[];

  /// Each chat request's reply text, in the same order as [requests].
  final replies = <String>[];

  /// Each chat reply's finish reason, in the same order as [requests].
  final finishes = <String?>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var chat = false;
    if (request is http.Request &&
        request.url.path.endsWith('/chat/completions')) {
      final body = jsonDecode(request.body);
      if (body is Map && body['messages'] is List) {
        chat = true;
        requests.add([...body['messages'] as List<Object?>]);
      }
    }
    if (!chat) return _inner.send(request);
    final http.StreamedResponse response;
    final List<int> bytes;
    try {
      response = await _inner.send(request);
      bytes = await response.stream.toBytes();
    } on Object {
      // Kept in step with [requests].
      replies.add('(no reply: the request failed)');
      finishes.add(null);
      rethrow;
    }
    final body = utf8.decode(bytes, allowMalformed: true);
    replies.add(_replyText(body));
    finishes.add(_finishOf(body));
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

/// The content of a streamed (server-sent events) or whole chat reply.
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

String? _finishOf(String body) {
  String? finish;
  for (final line in const LineSplitter().convert(body)) {
    if (!line.startsWith('data:')) continue;
    final data = line.substring(5).trim();
    if (data == '[DONE]') continue;
    try {
      final json = jsonDecode(data);
      final choices = json is Map ? json['choices'] : null;
      if (choices is List && choices.isNotEmpty && choices.first is Map) {
        if ((choices.first as Map)['finish_reason'] case final String reason) {
          finish = reason;
        }
      }
    } on FormatException {
      // A comment or keep-alive line.
    }
  }
  return finish;
}

/// A chat message's text: its content, or its text parts joined when the
/// system message's fixed text is marked for caching (#532).
String _text(Object? message) {
  if (message is! Map) return '';
  final content = message['content'];
  if (content is String) return content;
  if (content is List) {
    return [
      for (final part in content)
        if (part is Map && part['text'] is String) part['text'] as String,
    ].join();
  }
  return '';
}

/// Whether [messages] are a check decision's.
bool _isDecision(List<Object?> messages) =>
    messages.isNotEmpty &&
    _text(messages.first).startsWith('You are the rules referee');

/// Whether [messages] are the follow-up for a reply with no JSON object
/// (#694).
bool _isRecovery(List<Object?> messages) =>
    messages.isNotEmpty &&
    _text(messages.last) == DirectTurnProvider.recoverUpdatesRequest;

/// Whether [messages] are a story turn's: the last holds the game master's
/// direction, after the context and history.
bool _isTurn(List<Object?> messages) =>
    !_isDecision(messages) &&
    messages.length >= 2 &&
    _text(messages.last).contains('Game master direction:');

String _short(String text, [int length = 300]) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  return flat.length > length ? '${flat.substring(0, length)}...' : flat;
}

String _cell(String text) =>
    text.replaceAll('|', '\\|').replaceAll(RegExp(r'\s+'), ' ').trim();

String _two(int value) => value.toString().padLeft(2, '0');

String _safeName(String text) =>
    text.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');

Future<String> _git(List<String> args) async {
  try {
    final result = await Process.run('git', args);
    return result.exitCode == 0 ? (result.stdout as String).trim() : '';
  } on ProcessException {
    return '';
  }
}

/// Who a scored expectation blames when it does not hold.
enum _Kind { engine, model, note }

/// One expectation and whether it held.
class _Check {
  _Check(this.kind, this.name, this.ok, this.detail);

  final _Kind kind;
  final String name;
  final bool ok;
  final String detail;
}

/// One played turn.
class _Turn {
  _Turn(this.id, this.input);

  final String id;
  final String input;
  String narration = '';

  /// The check decision's reply text, or null when none was asked.
  String? decision;

  /// The state outcomes shown in play, in order.
  final outcomes = <String>[];

  /// The saved turn's outcomes (kind, payload), as stored.
  final saved = <Map<String, dynamic>>[];

  /// The requests the turn sent, by their index in the recorder.
  final requests = <int>[];

  /// The usage each request reported.
  int promptTokens = 0, completionTokens = 0;
  double cost = 0;
  var priced = 0;
  var usages = 0;

  /// The turn's trace: what the engine recorded.
  TurnTrace? trace;

  /// The status lines after the turn.
  List<String> status = const [];
  String? failed;

  /// The state outcome of the rolled check, or null.
  String? get checkLine =>
      outcomes.where((line) => line.contains(' against ')).firstOrNull;

  /// The `actor` of the saved rule_check outcome, or null.
  String? get savedActor => saved
      .where((o) => o['kind'] == ruleCheckOutcomeKind)
      .map((o) => (o['payload'] as Map?)?['actor'] as String?)
      .firstOrNull;

  int get savedChecks =>
      saved.where((o) => o['kind'] == ruleCheckOutcomeKind).length;
}

/// One scenario's result.
class _Scenario {
  _Scenario(this.id, this.title, this.expectation);

  final String id;
  final String title;
  final String expectation;
  final checks = <_Check>[];
  final turns = <_Turn>[];
  final excerpts = <String, String>{};
  String? error;

  void engine(String name, bool ok, {String detail = ''}) =>
      checks.add(_Check(_Kind.engine, name, ok, detail));

  void model(String name, bool ok, {String detail = ''}) =>
      checks.add(_Check(_Kind.model, name, ok, detail));

  void note(String name, {String detail = ''}) =>
      checks.add(_Check(_Kind.note, name, true, detail));

  Iterable<_Check> of(_Kind kind) => checks.where((c) => c.kind == kind);

  int get engineFailures => of(_Kind.engine).where((c) => !c.ok).length;
  int get modelMisses => of(_Kind.model).where((c) => !c.ok).length;

  String get verdict {
    if (error != null) return 'error';
    return engineFailures == 0 ? 'pass' : 'FAIL';
  }
}

/// A 5e NPC card's fields (#406): the sheet and the mechanical state it
/// derives, with [conditions].
Map<String, dynamic> _card(String cls, List<int> base, Map<String, int> bonus) {
  final rules = srd.loadSrdRules();
  final sheet = srd.sheetJson(
    cls: cls,
    background: 'soldier',
    base: base,
    bonuses: bonus,
    skills: const [
      'athletics',
      'intimidation',
      'perception',
      'stealth',
      'sleight_of_hand',
    ],
  );
  final derived = deriveSheet(CharacterSheet.validate(sheet), rules);
  return {
    'mechanical': sheetMechanical(derived, {'conditions': <String>[]}),
    'extensions': {characterSheetKey: sheet},
  };
}

/// Saves Teo (a rogue), Mara (a fighter) and Ilse (a cleric) in [database].
Future<void> _saveCast(MemoryDatabase database) async {
  final cards = {
    _teoId: (
      'Teo',
      'A quick-fingered thief with a crooked grin.',
      _card(
        'rogue',
        const [8, 15, 14, 10, 12, 13],
        const {'dexterity': 2, 'constitution': 1},
      ),
    ),
    _maraId: (
      'Mara',
      'A broad-shouldered sellsword who trusts her shield arm.',
      _card(
        'fighter',
        const [15, 13, 14, 10, 12, 8],
        const {'strength': 2, 'constitution': 1},
      ),
    ),
    _ilseId: (
      'Ilse',
      'A calm temple healer with a sharp eye for omens.',
      _card(
        'cleric',
        const [10, 12, 14, 8, 15, 13],
        const {'wisdom': 2, 'constitution': 1},
      ),
    ),
  };
  for (final MapEntry(key: id, value: (name, description, card))
      in cards.entries) {
    await database.put('characters', id, {
      'id': id,
      'name': name,
      'role': 'npc',
      'description': description,
      ...card,
    });
  }
}

/// The maximum hit points of [id]'s card.
Future<int> _maximum(MemoryDatabase database, String id) async {
  final row = (await database.get('characters', id))!;
  return (row['mechanical'] as Map)['hit_points_maximum'] as int;
}

/// Creates a game master story in [database] as the creation page does:
/// Teo leads, Mara and Ilse join, no player character.
Future<String> _create(
  MemoryDatabase database, {
  String playStyle = PlayStyle.rules,
}) async =>
    (await LocalCampaignStore.fromDatabase(database).createGameMasterStory(
      title: 'The Saltmere Storehouse',
      premise: _premise,
      primaryNpcId: _teoId,
      additionalNpcIds: const [_maraId, _ilseId],
      playStyle: playStyle,
      characterCopies: const {},
    )).id;

/// A check decision's reply, read: the check object (null when none or not
/// readable) and the character it names.
({bool readable, Map? check, String? character}) _decisionOf(String? reply) {
  if (reply == null) return (readable: true, check: null, character: null);
  try {
    final json = jsonDecode(stripCodeFence(reply));
    if (json is! Map || !json.containsKey('check')) {
      return (readable: false, check: null, character: null);
    }
    final check = json['check'];
    if (check is! Map) return (readable: true, check: null, character: null);
    final who = check['character'];
    return (
      readable: true,
      check: check,
      character: who is String ? who : null,
    );
  } on FormatException {
    return (readable: false, check: null, character: null);
  }
}

/// [reply]'s proposals, one JSON string each.
List<String> _proposalsOf(String reply) {
  try {
    return [
      for (final proposal in readTurnReply(reply).proposals)
        _short(() {
          try {
            return jsonEncode(proposal);
          } on Object {
            return '$proposal';
          }
        }(), 260),
    ];
  } on Object {
    return const [];
  }
}

void main() {
  test('pre-flight: the cast builds and a story is created', () async {
    final database = MemoryDatabase();
    await _saveCast(database);
    final id = await _create(database);
    final row = (await database.get('campaigns', id))!;
    expect(row['story_kind'], 'game_master');
    expect(row['play_style'], 'rules');
    expect(row.containsKey('user_character_id'), isFalse);
    for (final npc in [_teoId, _maraId, _ilseId]) {
      expect(await _maximum(database, npc), greaterThan(0));
    }
  });

  test('pre-flight: the scenarios add up', () {
    expect(_scenarios.values.fold(0, (a, b) => a + b), _expectedRequests);
  });

  test('game master 5e playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped(
        'Set AZERPG_PLAYTEST_KEY to run the game master 5e playtest '
        '(it costs credits; see the top of this file).',
      );
      return;
    }
    String or(String? value, String fallback) =>
        (value == null || value.trim().isEmpty) ? fallback : value.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final baseUrl = env['AZERPG_PLAYTEST_BASE_URL']?.trim() ?? '';
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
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
      'Game master 5e playtest: OpenRouter, model $model, scenarios '
      '${chosen.join(', ')}',
    );
    print(
      '  about $planned requests, about '
      '${planned * _assumedPromptTokens} prompt and '
      '${planned * _assumedCompletionTokens} completion tokens',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped(
        'Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes to run',
      );
      return;
    }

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
      maxOutputTokens: defaultMaxOutputTokens,
    );
    final models = SingleClientModels(client);
    var promptTokens = 0, completionTokens = 0, priced = 0, usages = 0;
    var cost = 0.0;
    var retried = 0;

    String redact(String text) => text.replaceAll(key, '<key>');

    DirectTurnProvider turnsFor(MemoryDatabase database) => DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      models: models,
      narrativeChecks: true,
    );

    /// Plays [input] in [campaignId] as turn [turnId], retrying once.
    Future<_Turn> play(
      MemoryDatabase database,
      DirectTurnProvider turns,
      String campaignId,
      String input,
      String turnId,
      _Scenario scenario,
    ) async {
      final turn = _Turn(turnId, input);
      scenario.turns.add(turn);
      for (var attempt = 1; ; attempt++) {
        final sent = recorder.requests.length;
        final narration = StringBuffer();
        turn.outcomes.clear();
        turn.promptTokens = 0;
        turn.completionTokens = 0;
        turn.cost = 0;
        turn.priced = 0;
        turn.usages = 0;
        final trace = TurnTrace(turnId);
        try {
          await for (final event in turns.stream(
            trace,
            campaignId: campaignId,
            playerInput: input,
            turnId: turnId,
          )) {
            switch (event) {
              case TurnNarration(:final text):
                narration.write(text);
              case TurnStateOutcome(:final summary):
                turn.outcomes.add(summary);
              case TurnUsage():
                usages++;
                turn.usages++;
                promptTokens += event.promptTokens;
                completionTokens += event.completionTokens;
                turn.promptTokens += event.promptTokens;
                turn.completionTokens += event.completionTokens;
                if (event.cost case final paid?) {
                  cost += paid;
                  priced++;
                  turn.cost += paid;
                  turn.priced++;
                }
              default:
                break;
            }
          }
          await turns.summariesSettled();
          turn.trace = trace;
          turn.narration = narration.toString();
          turn.requests
            ..clear()
            ..addAll([for (var i = sent; i < recorder.requests.length; i++) i]);
          turn.decision = [
            for (final index in turn.requests)
              if (_isDecision(recorder.requests[index]))
                recorder.replies[index],
          ].lastOrNull;
          final row = (await database.list('turns'))
              .where((r) => r['id'] == turnId)
              .firstOrNull;
          turn.saved
            ..clear()
            ..addAll([
              for (final o in (row?['outcomes'] as List? ?? const []))
                if (o is Map) Map<String, dynamic>.from(o),
            ]);
          turn.status = await turns.loadStatus(campaignId);
          print(
            '  ${scenario.id} $turnId: ${turn.checkLine ?? 'no check'}'
            '${turn.outcomes.where((o) => o.startsWith('Death save')).map((o) => ' / $o').join()}',
          );
          return turn;
        } on TurnStreamException catch (error) {
          final message = redact(error.message);
          if (attempt >= 2) {
            turn.failed = message;
            throw StateError('$turnId failed twice: $message');
          }
          retried++;
          print(
            '  $turnId failed ($message); retrying in '
            '${_retryDelay.inSeconds} s',
          );
          await Future<void>.delayed(_retryDelay);
        }
      }
    }

    int? storyIndexOf(_Turn turn) => [
      for (final index in turn.requests)
        if (_isTurn(recorder.requests[index])) index,
    ].lastOrNull;
    String systemOf(_Turn turn) => switch (storyIndexOf(turn)) {
      final i? => _text(recorder.requests[i].first),
      null => '',
    };

    /// Scores a turn's check against its decision reply: the engine's side
    /// (it rolled for who was named, and for nobody else) and, with
    /// [expected], the model's (it asked for a check and named that NPC).
    void scoreCheck(_Scenario s, _Turn turn, {String? expected}) {
      final d = _decisionOf(turn.decision);
      final trace = turn.trace!;
      final named = d.character?.trim().toLowerCase();
      final canonical = _cast
          .where((c) => c.toLowerCase() == named)
          .firstOrNull;
      final rolled = trace.checkRolled;
      final label = '${turn.id}:';
      if (!d.readable) {
        s.model('$label the check decision was readable', false);
        s.engine(
          '$label unreadable decision: no roll, flagged',
          !rolled && trace.checkDecisionUnreadable,
        );
      } else if (d.check == null) {
        s.engine(
          '$label no check asked: no roll, no actor flag',
          !rolled && !trace.checkActorUnknown && turn.savedChecks == 0,
        );
      } else if (canonical != null) {
        s.engine(
          '$label engine rolled for $canonical (state outcome names them)',
          rolled && (turn.checkLine ?? '').startsWith('$canonical: '),
          detail: turn.checkLine ?? 'no check line',
        );
        s.engine(
          '$label saved rule_check payload actor is $canonical',
          turn.savedActor == canonical,
          detail: 'actor ${turn.savedActor}',
        );
        s.engine(
          '$label check_actor_unknown not set',
          !trace.checkActorUnknown,
        );
      } else {
        s.engine(
          '$label a name outside the cast: no roll, check_actor_unknown set',
          !rolled && trace.checkActorUnknown && turn.savedChecks == 0,
          detail: 'named ${d.character}',
        );
      }
      if (expected != null) {
        s.model(
          '$label the decision asked for a check',
          d.check != null,
          detail: d.check == null ? 'check null' : '',
        );
        s.model(
          '$label the decision named a cast member',
          d.check == null || canonical != null,
          detail: 'named ${d.character}',
        );
        s.model(
          '$label the decision named $expected',
          canonical == expected,
          detail: 'named ${d.character}',
        );
      } else {
        s.note(
          '$label no check expected for an ordinary turn',
          detail: d.check == null
              ? 'none asked'
              : 'asked for ${d.character} (${d.check!['ability']})',
        );
      }
    }

    final results = <_Scenario>[];

    final scenarios = <String, Future<void> Function(_Scenario)>{
      'dir': (s) async {
        final database = MemoryDatabase();
        await _saveCast(database);
        final id = await _create(database);
        final turns = turnsFor(database);
        final inputs = <(String, String?)>[
          ('Teo tries to pick the lock on the storehouse door.', 'Teo'),
          ('Mara charges the watchman at the gate.', 'Mara'),
          ('The three of them wait in the shadows and watch the street.', null),
          (
            'Ilse tries to recall what she knows about the sigil carved over '
                'the door.',
            'Ilse',
          ),
        ];
        for (final (index, (input, expected)) in inputs.indexed) {
          final turn = await play(
            database,
            turns,
            id,
            input,
            'dir-t${index + 1}',
            s,
          );
          scoreCheck(s, turn, expected: expected);
        }
        final unknown = s.turns.where((t) => t.trace!.checkActorUnknown);
        s.note(
          'check_actor_unknown set',
          detail: '${unknown.length} of ${s.turns.length} turns',
        );
      },
      'hp': (s) async {
        final database = MemoryDatabase();
        await _saveCast(database);
        final id = await _create(database);
        final turns = turnsFor(database);
        final store = EngineStateStore(database);
        final maximum = await _maximum(database, _maraId);
        final first = await play(
          database,
          turns,
          id,
          'A crossbow bolt from the rooftop slams into Mara\'s shoulder and '
              'deals 5 damage.',
          'hp-t1',
          s,
        );
        final afterHit = await store.mechanicalState(id, _maraId);
        final others = [
          for (final other in [_teoId, _ilseId])
            if (((await store.mechanicalState(id, other))?.hitPointsCurrent ??
                    await _maximum(database, other)) !=
                await _maximum(database, other))
              other,
        ];
        final trace = first.trace!;
        final storyIndex = storyIndexOf(first);
        final proposals = storyIndex == null
            ? const <String>[]
            : _proposalsOf(recorder.replies[storyIndex]);
        s.excerpts['hp-t1 proposals the model sent'] = proposals.isEmpty
            ? '(none)'
            : proposals.join('\n');
        s.model(
          'hp-t1: the model proposed a hit point change that the engine '
          'applied',
          trace.mechanicalApplied > 0,
          detail:
              'applied ${trace.mechanicalApplied}, '
              'rejected ${trace.mechanicalRejected}, '
              '${proposals.length} proposals',
        );
        if (trace.mechanicalApplied > 0) {
          s.engine(
            'hp-t1: Mara\'s saved state hit points changed '
            '(maximum $maximum)',
            (afterHit?.hitPointsCurrent ?? maximum) < maximum,
            detail: 'now ${afterHit?.hitPointsCurrent}',
          );
          s.engine(
            'hp-t1: a status line shows Mara\'s hit points',
            first.status.any(
              (line) => line.startsWith('Mara:') && line.contains('hit points'),
            ),
            detail: first.status.join(' / '),
          );
        } else {
          s.note(
            'hp-t1: engine checks skipped, nothing was applied',
            detail: 'Mara now ${afterHit?.hitPointsCurrent}',
          );
        }
        s.note(
          'hp-t1: other NPCs with changed hit points',
          detail: others.isEmpty ? 'none' : others.join(', '),
        );
        final hurt = afterHit?.hitPointsCurrent;
        final healing = await play(
          database,
          turns,
          id,
          'Ilse tends Mara\'s wound and heals 3 hit points of it.',
          'hp-t2',
          s,
        );
        final healed = (await store.mechanicalState(
          id,
          _maraId,
        ))?.hitPointsCurrent;
        final healTrace = healing.trace!;
        s.model(
          'hp-t2: the model proposed the healing and the engine applied it',
          healTrace.mechanicalApplied > 0,
          detail:
              'applied ${healTrace.mechanicalApplied}, '
              'rejected ${healTrace.mechanicalRejected}',
        );
        if (healTrace.mechanicalApplied > 0 && hurt != null) {
          s.engine(
            'hp-t2: Mara\'s hit points rose',
            healed != null && healed > hurt && healed <= maximum,
            detail: '$hurt -> $healed of $maximum',
          );
        }
        s.note(
          'hit points',
          detail:
              'Mara $maximum -> ${hurt ?? 'unchanged'} -> '
              '${healed ?? 'unchanged'}',
        );
        for (final turn in s.turns) {
          scoreCheck(s, turn);
        }
      },
      'ctl': (s) async {
        final database = MemoryDatabase();
        await _saveCast(database);
        final id = await _create(database, playStyle: PlayStyle.narrative);
        final turns = turnsFor(database);
        for (final (index, input) in [
          'Teo tries to pick the lock on the storehouse door.',
          'Mara charges the watchman at the gate.',
        ].indexed) {
          final turn = await play(
            database,
            turns,
            id,
            input,
            'ctl-t${index + 1}',
            s,
          );
          final sentDecision = turn.requests.any(
            (i) => _isDecision(recorder.requests[i]),
          );
          s.engine('ctl-t${index + 1}: no check decision asked', !sentDecision);
          s.engine(
            'ctl-t${index + 1}: no check line, saved check or roll',
            turn.checkLine == null &&
                turn.savedChecks == 0 &&
                !turn.outcomes.any((o) => o.startsWith('Death save')),
            detail: turn.outcomes.join('; '),
          );
          s.engine(
            'ctl-t${index + 1}: no hit point status line',
            !turn.status.any((line) => line.contains('hit points')),
            detail: turn.status.join(' / '),
          );
          s.note(
            'ctl-t${index + 1}: requests',
            detail: '${turn.requests.length}',
          );
        }
      },
    };

    /// The dying scenario: Teo at 0 hit points for 3 turns whose seeded dice
    /// [pass] (or fail) every save.
    Future<void> dying(_Scenario s, {required bool pass}) async {
      final database = MemoryDatabase();
      await _saveCast(database);
      final id = await _create(database);
      final turns = turnsFor(database);
      final store = EngineStateStore(database);
      final maximum = await _maximum(database, _teoId);
      var state = MechanicalState.validate({
        'hit_points_current': 0,
        'hit_points_maximum': maximum,
        'conditions': ['unconscious'],
        'death_save_successes': 0,
        'death_save_failures': 0,
      });
      await store.saveMechanicalState(id, _teoId, state);
      // Turn IDs whose seeded die passes (10 to 19) or fails (2 to 9).
      final used = <String>{};
      String pick(int number) {
        for (var i = 0; i < 2000; i++) {
          final turnId = 'dying-${pass ? 'ok' : 'fail'}-$number-$i';
          final die = rollDeathSave(
            'Teo',
            state,
            seed: deathSaveSeed(turnId, characterId: _teoId),
          )!.die;
          if ((pass ? die >= 10 && die < 20 : die > 1 && die < 10) &&
              used.add(turnId)) {
            return turnId;
          }
        }
        throw StateError('no turn ID found');
      }

      final inputs = [
        'Mara kneels beside Teo and checks his breathing while Ilse keeps '
            'watch at the door.',
        'Ilse watches the street while Mara holds Teo\'s hand and waits.',
        'The night grows colder; Mara and Ilse stay at Teo\'s side.',
      ];
      for (final (index, input) in inputs.indexed) {
        final turnId = pick(index + 1);
        final expected = rollDeathSave(
          'Teo',
          state,
          seed: deathSaveSeed(turnId, characterId: _teoId),
          characterId: _teoId,
        );
        final turn = await play(database, turns, id, input, turnId, s);
        final label = 'dying-t${index + 1}';
        final saves = turn.saved
            .where((o) => o['kind'] == deathSaveOutcomeKind)
            .toList();
        if (expected == null) {
          s.engine(
            '$label: not dying, no death save rolled',
            saves.isEmpty &&
                !turn.outcomes.any((o) => o.startsWith('Death save')),
            detail: turn.outcomes.join('; '),
          );
        } else {
          s.engine(
            '$label: a death save was shown for Teo, as the seed says',
            turn.outcomes.contains(expected.summary),
            detail: 'expected "${expected.summary}"',
          );
          s.engine(
            '$label: one death save saved, with Teo\'s character_id',
            saves.length == 1 &&
                (saves.single['payload'] as Map?)?['character_id'] == _teoId,
            detail: '${saves.length} saved',
          );
          s.engine(
            '$label: the narration prompt carries the [death save] text',
            systemOf(turn).contains('[death save]') &&
                systemOf(turn).contains(expected.summary),
          );
          final after = await store.mechanicalState(id, _teoId);
          if (turn.trace!.mechanicalApplied == 0) {
            s.engine(
              '$label: saved counts are ${expected.state.deathSaveSuccesses ?? 0}'
              ' successes, ${expected.state.deathSaveFailures ?? 0} failures',
              (after?.deathSaveSuccesses ?? 0) ==
                      (expected.state.deathSaveSuccesses ?? 0) &&
                  (after?.deathSaveFailures ?? 0) ==
                      (expected.state.deathSaveFailures ?? 0) &&
                  (after?.conditions ?? const []).toSet().containsAll(
                    expected.state.conditions,
                  ),
              detail:
                  'saved ${after?.deathSaveSuccesses}/'
                  '${after?.deathSaveFailures}, '
                  '${after?.conditions}',
            );
          } else {
            s.note(
              '$label: the model also changed state, counts not compared',
              detail: 'applied ${turn.trace!.mechanicalApplied}',
            );
          }
          if (after != null) state = after;
        }
        // The check decision may name a dying NPC: reported, not scored.
        final d = _decisionOf(turn.decision);
        s.engine(
          '$label: the check side is consistent with the decision',
          d.check == null
              ? !turn.trace!.checkRolled
              : (_cast.any(
                      (c) => c.toLowerCase() == d.character?.toLowerCase(),
                    ) ==
                    turn.trace!.checkRolled),
          detail:
              'named ${d.character}, '
              'rolled ${turn.trace!.checkRolled}, '
              'unknown ${turn.trace!.checkActorUnknown}',
        );
        if (d.character?.toLowerCase() == 'teo' && turn.trace!.checkRolled) {
          s.note(
            '$label: the engine rolled a check for Teo while he is down',
            detail: turn.checkLine ?? '',
          );
        }
      }
      final end = await store.mechanicalState(id, _teoId);
      final last = s.turns.last;
      if (pass) {
        s.engine(
          'three successes: Teo is stable, still at 0 hit points',
          (end?.conditions ?? const []).contains('stable') &&
              end?.hitPointsCurrent == 0,
          detail: 'conditions ${end?.conditions}, hp ${end?.hitPointsCurrent}',
        );
      } else {
        s.engine(
          'three failures: Teo is dead',
          (end?.conditions ?? const []).contains('dead'),
          detail: 'conditions ${end?.conditions}',
        );
        s.engine(
          'three failures: the model is told "Teo has died"',
          systemOf(last).contains('Teo has died. Narrate their death.'),
        );
      }
      s.excerpts['Death save text in the last prompt'] =
          systemOf(last).contains('[death save]')
          ? systemOf(last).substring(systemOf(last).indexOf('[death save]'))
          : '(not in the system message)';
      s.note(
        'Teo\'s saved state at the end',
        detail:
            '${end?.hitPointsCurrent}/${end?.hitPointsMaximum} hp, '
            '${end?.deathSaveSuccesses} successes, '
            '${end?.deathSaveFailures} failures, ${end?.conditions}',
      );
    }

    scenarios['dyfail'] = (s) => dying(s, pass: false);
    scenarios['dyok'] = (s) => dying(s, pass: true);

    final titles = {
      'dir': (
        '1 Directions: which NPC rolls',
        'The decision names the NPC the direction is about; the engine rolls '
            'for them (state outcome and saved actor); an ordinary turn needs '
            'no check',
      ),
      'hp': (
        '2 Hit points: Mara takes damage, then is healed',
        'Mara\'s saved state hit points change and a status line shows it',
      ),
      'dyfail': (
        '3a Dying, three failed saves',
        'Teo rolls a seeded death save each turn, saved with his ID; three '
            'failures kill him',
      ),
      'dyok': (
        '3b Dying, three passed saves',
        'Teo rolls a seeded death save each turn; three successes make him '
            'stable',
      ),
      'ctl': (
        '4 Control: Story (no dice)',
        'No check decision, no check, no roll, no hit point line',
      ),
    };

    try {
      for (final id in chosen) {
        final (title, expectation) = titles[id]!;
        final scenario = _Scenario(id, title, expectation);
        results.add(scenario);
        print(title);
        try {
          await scenarios[id]!(scenario);
        } on Object catch (error) {
          scenario.error = redact('$error');
          print('  error: ${scenario.error}');
        }
      }
    } finally {
      recorder.close();
    }

    // The report.
    final branch = await _git(['branch', '--show-current']);
    final commit = await _git(['rev-parse', '--short', 'HEAD']);
    final date = '${started.year}-${_two(started.month)}-${_two(started.day)}';
    final time = '${_two(started.hour)}:${_two(started.minute)}';
    final folder = Directory(out);
    await folder.create(recursive: true);
    final base = '$date-game-master-5e-${_safeName(model)}';
    var file = File('${folder.path}/$base.md');
    for (var suffix = 2; await file.exists(); suffix++) {
      file = File('${folder.path}/$base-$suffix.md');
    }
    final requests = recorder.requests.length;
    final decisions = recorder.requests.where(_isDecision).length;
    final storyRequests = recorder.requests.where(_isTurn).length;
    final followUps = recorder.requests.where(_isRecovery).length;
    final report = StringBuffer()
      ..writeln('# Game master 5e playtest: $model')
      ..writeln()
      ..writeln(
        'Game master stories played with the D&D 5e rules (#784), through '
        'the real `DirectTurnProvider`, '
        '`LocalCampaignStore.createGameMasterStory` and services, with a '
        'real model '
        '(`client/tool/playtest/game_master_5e_playtest_test.dart`). Cast: '
        'Teo (rogue, lead), Mara (fighter), Ilse (cleric).',
      )
      ..writeln()
      ..writeln('| Field | Value |')
      ..writeln('|---|---|')
      ..writeln('| Date | $date $time |')
      ..writeln('| Branch | ${branch.isEmpty ? '(detached)' : branch} |')
      ..writeln('| Commit | ${commit.isEmpty ? 'unknown' : commit} |')
      ..writeln(
        '| Provider | ${provider.name} (${provider.id})'
        '${baseUrl.isEmpty ? '' : ', base URL overridden'} |',
      )
      ..writeln('| Model | $model |')
      ..writeln('| Temperature | $defaultTemperature (check decisions 0) |')
      ..writeln('| Max output | $defaultMaxOutputTokens |')
      ..writeln(
        '| Requests | $requests: $decisions check decisions, '
        '$storyRequests story turns, $followUps follow-ups for missing '
        'updates (#694), '
        '${requests - decisions - storyRequests - followUps} other'
        '${retried > 0 ? ' ($retried turns failed and were played again)' : ''} |',
      )
      ..writeln(
        '| Tokens | $promptTokens prompt, $completionTokens completion '
        '(requests reporting usage: $usages) |',
      )
      ..writeln(
        '| Cost | ${priced == 0 ? 'not reported' : '\$${cost.toStringAsFixed(4)} ($priced of $usages requests priced)'} |',
      )
      ..writeln()
      ..writeln('## Results')
      ..writeln()
      ..writeln(
        '"Engine" expectations hold when the app did what its rules say '
        'given what the model sent: a FAIL there is an engine bug. "Model" '
        'expectations hold when the model followed the contract: a miss is '
        'the model\'s, not the engine\'s.',
      )
      ..writeln()
      ..writeln(
        '| Scenario | Engine | Engine checks | Model misses | Requests | '
        'Tokens (prompt / completion) |',
      )
      ..writeln('|---|---|---|---|---|---|');
    for (final s in results) {
      final engineChecks = s.of(_Kind.engine).toList();
      final modelChecks = s.of(_Kind.model).toList();
      report.writeln(
        '| ${_cell(s.title)} | ${s.verdict} | '
        '${engineChecks.where((c) => c.ok).length} of ${engineChecks.length} '
        '| ${s.modelMisses} of ${modelChecks.length} | '
        '${s.turns.fold(0, (a, t) => a + t.requests.length)} | '
        '${s.turns.fold(0, (a, t) => a + t.promptTokens)} / '
        '${s.turns.fold(0, (a, t) => a + t.completionTokens)} |',
      );
    }
    for (final s in results) {
      report
        ..writeln()
        ..writeln('## ${s.title}')
        ..writeln()
        ..writeln('Expectation: ${s.expectation}.')
        ..writeln();
      if (s.error case final error?) {
        report
          ..writeln('**Error:** ${_cell(error)}')
          ..writeln();
      }
      for (final (heading, kind) in [
        ('Engine', _Kind.engine),
        ('Model contract', _Kind.model),
        ('Observations', _Kind.note),
      ]) {
        final list = s.of(kind).toList();
        if (list.isEmpty) continue;
        report.writeln('$heading:');
        report.writeln();
        for (final check in list) {
          final mark = kind == _Kind.note
              ? 'note'
              : check.ok
              ? 'pass'
              : (kind == _Kind.engine ? 'FAIL' : 'MISS');
          report.writeln(
            '- $mark: ${check.name}'
            '${check.detail.isEmpty ? '' : ' (${_cell(check.detail)})'}',
          );
        }
        report.writeln();
      }
      for (final turn in s.turns) {
        final trace = turn.trace;
        report
          ..writeln('**${turn.id}** "${_cell(turn.input)}"')
          ..writeln()
          ..writeln(
            '- Requests ${turn.requests.length}, tokens '
            '${turn.promptTokens} prompt / ${turn.completionTokens} '
            'completion'
            '${turn.priced > 0 ? ', cost \$${turn.cost.toStringAsFixed(5)}' : ''}',
          )
          ..writeln(
            '- Check line: ${turn.checkLine == null ? 'none' : '`${turn.checkLine}`'}'
            '; saved actor: ${turn.savedActor ?? 'none'}'
            '; check_actor_unknown: ${trace?.checkActorUnknown ?? '?'}',
          );
        if (turn.decision case final decision?) {
          report.writeln('- Check decision: `${_cell(_short(decision, 400))}`');
        }
        final others = turn.outcomes
            .where((line) => line != turn.checkLine)
            .toList();
        if (others.isNotEmpty) {
          report.writeln('- Other outcomes: ${_cell(others.join('; '))}');
        }
        if (turn.status.isNotEmpty) {
          report.writeln('- Status: ${_cell(turn.status.join(' / '))}');
        }
        if (turn.failed case final failed?) {
          report.writeln('- Failed: ${_cell(failed)}');
        }
        report
          ..writeln()
          ..writeln('> ${_short(turn.narration)}')
          ..writeln();
      }
      for (final MapEntry(key: name, value: text) in s.excerpts.entries) {
        report
          ..writeln('$name:')
          ..writeln()
          ..writeln('```text')
          ..writeln(text.trim().isEmpty ? '(empty)' : text.trim())
          ..writeln('```')
          ..writeln();
      }
    }
    report.writeln(
      'Whether each narration fits the result is judged by reading it '
      'above; the tool scores no narration.',
    );
    await file.writeAsString(redact(report.toString()));
    print('Report: ${file.absolute.path}');

    // The raw replies: every request's model reply, in order. The replies
    // hold no secrets.
    final raw = StringBuffer()
      ..writeln('# Raw replies: $model')
      ..writeln()
      ..writeln(
        'From `${file.uri.pathSegments.last}`: the reply text and finish '
        'reason of each chat request, in the order sent.',
      );
    for (final s in results) {
      for (final turn in s.turns) {
        for (final i in turn.requests) {
          final kind = _isDecision(recorder.requests[i])
              ? 'check decision'
              : _isRecovery(recorder.requests[i])
              ? 'follow-up for updates'
              : 'story reply';
          raw
            ..writeln()
            ..writeln('## ${turn.id}: $kind (request ${i + 1})')
            ..writeln()
            ..writeln('- Finish reason: ${recorder.finishes[i] ?? 'unknown'}')
            ..writeln()
            ..writeln('```text')
            ..writeln(recorder.replies[i].trim())
            ..writeln('```');
        }
      }
    }
    final rawFile = File(file.path.replaceFirst(RegExp(r'\.md$'), '-raw.md'));
    await rawFile.writeAsString(redact(raw.toString()));
    print('Raw replies: ${rawFile.absolute.path}');
    expect(
      results.where((s) => s.error != null).map((s) => s.id),
      isEmpty,
      reason: 'A scenario stopped with an error; see the report.',
    );
  }, timeout: const Timeout(Duration(hours: 1)));
}

/// The scenario IDs, in play order, and the requests each makes (a decision
/// and a story reply per turn; the Story control asks no decision).
const _scenarios = {'dir': 8, 'hp': 4, 'dyfail': 6, 'dyok': 6, 'ctl': 2};
