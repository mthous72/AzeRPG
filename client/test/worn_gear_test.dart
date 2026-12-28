// Gear put on and taken off in play: the story's change is kept with the
// character's state, and armor class, Stealth, the prompt and the Characters
// view read it. The sheet is never edited, and Undo puts things back.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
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

import 'engine/srd_support.dart' as srd;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _campaign = 'c';
const _user = 'user-c';

/// A fighter with DEX 13 in chain mail with a shield: armor class 18.
Map<String, dynamic> _fighter({
  Map<String, int> overrides = const {},
  bool mail = true,
}) => srd.sheetJson(
  equipment: [
    srd.item('chain-mail', 'Chain Mail', equipped: mail),
    srd.item('shield', 'Shield', equipped: true),
    srd.item('longsword', 'Longsword', equipped: true),
    srd.item('leather-armor', 'Leather Armor'),
    srd.item('dagger', 'Dagger', quantity: 2),
  ],
  gold: 5,
  overrides: overrides,
);

CharacterSheet _sheet([Map<String, dynamic>? json]) =>
    CharacterSheet.validate(json ?? _fighter());

MechanicalState _stateOf(CharacterSheet sheet) => MechanicalState.validate(
  sheetMechanical(deriveSheet(sheet, srd.loadSrdRules()), const {}),
);

int? _armorClass(CharacterSheet sheet, MechanicalState state) {
  final rules = srd.loadSrdRules();
  return deriveSheet(wornSheet(sheet, state, rules: rules), rules).armorClass;
}

Map<String, dynamic> _change(
  String type, {
  String? item,
  Map<String, dynamic> more = const {},
}) => {
  'type': 'mechanical_change',
  'updates': {'character': 'player', 'change': type, 'item': ?item, ...more},
  'reason': 'The story says so.',
};

MechanicalResult _apply(
  List<Map<String, dynamic>> proposals, {
  MechanicalState? state,
  bool hasSheet = true,
}) {
  final sheet = _sheet();
  final now = state ?? _stateOf(sheet);
  final worn = wornSheet(sheet, now, rules: srd.loadSrdRules());
  return applyMechanicalProposals(
    Turn.validate({
      'id': 'turn-1',
      'campaign_id': _campaign,
      'player_input': 'act',
      'narration': 'Time passes.',
      'proposed_updates': proposals,
    }),
    {
      MechanicalTarget.player: MechanicalCharacter(
        characterId: _user,
        name: 'Ari',
        state: now,
        sheet: hasSheet ? sheetSummary(now, worn) : null,
        equipped: hasSheet ? equippedIn(worn) : const {},
      ),
    },
  );
}

MechanicalState _after(MechanicalResult result) =>
    result.characters[MechanicalTarget.player]!.state;

void main() {
  group('what is worn', () {
    test('a story that changed nothing leaves the sheet as it is', () {
      final sheet = _sheet();
      final state = _stateOf(sheet);
      expect(wornSheet(sheet, state), same(sheet));
      expect(state.json.containsKey('gear_worn'), isFalse);
      expect(_armorClass(sheet, state), 18);
    });

    test('mail off: armor class 13, no disadvantage on Stealth', () {
      final sheet = _sheet();
      final state = withGear(_stateOf(sheet), 'Chain Mail', worn: false);
      final worn = wornSheet(sheet, state, rules: srd.loadSrdRules());

      expect(_armorClass(sheet, state), 13);
      expect(CheckStats.of(state, sheet: sheet).stealthArmor, 'Chain Mail');
      expect(CheckStats.of(state, sheet: worn).stealthArmor, isNull);
      // On again.
      expect(_armorClass(sheet, withGear(state, 'chain mail', worn: true)), 18);
    });

    test('shield set down: armor class 16', () {
      final sheet = _sheet();
      final state = withGear(_stateOf(sheet), 'Shield', worn: false);
      expect(_armorClass(sheet, state), 16);
    });

    test('other armor put on takes the place of the mail', () {
      final sheet = _sheet();
      final state = withGear(_stateOf(sheet), 'Leather Armor', worn: true);
      final worn = wornSheet(sheet, state, rules: srd.loadSrdRules());

      expect(equippedIn(worn), {'leather armor', 'shield', 'longsword'});
      expect(_armorClass(sheet, state), 14);
    });

    test('armor found in the story counts once it is put on', () {
      final sheet = _sheet(_fighter(mail: false));
      final state = withGear(
        addItem(_stateOf(sheet), 'Plate Armor', 1),
        'Plate Armor',
        worn: true,
      );
      expect(_armorClass(sheet, state), 20);
      // Gone from the pack, it is not worn.
      expect(_armorClass(sheet, removeItem(state, 'Plate Armor', 1)), 13);
    });

    test('an armor class set by hand moves by what the change is worth', () {
      final sheet = _sheet(_fighter(overrides: const {'armor_class': 21}));
      final state = _stateOf(sheet);
      expect(_armorClass(sheet, state), 21);
      expect(_armorClass(sheet, withGear(state, 'Shield', worn: false)), 19);
    });

    test('a sheet edit reaches play and what the story took off is kept', () {
      final sheet = _sheet();
      final story = withGear(_stateOf(sheet), 'Chain Mail', worn: false);
      final state = campaignMechanicalState(
        card: _stateOf(sheet),
        story: story,
      );
      expect(state.gearWorn, {'chain mail': false});
    });
  });

  group('the story', () {
    test('takes mail off and puts it on, and says so', () {
      final off = _apply([_change(itemUnequippedChange, item: 'chain mail')]);
      expect(off.rejected, isEmpty);
      expect(
        off.outcomes.single.summary,
        'Ari no longer has Chain Mail equipped.',
      );
      expect(_after(off).inventory, contains('Chain Mail'));

      final on = _apply([
        _change(itemEquippedChange, item: 'Chain Mail'),
      ], state: _after(off));
      expect(on.outcomes.single.summary, 'Ari now has Chain Mail equipped.');
      expect(_armorClass(_sheet(), _after(on)), 18);
    });

    test('saying again what is so changes nothing and shows nothing', () {
      final result = _apply([
        _change(itemEquippedChange, item: 'Chain Mail'),
        _change(itemUnequippedChange, item: 'Dagger'),
      ]);
      expect(result.outcomes, isEmpty);
      expect(result.changed, isEmpty);
      expect(result.rejected, isEmpty);
    });

    test('an amount or a coin on it is let go', () {
      final result = _apply([
        _change(
          itemUnequippedChange,
          item: 'Shield',
          more: {'amount': 1, 'coin': 'gold'},
        ),
      ]);
      expect(result.rejected, isEmpty);
      expect(_after(result).gearWorn, {'shield': false});
    });

    test('an item not carried, or a character with no sheet, is refused', () {
      final missing = _apply([_change(itemEquippedChange, item: 'Halberd')]);
      expect(missing.rejected, hasLength(1));
      expect(missing.changed, isEmpty);

      final none = _apply([
        _change(itemUnequippedChange, item: 'Shield'),
      ], hasSheet: false);
      expect(none.rejected.single.problem, 'the character has no sheet');
    });

    test('found and put on in one reply', () {
      final result = _apply([
        _change(itemGainedChange, item: 'Plate Armor'),
        _change(itemEquippedChange, item: 'Plate Armor'),
      ]);
      expect(result.rejected, isEmpty);
      expect(_armorClass(_sheet(), _after(result)), 20);
    });

    test('what is lost is not worn, nor when it is found again', () {
      final lost = _apply([_change(itemLostChange, item: 'Shield')]);
      expect(_armorClass(_sheet(), _after(lost)), 16);
      final back = _apply([
        _change(itemGainedChange, item: 'Shield'),
      ], state: _after(lost));
      expect(_armorClass(_sheet(), _after(back)), 16);
    });
  });

  group('in play', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    String reply(String narration, [List<Object?> proposals = const []]) =>
        jsonEncode({'narration': narration, 'proposals': proposals});

    final sneak = jsonEncode({
      'check': {
        'kind': 'skill',
        'ability': 'dexterity',
        'skill': 'stealth',
        'difficulty': 'moderate',
        'advantage': 'normal',
        'reason': 'The guard is listening.',
      },
    });

    DirectTurnProvider direct(List<String> replies, {bool checks = false}) {
      var next = 0;
      return DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: checks,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<List<String>> play(TurnProvider provider, String id) async => [
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: _campaign,
        playerInput: 'act',
        turnId: id,
      ))
        if (event case TurnStateOutcome(:final summary)) summary,
    ];

    String system(int request) =>
        messageText((requests[request]['messages'] as List).first);

    Future<PlayCharacter> ari() async => (await CampaignCharactersService(
      database,
      rules: () async => srd.loadSrdRules(),
    ).load(_campaign)).characters.first;

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      database = MemoryDatabase();
      requests = [];
      await saveCampaignRows(database, _campaign);
      final row = (await database.get('characters', _user))!;
      final sheet = _sheet();
      await database.put('characters', _user, {
        ...row,
        'mechanical': _stateOf(sheet).json,
        'extensions': {characterSheetKey: _fighter()},
      });
    });

    test('mail off, then Stealth rolls without its disadvantage, and Undo '
        'puts it back on', () async {
      await play(
        direct([
          reply('Ari shrugs off the mail.', [
            _change(itemUnequippedChange, item: 'Chain Mail'),
          ]),
        ]),
        't1',
      );
      expect(system(0), contains('AC 18; '));
      expect(system(0), contains('equipped Chain Mail, Shield, Longsword;'));
      final provider = direct([sneak, reply('Ari slips by.')], checks: true);
      requests.clear();

      final off = await play(provider, 't2');

      expect(off.first, startsWith('Dexterity (Stealth) check: d20 '));
      expect(system(1), contains('AC 13; '));
      expect(system(1), contains('equipped Shield, Longsword; carries Chain'));
      final row = (await database.get('characters', _user))!;
      expect(row['extensions'], {characterSheetKey: _fighter()});

      await provider.undoLastTurn(_campaign);
      await provider.undoLastTurn(_campaign);
      final on = await play(
        direct([sneak, reply('Ari clanks by.')], checks: true),
        't3',
      );
      expect(
        on.first,
        startsWith('Dexterity (Stealth) check with disadvantage (Chain Mail)'),
      );
    });

    test('the rules check reads it from the action: it counts for that '
        'action\'s own check, and is shown, told and kept', () async {
      final provider = direct([
        jsonEncode({
          'check': (jsonDecode(sneak) as Map)['check'],
          'gear': [
            {'name': 'Ari', 'item': 'mail', 'on': false},
            // As it is already, not carried, not here, and unreadable.
            {'name': 'Ari', 'item': 'Shield', 'on': true},
            {'name': 'Ari', 'item': 'Halberd', 'on': true},
            {'name': 'Nobody', 'item': 'Shield', 'on': false},
            {'name': 'Ari', 'item': 'Shield', 'on': 'no'},
          ],
        }),
        reply('Ari sheds the mail and slips by.', [
          // Reported again by the story: nothing more happens.
          _change(itemUnequippedChange, item: 'Chain Mail'),
        ]),
        jsonEncode({'check': null, 'gear': <Object>[]}),
        reply('Ari waits.'),
      ], checks: true);

      final shown = await play(provider, 't1');

      expect(shown.first, 'Ari no longer has Chain Mail equipped.');
      expect(shown[1], startsWith('Dexterity (Stealth) check: d20 '));
      expect(shown.where((line) => line.contains('Chain Mail')), hasLength(1));
      expect(
        system(0),
        contains(
          'Ari has equipped: Chain Mail, Shield, Longsword. '
          'Also carries: Leather Armor, Dagger.',
        ),
      );
      expect(
        system(1),
        contains('[gear]\nAri no longer has Chain Mail equipped.\n'),
      );
      expect(system(1), contains('AC 13; '));

      await play(provider, 't2');
      expect(
        system(2),
        contains('Ari has equipped: Shield, Longsword. Also carries: Chain'),
      );
      expect(system(3), isNot(contains('[gear]\n')));
      expect(system(3), contains('AC 13; '));

      await provider.undoLastTurn(_campaign);
      await provider.undoLastTurn(_campaign);
      expect((await ari()).story?.gearWorn ?? const {}, isEmpty);
    });

    test('a character with no sheet is not asked about', () async {
      final row = (await database.get('characters', _user))!;
      await database.put('characters', _user, {...row, 'extensions': null});
      await play(direct([sneak, reply('Ari slips by.')], checks: true), 't1');
      expect(system(0), isNot(contains('"gear"')));
    });

    test('the Characters view shows what is worn now', () async {
      await play(
        direct([
          reply('Ari sheds the mail.', [
            _change(itemUnequippedChange, item: 'Chain Mail'),
          ]),
        ]),
        't1',
      );

      final view = playSheetOf(await ari(), rules: srd.loadSrdRules());

      expect(view.section('vitals')!.lines, contains('Armor class 13'));
      final equipment = view.section('equipment')!.lines;
      expect(equipment, contains('Chain Mail'));
      expect(equipment, contains('Shield (equipped)'));
    });

    test('what the player equips by hand goes over the story', () async {
      await EngineStateStore(database).saveMechanicalState(
        _campaign,
        _user,
        withGear(
          withGear(_stateOf(_sheet()), 'Leather Armor', worn: true),
          'Shield',
          worn: false,
        ),
      );
      final row = (await database.get('characters', _user))!;

      // Mail off by hand: the shield is left as the story has it.
      await CampaignCards(database).save(_campaign, _user, {
        ...row,
        'extensions': {characterSheetKey: _fighter(mail: false)},
      }, expectedRole: 'user');
      expect((await ari()).story!.gearWorn, {
        'leather armor': true,
        'shield': false,
      });

      final edited = _fighter(mail: false);
      (edited['equipment'] as List)[1] = srd.item('shield', 'Shield');
      await CampaignCards(database).save(_campaign, _user, {
        ...row,
        'extensions': {characterSheetKey: edited},
      }, expectedRole: 'user');
      expect((await ari()).story!.gearWorn, {'leather armor': true});
    });
  });
}
