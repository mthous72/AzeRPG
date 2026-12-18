// Desktop play-through of a multiclass character (#875, ADR-021): build a
// Fighter/Wizard, level it, rest, and play three turns, on the real desktop
// runtime and a real SQLite database. The prompt goes to a mock model, so no
// key or network is used. Data is kept in the smoke folder, never in the
// player's own app data (#391). Run on the desktop device:
//   flutter test integration_test/multiclass_playthrough_test.dart -d windows
import 'dart:convert';

import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/srd_rules_loader.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/fakes.dart';
import '../test/support/message_text.dart';
import '../test/support/sse.dart';
import 'support/desktop_smoke.dart';

typedef ClassEntry = ({String classKey, String? subclass, int level});
ClassEntry e(String c, int level, [String? subclass]) =>
    (classKey: c, subclass: subclass, level: level);

/// A level 1 human Fighter, built by hand so the test reads no file from
/// disk: a built desktop app has none of the repository's folders.
CharacterSheet startingFighter() => CharacterSheet.validate({
  'ruleset': 'srd-5.2.1',
  'class': 'fighter',
  'subclass': null,
  'level': 1,
  'species': 'human',
  'background': 'soldier',
  'ability_method': AbilityMethod.manual,
  'base_scores': {
    for (final (i, v) in [15, 10, 14, 14, 10, 8].indexed) abilityKeys[i]: v,
  },
  'rolled_sets': <List<int>>[],
  'background_bonuses': <String, int>{},
  'improvements': <String, int>{},
  'skill_proficiencies': [
    'athletics',
    'intimidation',
    'perception',
    'survival',
    'stealth',
  ],
  'saving_throw_proficiencies': ['strength', 'constitution'],
  'equipment': <Map<String, dynamic>>[],
  'gold': 0,
  'spells': <Map<String, dynamic>>[],
  'other_proficiencies': <String>[],
  'overrides': <String, int>{},
});

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('a Fighter/Wizard is built, levelled, rested and played', () async {
    // Its own folder: the shared one holds what first_launch_test saved for
    // relaunch_test (#930).
    final folder = Directory(
      '${Directory.systemTemp.path}${Platform.pathSeparator}'
      'azerpg-multiclass-playthrough',
    );
    if (await folder.exists()) await folder.delete(recursive: true);
    useSmokeDirectory(folder);
    final db = await LocalDatabase.open();
    final rules = await SrdRulesLoader.shared.load();
    const id = 'pt';
    await db.put('characters', 'user-$id', {
      'id': 'user-$id',
      'name': 'Ari',
      'role': 'user',
      'description': 'A courier.',
    });
    await db.put('characters', 'npc-$id', {
      'id': 'npc-$id',
      'name': 'Edrin',
      'role': 'npc',
      'description': 'The harbor master.',
    });
    await db.put('campaigns', id, {
      'id': id,
      'title': 'Playthrough',
      'premise': 'A storm is coming.',
      'user_character_id': 'user-$id',
      'primary_npc_id': 'npc-$id',
    });

    final prompts = <String>[];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(db, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          prompts.add(messageText((sent['messages'] as List).first));
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'You wait.', 'proposals': []}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
    Future<void> play(String turn) async {
      await for (final _ in provider.stream(
        TurnTrace('r'),
        campaignId: id,
        playerInput: 'wait',
        turnId: turn,
      )) {}
    }

    final cards = CampaignCards(db);
    final store = EngineStateStore(db);
    MechanicalState stateOf(CharacterSheet s, Map<String, dynamic> existing) =>
        MechanicalState.validate(
          sheetMechanical(deriveSheet(s, rules), existing),
        );
    Future<void> saveCard(CharacterSheet s) async {
      final card = await cards.editable(id, 'user-$id');
      await cards.save(id, 'user-$id', {
        ...card,
        'extensions': {characterSheetKey: s.toJson()},
        'mechanical': stateOf(
          s,
          (card['mechanical'] as Map?)?.cast<String, dynamic>() ?? const {},
        ).json,
      }, expectedRole: 'user');
    }

    // Build: Fighter 3 (Champion) / Wizard 2.
    var sheet = startingFighter().withClasses([
      e('fighter', 3, 'champion'),
      e('wizard', 2),
    ]);
    await saveCard(sheet);
    var state = stateOf(sheet, const {});
    expect(state.level, 5);
    expect(state.hitDice, '3d10+2d6');

    // Turn 1, then the story hurts the character.
    await play('t1');
    expect(
      prompts.last,
      contains('level 5 human fighter 3 (Champion) / wizard 2'),
    );
    state = state.copyWith({
      'hit_points_current': 10,
      'resources_spent': {'spell_slots_1': 2},
    });
    await store.saveMechanicalState(id, 'user-$id', state);

    // Short rest: spend one d6 (the Wizard's die).
    final rest = shortRest(state, hitDice: 1, seed: 7, dieSize: 6);
    expect(rest.dice, 1);
    expect(rest.state.hitDiceRemainingBySize, {10: 3, 6: 1});
    expect(rest.state.hitPointsCurrent, greaterThan(10));
    await store.saveMechanicalState(id, 'user-$id', rest.state);
    await play('t2');
    expect(prompts.last, contains('wizard 2'));

    // Level up: a Wizard level 3 (needs its subclass).
    sheet = sheet.withClasses([
      e('fighter', 3, 'champion'),
      e('wizard', 3, 'evoker'),
    ], lastLevelled: 'wizard');
    await saveCard(sheet);
    await play('t3');
    expect(prompts.last, contains('level 6'));
    expect(prompts.last, contains('wizard 3 (Evoker)'));
    // The story's spent dice and slots survived the level-up.
    final played = campaignMechanicalState(
      card: stateOf(sheet, rest.state.json),
      story: rest.state,
    );
    expect(played.hitDiceRemainingBySize, {10: 3, 6: 2});
    expect(played.resourcesSpent['spell_slots_1'], 2);

    // Long rest gives everything back.
    final rested = longRest(played);
    expect(rested.hitPointsCurrent, rested.hitPointsMaximum);
    expect(rested.resourcesSpent, isEmpty);
    expect(rested.hitDiceRemainingBySize, {10: 3, 6: 3});
    expect(prompts, hasLength(3));
  });
}
