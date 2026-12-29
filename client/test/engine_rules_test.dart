// Engine rules (#670, part 2): a D&D 5e campaign's settings for the rules
// the engine computes for a check itself (#571): conditions, armor,
// exhaustion and the model's call for advantage, and a change to every
// target number. Each defaults to the 5e rule, and the defaults play
// exactly as before. A check made under a changed rule says so. They are
// set when creating a campaign or during play (D&D 5e only), travel in
// exports, and are put back by Undo and restores.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/engine_rules_editor.dart';
import 'package:azerpg_client/screens/widgets/house_rules_field.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/house_rules_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;
import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';
import 'support/play_settings.dart';

const campaignId = 'c';
const userId = 'user-c';

const noArmor = EngineRules(armorStealthDisadvantage: false);

/// A model reply that asks for a check.
String asks({
  String kind = 'skill',
  Object? skill = 'Stealth',
  String difficulty = 'moderate',
  String? advantage,
}) => jsonEncode({
  'check': {
    'kind': kind,
    'ability': 'dexterity',
    'skill': skill,
    'difficulty': difficulty,
    'reason': 'The guard is watching.',
    'advantage': ?advantage,
  },
});

CheckDecision decide(String reply) => parseCheckDecision(reply).decision!;

CheckStats withConditions(List<String> conditions) =>
    CheckStats.of(MechanicalState.validate({'conditions': conditions}));

/// A level 1 fighter's numbers, wearing plate armor.
CheckStats inPlate() {
  final rules = srd.loadSrdRules();
  return CheckStats.of(
    MechanicalState.validate(const {}),
    sheet: CharacterSheet.validate(
      srd.sheetJson(
        equipment: [
          {
            'item': 'plate-armor',
            'name': rules.item('plate-armor')!.name,
            'equipped': true,
          },
        ],
      ),
    ),
  );
}

/// [decision]'s check under [rules], rolled with seed 4, as the player is
/// shown it.
String shown(
  CheckDecision decision, {
  CheckStats stats = CheckStats.none,
  EngineRules rules = EngineRules.standard,
}) {
  final request = checkRequest(decision, stats: stats, rules: rules, seed: 4);
  return describeCheck(
    const NarrativeCheckEngine().resolve(request),
    advantage: checkAdvantageOf(decision, stats: stats, rules: rules),
  );
}

void main() {
  group('the settings', () {
    test('default to the 5e rules, stored as nothing', () {
      const rules = EngineRules.standard;
      expect(rules.conditionDisadvantage, isTrue);
      expect(rules.armorStealthDisadvantage, isTrue);
      expect(rules.exhaustionPenalty, isTrue);
      expect(rules.situationalAdvantage, isTrue);
      expect(rules.dcAdjustment, 0);
      expect(rules.isStandard, isTrue);
      expect(rules.toJson(), isEmpty);
      expect(EngineRules.fromJson(null), rules);
      expect(EngineRules.fromJson(const {}), rules);
      expect(campaignEngineRules(null), rules);
    });

    test('keep only what differs, and read back', () {
      const rules = EngineRules(
        conditionDisadvantage: false,
        armorStealthDisadvantage: false,
        exhaustionPenalty: false,
        situationalAdvantage: false,
        dcAdjustment: -3,
      );
      expect(rules.toJson(), {
        'condition_disadvantage': false,
        'armor_stealth_disadvantage': false,
        'exhaustion_penalty': false,
        'situational_advantage': false,
        'dc_adjustment': -3,
      });
      expect(EngineRules.fromJson(rules.toJson()), rules);
      expect(noArmor.toJson(), {'armor_stealth_disadvantage': false});
    });

    test('ignore unknown keys and bad values, and clamp the difficulty', () {
      expect(
        EngineRules.fromJson({
          'armor_stealth_disadvantage': false,
          'exhaustion_penalty': 'no',
          'death_saves': false,
          'dc_adjustment': 40,
        }),
        const EngineRules(armorStealthDisadvantage: false, dcAdjustment: 5),
      );
      expect(
        EngineRules.fromJson({'dc_adjustment': -9}).dcAdjustment,
        minDcAdjustment,
      );
      expect(EngineRules.fromJson({'dc_adjustment': 2.4}).dcAdjustment, 2);
      expect(EngineRules.fromJson({'dc_adjustment': '3'}).dcAdjustment, 0);
      expect(
        EngineRules.fromJson({'dc_adjustment': double.nan}).dcAdjustment,
        0,
      );
      expect(EngineRules.fromJson(['not', 'a', 'map']), EngineRules.standard);
      expect(
        const EngineRules().copyWith(dcAdjustment: 12).dcAdjustment,
        maxDcAdjustment,
      );
    });
  });

  group('a check', () {
    test('turning off armor disadvantage makes Stealth in heavy armor roll '
        'normally, and the check says why', () {
      final stealth = decide(asks());
      final plate = inPlate();
      expect(plate.stealthArmor, 'Plate Armor');

      // The 5e rules: disadvantage, and no house rule.
      expect(
        checkRequest(stealth, stats: plate).advantage,
        AdvantageState.disadvantage,
      );
      expect(
        shown(stealth, stats: plate),
        startsWith('Dexterity (Stealth) check with disadvantage (Plate '),
      );
      expect(shown(stealth, stats: plate), isNot(contains('House rule')));

      // The house rule: one die, and the check says why.
      final request = checkRequest(stealth, stats: plate, rules: noArmor);
      expect(request.advantage, AdvantageState.normal);
      final line = shown(stealth, stats: plate, rules: noArmor);
      expect(line, startsWith('Dexterity (Stealth) check: d20 '));
      expect(line, isNot(contains('rolled')));
      expect(line, endsWith('. House rule: no armor disadvantage.'));

      // A check the armor does not touch names no house rule.
      final acrobatics = decide(asks(skill: 'Acrobatics'));
      expect(
        shown(acrobatics, stats: plate, rules: noArmor),
        isNot(contains('House rule')),
      );
    });

    test('an ability check of Dexterity naming Stealth is a Stealth check, '
        'with armor disadvantage (#686)', () {
      final plate = inPlate();
      final stealth = decide(asks(kind: 'ability', skill: 'stealth'));
      expect(stealth.kind, CheckKind.skill);
      expect(stealth.skill, 'Stealth');
      expect(
        checkRequest(stealth, stats: plate).advantage,
        AdvantageState.disadvantage,
      );
      expect(
        shown(stealth, stats: plate),
        startsWith('Dexterity (Stealth) check with disadvantage (Plate '),
      );
      expect(
        shown(stealth, stats: plate, rules: noArmor),
        endsWith('. House rule: no armor disadvantage.'),
      );
    });

    test('conditions can give no disadvantage', () {
      const rules = EngineRules(conditionDisadvantage: false);
      final stealth = decide(asks());
      final poisoned = withConditions(['poisoned', 'frightened']);
      expect(
        checkRequest(stealth, stats: poisoned, rules: rules).advantage,
        AdvantageState.normal,
      );
      expect(
        shown(stealth, stats: poisoned, rules: rules),
        endsWith('House rule: no disadvantage from conditions.'),
      );
      // A saving throw never had it, so names no house rule.
      final save = decide(asks(kind: 'saving_throw', skill: null));
      expect(
        shown(save, stats: poisoned, rules: rules),
        isNot(contains('House rule')),
      );
      // Nor does a character with no such condition.
      expect(
        shown(stealth, stats: withConditions(['prone']), rules: rules),
        isNot(contains('House rule')),
      );
    });

    test('exhaustion can take nothing', () {
      const rules = EngineRules(exhaustionPenalty: false);
      final stealth = decide(asks());
      final tired = withConditions(['exhaustion 3']);
      expect(checkRequest(stealth, stats: tired).otherModifier, -6);
      final request = checkRequest(stealth, stats: tired, rules: rules);
      expect(request.otherModifier, 0);
      final line = shown(stealth, stats: tired, rules: rules);
      expect(line, isNot(contains('exhaustion 3')));
      expect(line, endsWith('House rule: no exhaustion penalty.'));
    });

    test('the model may be kept from giving advantage', () {
      const rules = EngineRules(situationalAdvantage: false);
      for (final asked in [
        AdvantageState.advantage,
        AdvantageState.disadvantage,
      ]) {
        final decision = decide(asks(advantage: asked));
        expect(checkRequest(decision).advantage, asked);
        expect(
          checkRequest(decision, rules: rules).advantage,
          AdvantageState.normal,
        );
        expect(
          shown(decision, rules: rules),
          endsWith('House rule: no $asked from the situation.'),
        );
      }
      expect(
        shown(decide(asks()), rules: rules),
        isNot(contains('House rule')),
      );

      // Nor is the model asked for it.
      final instructions = checkDecisionInstructionsFor(rules);
      expect(instructions, isNot(contains('"advantage"')));
      expect(instructions, isNot(contains(situationalAdvantageInstruction)));
      expect(
        checkDecisionMessages(playerInput: 'hide', rules: rules).first.content,
        instructions,
      );
    });

    test('a difficulty change moves every target, and says so', () {
      final stealth = decide(asks());
      const harder = EngineRules(dcAdjustment: 2);
      expect(checkRequest(stealth, rules: harder).dc, 17);
      expect(
        shown(stealth, rules: harder),
        contains(' against 17. '),
      ); // moderate 15, +2
      expect(shown(stealth, rules: harder), endsWith(' House rule: DC +2.'));

      const easier = EngineRules(dcAdjustment: -5);
      expect(
        checkRequest(decide(asks(difficulty: 'easy')), rules: easier).dc,
        5,
      );
      expect(
        checkRequest(decide(asks(difficulty: 'very_hard')), rules: easier).dc,
        20,
      );
      expect(shown(stealth, rules: easier), endsWith(' House rule: DC -5.'));
      expect(checkDc('moderate'), 15);
    });

    test('several changed rules are named together', () {
      const rules = EngineRules(
        armorStealthDisadvantage: false,
        dcAdjustment: 2,
      );
      expect(
        shown(decide(asks()), stats: inPlate(), rules: rules),
        endsWith(' House rules: no armor disadvantage; DC +2.'),
      );
    });

    test('the standard rules change nothing', () {
      final plate = inPlate();
      final tired = CheckStats.of(
        MechanicalState.validate({
          'conditions': ['poisoned', 'exhaustion 2'],
        }),
      );
      for (final (decision, stats) in [
        (decide(asks()), plate),
        (decide(asks(advantage: 'advantage')), tired),
        (decide(asks(kind: 'ability', skill: null)), tired),
      ]) {
        expect(
          checkRequest(
            decision,
            stats: stats,
            rules: EngineRules.standard,
            seed: 9,
          ).json,
          checkRequest(decision, stats: stats, seed: 9).json,
        );
        expect(
          checkAdvantageOf(
            decision,
            stats: stats,
            rules: EngineRules.standard,
          ).json,
          checkAdvantageOf(decision, stats: stats).json,
        );
        expect(
          checkAdvantageOf(decision, stats: stats).json,
          isNot(contains('house_rules')),
        );
      }
      expect(
        checkDecisionInstructionsFor(EngineRules.standard),
        same(checkDecisionInstructions),
      );
      expect(
        [
          for (final message in checkDecisionMessages(
            playerInput: 'hide',
            houseRules: '',
          ))
            message.content,
        ],
        [
          for (final message in checkDecisionMessages(
            playerInput: 'hide',
            rules: EngineRules.standard,
          ))
            message.content,
        ],
      );
    });

    test('a stored check keeps the rules that changed it', () {
      const advantage = CheckAdvantage([], [], [
        'no armor disadvantage',
        'DC +2',
      ]);
      expect(advantage.isEmpty, isFalse);
      final read = CheckAdvantage.fromJson(advantage.json);
      expect(read.houseRules, advantage.houseRules);
      expect(
        CheckAdvantage.fromJson({
          'house_rules': ['DC +1', 3, '', 'x' * 101],
        }).houseRules,
        ['DC +1'],
      );
    });
  });

  group('a direct turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
      await saveCampaignRows(database, campaignId);
      // A fighter in plate armor.
      final sheet = srd.sheetJson(
        equipment: [
          {'item': 'plate-armor', 'name': 'Plate Armor', 'equipped': true},
        ],
      );
      final derived = deriveSheet(
        CharacterSheet.validate(sheet),
        srd.loadSrdRules(),
      );
      final card = (await database.get('characters', userId))!;
      await database.put('characters', userId, {
        ...card,
        'mechanical': sheetMechanical(derived, <String, dynamic>{}),
        'extensions': {characterSheetKey: sheet},
      });
    });

    DirectTurnProvider direct(List<String> replies) {
      var next = 0;
      return DirectTurnProvider(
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
              openRouterDelta(replies[next++]),
              openRouterDone,
            ]);
          }),
        ),
      );
    }

    Future<List<TurnEvent>> play(DirectTurnProvider provider, String turnId) =>
        provider
            .stream(
              TurnTrace('r'),
              campaignId: campaignId,
              playerInput: 'sneak',
              turnId: turnId,
            )
            .where((event) => event is! TurnPromptSent)
            .toList();

    String narrates(String text) =>
        jsonEncode({'narration': text, 'proposals': <Object>[]});

    test('Stealth in plate rolls normally under the house rule, and the check '
        'says why in play, in the prompt and when loaded', () async {
      await HouseRulesService(database).setEngineRules(campaignId, noArmor);
      final provider = direct([asks(), narrates('You slip by.')]);

      final events = await play(provider, 'turn-1');

      final check = (events.first as TurnStateOutcome).summary;
      expect(check, startsWith('Dexterity (Stealth) check: d20 '));
      expect(check, endsWith('House rule: no armor disadvantage.'));
      final system = messageText((requests[1]['messages'] as List).first);
      expect(system, contains(check));
      final loaded = (await provider.loadTurns(campaignId)).single;
      expect(loaded.checks, [check]);
    });

    test('the standard rules play as before', () async {
      final provider = direct([asks(), narrates('You stumble.')]);
      await play(provider, 'turn-1');
      final check = (await provider.loadTurns(campaignId)).single.checks.single;
      expect(
        check,
        startsWith('Dexterity (Stealth) check with disadvantage (Plate '),
      );
      expect(check, isNot(contains('House rule')));
      expect(
        messageText((requests[0]['messages'] as List).first),
        startsWith(checkDecisionInstructions),
      );
    });

    test('a change applies from the next turn', () async {
      final provider = direct([
        asks(advantage: 'advantage'),
        narrates('One.'),
        asks(advantage: 'advantage'),
        narrates('Two.'),
      ]);
      await play(provider, 'turn-1');
      await HouseRulesService(database).setEngineRules(
        campaignId,
        const EngineRules(situationalAdvantage: false),
      );
      await play(provider, 'turn-2');

      expect(
        messageText((requests[0]['messages'] as List).first),
        startsWith(checkDecisionInstructions),
      );
      expect(
        messageText((requests[2]['messages'] as List).first),
        isNot(contains(situationalAdvantageInstruction)),
      );
      final checks = [
        for (final turn in await provider.loadTurns(campaignId))
          turn.checks.single,
      ];
      expect(checks.first, isNot(contains('House rule')));
      expect(
        checks.last,
        contains('House rule: no advantage from the situation.'),
      );
    });
  });

  group('the service', () {
    late MemoryDatabase database;
    late HouseRulesService service;

    setUp(() async {
      database = MemoryDatabase();
      service = HouseRulesService(database);
      await saveCampaignRows(database, campaignId);
    });

    test('a campaign made before engine rules plays by the 5e rules', () async {
      expect(await service.loadEngineRules(campaignId), EngineRules.standard);
      expect(
        (await service.loadAll(campaignId)).engineRules,
        EngineRules.standard,
      );
    });

    test(
      'stores only a change, and the standard rules remove the key',
      () async {
        await service.setEngineRules(campaignId, noArmor);
        final row = (await database.get('campaigns', campaignId))!;
        expect(row[engineRulesKey], {'armor_stealth_disadvantage': false});
        expect(row['title'], 'Ash Coast');
        expect(await service.loadEngineRules(campaignId), noArmor);

        await service.setEngineRules(campaignId, EngineRules.standard);
        expect(
          (await database.get('campaigns', campaignId))!,
          isNot(contains(engineRulesKey)),
        );
        expect(
          () => service.setEngineRules('gone', noArmor),
          throwsA(isA<HouseRulesException>()),
        );
      },
    );

    test('a Story (no dice) campaign has none to change', () async {
      await PlayStyleService(database).set(campaignId, PlayStyle.narrative);
      expect((await service.loadAll(campaignId)).engineRules, isNull);
    });

    test(
      'are stored when the campaign is created, and only when changed',
      () async {
        final campaigns = MemoryCampaignRepository();
        final store = LocalCampaignStore(
          campaigns: campaigns,
          settings: MemorySettingsRepository(),
        );
        for (final rules in [noArmor.toJson(), <String, dynamic>{}, null]) {
          await store.createCampaign(
            title: 'Ash Coast',
            premise: '',
            userCharacterId: 'u',
            primaryNpcId: 'n',
            engineRules: rules,
          );
        }
        expect(campaignEngineRules(campaigns.saved[0]), noArmor);
        expect(campaigns.saved[1], isNot(contains(engineRulesKey)));
        expect(campaigns.saved[2], isNot(contains(engineRulesKey)));
      },
    );

    test('travel in an export; unknown keys are ignored, and unreadable '
        'rules refused', () async {
      await service.setEngineRules(
        campaignId,
        const EngineRules(dcAdjustment: 3),
      );
      final porter = CampaignPorter(database);

      final read = CampaignBundle.decode(await porter.export([campaignId]));
      final other = MemoryDatabase();
      final importer = CampaignPorter(other);
      await importer.apply(await importer.plan(read));
      expect(
        await HouseRulesService(other).loadEngineRules(campaignId),
        const EngineRules(dcAdjustment: 3),
      );

      Future<List<int>> withRules(Object rules) async {
        final content = (await porter.bundle([campaignId])).content;
        ((content['campaigns'] as List).single
                as Map)['campaign'][engineRulesKey] =
            rules;
        return utf8.encode(
          canonicalJson({
            'format': CampaignBundle.format,
            'format_version': CampaignBundle.formatVersion,
            'checksum': CampaignBundle.checksumOf(content),
            'content': content,
          }),
        );
      }

      final odd = CampaignBundle.decode(
        await withRules({'armor_stealth_disadvantage': false, 'later': 1}),
      );
      expect(campaignEngineRules(odd.campaigns.single.campaign), noArmor);
      final loud = await withRules('loud');
      expect(
        () => CampaignBundle.decode(loud),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('engine rules'),
          ),
        ),
      );
    });
  });

  group('Undo and restores', () {
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-engine-rules');
    final databases = <String, Future<LocalDatabaseApi> Function()>{
      'device database': LocalDatabase.open,
      'test double': () async => MemoryDatabase(),
    };

    for (final MapEntry(key: name, value: open) in databases.entries) {
      group(name, () {
        late LocalDatabaseApi database;
        late HouseRulesService rules;
        late LocalTurnStore turns;

        setUp(() async {
          database = await open();
          rules = HouseRulesService(database);
          turns = LocalTurnStore(database, recapLabel: 'Recap');
          await saveCampaignRows(database, campaignId);
        });
        tearDown(() => database.close());

        Future<void> save(String id) async => turns.saveTurn(
          campaignId: campaignId,
          existing: await turns.listTurns(campaignId),
          id: id,
          playerInput: 'Act $id',
          narration: 'Reply to $id.',
        );

        test(
          'Undo of a turn played under a change puts the old rules back',
          () async {
            await rules.setEngineRules(campaignId, noArmor);
            await save('t1');
            await rules.setEngineRules(
              campaignId,
              const EngineRules(dcAdjustment: 2),
            );
            await save('t2');
            final state = SnapshotState.of(
              (await database.listCampaignItems(
                'snapshots',
                campaignId,
              )).firstWhere((row) => row['sequence'] == 2),
            );
            expect(state.toJson()['engine_rules'], {'dc_adjustment': 2});

            await turns.undoLastTurn(campaignId);
            expect(await rules.loadEngineRules(campaignId), noArmor);
          },
        );

        test(
          'a change not yet played is kept, so Regenerate uses it',
          () async {
            await save('t1');
            await save('t2');
            await rules.setEngineRules(campaignId, noArmor);
            await rules.set(campaignId, 'No rolls for chat.');

            await turns.undoLastTurn(campaignId);
            expect(await rules.loadEngineRules(campaignId), noArmor);
            expect(await rules.load(campaignId), 'No rolls for chat.');
          },
        );

        test('a restore point puts back the rules it was taken with, and '
            'leaves the house rules text alone', () async {
          await rules.set(campaignId, 'No rolls for chat.');
          await save('t1');
          await rules.setEngineRules(campaignId, noArmor);
          await save('t2');
          await save('t3');

          await database.restoreCampaignTo(campaignId, 1);
          expect(await rules.loadEngineRules(campaignId), EngineRules.standard);
          expect(
            (await database.get('campaigns', campaignId))!,
            isNot(contains(engineRulesKey)),
          );
          expect(await rules.load(campaignId), 'No rolls for chat.');
        });

        test('the standard rules keep snapshots as before', () async {
          await save('t1');
          final state = SnapshotState.of(
            (await database.listCampaignItems('snapshots', campaignId)).single,
          );
          expect(state.engineRules, EngineRules.standard);
          expect(state.toJson(), isNot(contains('engine_rules')));
        });
      });
    }
  });

  group('screens', () {
    testWidgets('the editor changes each rule', (tester) async {
      var rules = EngineRules.standard;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: StatefulBuilder(
                builder: (context, setState) => EngineRulesEditor(
                  rules: rules,
                  onChanged: (changed) => setState(() => rules = changed),
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('engine-rules-reset')), findsNothing);
      for (final key in [
        'engine-rule-conditions',
        'engine-rule-armor',
        'engine-rule-exhaustion',
        'engine-rule-encumbrance',
        'engine-rule-situation',
      ]) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pump();
      }
      await tester.ensureVisible(find.byKey(const Key('engine-rule-dc')));
      await tester.tap(find.byKey(const Key('engine-rule-dc')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(EngineRulesEditor.dcLabel(2)).last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('engine-rule-level-up')));
      await tester.tap(find.byKey(const Key('engine-rule-level-up')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Experience points').last);
      await tester.pumpAndSettle();
      expect(
        rules,
        const EngineRules(
          conditionDisadvantage: false,
          armorStealthDisadvantage: false,
          exhaustionPenalty: false,
          situationalAdvantage: false,
          dcAdjustment: 2,
          levelUpBy: LevelUpBy.experience,
          encumbrance: true,
        ),
      );

      await tester.ensureVisible(find.byKey(const Key('engine-rules-reset')));
      await tester.tap(find.byKey(const Key('engine-rules-reset')));
      await tester.pump();
      expect(rules, EngineRules.standard);
    });

    testWidgets(
      'the new campaign page offers them for D&D 5e only, and saves them',
      (tester) async {
        final store = _RulesStore();
        tester.view.physicalSize = const Size(1600, 2400);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCreationPage(
              campaignStore: store,
              onCreated: (_) {},
              playStyles: true,
            ),
          ),
        );
        await tester.enterText(
          find.widgetWithText(TextField, 'Campaign title'),
          'Ash Coast',
        );

        // Under the House rules box, closed at first.
        const section = Key('engine-rules-section');
        final box = tester.getTopLeft(find.byKey(const Key('house-rules')));
        expect(tester.getTopLeft(find.byKey(section)).dy, greaterThan(box.dy));
        expect(find.text('The 5e rules as written'), findsOneWidget);
        await tester.tap(find.text('Story (no dice)'));
        await tester.pumpAndSettle();
        expect(find.byKey(section), findsNothing);
        await tester.tap(find.text('D&D 5e'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Engine rules'));
        await tester.tap(find.text('Engine rules'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.byKey(const Key('engine-rule-armor')));
        await tester.tap(find.byKey(const Key('engine-rule-armor')));
        await tester.pumpAndSettle();
        expect(find.text('Changed'), findsOneWidget);
        for (final name in ['Ari', 'Edrin']) {
          final button = find.text('Set up').first;
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();
          await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
          await tester.ensureVisible(find.text('Attach character'));
          await tester.tap(find.text('Attach character'));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(find.text('Create and play'));
        await tester.tap(find.text('Create and play'));
        await tester.pumpAndSettle();

        // New campaigns also ask about new places (#806).
        expect(store.engineRules, {...noArmor.toJson(), 'new_places': 'ask'});
      },
    );

    testWidgets('simple mode does not show them', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: FakeCampaignStore(),
            onCreated: (_) {},
            playStyles: true,
            advancedFeatures: false,
          ),
        ),
      );
      expect(find.byKey(const Key('engine-rules-section')), findsNothing);
    });

    Future<HouseRulesService> openPlay(
      WidgetTester tester,
      MemoryDatabase database,
    ) async {
      final service = HouseRulesService(database);
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: FakeTurnProvider().client,
            houseRules: service,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await openPlaySetting(tester, 'open-house-rules');
      await tester.pumpAndSettle();
      return service;
    }

    testWidgets('the play screen changes them for a D&D 5e campaign', (
      tester,
    ) async {
      final database = MemoryDatabase();
      await tester.runAsync(() => saveCampaignRows(database, campaignId));
      final service = await openPlay(tester, database);

      expect(find.byKey(const Key('engine-rules')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('engine-rule-armor')));
      await tester.tap(find.byKey(const Key('engine-rule-armor')));
      await tester.pumpAndSettle();
      await tapPlaySettingSave(tester, 'house-rules-save');

      expect(
        await tester.runAsync(() => service.loadEngineRules(campaignId)),
        noArmor,
      );
      // The text was not touched.
      expect(await tester.runAsync(() => service.load(campaignId)), '');
    });

    testWidgets('the dialog fits a phone at large text', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HouseRulesPanel(
                onSave: (_) {},
                current: '',
                engineRules: EngineRules.standard,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byKey(const Key('engine-rule-dc')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('engine-rule-dc')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a Story (no dice) campaign shows no engine rules', (
      tester,
    ) async {
      final database = MemoryDatabase();
      await tester.runAsync(
        () => saveCampaignRows(
          database,
          campaignId,
          campaign: {playStyleKey: PlayStyle.narrative},
        ),
      );
      await openPlay(tester, database);

      expect(find.byKey(const Key('house-rules')), findsOneWidget);
      expect(find.byKey(const Key('engine-rules')), findsNothing);
    });
  });
}

/// Saves the characters set up, and records the engine rules the campaign
/// is created with.
class _RulesStore extends FakeCharacterStore {
  Map<String, dynamic>? engineRules;

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async => SavedCharacter({
    ...character,
    'id': expectedRole == 'user' ? 'player-id' : 'npc-id',
  });

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = 'rules',
    String campaignType = 'adventure',
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = 'uncertain',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) async {
    this.engineRules = engineRules;
    return CampaignSummary(id: 'campaign-id', title: title);
  }
}
