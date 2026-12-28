// The turn prompt's sheet summary (#566): a fifth edition character's armor
// class, key skills, prepared spells, spell slots left, gold and items, from
// the current mechanical state, in the per-turn part of the system message
// so the cached fixed text (#532) stays the same. Narrative campaigns and
// characters without a sheet are as before.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_campaign.dart' show playStyleKey;
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _campaignId = 'c';
const _userId = 'user-$_campaignId';

/// A level 3 elf wizard (Evoker) with a quarterstaff, a spellbook, two
/// daggers, 15 GP and three spells, one of them not prepared.
CharacterSheet _wizard({
  List<Map<String, dynamic>>? equipment,
  List<Map<String, dynamic>>? spells,
  Map<String, int> overrides = const {},
}) => srd.sheet(
  cls: 'wizard',
  subclass: 'evoker',
  level: 3,
  species: 'elf',
  background: 'sage',
  base: [8, 13, 14, 15, 12, 10],
  bonuses: {'intelligence': 2, 'wisdom': 1},
  skills: ['arcana', 'history', 'investigation', 'medicine', 'perception'],
  equipment:
      equipment ??
      [
        srd.item('quarterstaff', 'Quarterstaff', equipped: true),
        srd.item('dagger', 'Dagger', quantity: 2),
        {'item': null, 'name': 'Spellbook'},
      ],
  gold: 15,
  spells:
      spells ??
      [
        srd.spell('fire-bolt'),
        srd.spell('magic-missile'),
        {'spell': 'shield', 'prepared': false},
      ],
  overrides: overrides,
);

/// [sheet]'s card `mechanical`, as the sheet editor saves it.
Map<String, dynamic> _mechanical(
  CharacterSheet sheet, [
  Map<String, dynamic> existing = const {},
]) => sheetMechanical(deriveSheet(sheet, srd.loadSrdRules()), existing);

MechanicalState _state(
  CharacterSheet sheet, [
  Map<String, dynamic> changes = const {},
]) => MechanicalState.validate({..._mechanical(sheet), ...changes});

Map<String, dynamic> _reply(String narration) => {
  'narration': narration,
  'proposals': <Object>[],
};

void main() {
  group('the summary', () {
    test('gives AC, skills, spells, slots, gold and items', () {
      final sheet = _wizard();
      final summary = sheetSummary(_state(sheet), sheet);
      expect(
        summary,
        'AC 11; skills Arcana +5, History +5, Investigation +5, '
        'Medicine +3, Perception +3; spells Fire Bolt, Magic Missile; '
        'spell slots left 4 of level 1, 2 of level 2; 15 GP; '
        'equipped Quarterstaff; carries Dagger (x2), Spellbook',
      );
    });

    test('uses the current state: slots spent, items gone, AC changed', () {
      final sheet = _wizard();
      final summary = sheetSummary(
        _state(sheet, {
          'armor_class': 15,
          'resources': {'spell_slots_1': 1, 'spell_slots_2': 0},
          'inventory': ['Quarterstaff', '3 GP'],
        }),
        sheet,
      );
      expect(summary, startsWith('AC 15; '));
      expect(summary, contains('spell slots left 1 of level 1, 0 of level 2'));
      expect(
        summary,
        contains('; 3 GP; equipped Quarterstaff; carries nothing else'),
      );
      expect(summary, isNot(contains('Dagger')));
    });

    test('money is listed coin by coin (#1275)', () {
      final sheet = _wizard();
      final summary = sheetSummary(
        _state(sheet, {
          'inventory': ['11 GP', 'Quarterstaff', '6 SP'],
        }),
        sheet,
      );
      expect(summary, contains('; 11 GP 6 SP; equipped Quarterstaff'));
    });

    test('an overridden skill total counts, as for checks (#565)', () {
      final sheet = _wizard(overrides: {'skills.stealth': 7});
      final state = _state(sheet);
      expect(CheckStats.of(state, sheet: sheet).skill('stealth'), 7);
      expect(sheetSummary(state, sheet), contains('skills Stealth +7, '));
    });

    test('says when there is no gold or nothing carried', () {
      final sheet = _wizard(equipment: const [], spells: const []);
      final summary = sheetSummary(
        _state(sheet, {'inventory': <String>[], 'resources': {}}),
        sheet,
      );
      expect(summary, endsWith('; no gold; carries nothing'));
      expect(summary, isNot(contains('spells')));
      expect(summary, isNot(contains('spell slots')));
    });

    test('stays within its token budget, listing fewer items first', () {
      final items = [
        for (var i = 0; i < 60; i++) {'item': null, 'name': 'Trinket $i'},
      ];
      final sheet = _wizard(equipment: items);
      final summary = sheetSummary(_state(sheet), sheet);
      expect(
        estimateTokens(summary),
        lessThanOrEqualTo(sheetSummaryTokenBudget),
      );
      expect(summary, contains('spells Fire Bolt, Magic Missile;'));
      expect(summary, matches(RegExp(r'carries Trinket 0.* and \d+ more$')));
    });

    test('long names are cut whole, never past the budget', () {
      final sheet = _wizard();
      // One of the two lands the cut between an emoji's two halves.
      for (final name in ['😀' * 300, 'x${'😀' * 300}']) {
        final summary = sheetSummary(
          _state(sheet, {
            'inventory': [name],
          }),
          sheet,
        );
        expect(
          summary.length,
          lessThanOrEqualTo(sheetSummaryTokenBudget * charsPerToken),
        );
        expect(
          summary.length,
          greaterThan(sheetSummaryTokenBudget * charsPerToken - 2),
        );
        // An emoji that did not fit is left out whole.
        expect(summary.codeUnitAt(summary.length - 1) & 0xfc00, isNot(0xd800));
      }
    });
  });

  group('the mechanics block', () {
    final npc = MechanicalCharacter(
      characterId: 'n',
      name: 'Edrin',
      state: MechanicalState.validate(const {}),
    );

    test('puts the sheet on its own line and says what it is for', () {
      final sheet = _wizard();
      final state = _state(sheet);
      final player = MechanicalCharacter(
        characterId: 'u',
        name: 'Ari',
        state: state,
        identity: sheetIdentity(sheet),
        sheet: sheetSummary(state, sheet),
      );
      final text = mechanicsInstructions(player: player, npc: npc);
      expect(
        text,
        contains(
          '- Ari (the player character): level 3 elf wizard '
          '(Evoker); 20 of 20 hit points; no conditions\n'
          '  Sheet: AC 11; skills Arcana +5',
        ),
      );
      expect(text, endsWith('$sheetSummaryInstruction\n$inventoryInstruction'));
      expect(player.withState(state).sheet, player.sheet);
    });

    test('without a sheet is as it was', () {
      final text = mechanicsInstructions(
        player: MechanicalCharacter(
          characterId: 'u',
          name: 'Ari',
          state: MechanicalState.validate(const {}),
        ),
        npc: npc,
      );
      expect(text, isNot(contains('Sheet')));
      expect(text, isNot(contains(sheetSummaryInstruction)));
    });
  });

  group('a turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;
    late List<TurnPrompt> prompts;

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
      prompts = [];
    });

    Future<void> saveWizard({bool narrative = false}) async {
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {if (narrative) playStyleKey: PlayStyle.narrative},
      );
      final sheet = _wizard();
      await database.put('characters', _userId, {
        ...(await database.get('characters', _userId))!,
        'mechanical': _mechanical(sheet),
        'extensions': {characterSheetKey: sheet.json},
      });
    }

    Future<void> play(List<String> inputs) async {
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          // Only anthropic/ models get the marker cachedText looks for.
          model: 'anthropic/claude-haiku-5.5',
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(jsonEncode(_reply('You wait.'))),
              openRouterDone,
            ]);
          }),
        ),
      );
      for (final input in inputs) {
        await for (final event in provider.stream(
          TurnTrace('r'),
          campaignId: _campaignId,
          playerInput: input,
          turnId: 't${requests.length}',
        )) {
          if (event case TurnPromptSent(:final prompt)) prompts.add(prompt);
        }
      }
    }

    test(
      'the Last prompt view shows the sheet summary in this turn\'s part',
      () async {
        await saveWizard();
        await play(['look']);

        final sheet = _wizard();
        final line = '  Sheet: ${sheetSummary(_state(sheet), sheet)}';
        final system = LastPrompt.of(prompts.single).messages.first;
        final turn = system.layers.singleWhere(
          (layer) => layer.name == ContextAssembly.turnHeading,
        );
        expect(turn.content, contains(line));
        expect(turn.content, contains(sheetSummaryInstruction));
        for (final layer in system.layers) {
          if (layer.name != ContextAssembly.turnHeading) {
            expect(layer.content, isNot(contains('Sheet:')));
          }
        }
      },
    );

    test(
      'a slot spent changes the per-turn text, not the cached text',
      () async {
        await saveWizard();
        await play(['look']);
        // The story spends a level 1 slot: the campaign's own state.
        final sheet = _wizard();
        await EngineStateStore(database).saveMechanicalState(
          _campaignId,
          _userId,
          _state(sheet, {
            'resources_spent': {'spell_slots_1': 1},
          }),
        );
        await play(['cast magic missile']);

        final systems = [
          for (final body in requests) (body['messages'] as List).first,
        ];
        expect(cachedText(systems[1]), cachedText(systems[0]));
        expect(cachedText(systems[0]), isNot(contains('Sheet:')));
        expect(
          messageText(systems[0]),
          contains('spell slots left 4 of level 1, 2 of level 2'),
        );
        expect(
          messageText(systems[1]),
          contains('spell slots left 3 of level 1, 2 of level 2'),
        );
      },
    );

    test('a Narrative campaign has no sheet summary', () async {
      await saveWizard(narrative: true);
      await play(['look']);

      final system = messageText((requests.single['messages'] as List).first);
      expect(system, isNot(contains('Sheet:')));
      expect(system, isNot(contains(sheetSummaryInstruction)));
      expect(system, isNot(contains('AC 11')));
      expect(system, contains(narrativeInstructions));
    });
  });
}
