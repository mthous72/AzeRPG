// An NPC's attitude and the checks to sway them (#1131).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';

CheckDecision? _read(Map<String, Object?> more) => parseCheckDecision(
  jsonEncode({
    'check': {
      'kind': 'skill',
      'ability': 'charisma',
      'skill': 'persuasion',
      'difficulty': 'moderate',
      ...more,
    },
  }),
).decision;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('only a friendly or hostile score changes a roll', () {
    expect(attitudeSource('Edrin', null), isNull);
    expect(attitudeSource('Edrin', 0), isNull);
    expect(attitudeSource('Edrin', 0.49), isNull);
    expect(attitudeSource('Edrin', -0.49), isNull);
    final friendly = attitudeSource('Edrin', 0.5)!;
    expect(friendly.state, AdvantageState.advantage);
    expect(friendly.reason, 'Edrin is friendly');
    final hostile = attitudeSource('Edrin', -0.5)!;
    expect(hostile.state, AdvantageState.disadvantage);
    expect(hostile.reason, 'Edrin is hostile');
  });

  test('only a Charisma check names whom it sways', () {
    expect(_read({'sways': 'Edrin'})!.sways, 'Edrin');
    expect(_read({})!.sways, isNull);
    expect(
      _read({'sways': 'Edrin', 'ability': 'wisdom', 'skill': 'insight'})!.sways,
      isNull,
    );
    expect(
      _read({'sways': 'Edrin', 'kind': 'saving_throw', 'skill': null})!.sways,
      isNull,
    );
  });

  test('the attitude cancels the other state, as any source does', () {
    final hostile = _read({'advantage': 'advantage'})!
        .meeting(attitudeSource('Edrin', -1)!);
    expect(checkAdvantageOf(hostile).state, AdvantageState.normal);
  });

  group('a played turn', () {
    late MemoryDatabase database;
    late List<String> requests;

    Future<List<String>> play(String sways) async {
      requests = [];
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: true,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(await utf8.decoder.bind(body).join());
            return sseResponse([
              openRouterDelta(
                jsonEncode(
                  requests.length == 1
                      ? {
                          'check': {
                            'kind': 'ability',
                            'ability': 'charisma',
                            'difficulty': 'moderate',
                            'sways': sways,
                          },
                        }
                      : {'narration': 'On you go.', 'proposals': <Object>[]},
                ),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      final shown = <String>[];
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: campaignId,
        playerInput: 'I ask him nicely.',
        turnId: 'turn-1',
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return shown;
    }

    Future<void> start(num score, {String visibility = 'player'}) async {
      database = MemoryDatabase();
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'play_style': 'rules'},
      );
      final row = EngineStateStore.campaignFactRow(
        CampaignFact.relationship(
          campaignId,
          Relationship.validate({
            'subject_id': 'npc-$campaignId',
            'object_id': 'user-$campaignId',
            'value': score,
            'visibility': visibility,
          }, const EngineEnv()),
        ),
      );
      await database.put(row.table, row.id, row.payload);
    }

    test('a hostile NPC gives disadvantage, and the roll says why', () async {
      await start(-0.8);
      final shown = (await play('Edrin')).join();
      expect(requests.first, contains('with that name: Edrin.'));
      expect(shown, contains('Edrin is hostile'));
      expect(shown, contains('disadvantage'));
    });

    test('a friendly one gives advantage', () async {
      await start(0.8);
      final shown = (await play('edrin')).join();
      expect(shown, contains('Edrin is friendly'));
    });

    test('one charmed by the player gives advantage', () async {
      await start(-0.8);
      final row = (await database.get('characters', 'user-$campaignId'))!;
      final player = row['name'] as String;
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        'npc-$campaignId',
        MechanicalState.validate({
          'conditions': ['charmed'],
          'condition_timers': [
            {'condition': 'charmed', 'from': player, 'ends_on_harm': true},
          ],
        }),
      );
      final shown = (await play('Edrin')).join();
      expect(shown, contains('Edrin is charmed by you'));
    });

    test('an indifferent or hidden feeling asks and shows nothing', () async {
      for (final (score, visibility) in [(0.2, 'player'), (-0.8, 'director')]) {
        await start(score, visibility: visibility);
        final shown = (await play('Edrin')).join();
        expect(requests.first, isNot(contains('sways')));
        expect(shown, isNot(contains('Edrin is')));
      }
    });
  });
}
