// Stabilising takes a check, and only a spell brings the dead back (#1126).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/play/death_note.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _env = EngineEnv();

MechanicalState _state(Map<String, Object?> json) =>
    MechanicalState.validate({'hit_points_maximum': 20, ...json}, _env);

final _dying = _state({
  'hit_points_current': 0,
  'conditions': ['unconscious'],
});

MechanicalState _dead({int? diedAt, int? turns}) => _state({
  'hit_points_current': 0,
  'conditions': ['unconscious', 'dead', 'poisoned'],
  'died_at': ?diedAt,
  'dead_turns': ?turns,
});

MechanicalState _cleric({
  int slots = 1,
  List<String> inventory = const ['Diamond'],
}) => _state({
  'hit_points_current': 20,
  'resources': {'spell_slots_3': slots, 'spell_slots_5': slots},
  'inventory': inventory,
});

FighterSheet _sheet({List<String> spells = const []}) => FighterSheet(
  sheet: srd.sheet(
    cls: 'cleric',
    subclass: 'life',
    level: 9,
    spells: [for (final key in spells) srd.spell(key)],
  ),
);

Map<String, dynamic> _change(String type, Map<String, Object?> more) => {
  'type': 'mechanical_change',
  'updates': {'character': 'player', 'change': type, ...more},
  'reason': 'The story says so.',
};

MechanicalResult _apply(
  Map<String, dynamic> proposal, {
  required MechanicalState player,
  MechanicalState? npc,
  FighterSheet? caster,
  String turnId = 't',
  int clock = 0,
}) => applyMechanicalProposals(
  Turn.validate({
    'campaign_id': 'c',
    'player_input': 'wait',
    'narration': 'Time passes.',
    'proposed_updates': [proposal],
  }),
  {
    MechanicalTarget.player: MechanicalCharacter(
      characterId: 'user-c',
      name: 'Ari',
      state: player,
    ),
    MechanicalTarget.npc: MechanicalCharacter(
      characterId: 'npc-c',
      name: 'Edrin',
      state: npc ?? _cleric(),
    ),
  },
  aid: Aid(
    turnId: turnId,
    clock: clock,
    sheets: {MechanicalTarget.npc: caster ?? _sheet()},
  ),
);

MechanicalState _player(MechanicalResult result) =>
    result.characters[MechanicalTarget.player]!.state;

void main() {
  group('stabilising', () {
    Map<String, dynamic> stable(String using) => _change('condition_added', {
      'condition': 'stable',
      'by': 'npc',
      'with': using,
    });

    test('takes a Medicine check, which can fail', () {
      final results = [
        for (var turn = 0; turn < 40; turn++)
          _apply(stable('medicine'), player: _dying, turnId: 'turn-$turn'),
      ];
      final passed = results.where(
        (result) => _player(result).conditions.contains('stable'),
      );
      expect(passed, isNotEmpty);
      expect(passed.length, lessThan(results.length));
      for (final result in results) {
        final line = result.outcomes.first.summary;
        expect(line, startsWith("Edrin's Medicine check: "));
        expect(
          line.contains('still dying'),
          !_player(result).conditions.contains('stable'),
        );
      }
    });

    test('takes none with Spare the Dying or a Healer\'s Kit', () {
      for (final result in [
        _apply(
          stable('spare the dying'),
          player: _dying,
          caster: _sheet(spells: ['spare-the-dying']),
        ),
        _apply(
          stable("healer's kit"),
          player: _dying,
          npc: _cleric(inventory: ["Healer's Kit"]),
        ),
      ]) {
        expect(_player(result).conditions, contains('stable'));
      }
    });

    test('reads a kit sent as healing as the attempt', () {
      final result = _apply(
        _change('healing', {'with': "healer's kit", 'by': 'Edrin'}),
        player: _dying,
        npc: _cleric(inventory: ["Healer's Kit"]),
      );
      expect(_player(result).conditions, contains('stable'));
      expect(_player(result).hitPointsCurrent, 0);
    });

    test('is refused with what the helper does not have', () {
      for (final using in ['spare the dying', "healer's kit"]) {
        final result = _apply(stable(using), player: _dying);
        expect(_player(result).conditions, isNot(contains('stable')));
        expect(result.rejected, hasLength(1));
      }
    });
  });

  group('revival', () {
    Map<String, dynamic> cast(String spell) =>
        _change('healing', {'with': spell, 'by': 'Edrin'});

    test('by Revivify spends the slot and the diamond: 1 hit point', () {
      final result = _apply(
        cast('Revivify'),
        player: _dead(diedAt: 100, turns: 2),
        caster: _sheet(spells: ['revivify']),
        clock: 100,
      );
      final ari = _player(result);
      expect(ari.hitPointsCurrent, 1);
      expect(ari.conditions, ['poisoned']);
      expect((ari.diedAt, ari.deadTurns), (null, null));
      final edrin = result.characters[MechanicalTarget.npc]!.state;
      expect(edrin.inventory, isEmpty);
      expect(edrin.remainingResources['spell_slots_3'], 0);
    });

    test('by Raise Dead also ends poison, days later', () {
      final result = _apply(
        cast('Raise Dead'),
        player: _dead(diedAt: 100, turns: 11),
        caster: _sheet(spells: ['raise-dead']),
        clock: 100 + 3 * 24 * 60,
      );
      expect(_player(result).conditions, isEmpty);
      expect(_player(result).hitPointsCurrent, 1);
      expect(result.characters['player']!.state.revivalPenalty, 4);
    });

    test('is refused too late, or without the spell, slot or diamond', () {
      final dead = _dead(diedAt: 100, turns: 2);
      final revivify = _sheet(spells: ['revivify']);
      for (final result in [
        _apply(cast('Revivify'), player: dead, caster: revivify, clock: 101),
        _apply(
          cast('Revivify'),
          player: _dead(diedAt: 100, turns: 10),
          caster: revivify,
          clock: 100,
        ),
        _apply(
          cast('Raise Dead'),
          player: dead,
          caster: _sheet(spells: ['raise-dead']),
          clock: 100 + 11 * 24 * 60,
        ),
        _apply(cast('Revivify'), player: dead, clock: 100),
        _apply(
          cast('Revivify'),
          player: dead,
          npc: _cleric(slots: 0),
          caster: revivify,
          clock: 100,
        ),
        _apply(
          cast('Revivify'),
          player: dead,
          npc: _cleric(inventory: []),
          caster: revivify,
          clock: 100,
        ),
      ]) {
        expect(_player(result).conditions, contains('dead'));
        expect(result.rejected, hasLength(1));
      }
    });

    test('other healing still does nothing for the dead', () {
      final result = _apply(
        _change('healing', {'with': 'Cure Wounds', 'by': 'npc'}),
        player: _dead(),
      );
      expect(_player(result).conditions, contains('dead'));
    });
  });

  test(
    'after death the menu offers Revivify, and it brings them back',
    () async {
      final database = MemoryDatabase();
      final state = EngineStateStore(database);
      await saveCampaignRows(database, 'c');
      final card = (await database.get('characters', 'npc-c'))!;
      await database.put('characters', 'npc-c', {
        ...card,
        'extensions': {
          ...card['extensions'] as Map,
          characterSheetKey: srd
              .sheet(
                cls: 'cleric',
                subclass: 'life',
                level: 9,
                spells: [srd.spell('revivify')],
              )
              .json,
        },
      });
      await state.saveMechanicalState('c', 'user-c', _dead());
      await state.saveMechanicalState('c', 'npc-c', _cleric());
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            await body.drain<void>();
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': 'Ari gasps.', 'proposals': []}),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );

      final menu = (await provider.loadUses('c'))!;
      expect(menu.dead, isTrue);
      final revival = menu.revivals.single;
      expect((revival.source, revival.by), ('Revivify', 'Edrin'));

      provider.chooseUse('turn-1', revival);
      await provider
          .stream(
            TurnTrace('r'),
            campaignId: 'c',
            playerInput: 'Edrin casts Revivify over Ari.',
            turnId: 'turn-1',
          )
          .drain<void>();

      final ari = (await state.mechanicalState('c', 'user-c'))!;
      expect(ari.hitPointsCurrent, 1);
      expect(ari.conditions, isNot(contains('dead')));
    },
  );

  testWidgets('the death note offers undo, revival and carrying on', (
    tester,
  ) async {
    final chosen = <String>[];
    Widget note(List<ItemUse> revivals) => MaterialApp(
      home: Scaffold(
        body: DeathNote(
          name: 'Ari',
          revivals: revivals,
          busy: false,
          onUndo: () => chosen.add('undo'),
          onRevive: (use) => chosen.add(use.source),
          onCarryOn: () => chosen.add('carry on'),
        ),
      ),
    );
    await tester.pumpWidget(
      note(const [ItemUse('Revivify', ItemUse.self, 'Edrin')]),
    );
    await tester.tap(find.byKey(const Key('death-undo')));
    await tester.tap(find.text('Edrin: Revivify'));
    await tester.tap(find.byKey(const Key('death-carry-on')));
    expect(chosen, ['undo', 'Revivify', 'carry on']);

    await tester.pumpWidget(note(const []));
    expect(find.textContaining('Nobody with you'), findsOneWidget);
  });
}
