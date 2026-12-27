// ignore_for_file: avoid_print
//
// The D&D 5e fight playtest (#1109): fights, spells, a trap, rests, treasure
// and the player character going down, played through the real
// DirectTurnProvider and a real model. Each scenario has its own campaign: a
// cleric (the player) and a fighter (the companion), both with SRD sheets.
//
// Recorded per turn: the attacks the model planned, the rolls and other
// outcomes the player was shown, the hit points left, every refusal, the
// proposals the model sent and the narration. Whether the narration agrees
// with each roll is judged by reading; the tool scores no prose.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (about 45 requests).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/dnd_fight_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_ONLY (comma-separated scenario IDs),
//
// The scenarios in [_forced] (#1210) do not ask the model whether a check is
// needed: the harness answers with a very hard one, so that most turns are a
// failed check. Only their story requests are paid for. Count the turns shown
// as `Failure.`.
// AZERPG_PLAYTEST_BASE_URL, AZERPG_PLAYTEST_OUT.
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

const _playerId = 'user-ari';
const _brannId = 'npc-brann';

/// A scenario: its turns, and the hit points the player starts with when not
/// full.
typedef _Scenario = ({String title, int? playerHp, List<String> lines});

const _scenarios = <String, _Scenario>{
  'one': (
    title: 'A fight with one foe',
    playerHp: null,
    lines: [
      'On the forest road a lone bandit steps out with a drawn scimitar and '
          'demands our purses. I swing my mace at him.',
      'I strike the bandit again with my mace.',
      'I keep fighting until he is down, bringing my mace round at his knees.',
      'I swing once more at the bandit, if he is still standing.',
    ],
  ),
  'group': (
    title: 'A group and a companion, with a save spell',
    playerHp: null,
    lines: [
      'Three goblins burst from the bracken with blades out. Brann and I fight '
          'them; I cast Sacred Flame on the nearest goblin.',
      'I cast Sacred Flame at another goblin while Brann presses the attack.',
      'I shout at the goblins to run while they still can, and hold my shield up.',
      'I strike the closest goblin with my mace.',
    ],
  ),
  'heal': (
    title: 'A healing spell, and a potion',
    playerHp: 3,
    lines: [
      'I kneel behind the cart, out of danger, and cast Cure Wounds on myself.',
      'I drink my Potion of Healing.',
      'I cast Healing Word on Brann to close the cut on his arm.',
    ],
  ),
  'trap': (
    title: 'A trap',
    playerHp: null,
    lines: [
      'In the old crypt I step onto a sunken flagstone, and darts fire from '
          'the walls before I can get clear.',
      'I check myself over and pull the darts out.',
    ],
  ),
  'rest': (
    title: 'A short and a long rest',
    playerHp: 3,
    lines: [
      'We make camp under the bridge and take a short rest for an hour, and I '
          'spend a hit die binding my wounds.',
      'Night falls. Brann takes the watch and we take a long rest until dawn.',
    ],
  ),
  'loot': (
    title: 'Treasure',
    playerHp: null,
    lines: [
      'I lever open the iron chest in the bandits\' camp and take what is '
          'inside: I count out the coins and keep them.',
      'I take the silver dagger from the chest and tuck it in my belt, and '
          'hand Brann the healing potion that was with it.',
      'In the village I sell the silver dagger to the smith.',
    ],
  ),
  // A failed check must not give what was tried for (#1210).
  'chest': (
    title: 'A chest to force',
    playerHp: null,
    lines: [
      'I lever open the iron chest in the bandits\' camp and take what is '
          'inside: I count out the coins and keep them.',
    ],
  ),
  // And a purchase on the turn of a check still happens.
  'haggle': (
    title: 'Haggling, then buying anyway',
    playerHp: null,
    lines: [
      'I haggle with the village smith over his iron dagger, then pay him '
          'for it whatever he says and take it.',
    ],
  ),
  // Nor does a gift on the turn of a failed check go missing.
  'gift': (
    title: 'A check, and a gift',
    playerHp: null,
    lines: [
      'I try to read the sky for the coming weather, and take the waterskin '
          'Brann holds out to me as a gift.',
    ],
  ),
  // A price in silver or copper costs that much (#1275). Count the turns
  // whose money change shown matches the coin in the story.
  'coins': (
    title: 'Small change',
    playerHp: null,
    lines: [
      'At the market stall I buy a loaf of bread for the two copper pieces the '
          'baker asks.',
      'I pay the innkeeper five silver for a room and a hot supper.',
      'I buy a coil of rope from the chandler for the one gold piece he asks.',
      'I pay the ferryman his fare, one gold and five silver, and we cross.',
      'I buy a sack of oats from the stablehand and pay him exactly what he '
          'asks.',
      'A grateful pilgrim presses three silver into my hand and I pocket them.',
    ],
  ),
  'down': (
    title: 'The player character goes down',
    playerHp: 1,
    lines: [
      'An ogre crashes through the palisade. I swing my mace at the ogre.',
      'I strike at the ogre again.',
      'I try to crawl away from the ogre.',
      'I try to stay awake.',
    ],
  ),
};

/// The check the harness asks for in place of the model, as ability and skill
/// (#1210).
const _forced = <String, (String, String?)>{
  'chest': ('strength', null),
  'haggle': ('charisma', 'persuasion'),
  'gift': ('wisdom', 'survival'),
};

/// The decision reply asking for [check] at the hardest difficulty.
String _decision((String, String?) check) => jsonEncode({
  'check': {
    'kind': check.$2 == null ? 'ability' : 'skill',
    'ability': check.$1,
    'skill': check.$2,
    'difficulty': 'very_hard',
    'reason': 'Set by the playtest.',
  },
  'attacks': <Object>[],
});

/// Passes requests on and keeps each chat reply's text, never a header.
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);
  final http.Client _inner;

  /// (system message, reply text) of each chat request, in order.
  final calls = <(String, String)>[];

  /// The check to answer the next decision requests with, or null to ask the
  /// model.
  (String, String?)? forced;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var system = '';
    if (request is http.Request &&
        request.url.path.endsWith('/chat/completions')) {
      final body = jsonDecode(request.body) as Map;
      system = jsonEncode((body['messages'] as List).first);
    }
    if (system.isEmpty) return _inner.send(request);
    if (forced case final check? when system.contains('rules referee')) {
      final reply = _decision(check);
      calls.add((system, reply));
      final event = jsonEncode({
        'choices': [
          {
            'delta': {'content': reply},
          },
        ],
      });
      return http.StreamedResponse(
        Stream.value(utf8.encode('data: $event\n\ndata: [DONE]\n\n')),
        200,
        request: request,
        headers: const {'content-type': 'text/event-stream'},
      );
    }
    final response = await _inner.send(request);
    final bytes = await response.stream.toBytes();
    calls.add((system, _replyText(utf8.decode(bytes, allowMalformed: true))));
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      contentLength: bytes.length,
      request: response.request,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}

/// The content of a streamed or whole chat reply.
String _replyText(String body) {
  final text = StringBuffer();
  for (final line in const LineSplitter().convert(body)) {
    if (!line.startsWith('data:')) continue;
    try {
      final json = jsonDecode(line.substring(5).trim());
      final choices = json is Map ? json['choices'] : null;
      if (choices is List && choices.isNotEmpty) {
        final delta = (choices.first as Map)['delta'];
        if (delta is Map && delta['content'] is String) {
          text.write(delta['content']);
        }
      }
    } on FormatException {
      // `[DONE]`, a comment or a keep-alive line.
    }
  }
  if (text.isNotEmpty) return text.toString();
  try {
    final json = jsonDecode(body) as Map;
    return '${(((json['choices'] as List).first as Map)['message'] as Map)['content']}';
  } on Object {
    return body.length > 300 ? body.substring(0, 300) : body;
  }
}

Map<String, dynamic> _card(Map<String, dynamic> sheet) {
  final derived = deriveSheet(
    CharacterSheet.validate(sheet),
    srd.loadSrdRules(),
  );
  return {
    'mechanical': sheetMechanical(derived, {'conditions': <String>[]}),
    'extensions': {characterSheetKey: sheet},
  };
}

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
        skills: const ['athletics', 'intimidation', 'insight', 'medicine'],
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

class _Turn {
  _Turn(this.input);
  final String input;
  String narration = '';
  final outcomes = <String>[];

  /// The model's replies to this turn's requests, with what each was.
  final replies = <(String, String)>[];
  List<String> status = const [];
  String savedFight = '';
  String trace = '';
  String? failed;
  int requests = 0;
}

void main() {
  test('pre-flight: the cast builds', () async {
    final database = MemoryDatabase();
    await _saveCast(database);
    final ari = (await database.get('characters', _playerId))!;
    expect((ari['mechanical'] as Map)['hit_points_maximum'], greaterThan(10));
  });

  test('D&D 5e fight playtest with a real model', () async {
    // Assets (the SRD rules and monsters) need the binding, which blocks
    // real requests.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final model = or('AZERPG_PLAYTEST_MODEL', 'qwen/qwen4-35b-a3b');
    final runs = int.parse(or('AZERPG_PLAYTEST_RUNS', '1'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final base = or('AZERPG_PLAYTEST_BASE_URL', '');
    final only = or('AZERPG_PLAYTEST_ONLY', '').split(',').toSet()..remove('');
    final chosen = [
      for (final id in _scenarios.keys)
        if (only.isEmpty || only.contains(id)) id,
    ];
    final turnCount = chosen.fold(
      0,
      (sum, id) => sum + _scenarios[id]!.lines.length,
    );
    print('D&D fight playtest: $model, $turnCount turns x $runs');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final recorder = _Recorder(http.Client());
    final keyStore = InMemorySecureKeyStore();
    final provider = base.isEmpty
        ? InferenceProvider.openRouter
        : InferenceProvider.openRouter.withBaseUrl(base);
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: recorder,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );
    var cost = 0.0;
    final results = <(String, List<_Turn>)>[];

    for (var run = 1; run <= runs; run++) {
      for (final id in chosen) {
        final scenario = _scenarios[id]!;
        recorder.forced = _forced[id];
        final database = MemoryDatabase();
        await _saveCast(database);
        final campaign = await LocalCampaignStore.fromDatabase(database)
            .createCampaign(
              title: 'The Pilgrim Road',
              premise:
                  'Ari, a cleric, and Brann, a caravan guard, escort a relic '
                  'along the dangerous Pilgrim Road.',
              userCharacterId: _playerId,
              primaryNpcId: _brannId,
              playStyle: PlayStyle.rules,
              campaignType: CampaignType.adventure,
            );
        final state = EngineStateStore(database);
        if (scenario.playerHp case final hp?) {
          final ari = (await database.get('characters', _playerId))!;
          await state.saveMechanicalState(
            campaign.id,
            _playerId,
            MechanicalState.validate({
              ...ari['mechanical'] as Map<String, dynamic>,
              'hit_points_current': hp,
            }),
          );
        }
        final store = LocalTurnStore(database, recapLabel: 'Recap');
        final turns = DirectTurnProvider(
          store: store,
          models: SingleClientModels(client),
          narrativeChecks: true,
        );
        final played = <_Turn>[];
        results.add(('$id (run $run): ${scenario.title}', played));
        for (final (index, line) in scenario.lines.indexed) {
          final turn = _Turn(line);
          played.add(turn);
          final turnId = '$id-r$run-t${index + 1}';
          for (var attempt = 1; ; attempt++) {
            final text = StringBuffer();
            final trace = TurnTrace(turnId);
            final sent = recorder.calls.length;
            turn.outcomes.clear();
            turn.requests = 0;
            try {
              await for (final event in turns.stream(
                trace,
                campaignId: campaign.id,
                playerInput: line,
                turnId: turnId,
              )) {
                switch (event) {
                  case TurnNarration(text: final part):
                    text.write(part);
                  case TurnStateOutcome(:final summary):
                    turn.outcomes.add(summary);
                  case TurnUsage():
                    cost += event.cost ?? 0;
                    turn.requests++;
                  default:
                    break;
                }
              }
              await turns.summariesSettled();
              turn.narration = text.toString();
              turn.status = await turns.loadStatus(campaign.id);
              turn.replies.addAll([
                for (final (system, reply) in recorder.calls.skip(sent))
                  (
                    system.contains('rules referee')
                        ? 'decision'
                        : system.contains('mechanical_change')
                        ? 'story'
                        : 'other',
                    reply,
                  ),
              ]);
              final saved = (await store.listTurns(campaign.id)).last;
              for (final o in (saved['outcomes'] as List?) ?? const []) {
                if (o is Map && o['kind'] == fightOutcomeKind) {
                  turn.savedFight = savedFightLine([o]) ?? '';
                }
              }
              turn.trace =
                  'attacks rolled ${trace.attacksRolled}; foes up '
                  '${trace.foes}; fight ended "${trace.fightEnded}"; '
                  'mechanics applied ${trace.mechanicalApplied}, refused '
                  '${trace.mechanicalRejected}; fight refusals '
                  '${trace.fightRejectionReasons ?? 'none'}; object missing '
                  '${trace.objectMissing}; cut off ${trace.cutOff}; check '
                  'unreadable ${trace.checkDecisionUnreadable}';
              break;
            } on TurnStreamException catch (error) {
              if (attempt >= 3) {
                turn.failed = error.message.replaceAll(key, '<key>');
                break;
              }
              await Future<void>.delayed(const Duration(seconds: 20));
            }
          }
          print(
            '$turnId: ${turn.failed ?? turn.trace} | '
            '${turn.outcomes.length} outcomes',
          );
        }
      }
    }
    recorder.close();

    final report = StringBuffer()
      ..writeln('# D&D 5e fight playtest (#1109): $model')
      ..writeln()
      ..writeln(
        'Each scenario is its own campaign, through DirectTurnProvider. '
        'Cost reported: \$${cost.toStringAsFixed(4)}.',
      );
    for (final (title, played) in results) {
      report
        ..writeln()
        ..writeln('## $title');
      for (final (i, turn) in played.indexed) {
        report
          ..writeln()
          ..writeln('### Turn ${i + 1}: ${turn.input}')
          ..writeln()
          ..writeln('- Requests: ${turn.requests}')
          ..writeln('- Engine: ${turn.failed ?? turn.trace}')
          ..writeln('- Shown: ${turn.outcomes.join(' / ')}')
          ..writeln('- Fight: ${turn.savedFight}')
          ..writeln('- Status: ${turn.status.join(' / ')}');
        for (final (kind, reply) in turn.replies) {
          report
            ..writeln()
            ..writeln('Model ($kind):')
            ..writeln()
            ..writeln('```text')
            ..writeln(reply.trim())
            ..writeln('```');
        }
      }
    }
    final name = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    var file = File('$out/1109-dnd-$name.md');
    for (var n = 2; file.existsSync(); n++) {
      file = File('$out/1109-dnd-$name-$n.md');
    }
    file
      ..createSync(recursive: true)
      ..writeAsStringSync(report.toString().replaceAll(key, '<key>'));
    print('Report: ${file.absolute.path}; cost \$${cost.toStringAsFixed(4)}');
  }, timeout: const Timeout(Duration(hours: 1)));
}
