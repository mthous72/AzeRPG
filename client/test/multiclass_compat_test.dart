// Multiclass sheets next to the data players already have (#875, ADR-021):
// a one-class sheet is written exactly as before the epic, a campaign made
// before it plays on, a multiclass sheet travels in a bundle, a campaign's
// copy of a character keeps the story's values when a class is added, and an
// imported card's extension data is never read as a sheet.
//
// The golden cases for the numbers are in fixtures/multiclass, worked by hand
// from the SRD 5.2.1 tables (#871).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'campaign_portability_test.dart' show seedCampaign;
import 'engine/multiclass_sheet_test.dart' show e, multi;
import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/png_fixtures.dart';
import 'support/sse.dart';

/// The keys a sheet had before multiclassing (ADR-012). An old build reads
/// these and nothing else.
const _preEpicSheetKeys = {
  'schema_version',
  'ruleset',
  'class',
  'subclass',
  'level',
  'species',
  'species_detail',
  'background',
  'ability_method',
  'base_scores',
  'rolled_sets',
  'background_bonuses',
  'improvements',
  'skill_proficiencies',
  'saving_throw_proficiencies',
  'class_equipment',
  'background_equipment',
  'equipment',
  'gold',
  'spells',
  'other_proficiencies',
  'overrides',
  'override_history',
};

String _canonical(Object? value) => jsonEncode(value);

void main() {
  final rules = loadSrdRules();

  MechanicalState stateOf(CharacterSheet s, [Map<String, dynamic>? existing]) =>
      MechanicalState.validate(
        sheetMechanical(deriveSheet(s, rules), existing ?? const {}),
      );

  group('a one-class sheet from before the epic', () {
    final fixture = jsonDecode(
      File('../fixtures/multiclass/one_class_sheet.json').readAsStringSync(),
    ) as Map<String, dynamic>;

    test('uses only the keys it always had, in its one-class form', () {
      expect(fixture.keys.toSet(), _preEpicSheetKeys);
      expect(fixture['schema_version'], 1);
      expect(fixture['class'], 'wizard');
      expect(fixture['level'], 3);
    });

    test('loads and saves with identical JSON', () {
      final sheet = CharacterSheet.validate(fixture);
      expect(sheet.isMulticlass, isFalse);
      expect(_canonical(sheet.toJson()), _canonical(fixture));
      // Reading it again from what was saved changes nothing.
      final again = CharacterSheet.validate(sheet.toJson());
      expect(_canonical(again.toJson()), _canonical(fixture));
    });

    test('a card keeps it and reads it back', () {
      final sheet = characterSheetOf({
        'extensions': {characterSheetKey: fixture},
      });
      expect(sheet, isNotNull);
      expect(_canonical(sheet!.toJson()), _canonical(fixture));
    });

    test('derives the numbers it did, with one hit-dice pool', () {
      final sheet = CharacterSheet.validate(fixture);
      final state = stateOf(sheet);
      expect(state.level, 3);
      expect(state.hitDice, '3d6');
      expect(state.json['hit_dice_spent'], anyOf(isNull, 0));
      expect(
        state.resources.keys.where((k) => k.startsWith('hit_dice_')),
        isEmpty,
      );
      expect(state.resources.keys, contains('spell_slots_1'));
      expect(state.resources.keys, isNot(contains('pact_slots_1')));
    });

    test('a Warlock keeps writing spell_slots, not pact_slots', () {
      final warlock = CharacterSheet.validate(
        sheetJson(cls: 'warlock', subclass: 'fiend', level: 3),
      );
      final state = stateOf(warlock);
      expect(state.resources.keys, contains('spell_slots_2'));
      expect(
        state.resources.keys.where((k) => k.startsWith('pact_slots_')),
        isEmpty,
      );
      expect(warlock.toJson().keys.toSet(), _preEpicSheetKeys);
    });

    test('a sheet that goes back to one class is written as one again', () {
      final sheet = CharacterSheet.validate(fixture);
      final two = sheet.withClasses([
        e('wizard', 3, 'evoker'),
        e('fighter', 1),
      ]);
      expect(two.json['schema_version'], 2);
      expect(two.json.containsKey('class'), isFalse);
      final back = two.withClasses([e('wizard', 3, 'evoker')]);
      expect(_canonical(back.toJson()), _canonical(fixture));
    });
  });

  group('a multiclass sheet on a build that cannot read it', () {
    test('is not a sheet there, and the card keeps it as data', () {
      final two = multi([e('fighter', 3, 'champion'), e('wizard', 2)]);
      // The list form repeats neither `class` nor `level` at the top, so an
      // old build, which reads those two, does not derive from a made-up
      // class (ADR-021 point 1). It sees a sheet that does not validate.
      expect(two.json.containsKey('class'), isFalse);
      expect(two.json.containsKey('level'), isFalse);
      expect(two.json['schema_version'], 2);
      final old = {...two.json}..remove('classes');
      expect(() => CharacterSheet.validate(old), throwsA(anything));
    });

    test('the numbers last written to the card are still there', () {
      final one = CharacterSheet.validate(
        sheetJson(cls: 'fighter', subclass: 'champion', level: 3),
      );
      final before = stateOf(one);
      final two = one.withClasses([
        e('fighter', 3, 'champion'),
        e('wizard', 2),
      ]);
      // An old build never re-derives: what the card holds stays as it was.
      expect(before.level, 3);
      expect(before.hitDice, '3d10');
      expect(stateOf(two, before.json).level, 5);
    });
  });

  group('a campaign copy takes a class (ADR-016)', () {
    test('keeps what the story tracked and takes the new numbers', () {
      final fighter = CharacterSheet.validate(
        sheetJson(cls: 'fighter', subclass: 'champion', level: 3),
      );
      final cardBefore = stateOf(fighter);
      final story = MechanicalState.validate({
        ...cardBefore.json,
        'hit_points_current': 9,
        'conditions': ['poisoned'],
        'resources_spent': {'second-wind': 1},
        'experience_points': 900,
      });

      final two = fighter.withClasses([
        e('fighter', 3, 'champion'),
        e('wizard', 2),
      ]);
      final cardAfter = stateOf(two, cardBefore.json);
      final played = campaignMechanicalState(card: cardAfter, story: story);

      // New: the level, the dice of both sizes and the slots.
      expect(played.level, 5);
      expect(played.hitDice, '3d10+2d6');
      expect(played.resources['hit_dice_d10'], 3);
      expect(played.resources['hit_dice_d6'], 2);
      expect(played.resources['spell_slots_1'], 3);
      expect(
        played.hitPointsMaximum,
        greaterThan(cardBefore.hitPointsMaximum!),
      );
      // Kept: hit points, conditions, what was spent, experience.
      expect(played.hitPointsCurrent, 9);
      expect(played.conditions, ['poisoned']);
      expect(played.resourcesSpent['second-wind'], 1);
      expect(played.json['experience_points'], 900);
    });

    test('hit dice spent before the class was added stay spent', () {
      final fighter = CharacterSheet.validate(
        sheetJson(cls: 'fighter', subclass: 'champion', level: 3),
      );
      final cardBefore = stateOf(fighter);
      final story = MechanicalState.validate({
        ...cardBefore.json,
        'hit_dice_spent': 2,
      });
      final two = fighter.withClasses([
        e('fighter', 3, 'champion'),
        e('wizard', 2),
      ]);
      final played = campaignMechanicalState(
        card: stateOf(two, cardBefore.json),
        story: story,
      );
      // The two spent dice were d10s: the Fighter's. One d10 is left.
      expect(played.hitDiceRemainingBySize, {10: 1, 6: 2});
    });

    test('a class that adds no new die size changes no count', () {
      final fighter = CharacterSheet.validate(
        sheetJson(cls: 'fighter', subclass: 'champion', level: 3),
      );
      final cardBefore = stateOf(fighter);
      final story = MechanicalState.validate({
        ...cardBefore.json,
        'hit_dice_spent': 2,
      });
      // Paladin is a d10 class too.
      final two = fighter.withClasses([
        e('fighter', 3, 'champion'),
        e('paladin', 2),
      ]);
      final played = campaignMechanicalState(
        card: stateOf(two, cardBefore.json),
        story: story,
      );
      expect(played.hitDice, '5d10');
      expect(played.hitDiceRemainingBySize, {10: 3});
    });

    test(
      'the next turn names every class and keeps the story hit points',
      () async {
        final db = MemoryDatabase();
        await saveCampaignRows(db, 'c');
        final requests = <Map<String, dynamic>>[];
        final provider = DirectTurnProvider(
          store: LocalTurnStore(db, recapLabel: 'Recap'),
          sx5: Sx5Loader(sourceUrl: ''),
          openRouter: OpenRouterClient(
            keyStore: FakeKeyStore(key: 'sk-test'),
            httpClient: MockClient.streaming((request, body) async {
              requests.add(
                jsonDecode(await utf8.decoder.bind(body).join())
                    as Map<String, dynamic>,
              );
              return sseResponse([
                openRouterDelta(
                  jsonEncode({'narration': 'You wait.', 'proposals': []}),
                ),
                openRouterDone,
              ]);
            }),
          ),
        );
        final cards = CampaignCards(db);
        Future<void> play(String turn) async {
          await for (final _ in provider.stream(
            TurnTrace('r'),
            campaignId: 'c',
            playerInput: 'wait',
            turnId: turn,
          )) {}
        }

        // Before the epic: a one-class card, and a story that hurt it.
        final one = CharacterSheet.validate(
          sheetJson(cls: 'fighter', subclass: 'champion', level: 3),
        );
        final card = await cards.editable('c', 'user-c');
        await cards.save('c', 'user-c', {
          ...card,
          'extensions': {characterSheetKey: one.toJson()},
          'mechanical': stateOf(one).json,
        }, expectedRole: 'user');
        await EngineStateStore(db).saveMechanicalState(
          'c',
          'user-c',
          MechanicalState.validate({
            ...stateOf(one).json,
            'hit_points_current': 7,
          }),
        );
        await play('t1');
        expect(
          messageText((requests.last['messages'] as List).first),
          contains('level 3 human fighter (Champion); 7 of '),
        );

        // The player adds a class in the campaign; the next turn sees it.
        final two = one.withClasses([
          e('fighter', 3, 'champion'),
          e('wizard', 2),
        ]);
        final edited = await cards.editable('c', 'user-c');
        await cards.save('c', 'user-c', {
          ...edited,
          'extensions': {characterSheetKey: two.toJson()},
          'mechanical': stateOf(
            two,
            edited['mechanical'] as Map<String, dynamic>,
          ).json,
        }, expectedRole: 'user');
        await play('t2');
        final system = messageText((requests.last['messages'] as List).first);
        expect(
          system,
          contains('level 5 human fighter 3 (Champion) / wizard 2'),
        );
        expect(system, contains('7 of '));
      },
    );
  });

  group('a bundle', () {
    Future<Map<String, dynamic>> roundTrip(Map<String, dynamic> pc) async {
      final from = MemoryDatabase();
      await seedCampaign(from, 'c1');
      await from.put('characters', 'c1-pc', pc);
      final bytes = await CampaignPorter(from).export(['c1']);
      final to = MemoryDatabase();
      final porter = CampaignPorter(to);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
      final rows = await to.list('characters');
      return rows.firstWhere((r) => r['role'] == 'user');
    }

    Map<String, dynamic> card(CharacterSheet s) => {
      'id': 'c1-pc',
      'name': 'Mara',
      'role': 'user',
      'description': 'Mara of the marsh',
      'extensions': {characterSheetKey: s.toJson()},
      'mechanical': stateOf(s).json,
    };

    test('with a multiclass sheet imports it unchanged', () async {
      final two = multi([e('fighter', 3, 'champion'), e('wizard', 2)]);
      final imported = await roundTrip(card(two));
      final sheet = characterSheetOf(imported);
      expect(sheet, isNotNull);
      expect(sheet!.isMulticlass, isTrue);
      expect(_canonical(sheet.toJson()), _canonical(two.toJson()));
      expect(imported['mechanical']['hit_dice'], '3d10+2d6');
    });

    test(
      'with a one-class sheet carries the form an earlier build reads',
      () async {
        final one = CharacterSheet.validate(
          sheetJson(cls: 'wizard', subclass: 'evoker', level: 3),
        );
        final bytes = await _exportOf(card(one));
        final document = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
        // A plain campaign is written in the oldest format that holds it, so
        // an earlier build opens the file, and the sheet inside is the one it
        // always read. A multiclass sheet adds no bundle format.
        expect(
          document['format_version'],
          CampaignBundle.campaignsFormatVersion,
        );
        final text = utf8.decode(bytes);
        expect(text, contains('"schema_version":1'));
        expect(text, isNot(contains('"classes"')));
        expect(text, isNot(contains('last_levelled_class')));
        expect(one.toJson().keys.toSet(), _preEpicSheetKeys);
      },
    );
  });

  group('an imported card', () {
    test(
      'with extension data shaped like a multiclass sheet is not a sheet',
      () {
        final two = multi([e('fighter', 3, 'champion'), e('wizard', 2)]);
        final parser = LocalCardParser(clock: () => DateTime.utc(2026, 12, 17));
        final card = parser.parseJson(
          jsonEncode(
            charaCardV2(
              data: {
                'extensions': {characterSheetKey: two.toJson()},
              },
            ),
          ),
          sourceName: 'mara.json',
        );
        final character = card['character'] as Map<String, dynamic>;
        // The card's own extensions land under extensions.extensions, so they
        // are never read as the app's sheet (ADR-012 point 7).
        expect(characterSheetOf(character), isNull);
        final inner = (character['extensions'] as Map)['extensions'] as Map;
        expect(inner[characterSheetKey], isNotNull);
      },
    );
  });
}

Future<List<int>> _exportOf(Map<String, dynamic> pc) async {
  final db = MemoryDatabase();
  await seedCampaign(db, 'c1');
  await db.put('characters', 'c1-pc', pc);
  return CampaignPorter(db).export(['c1']);
}
