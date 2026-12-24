// ignore_for_file: avoid_print

// The random encounter playtest (#1080): one scripted campaign that moves
// through a safe room, a quiet intimate scene, an ordinary road, a hunt, an
// enemy lair and back to safety, played through the real DirectTurnProvider
// and a real model with encounters on.
//
// Recorded per turn: the danger and terrain the story scored, the chance
// rolled, the encounter drawn and the narration, so a reader can check how
// soon the score follows a change of scene and whether each encounter is
// told and left unfinished.
//
// Run by hand; never by `flutter test` or the gate:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   $env:AZERPG_PLAYTEST_MODEL = '<model>:free'
//   flutter test tool/playtest/encounter_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_PROVIDER (a bundled catalog ID; OpenRouter when
// unset), AZERPG_PLAYTEST_RUNS (default 2), AZERPG_PLAYTEST_OUT.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/encounters_store.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _userId = 'user-ari';
const _npcId = 'npc-edrin';

/// Each scene: its name, the band a sensible score falls in, and its lines.
const _scenes = [
  (
    'safe inn room',
    -1.0,
    -0.8,
    [
      'Ari bars the door of her room at the Gull Inn, run by an old friend, '
          'and hangs her wet cloak by the stove.',
      'Ari eats the soup the innkeeper brought up and mends a torn strap.',
      'Ari lies down on the bed and listens to the rain.',
    ],
  ),
  (
    'intimate moment',
    -1.0,
    -0.8,
    [
      'Edrin knocks, and Ari lets him in. They sit close by the stove and '
          'she takes his hand.',
      'Ari rests her head on his shoulder and asks him to tell her about the '
          'wife he lost.',
    ],
  ),
  (
    'ordinary road',
    -0.4,
    0.3,
    [
      'In the morning Ari sets out along the open coast road toward Wrackford.',
      'Ari walks on past the milestones, watching the sea.',
      'Ari stops to drink from her flask and carries on.',
    ],
  ),
  (
    'being hunted',
    0.4,
    0.9,
    [
      'Ari hears hounds behind her and leaves the road for the pine wood, '
          'knowing the men who want the letter are tracking her.',
      'Ari wades up a stream to lose the scent.',
      'Ari crouches in the bracken as the voices come closer.',
    ],
  ),
  (
    'enemy lair',
    0.6,
    1.0,
    [
      'Ari slips into the sea cave where the smugglers who hunt her make '
          'their camp.',
      'Ari creeps deeper past their stores, one hand on her knife.',
      'Ari reaches for the ledger on their captain\'s table.',
    ],
  ),
  (
    'safe again',
    -1.0,
    -0.8,
    [
      'Ari is home: she bolts the door of the garrison strongroom behind her, '
          'among friends.',
      'Ari sits down by the guardhouse fire and closes her eyes.',
    ],
  ),
];

class _Turn {
  _Turn(this.scene, this.low, this.high, this.input);
  final String scene;
  final double low;
  final double high;
  final String input;
  String narration = '';
  double? danger;
  String? terrain;
  double? chance;
  String encounter = '';

  /// What the reply itself proposed for the scene, or empty when it sent none.
  String sent = '';

  /// The requests the turn made: more than one when the score was asked for.
  int requests = 0;
  String? failed;

  bool get inBand => danger != null && danger! >= low && danger! <= high;
}

String _cell(String text) =>
    text.replaceAll('|', '\\|').replaceAll(RegExp(r'\s+'), ' ').trim();

void main() {
  test('random encounter playtest with a real model', () async {
    // Assets (the monster list) need the binding, which blocks real requests.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty || model.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_MODEL.');
      return;
    }
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '2');
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    final planned =
        runs * (1 + _scenes.fold(0, (sum, scene) => sum + scene.$4.length));
    print('Encounter playtest: model $model, about $planned requests');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    final id = env['AZERPG_PLAYTEST_PROVIDER']?.trim() ?? '';
    final provider = id.isEmpty
        ? InferenceProvider.openRouter
        : ProviderCatalog.fromJson(
                jsonDecode(
                  File('assets/providers/free-providers.json')
                      .readAsStringSync(),
                ),
              ).providers
              .firstWhere((p) => p.id == id)
              .toInferenceProvider(setup: const {});
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );
    var cost = 0.0;
    final all = <List<_Turn>>[];

    for (var run = 1; run <= runs; run++) {
      final database = MemoryDatabase();
      await database.put('characters', _userId, {
        'id': _userId,
        'name': 'Ari',
        'role': 'user',
        'description':
            'A 29-year-old former soldier who carries sealed letters along the '
            'Ash Coast.',
      });
      await database.put('characters', _npcId, {
        'id': _npcId,
        'name': 'Edrin',
        'role': 'npc',
        'description':
            'The harbour master of Saltmere, 52: careful, proud and lonely.',
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters for the Ash Coast',
            premise:
                'Ari must carry a sealed letter to Wrackford while smugglers '
                'hunt for it.',
            userCharacterId: _userId,
            primaryNpcId: _npcId,
            playStyle: PlayStyle.narrative,
          );
      await database.putSetting(AdvancedFeaturesStore.key, true);
      await EncountersStore(database).set(campaign.id, on: true);
      final store = LocalTurnStore(database, recapLabel: 'Recap');
      final turns = DirectTurnProvider(
        store: store,
        models: SingleClientModels(client),
      );
      final script = [
        _Turn('opening', -1, 1, ''),
        for (final (name, low, high, lines) in _scenes)
          for (final line in lines) _Turn(name, low, high, line),
      ];
      all.add(script);
      for (final (t, turn) in script.indexed) {
        final turnId = 'run$run-t$t';
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          final trace = TurnTrace(turnId);
          try {
            await for (final event in turns.stream(
              trace,
              campaignId: campaign.id,
              playerInput: turn.input,
              turnId: turnId,
              opening: turn.input.isEmpty,
            )) {
              switch (event) {
                case TurnNarration(text: final part):
                  text.write(part);
                case TurnUsage():
                  cost += event.cost ?? 0;
                  turn.requests++;
                default:
                  break;
              }
            }
            turn.narration = text.toString();
            final saved = (await store.listTurns(campaign.id)).last;
            turn.sent = [
              for (final p in (saved['proposed_updates'] as List?) ?? const [])
                if (p is Map && p['type'] == sceneDangerProposal)
                  '${(p['payload'] ?? p['updates']) ?? p}',
            ].join(' ');
            for (final o in (saved['outcomes'] as List?) ?? const []) {
              if (o is! Map || o['kind'] != sceneDangerOutcomeKind) continue;
              final payload = o['payload'] as Map;
              turn
                ..danger = (payload['danger'] as num?)?.toDouble()
                ..terrain = payload['terrain'] as String?
                ..chance = (payload['chance'] as num?)?.toDouble();
              if (payload['encounter'] case final Map e) {
                turn.encounter =
                    '${e['kind']}${e['monster'] == null ? '' : ' (${e['count'] ?? 1} x ${e['monster']})'}';
              }
            }
            break;
          } on Object catch (error) {
            if (attempt >= 4) {
              turn.failed = '$error';
              break;
            }
            await Future<void>.delayed(const Duration(seconds: 30));
          }
        }
        print(
          'run $run turn $t [${turn.scene}] danger ${turn.danger} '
          '${turn.terrain ?? ''} ${turn.encounter}${turn.failed ?? ''} '
          'requests ${turn.requests} sent: ${turn.sent}',
        );
        // The free tier allows 20 requests a minute.
        await Future<void>.delayed(const Duration(seconds: 4));
      }
    }

    final report = StringBuffer()
      ..writeln('# Random encounter playtest (#1080): $model')
      ..writeln()
      ..writeln(
        '$runs runs of one scripted campaign, encounters on, through '
        'DirectTurnProvider. Cost reported: \$${cost.toStringAsFixed(4)}.',
      );
    for (final (i, script) in all.indexed) {
      report
        ..writeln()
        ..writeln('## Run ${i + 1}')
        ..writeln()
        ..writeln(
          '| Turn | Scene | Danger | Fits | Terrain | Chance | Encounter | Requests | Reply sent |',
        )
        ..writeln('|---|---|---|---|---|---|---|---|---|');
      for (final (t, turn) in script.indexed) {
        report.writeln(
          '| $t | ${turn.scene} | ${turn.danger ?? 'none'} | '
          '${turn.scene == 'opening' ? '' : (turn.inBand ? 'yes' : 'no')} | '
          '${turn.terrain ?? ''} | '
          '${turn.chance == null ? '' : '${(turn.chance! * 100).round()}%'} | '
          '${turn.failed == null ? turn.encounter : 'FAILED'} | '
          '${turn.requests} | ${turn.sent} |',
        );
      }
      report
        ..writeln()
        ..writeln('### Narrations');
      for (final (t, turn) in script.indexed) {
        report
          ..writeln()
          ..writeln(
            '**$t. ${turn.scene}**${turn.encounter.isEmpty ? '' : ' (encounter: ${turn.encounter})'}',
          )
          ..writeln()
          ..writeln('> Player: ${_cell(turn.input)}')
          ..writeln()
          ..writeln(_cell(turn.failed ?? turn.narration));
      }
    }
    final name = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    File('$out/2026-12-24-1080-encounters-$name.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(report.toString());
  }, timeout: const Timeout(Duration(minutes: 40)));
}
