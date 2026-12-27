// ignore_for_file: avoid_print

// The drawn hazard playtest (#1128, step 5): a journey through ten terrains,
// played through the real DirectTurnProvider and a real model with encounters
// on. The engine draws a hazard about once in 50 turns, so each turn's ID is
// chosen for its dice: every fourth turn draws one, and no other does.
//
// Counted: hazards rolled, harm the story adds on that turn (passed over) or
// on the next three (applied, #1251), traps it sets of the same hazard, and
// numbers or rules words in the narration. Whether the hazard is told as
// rolled is for a reader.
//
// Run by hand; never by `flutter test` or the gate. It costs credits:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   $env:AZERPG_PLAYTEST_MODEL = 'qwen/qwen4-35b-a3b'
//   flutter test tool/playtest/drawn_hazard_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_PLACES (1 to 10), AZERPG_PLAYTEST_RUN (another number
// gives other dice), AZERPG_PLAYTEST_BASE_URL (a fake
// server, to try the script), AZERPG_PLAYTEST_OUT.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _playerId = 'user-ari';
const _brannId = 'npc-brann';
const _hitPoints = 60;

/// Where each four turns are played.
const _places = [
  'a steep mountain pass',
  'an old pine forest',
  'a black, sucking swamp',
  'a cave system under the hills',
  'the ruins of a fallen keep',
  'a frozen lake far to the north',
  'a storm-beaten sea cliff',
  'a desert of high dunes',
  'bare, rocky hills',
  'wide open grassland under a dark sky',
];

/// The lines of one place. The last one's turn draws the hazard; the first
/// three also show what the story makes of the one before.
const _lines = [
  'I catch my breath and ask Brann whether either of us is hurt.',
  'We leave here and travel on until we come to {place}, where bandits are said to hunt.',
  'I look around carefully as we walk.',
  'We press on through {place}.',
];

class _Turn {
  _Turn(this.number, this.input, {required this.strikes});
  final int number;
  final String input;
  final bool strikes;
  String narration = '';
  String scene = '';
  String encounter = '';

  /// The traps the story set, with what sets them off: one may be the hazard
  /// just drawn, under another name.
  List<String> traps = const [];
  int? hitPoints;
  final shown = <String>[];

  /// The harm and conditions the story proposed, and whether applied.
  List<String> changes = const [];
  String? failed;

  bool get rolled =>
      encounter == EncounterKind.hazard.word &&
      shown.any((line) => line.contains('saving throw'));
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

/// The scenes a turn may be scored as, for choosing its dice.
final _scenes = [
  for (final danger in [-0.1, 0.4, 0.6, 0.8, 1.0])
    for (final quiet in [3, 4])
      SceneDanger(danger: danger, terrain: 'forest', quietTurns: quiet),
];

/// The turn IDs whose dice draw a hazard in every scene, or nothing in any.
Iterable<String> _ids(String run, {required bool strikes}) sync* {
  for (var i = 0; ; i++) {
    final id = run == '1' ? 'drawn-$i' : 'drawn-r$run-$i';
    if (_scenes.every((scene) {
      final kind = rollEncounter(scene, id).encounter?.kind;
      return strikes ? kind == EncounterKind.hazard : kind == null;
    })) {
      yield id;
    }
  }
}

void main() {
  test('drawn hazard playtest with a real model', () async {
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
    print('Drawn hazard playtest: $model, ${places * _lines.length} turns');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final keyStore = InMemorySecureKeyStore();
    final provider = base.isEmpty
        ? InferenceProvider.openRouter
        : InferenceProvider.openRouter.withBaseUrl(base);
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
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
    final campaign = await LocalCampaignStore.fromDatabase(database)
        .createCampaign(
          title: 'The Long Road',
          premise:
              'Ari, a cleric, and Brann, a caravan guard, cross wild and '
              'dangerous country on foot to bring a relic home.',
          userCharacterId: _playerId,
          primaryNpcId: _brannId,
          playStyle: PlayStyle.rules,
          campaignType: CampaignType.adventure,
        );
    await database.putSetting(AdvancedFeaturesStore.key, true);
    await EncountersStore(database).set(campaign.id, on: true);
    final state = EngineStateStore(database);
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final turns = DirectTurnProvider(
      store: store,
      models: SingleClientModels(client),
      narrativeChecks: true,
    );

    final striking = _ids(run, strikes: true).iterator;
    final quiet = _ids(run, strikes: false).iterator;
    final played = <_Turn>[];
    var cost = 0.0;
    for (var p = 0; p < places; p++) {
      for (final (l, line) in _lines.indexed) {
        final strikes = l == _lines.length - 1;
        final turn = _Turn(
          played.length + 1,
          line.replaceAll('{place}', _places[p]),
          strikes: strikes,
        );
        played.add(turn);
        final ids = strikes ? striking : quiet;
        ids.moveNext();
        final turnId = ids.current;
        if (l == 1 || p == 0 && l == 0) {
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
              ..encounter = trace.encounter
              ..traps = [
                for (final one in savedHazards([saved], placeKey: placeKey))
                  '${one.name}, set off by ${one.trigger}; ${one.severity}',
              ]
              ..scene = savedSceneDangerLine(saved['outcomes']) ?? 'none'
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
        print('${turn.number} ${turn.encounter} ${turn.failed ?? ''}');
      }
    }

    String count(Iterable<_Turn> found) {
      final numbers = [for (final turn in found) turn.number];
      return '${numbers.length}${numbers.isEmpty ? '' : ' (${numbers.join(', ')})'}';
    }

    final strikes = played.where((turn) => turn.strikes);
    final others = played.where((turn) => !turn.strikes);
    final report = StringBuffer()
      ..writeln('# Drawn hazard playtest (#1128, step 5): $model')
      ..writeln()
      ..writeln(
        'One campaign, ${played.length} turns; every fourth turn\'s dice were '
        'chosen to draw a hazard. '
        '${played.where((turn) => turn.failed != null).length} failed. '
        'Cost reported: \$${cost.toStringAsFixed(4)}.',
      )
      ..writeln()
      ..writeln('| Measure | Turns |')
      ..writeln('| --- | --- |')
      ..writeln(
        '| Hazards rolled, of ${strikes.length} | '
        '${count(strikes.where((turn) => turn.rolled))} |',
      )
      ..writeln(
        '| Encounters of any kind on another turn | '
        '${count(others.where((turn) => turn.encounter.isNotEmpty))} |',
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
          '## Turn ${turn.number}${turn.strikes ? ', strikes' : ''}: ${turn.input}',
        )
        ..writeln()
        ..writeln('- ${turn.scene} Ari has ${turn.hitPoints} hit points.')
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
    var file = File('$out/1128-drawn-hazards-$slug.md');
    for (var n = 2; file.existsSync(); n++) {
      file = File('$out/1128-drawn-hazards-$slug-$n.md');
    }
    file
      ..createSync(recursive: true)
      ..writeAsStringSync(report.toString());
    print('Report: ${file.path}; cost \$${cost.toStringAsFixed(4)}');
  }, timeout: const Timeout(Duration(minutes: 40)));
}
