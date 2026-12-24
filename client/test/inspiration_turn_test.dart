// Bardic Inspiration in played turns (#1086): the engine gives the die and
// spends the use before the narration, a companion's failed check rolls it,
// and Undo and restore bring both back.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_record.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart';
import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

String reply([List<Map<String, dynamic>> proposals = const []]) => jsonEncode({
  'narration': 'A tune rises.',
  'proposals': [
    for (final updates in proposals)
      {
        'type': 'mechanical_change',
        'updates': updates,
        'reason': 'It happens.',
      },
  ],
});

/// The reply on what the turn rolls: a gift from Ari to Edrin with [gift], and
/// a moderate Dexterity check of [who].
String plan({bool gift = false, String? who, bool check = true}) => jsonEncode({
  'check': !check
      ? null
      : {
          'kind': 'ability',
          'ability': 'dexterity',
          'skill': null,
          'difficulty': 'moderate',
          'reason': 'The lock is old.',
          'character': ?who,
        },
  'attacks': <Object>[],
  'inspire': [
    if (gift) {'by': 'Ari', 'to': 'Edrin'},
  ],
});

/// The d20 the turn [id] rolls.
int d20(String id) => const NarrativeCheckEngine()
    .resolve(
      checkRequest(
        const CheckDecision(
          kind: CheckKind.ability,
          ability: 'dexterity',
          difficulty: 'moderate',
        ),
        seed: checkSeed(id),
      ),
    )
    .breakdown
    .selectedRoll;

/// The first turn ID, from [prefix], whose d20 is one of [wanted].
String turnRolling(Set<int> wanted, [String prefix = 'turn']) =>
    [for (var i = 0; i < 500; i++) '$prefix-$i']
        .firstWhere((id) => wanted.contains(d20(id)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalDatabaseApi database;
  late List<Map<String, dynamic>> requests;
  late TurnTrace trace;

  Future<List<String>> play(List<String> replies, String turnId) async {
    requests = [];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: true,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(replies[requests.length - 1]),
            openRouterUsage(promptTokens: 10, completionTokens: 5, cost: 0.001),
            openRouterDone,
          ]);
        }),
      ),
    );
    trace = TurnTrace('r');
    return [
      await for (final event in provider.stream(
        trace,
        campaignId: campaignId,
        playerInput: 'I play for Edrin.',
        turnId: turnId,
      ))
        if (event is TurnStateOutcome) event.summary,
    ];
  }

  String sent(int request) => [
    for (final message in requests[request]['messages'] as List)
      messageText(message as Object),
  ].join('\n');

  LocalTurnStore turns() => LocalTurnStore(database, recapLabel: 'Recap');
  Future<MechanicalState?> state(String id) =>
      EngineStateStore(database).mechanicalState(campaignId, id);
  Future<int> spent() async =>
      (await state(userId))?.resourcesSpent[bardicInspirationResource] ?? 0;
  Future<List<HeldBonus>> held() async =>
      (await state(npcId))?.heldBonuses ?? const [];

  /// Ari as a bard with three uses, whose card was saved before this feature.
  Future<void> seed({String style = 'rules', bool bard = true}) async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': style},
    );
    if (!bard) return;
    final sheet = sheetJson(
      cls: 'bard',
      base: [8, 14, 13, 10, 12, 15],
      bonuses: {'charisma': 1},
      method: AbilityMethod.manual,
    );
    final mechanical = sheetMechanical(
      deriveSheet(CharacterSheet.validate(sheet), loadSrdRules()),
      const {},
    );
    (mechanical['resources'] as Map).remove(bardicInspirationResource);
    final ari = (await database.get('characters', userId))!;
    await database.put('characters', userId, {
      ...ari,
      'mechanical': mechanical,
      'extensions': {...ari['extensions'] as Map, characterSheetKey: sheet},
    });
  }

  setUp(() => database = MemoryDatabase());

  test('a gift spends a use before the narration, which is told', () async {
    await seed();
    final shown = await play([
      plan(gift: true, check: false),
      // Said again by the model: not spent twice.
      reply([
        {
          'character': 'player',
          'change': 'resource_spent',
          'resource': 'bardic_inspiration',
        },
      ]),
    ], 'turn-1');
    const line =
        'Ari gives Edrin a Bardic Inspiration die, a d6 (2 of 3 uses left).';
    expect(shown, contains(line));
    expect(sent(0), contains('Bards: Ari.'));
    expect(sent(1), contains('[bardic inspiration]\n$line'));
    expect(sent(1), contains('holds a Bardic Inspiration d6 from Ari'));
    expect(await spent(), 1);
    expect((await held()).single.die, 6);
    expect(trace.inspirationGiven, 1);
    expect(trace.mechanicalRejected, 0);

    // What the Characters view shows.
    final loaded = await CampaignCharactersService(
      database,
      rules: () async => loadSrdRules(),
    ).load(campaignId);
    List<String> resources(int index) =>
        playSheetOf(loaded.characters[index]).section('resources')!.lines;
    expect(resources(0), contains('Bardic Inspiration: 2 of 3 (d6)'));
    expect(resources(1), ['Holds a d6 of Bardic Inspiration from Ari']);

    await turns().undoLastTurn(campaignId);
    expect(await spent(), 0);
    expect(await held(), isEmpty);
  });

  test('it is refused when no use is left, and the story is told', () async {
    await seed();
    await EngineStateStore(database).saveMechanicalState(
      campaignId,
      userId,
      MechanicalState.validate({
        'resources_spent': {bardicInspirationResource: 3},
      }),
    );
    final shown = await play([
      plan(gift: true, check: false),
      reply(),
    ], 'turn-1');
    expect(shown.join(), contains('Ari has no Bardic Inspiration left'));
    expect(sent(1), contains('Ari has no Bardic Inspiration left'));
    expect(await spent(), 3);
    expect(await held(), isEmpty);
    expect(trace.inspirationGiven, 0);
  });

  test(
    'a companion\'s failed check rolls the die, once, and Undo gives it back',
    () async {
      await seed();
      await play([plan(gift: true, check: false), reply()], 'gift');

      // Kept while the check succeeds without it, or could not succeed with it.
      for (final roll in [18, 3]) {
        final id = turnRolling({roll}, 'kept');
        final shown = await play([plan(who: 'Edrin'), reply()], id);
        expect(shown.single, startsWith('Edrin: Dexterity check: d20 $roll ='));
        expect(await held(), hasLength(1));
        expect(trace.heldBonusesRolled, 0);
      }

      final id = turnRolling({10, 11, 12, 13, 14});
      final shown = (await play([plan(who: 'Edrin'), reply()], id)).single;
      final added = int.parse(
        RegExp(r'Bardic Inspiration d6 \+(\d)').firstMatch(shown)!.group(1)!,
      );
      final total = d20(id) + added;
      expect(
        shown,
        contains(
          '= $total against 15. ${total >= 15 ? 'Success' : 'Failure'}.',
        ),
      );
      expect(sent(0), contains('"character": "<name>" to "check"'));
      // The engine gave the number; the narration was handed it.
      expect(sent(1), contains(shown));
      expect(sent(1), contains("a check for Edrin's action"));
      expect(trace.heldBonusesRolled, 1);
      expect(await held(), isEmpty);
      expect(await spent(), 1);

      // The saved turn shows the same.
      final stored = (await turns().listTurns(campaignId)).last;
      expect(TurnRecord.fromJson(stored).checks, [shown]);

      await turns().undoLastTurn(campaignId);
      expect(await held(), hasLength(1));
      // Tried again, the same turn rolls the same.
      expect((await play([plan(who: 'Edrin'), reply()], id)).single, shown);
    },
  );

  test('a die given and used in one turn is gone, and the use spent', () async {
    await seed();
    final id = turnRolling({10, 11, 12, 13, 14});
    final shown = await play([plan(gift: true, who: 'Edrin'), reply()], id);
    expect(shown.first, startsWith('Ari gives Edrin'));
    expect(shown[1], contains('Bardic Inspiration d6 +'));
    expect(await spent(), 1);
    expect(await held(), isEmpty);
  });

  test('the player\'s own check leaves a companion\'s die alone', () async {
    await seed();
    await play([plan(gift: true, check: false), reply()], 'gift');
    for (final who in [null, 'Ari', 'player']) {
      final id = turnRolling({5}, 'own-$who');
      final shown = await play([plan(who: who), reply()], id);
      expect(shown.single, startsWith('Dexterity check'));
      expect(await held(), hasLength(1));
    }
    // Someone who is not there makes no check, and it is not Ari's either.
    expect(await play([plan(who: 'Nobody'), reply()], 'who'), isEmpty);
    expect(trace.checkActorUnknown, isTrue);
  });

  test('a rest ends the die and restores the uses', () async {
    await seed();
    await play([plan(gift: true, check: false), reply()], 'gift');
    await play([
      plan(check: false),
      reply([
        {'character': 'player', 'change': 'long_rest'},
      ]),
    ], 'rest');
    expect(await held(), isEmpty);
    expect(await spent(), 0);
  });

  test('with no bard, nothing is asked and nothing changes', () async {
    await seed(bard: false);
    await play([plan(gift: true, who: 'Edrin'), reply()], 'turn-1');
    expect(sent(0), isNot(contains('inspire')));
    expect(sent(0), isNot(contains('companion\'s')));
    expect(sent(1), isNot(contains('Bardic')));
    expect(await state(npcId), isNull);
  });

  test('a Story campaign is unchanged', () async {
    await seed(style: 'narrative');
    final shown = await play([reply()], 'turn-1');
    // One request: nothing is asked before the narration.
    expect(requests, hasLength(1));
    expect(sent(0), isNot(contains('Bardic Inspiration')));
    expect(shown, isEmpty);
    expect(await state(userId), isNull);
  });

  group('device database', () {
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-inspiration');

    test('restoring a snapshot brings back the uses and the die', () async {
      final local = await LocalDatabase.open();
      addTearDown(local.close);
      database = local;
      await seed();
      await play([plan(gift: true, check: false), reply()], 'gift');
      await play([
        plan(who: 'Edrin'),
        reply(),
      ], turnRolling({10, 11, 12, 13, 14}));
      await play([plan(gift: true, check: false), reply()], 'again');
      expect(await spent(), 2);
      await play([
        plan(check: false),
        reply([
          {'character': 'player', 'change': 'long_rest'},
        ]),
      ], 'rest');
      expect(await spent(), 0);
      expect(await held(), isEmpty);

      final api = LocalCampaignStore.fromDatabase(local);
      final first = (await api.listSnapshots(campaignId))
          .singleWhere((snapshot) => snapshot.sequence == 1);
      await api.restoreSnapshot(campaignId: campaignId, snapshotId: first.id);
      expect(await spent(), 1);
      expect(await held(), hasLength(1));
    });
  });
}
