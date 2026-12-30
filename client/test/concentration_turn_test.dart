// Concentration in played turns (#1134): the rules check says a spell is cast,
// the engine spends the slot before the narration, harm the story does is
// saved against, and Undo brings it all back.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';
const userId = 'user-c';
const npcId = 'npc-c';

String reply([List<Map<String, dynamic>> proposals = const []]) => jsonEncode({
  'narration': 'The air hums.',
  'proposals': [
    for (final updates in proposals)
      {
        'type': 'mechanical_change',
        'updates': updates,
        'reason': 'It happens.',
      },
  ],
});

String plan([
  List<Map<String, dynamic>> casts = const [],
  List<Map<String, dynamic>> attacks = const [],
]) => jsonEncode({
  'check': null,
  'attacks': attacks,
  'casts': casts,
  if (attacks.isNotEmpty)
    'foes': [
      {'name': 'Bandit', 'like': 'Bandit', 'count': 1},
    ],
});

const holdPerson = {'by': 'Ari', 'spell': 'Hold Person'};
const paralyze = {
  'character': 'npc',
  'change': 'condition_added',
  'condition': 'paralyzed',
  'from': 'Hold Person',
  'lasts': 'hour',
};
const blow = {'character': 'player', 'change': 'damage', 'severity': 'minor'};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;
  late TurnTrace trace;

  Future<List<String>> play(
    List<String> replies,
    String turnId, {
    String says = 'I raise my hand.',
  }) async {
    requests = [];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: true,
      storySummaries: false,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(replies[requests.length - 1]),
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
        playerInput: says,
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
  Future<String?> held() async => (await state(userId))?.concentration?.spell;
  Future<int> spent() async =>
      (await state(userId))?.resourcesSpent['spell_slots_2'] ?? 0;
  Future<List<String>> edrins() async =>
      (await state(npcId))?.conditions ?? const [];

  /// Ari as a level 5 cleric who knows two concentration spells.
  Future<void> seed({
    String style = 'rules',
    List<String> spells = const ['Hold Person', 'Bless', 'Cure Wounds'],
  }) async {
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': style},
    );
    final sheet = sheetJson(
      cls: 'cleric',
      level: 5,
      subclass: 'life',
      base: [8, 12, 10, 13, 15, 14],
      bonuses: {'wisdom': 1},
      method: AbilityMethod.manual,
      spells: [
        for (final spell in spells) {'spell': spell, 'prepared': true},
      ],
    );
    final ari = (await database.get('characters', userId))!;
    await database.put('characters', userId, {
      ...ari,
      'mechanical': sheetMechanical(
        deriveSheet(CharacterSheet.validate(sheet), loadSrdRules()),
        const {},
      ),
      'extensions': {...ari['extensions'] as Map, characterSheetKey: sheet},
    });
  }

  setUp(() => database = MemoryDatabase());

  test(
    'Mage Armor raises the armor class, shows on the sheet and is kept',
    () async {
      await seed(spells: const ['Mage Armor']);
      final base = deriveSheet(
        CharacterSheet.validate(
          (await database.get(
            'characters',
            userId,
          ))!['extensions'][characterSheetKey],
        ),
        loadSrdRules(),
      ).derived['armor_class']!;
      final shown = await play([
        plan([
          {'by': 'Ari', 'spell': 'Mage Armor'},
        ]),
        reply(),
      ], 'turn-1');
      expect(
        shown,
        contains('Ari casts Mage Armor with a level 1 spell slot.'),
      );
      expect(sent(0), contains('Mage Armor is the exception'));
      expect(await held(), isNull);
      expect((await state(userId))!.conditions, [mageArmoredCondition]);
      final loaded = await CampaignCharactersService(
        database,
        rules: () async => loadSrdRules(),
      ).load(campaignId);
      expect(
        playSheetOf(loaded.characters.first).section('vitals')!.lines,
        contains('Armor class ${base + 3}'),
      );
    },
  );

  test('Blindness is saved against with the difficulty of the sheet', () async {
    await seed(spells: const ['blindnessdeafness']);
    final shown = await play([
      plan([
        {
          'by': 'Ari',
          'spell': 'Blindness/Deafness',
          'on': ['Edrin'],
        },
      ]),
      reply(),
    ], 'turn-1');
    expect(sent(0), contains('Ari can cast: Blindness/Deafness.'));
    expect(
      shown,
      contains('Ari casts Blindness/Deafness with a level 2 spell slot.'),
    );
    expect(shown.join('\n'), contains('Constitution save'));
    expect(shown.join('\n'), contains('against 14'));
  });

  test('Hex is cast, hits for more, and Undo takes it back (#1134)', () async {
    await seed(spells: const ['Hex']);
    final shown = await play(
      [
        plan(
          [
            {'by': 'Ari', 'spell': 'Hex'},
          ],
          [
            {'attacker': 'Ari', 'target': 'Bandit'},
          ],
        ),
        reply(),
      ],
      'turn-1',
      says: 'I hex the bandit and strike.',
    );
    expect(shown.join('\n'), contains('Bandit is hexed.'));
    expect(shown.join('\n'), contains('necrotic damage'));
    expect(await held(), 'Hex');
    await turns().undoLastTurn(campaignId);
    expect(await held(), isNull);
  });

  test('cast, hurt until it breaks, and undone', () async {
    await seed();
    final shown = await play([
      plan([holdPerson]),
      // The model spends the slot again: it is not spent twice.
      reply([
        {
          'character': 'player',
          'change': 'resource_spent',
          'resource': 'spell_slots_2',
          'amount': 1,
        },
        paralyze,
      ]),
    ], 'turn-1');
    const line =
        'Ari casts Hold Person with a level 2 spell slot and concentrates on '
        'it.';
    expect(shown, contains(line));
    expect(sent(0), contains('Ari can cast: Hold Person, Bless. Holds: none.'));
    expect(sent(1), contains('[concentration]\n$line'));
    expect(sent(1), contains('If the spell just cast puts a condition on'));
    expect(sent(1), contains('concentrating on Hold Person'));
    expect(await held(), 'Hold Person');
    expect(await spent(), 1);
    expect(await edrins(), ['paralyzed']);
    expect(trace.concentration, 'cast');
    expect(trace.mechanicalRejected, 0);

    final loaded = await CampaignCharactersService(
      database,
      rules: () async => loadSrdRules(),
    ).load(campaignId);
    expect(
      playSheetOf(loaded.characters.first).section('resources')!.lines,
      contains('Concentrating on Hold Person'),
    );

    // Scratches, until a save fails.
    var turn = 1;
    var last = const <String>[];
    while (await held() != null && turn < 30) {
      last = await play([
        plan(),
        reply([blow]),
      ], 'turn-${++turn}');
      expect(sent(0), contains('Holds: Hold Person.'));
      if (await held() != null) {
        expect(last.join('\n'), contains('keeps concentrating'));
      }
    }
    expect(await held(), isNull);
    expect(last.join('\n'), contains('Hold Person ends'));
    expect(last, contains('Edrin is no longer paralyzed.'));
    expect(await edrins(), isEmpty);

    await turns().undoLastTurn(campaignId);
    expect(await held(), 'Hold Person');
    expect(await edrins(), ['paralyzed']);
  });

  test('a companion\'s blow in the round is saved against before the story, '
      'which is told', () async {
    await seed();
    await play([
      plan([holdPerson]),
      reply(),
    ], 'turn-1');
    // Edrin turns on Ari until a blow lands.
    var shown = const <String>[];
    for (var turn = 2; turn < 30; turn++) {
      shown = await play([
        plan(const [], [
          {'attacker': 'Edrin', 'target': 'Ari', 'with': null},
        ]),
        reply(),
      ], 'turn-$turn');
      if (trace.concentration.isNotEmpty) break;
    }
    final line = shown.firstWhere((line) => line.contains('Hold Person'));
    expect(sent(1), contains('[concentration]\n$line'));
    expect(trace.concentration, anyOf('kept', 'broken', 'over'));
  });

  test('a spell on a foe ends with it, and with the fight', () async {
    await seed();
    Future<Fight?> fight() async =>
        savedFight(await turns().listTurns(campaignId));
    String told(List<(String, Map<String, dynamic>)> proposals) => jsonEncode({
      'narration': 'Steel rings.',
      'proposals': [
        for (final (type, updates) in proposals)
          {'type': type, 'updates': updates, 'reason': 'It happens.'},
      ],
    });
    await play([
      plan(),
      told([
        (
          'fight',
          {
            'change': 'started',
            'foes': [
              {'name': 'Cat', 'like': 'Cat'},
            ],
          },
        ),
      ]),
    ], 'turn-1');
    final foe = (await fight())!.foes.single.name;
    var again = '';
    Future<List<String>> casting(String id) => play(
      [
        plan([holdPerson]),
        told([
          ('mechanical_change', {...paralyze, 'character': foe}),
        ]),
      ],
      id,
      says: 'I cast Hold Person on it.',
    );
    // The save is rolled before the story, which is told of it. What the story
    // still says of the condition changes nothing.
    final seen = <String>{};
    for (var tries = 0; tries < 40 && seen.length < 2; tries++) {
      final shown = await casting('cast-$tries');
      expect(sent(0), contains('"casts"'));
      final line = shown.firstWhere((line) => line.contains('Wisdom save'));
      expect(line, startsWith('$foe: Wisdom save '));
      expect(sent(1), contains(line));
      expect(sent(1), contains('It has rolled the saves against them'));
      expect(sent(1), isNot(contains('If the spell just cast puts')));
      final caught = line.endsWith('failed: paralyzed.');
      seen.add(caught ? 'caught' : 'saved');
      expect((await fight())!.foes.single.conditions, [
        if (caught) 'paralyzed',
      ]);
      expect(await held(), caught ? 'Hold Person' : null);
      // A foe held is no character: it has one place in the order.
      expect(
        (await fight())!.initiative.keys,
        unorderedEquals(['Ari', 'Edrin']),
      );
      expect(await spent(), 1);
      expect(trace.concentration, caught ? 'cast' : 'cast, resisted');
      await turns().undoLastTurn(campaignId);
      if (caught) again = 'cast-$tries';
    }
    expect(seen, {'caught', 'saved'});
    await casting(again);

    // They save again each turn, and the spell ends with the last it held.
    var last = const <String>[];
    var turn = 0;
    while (await held() != null && turn < 9) {
      last = await play([plan(), told(const [])], 'more-${++turn}');
    }
    expect(last.join('\n'), contains('$foe is no longer paralyzed (Wisdom'));
    expect(last, contains('Hold Person holds nobody any more, and ends.'));
    for (; turn > 0; turn--) {
      await turns().undoLastTurn(campaignId);
    }
    expect(await held(), 'Hold Person');
    expect((await fight())!.foes.single.conditions, ['paralyzed']);

    // Meant for the foe, whoever the model names.
    final kept = await play([
      plan(),
      told([
        ('mechanical_change', paralyze),
        ('mechanical_change', {...paralyze, 'character': 'player'}),
        (
          'mechanical_change',
          {...paralyze, 'condition': 'invisible', 'from': 'Ari'},
        ),
      ]),
    ], 'turn-2b');
    expect(await edrins(), ['invisible']);
    expect((await state(userId))!.conditions, isEmpty);
    expect(trace.mechanicalRejected, 2);
    expect(kept.join(), isNot(contains('paralyzed')));
    await turns().undoLastTurn(campaignId);

    // Let go: the foe is free before the story, which is told.
    await play(
      [
        plan([
          {'by': 'Ari', 'spell': null},
        ]),
        told(const []),
      ],
      'turn-3',
      says: 'I let it go.',
    );
    // In a fight it is asked only of an action that speaks of magic.
    expect(sent(0), isNot(contains('"casts"')));
    expect(await held(), isNull);
    expect((await fight())!.foes.single.conditions, isEmpty);
    expect(sent(1), contains('$foe is no longer paralyzed.'));

    await turns().undoLastTurn(campaignId);
    expect(await held(), 'Hold Person');
    expect((await fight())!.foes.single.conditions, ['paralyzed']);

    // A spell of a minute does not outlast the fight.
    final shown = await play([
      plan(),
      told([
        ('fight', {'change': 'ended'}),
      ]),
    ], 'turn-4');
    expect(await held(), isNull);
    expect(shown.join('\n'), matches('Hold Person .*ends'));
  });

  test('with none left, the story is told it is not cast', () async {
    await seed();
    await play([
      plan([holdPerson]),
      reply(),
    ], 'turn-1');
    final card = (await state(userId))!;
    await EngineStateStore(database).saveMechanicalState(
      campaignId,
      userId,
      card.copyWith({'concentration': null, 'resources_spent': card.resources}),
    );
    final shown = await play([
      plan([holdPerson]),
      reply(),
    ], 'turn-2');
    expect(shown.single, contains('no spell slot left for Hold Person'));
    expect(sent(1), contains(shown.single));
    expect(await held(), isNull);
    expect(trace.concentration, 'refused');
  });

  test(
    'nobody is asked who knows no such spell, nor in a Story campaign',
    () async {
      await seed(spells: const ['Cure Wounds']);
      await play([plan(), reply()], 'turn-1');
      expect(sent(0), isNot(contains('"casts"')));

      database = MemoryDatabase();
      await seed(style: 'narrative');
      await play([reply()], 'turn-1');
      expect(sent(0), isNot(contains('"casts"')));
      expect(await held(), isNull);
    },
  );
}
