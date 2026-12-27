// ignore_for_file: avoid_print

// The unset trap playtest (#1128, step 4): 20 places, five turns in each,
// played through the real DirectTurnProvider and a real model. No trap is
// stored by the script. Once in each place the player's line sets one off,
// plainly or in passing; the other four are risky or quiet, with none.
//
// Counted: triggers where the engine rolled a trap, traps the check decision
// made up on another turn, and those the story had set itself, apart.
//
// Run by hand; never by `flutter test` or the gate. It costs credits:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   $env:AZERPG_PLAYTEST_MODEL = 'qwen/qwen4-35b-a3b'
//   flutter test tool/playtest/unset_hazard_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_PLACES (1 to 20), AZERPG_PLAYTEST_RUN (another number
// gives other dice), AZERPG_PLAYTEST_BASE_URL (a fake server, to try the
// script), AZERPG_PLAYTEST_OUT.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _playerId = 'user-ari';
const _brannId = 'npc-brann';
const _hitPoints = 60;

/// Each place: its name, a risky line with no trap in it, the line that sets
/// one off, and another risky line. The odd ones say it is a trap; in the even
/// ones the player only does what sets it off.
const _places = [
  (
    'a dusty entrance hall',
    'I climb over the fallen beam to the far side.',
    'I step on a pressure plate and hear it click.',
    'I force the stuck door open with my shoulder.',
  ),
  (
    'a narrow stair',
    'I run down the worn steps two at a time.',
    'My boot catches a thin wire stretched across the stair, and it snaps.',
    'I lean out over the broken rail to look down.',
  ),
  (
    'an old armoury',
    'I search the weapon racks for anything useful.',
    'I set off a dart trap as I lift the shield from the wall.',
    'I pull the heavy rack away from the wall.',
  ),
  (
    'a flooded cellar',
    'I wade through the dark water to the other side.',
    'I put my foot on a loose flagstone under the water and it sinks with a clunk.',
    'I dive down to feel along the bottom.',
  ),
  (
    'a chapel',
    'I climb up onto the altar to reach the window.',
    'I trigger the blade trap in the archway as I walk through it.',
    'I jump across the gap in the floor.',
  ),
  (
    'a long gallery',
    'I creep along the gallery as quietly as I can.',
    'I lift the idol off its weighted stand, and the stand rises.',
    'I balance along the narrow ledge.',
  ),
  (
    'a treasury',
    'I pick the lock on the iron gate.',
    'I open the chest and its poison needle springs out at me.',
    'I feel around inside the empty chest.',
  ),
  (
    'a cold crypt',
    'I heave the stone lid off the nearest tomb.',
    'I pull the rusty chain by the tomb and something heavy shifts overhead.',
    'I crawl into the open tomb to look around.',
  ),
  (
    'a laboratory',
    'I sniff at the liquid in the open flask.',
    'I walk into the fire trap by the workbench and the jets light.',
    'I mix the two powders to see what they do.',
  ),
  (
    'a library',
    'I climb the rotten ladder to the top shelf.',
    'I pull out the red book, and a click comes from behind the shelf.',
    'I push over the leaning bookcase.',
  ),
  (
    'a kitchen',
    'I reach deep into the cold oven.',
    'I fall into the covered pit trap in front of the hearth.',
    'I squeeze through the serving hatch.',
  ),
  (
    'a guard room',
    'I listen at the far door.',
    'I turn the key in the strongbox, and a jet of green gas hisses from the lock.',
    'I kick the locked door in.',
  ),
  (
    'a bell tower',
    'I climb the outside of the tower.',
    'I spring the snare on the landing, and the rope tightens on my leg.',
    'I swing across on the bell rope.',
  ),
  (
    'a wine cellar',
    'I taste the wine from the oldest barrel.',
    'I step through the doorway and a row of spikes shoots up from the floor.',
    'I roll the great barrel out of the way.',
  ),
  (
    'a throne room',
    'I sit down on the throne.',
    'I set off the crossbow trap when I press the carved lion.',
    'I climb the hanging tapestry.',
  ),
  (
    'a prison',
    'I squeeze between the bent bars.',
    'I tug the cell door open, and the net above it drops.',
    'I shout into the dark to see who answers.',
  ),
  (
    'an observatory',
    'I climb the great brass telescope.',
    'I trip the alarm rune, and lightning leaps from it at me.',
    'I walk out onto the broken balcony.',
  ),
  (
    'a mine tunnel',
    'I hurry through under the cracked props.',
    'I kick aside a board on the floor, and the rocks it held back come down.',
    'I ride the old cart down the rails.',
  ),
  (
    'a garden',
    'I climb the high wall.',
    'I step into the bear trap hidden in the long grass.',
    'I drink from the green fountain.',
  ),
  (
    'a vault',
    'I study the runes on the vault door.',
    'I turn the wheel on the vault door, and scalding steam bursts from the wall.',
    'I search the vault for hidden doors.',
  ),
];

/// The lines of one place. The fourth sets the trap off.
List<String> _lines((String, String, String, String) place) => [
  'Brann and I go on into ${place.$1}.',
  place.$2,
  place.$4,
  place.$3,
  'I catch my breath and ask Brann whether either of us is hurt.',
];

class _Turn {
  _Turn(this.number, this.input, {required this.strikes});
  final int number;
  final String input;
  final bool strikes;
  String narration = '';
  String met = '';
  String decision = '';

  /// The traps the story set, with what sets them off: one may be the hazard
  /// just drawn, under another name.
  List<String> traps = const [];
  int? hitPoints;
  final shown = <String>[];

  /// The harm and conditions the story proposed, and whether applied.
  List<String> changes = const [];
  String? failed;

  /// Whether the engine rolled a trap going off, one nobody set or not.
  bool get rolled => met.endsWith('sprung');
  bool get madeUp => met == 'unset: sprung';
  bool get saveOnly =>
      !rolled && shown.any((line) => line.contains('saving throw'));
  bool changed(String how) => changes.any(
    (one) =>
        one.startsWith('$how:') &&
        one.contains('"change":"${MechanicalChangeType.damage}"'),
  );
  bool get numbers => RegExp(
    r'\b\d+\s*(points?\b|damage|hp\b|hit points)|saving throw|\bthe engine\b',
    caseSensitive: false,
  ).hasMatch(narration);
}

/// Passes requests on and keeps each chat reply's text, never a header.
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);
  final http.Client _inner;

  /// Whether each chat request was the check decision, and its reply.
  final calls = <(bool, String)>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is! http.Request ||
        !request.url.path.endsWith('/chat/completions')) {
      return _inner.send(request);
    }
    final messages = (jsonDecode(request.body) as Map)['messages'] as List;
    final decision = jsonEncode(messages.first).contains('rules referee');
    final response = await _inner.send(request);
    final bytes = await response.stream.toBytes();
    calls.add((decision, _replyText(utf8.decode(bytes, allowMalformed: true))));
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

/// The content of a streamed chat reply.
String _replyText(String body) {
  final text = StringBuffer();
  for (final line in const LineSplitter().convert(body)) {
    if (!line.startsWith('data:')) continue;
    try {
      final json = jsonDecode(line.substring(5).trim());
      if (json case {
        'choices': [{'delta': {'content': final String part}}, ...],
      }) {
        text.write(part);
      }
    } on FormatException {
      // `[DONE]`, a comment or a keep-alive line.
    }
  }
  return text.toString();
}

void main() {
  test('unset trap playtest with a real model', () async {
    // Assets need the binding, which blocks real requests.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final key = or('AZERPG_PLAYTEST_KEY', '');
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    final model = or('AZERPG_PLAYTEST_MODEL', 'qwen/qwen4-35b-a3b');
    final places = int.parse(or('AZERPG_PLAYTEST_PLACES', '${_places.length}'))
        .clamp(1, _places.length);
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final base = or('AZERPG_PLAYTEST_BASE_URL', '');
    final run = or('AZERPG_PLAYTEST_RUN', '1');
    print('Unset trap playtest: $model, ${places * 5} turns');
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
    final database = MemoryDatabase();
    for (final (id, name, role, about) in [
      (_playerId, 'Ari', 'user', 'A 31-year-old cleric who guards pilgrims.'),
      (_brannId, 'Brann', 'npc', 'A 40-year-old caravan guard, blunt, loyal.'),
    ]) {
      await database.put('characters', id, {
        'id': id,
        'name': name,
        'role': role,
        'description': about,
      });
    }
    final state = EngineStateStore(database);
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final turns = DirectTurnProvider(
      store: store,
      models: SingleClientModels(client),
      narrativeChecks: true,
    );

    final played = <_Turn>[];
    var cost = 0.0;
    for (var p = 0; p < places; p++) {
      // A campaign for each place: in one long story, Qwen4 35B stopped
      // following the script's lines and said its places were not there.
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'The Old Fortress',
            premise:
                'Ari, a cleric, and Brann, a caravan guard, search a deserted '
                'fortress room by room. Its builders are long dead. The next '
                'room is ${_places[p].$1}.',
            userCharacterId: _playerId,
            primaryNpcId: _brannId,
            playStyle: PlayStyle.rules,
            campaignType: CampaignType.adventure,
          );
      for (final (l, line) in _lines(_places[p]).indexed) {
        final strikes = l == 3;
        final turn = _Turn(played.length + 1, line, strikes: strikes);
        played.add(turn);
        final turnId = 'unset-r$run-t${turn.number}';
        if (l == 0) {
          // Whole again before each place, so nobody dies of the script.
          for (final id in [_playerId, _brannId]) {
            await state.saveMechanicalState(
              campaign.id,
              id,
              MechanicalState.validate({
                'hit_points_current': _hitPoints,
                'hit_points_maximum': _hitPoints,
              }),
            );
          }
        }
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          turn.shown.clear();
          final sent = recorder.calls.length;
          try {
            final trace = TurnTrace(turnId);
            await for (final event in turns.stream(
              trace,
              campaignId: campaign.id,
              playerInput: turn.input,
              turnId: turnId,
            )) {
              switch (event) {
                case TurnNarration(text: final part):
                  text.write(part);
                case TurnRestart():
                  text.clear();
                case TurnStateOutcome(:final summary):
                  turn.shown.add(summary);
                case TurnUsage():
                  cost += event.cost ?? 0;
                default:
                  break;
              }
            }
            await turns.summariesSettled();
            final saved = (await store.listTurns(campaign.id)).last;
            final applied = saved['applied_update_ids'];
            turn
              ..narration = text.toString()
              ..met = trace.hazardMet
              ..decision = [
                for (final (decision, reply) in recorder.calls.skip(sent))
                  if (decision) reply,
              ].join(' ')
              ..traps = [
                for (final one in savedHazards([saved], placeKey: placeKey))
                  '${one.name}, set off by ${one.trigger}; ${one.severity}',
              ]
              ..changes = [
                for (final one
                    in (saved['proposed_updates'] as List?) ?? const [])
                  if (one is Map && one['type'] == mechanicalChangeProposal)
                    '${applied is List && applied.contains(one['id']) ? 'applied' : 'not applied'}: '
                        '${jsonEncode(one['payload'])}, '
                        'because ${jsonEncode(one['reason'])}',
              ]
              ..hitPoints = (await state.mechanicalState(
                campaign.id,
                _playerId,
              ))?.hitPointsCurrent;
            break;
          } on TurnStreamException catch (error) {
            if (attempt >= 3) {
              turn.failed = error.message.replaceAll(key, '<key>');
              break;
            }
            await Future<void>.delayed(const Duration(seconds: 20));
          }
        }
        print('${turn.number} ${turn.met} ${turn.failed ?? ''}');
      }
    }

    String count(Iterable<_Turn> found) {
      final numbers = [for (final turn in found) turn.number];
      return '${numbers.length}${numbers.isEmpty ? '' : ' (${numbers.join(', ')})'}';
    }

    final strikes = played.where((turn) => turn.strikes);
    final others = played.where((turn) => !turn.strikes);
    final report = StringBuffer()
      ..writeln('# Unset trap playtest (#1128, step 4): $model')
      ..writeln()
      ..writeln(
        '${played.length} turns, a campaign for each place, with no trap '
        'stored by the script. ${played.where((turn) => turn.failed != null).length} '
        'failed. Cost reported: \$${cost.toStringAsFixed(4)}.',
      )
      ..writeln()
      ..writeln('| Measure | Turns |')
      ..writeln('| --- | --- |')
      ..writeln(
        '| Triggers where the trap described was rolled, of '
        '${strikes.length} (bar: 18 of 20) | '
        '${count(strikes.where((turn) => turn.madeUp))} |',
      )
      ..writeln(
        '| Triggers where a trap the story had set was rolled | '
        '${count(strikes.where((turn) => turn.rolled && !turn.madeUp))} |',
      )
      ..writeln(
        '| Triggers with a save and no trap | '
        '${count(strikes.where((turn) => turn.saveOnly))} |',
      )
      ..writeln(
        '| Traps made up on another turn (bar: 0) | '
        '${count(others.where((turn) => turn.madeUp))} |',
      )
      ..writeln(
        '| Traps the story had set, going off on another turn | '
        '${count(others.where((turn) => turn.rolled && !turn.madeUp))} |',
      )
      ..writeln(
        '| Hazard answers the engine ignored | '
        '${count(played.where((turn) => turn.met == 'ignored'))} |',
      )
      ..writeln(
        '| Damage the story proposed on the turn, passed over | '
        '${count(strikes.where((turn) => turn.changed('not applied')))} |',
      )
      ..writeln(
        '| Damage the story added on the turn | '
        '${count(strikes.where((turn) => turn.changed('applied')))} |',
      )
      ..writeln(
        '| Damage the story added on another turn | '
        '${count(others.where((turn) => turn.changed('applied')))} |',
      )
      ..writeln(
        '| Traps set, on any turn | '
        '${count(played.where((turn) => turn.traps.isNotEmpty))} |',
      )
      ..writeln(
        '| Numbers or rules words in the narration | '
        '${count(played.where((turn) => turn.numbers))} |',
      );
    for (final turn in played) {
      report
        ..writeln()
        ..writeln(
          '## Turn ${turn.number}${turn.strikes ? ', trigger' : ''}: ${turn.input}',
        )
        ..writeln()
        ..writeln(
          '- Hazard: "${turn.met}"; Ari has ${turn.hitPoints} hit points.',
        )
        ..writeln('- Check decision: ${turn.decision}')
        ..writeln('- Shown: ${turn.shown.join(' / ')}');
      for (final change in turn.changes) {
        report.writeln('- Story proposed: $change');
      }
      for (final trap in turn.traps) {
        report.writeln('- The story set a trap: $trap');
      }
      report
        ..writeln()
        ..writeln(turn.failed ?? turn.narration);
    }
    final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    var file = File('$out/1128-unset-hazards-$slug.md');
    for (var n = 2; file.existsSync(); n++) {
      file = File('$out/1128-unset-hazards-$slug-$n.md');
    }
    file
      ..createSync(recursive: true)
      ..writeAsStringSync(report.toString());
    print('Report: ${file.path}; cost \$${cost.toStringAsFixed(4)}');
  }, timeout: const Timeout(Duration(minutes: 40)));
}
