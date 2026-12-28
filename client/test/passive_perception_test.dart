// Passive Perception and sneaking past a listed creature (#1127).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';

const _place = '00000000-0000-4000-8000-000000000001';

CheckStats _stats({int wisdom = 14, List<String> conditions = const []}) =>
    CheckStats.of(
      MechanicalState.validate({
        'ability_scores': {
          'strength': 10,
          'dexterity': 10,
          'constitution': 10,
          'intelligence': 10,
          'wisdom': wisdom,
          'charisma': 10,
        },
        'conditions': conditions,
      }),
    );

Hazard _trap(String id, String difficulty) => Hazard(
  id: id,
  name: 'Trap $id',
  trigger: 'a flagstone',
  ability: 'dexterity',
  difficulty: difficulty,
  severity: 'minor',
);

PlaceFeature _feature(String id, FeatureKind kind, String difficulty) =>
    PlaceFeature(
      id: id,
      kind: kind,
      name: 'Thing $id',
      opens: '',
      difficulty: difficulty,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('passive Perception is 10 and the modifiers, 5 either way', () {
    expect(passivePerception(_stats()), 12);
    expect(passivePerception(_stats(wisdom: 8)), 9);
    // Poisoned gives an ability check disadvantage.
    expect(passivePerception(_stats(conditions: ['poisoned'])), 7);
  });

  test('the sharpest notices what meets their score', () {
    final noticed = noticeHidden(
      [(name: 'Ari', passive: 9), (name: 'Edrin', passive: 15)],
      hazards: [
        _trap('H1', 'moderate'),
        _trap('H2', 'hard'),
        _trap('H3', 'easy').as(HazardState.found),
      ],
      features: [
        _feature('F1', FeatureKind.secret, 'easy'),
        _feature('F2', FeatureKind.lock, 'easy'),
      ],
    )!;
    expect(noticed.who, 'Edrin');
    expect(noticed.hazardIds, {'H1'});
    expect(noticed.secretIds, {'F1'});
    expect(noticed.lines, [
      'Edrin notices the Trap H1 (passive Perception 15).',
      'Edrin notices the Thing F1 (passive Perception 15).',
    ]);
    expect(
      noticeHidden(
        [(name: 'Ari', passive: 9)],
        hazards: [_trap('H1', 'easy')],
        features: const [],
      ),
      isNull,
    );
  });

  test('a creature is found by what the story calls it', () {
    final monsters = [
      for (final one
          in (jsonDecode(File('assets/srd/monsters.json').readAsStringSync())
                  as Map)['monsters']
              as List)
        SrdMonster.fromJson((one as Map).cast()),
    ];
    expect(monsters.every((one) => one.passivePerception != null), isTrue);
    expect(monsterCalled('the sleeping guard', monsters)?.name, 'Guard');
    expect(monsterCalled('goblin', monsters)?.name, 'Goblin Warrior');
    expect(monsterCalled('lighthouse keeper', monsters), isNull);
  });

  group('across turns', () {
    late MemoryDatabase database;
    late List<String> requests;
    var turnNumber = 0;

    LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

    /// Plays a turn. With [check], the model is asked for one first.
    Future<List<String>> play({
      List<Map<String, dynamic>> proposals = const [],
      Map<String, dynamic>? check,
      String input = 'Ari walks on.',
    }) async {
      requests = [];
      final provider = DirectTurnProvider(
        store: store(),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: check != null,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(await utf8.decoder.bind(body).join());
            return sseResponse([
              openRouterDelta(
                jsonEncode(
                  check != null && requests.length == 1
                      ? check
                      : {
                          'narration': 'Dust falls.',
                          'proposals': [
                            for (final one in proposals)
                              {...one, 'reason': 'It happens.'},
                          ],
                        },
                ),
              ),
              openRouterUsage(
                promptTokens: 10,
                completionTokens: 5,
                cost: 0.001,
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
        playerInput: input,
        turnId: 'turn-${++turnNumber}',
      )) {
        if (event case TurnStateOutcome(:final summary)) shown.add(summary);
      }
      return shown;
    }

    Future<Hazard> hazard() async => savedHazards(
      await store().listTurns(campaignId),
      placeKey: placeKey,
    ).single;

    Future<void> start({bool sheet = true}) async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'play_style': 'rules'},
      );
      if (sheet) {
        final ari = (await database.get('characters', 'user-$campaignId'))!;
        await database.put('characters', 'user-$campaignId', {
          ...ari,
          'extensions': {
            ...ari['extensions'] as Map,
            characterSheetKey: srd.sheet(cls: 'fighter').toJson(),
          },
        });
      }
      await database.applyChanges(
        LocalChanges(
          rows: [
            EngineStateStore.locationRow(
              campaignId,
              Location.validate({
                'id': _place,
                'name': 'Old Crypt',
                'visibility': Visibility.player,
                'source': LocationSource.card,
                'position': {'x': 0.0, 'y': 0.0},
              }),
            ),
          ],
        ),
      );
    }

    Map<String, dynamic> trap(String difficulty) => {
      'type': 'hazard',
      'updates': {
        'name': 'Dart Trap',
        'trigger': 'stepping on the loose flagstone',
        'ability': 'dexterity',
        'difficulty': difficulty,
        'severity': 'minor',
      },
    };

    const move = {
      'type': 'move',
      'updates': {'name': 'Old Crypt'},
    };

    String sent(int request) =>
        ((jsonDecode(requests[request]) as Map)['messages'] as List)
            .map((one) => (one as Map)['content'])
            .join('\n');

    setUp(() {
      database = MemoryDatabase();
      turnNumber = 0;
    });

    test('an easy trap is noticed on the next turn, once', () async {
      await start();
      await play(proposals: [trap('easy'), move]);
      expect((await hazard()).state, HazardState.armed);

      final shown = await play();
      expect(shown, contains(startsWith('Ari notices the Dart Trap (passive')));
      expect(sent(0), contains('Ari notices the Dart Trap before it goes off'));
      expect(sent(0), contains('- Dart Trap (stepping on'));
      expect(sent(0), isNot(contains('not found yet\n')));
      expect((await hazard()).state, HazardState.found);

      expect(await play(), isNot(contains(contains('notices'))));
    });

    test(
      'a very hard one, or a character with no sheet, notices nothing',
      () async {
        await start();
        await play(proposals: [trap('very_hard'), move]);
        expect(await play(), isEmpty);
        expect((await hazard()).state, HazardState.armed);

        database = MemoryDatabase();
        await start(sheet: false);
        await play(proposals: [trap('easy'), move]);
        expect(await play(), isEmpty);
      },
    );

    test('an action that would set off a noticed trap does not', () async {
      await start();
      await play(proposals: [trap('easy'), move]);
      final shown = await play(
        check: {
          'check': null,
          'hazard': {'id': 'H1', 'how': 'triggers', 'character': 'Ari'},
        },
      );
      expect(sent(0), contains('H1: Dart Trap; set off by'));
      expect(sent(0), isNot(contains('passive')));
      expect(shown.join('\n'), isNot(contains('goes off:')));
      expect((await hazard()).state, HazardState.found);
    });

    test(
      'sneaking past a listed creature beats its passive Perception',
      () async {
        await start();
        final shown = await play(
          input: 'Ari slips past the guard.',
          check: {
            'check': {
              'kind': 'skill',
              'ability': 'dexterity',
              'skill': 'Stealth',
              'difficulty': 'very_hard',
              'unseen_by': 'guard',
            },
          },
        );
        // A Guard's passive Perception is 12.
        expect(shown.join('\n'), contains('against 12.'));
        expect(sent(0), contains('add "unseen_by" inside "check"'));
      },
    );

    test('with no creature listed the difficulty stands', () async {
      await start();
      final shown = await play(
        check: {
          'check': {
            'kind': 'skill',
            'ability': 'dexterity',
            'skill': 'Stealth',
            'difficulty': 'hard',
            'unseen_by': 'lighthouse keeper',
          },
        },
      );
      expect(shown.join('\n'), contains('against 20.'));
    });
  });
}
