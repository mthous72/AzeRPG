// Saving a campaign's character for another campaign (#1462).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_characters_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/campaigns/level_up_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_sheet.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/characters/character_saver.dart';
import 'package:azerpg_client/services/characters/saved_from.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart' as srd;
import 'support/memory_database.dart';

void main() {
  final rules = srd.loadSrdRules();

  late MemoryDatabase database;
  late CharacterLibraryService library;
  late CharacterSaver saver;

  Map<String, dynamic> card() => cardWithSheet(
    {'id': 'ari', 'name': 'Ari', 'role': 'user'},
    srd.sheet(
      level: 2,
      gold: 10,
      equipment: [
        {'item': null, 'name': 'Rope', 'quantity': 1, 'equipped': false},
      ],
    ),
    rules,
  );

  Future<String> campaign(String title, String characterId) async {
    final created = await LocalCampaignStore.fromDatabase(database)
        .createCampaign(
          title: title,
          premise: '',
          userCharacterId: characterId,
          engineRules: const EngineRules(levelUpBy: LevelUpBy.experience)
              .toJson(),
        );
    return created.id;
  }

  /// A campaign called "Ash Coast" where Ari gained experience and loot.
  Future<String> played() async {
    final id = await campaign('Ash Coast', 'ari');
    await EngineStateStore(database).saveMechanicalState(
      id,
      'ari',
      MechanicalState.validate({
        'hit_points_current': 1,
        'experience_points': 1000,
        'inventory': ['Rope', 'Lantern', '7 GP', '6 SP'],
      }),
    );
    return id;
  }

  setUp(() async {
    database = MemoryDatabase();
    library = CharacterLibraryService(database);
    var next = 0;
    saver = CharacterSaver(
      database,
      library,
      rules: () async => rules,
      newId: () => 'saved-${next++}',
    );
    await database.put('characters', 'ari', card());
  });

  Future<String> shown(String campaignId) async {
    final cast = await CampaignCharactersService(
      database,
      rules: () async => rules,
    ).load(campaignId);
    final sheet = playSheetOf(
      cast.characters.single,
      rules: cast.rules,
      experience: cast.experience,
    );
    return [for (final section in sheet.sections) ...section.lines].join('\n');
  }

  test('a new campaign starts with what was saved', () async {
    final old = await played();
    final before = await database.get('campaigns', old);

    await saver.save(await saver.prepare(old));
    final next = await campaign('Deep Wood', 'saved-0');

    final text = await shown(next);
    expect(text, contains('Experience: 1000 of 900 XP'));
    expect(text, contains('7 GP 6 SP'));
    expect(text, contains('Lantern'));
    final offer = await LevelUpService(
      database,
      OutlineService(database: database, mode: ProviderMode.offline),
      CampaignCharactersService(database, rules: () async => rules),
    ).offer(next);
    expect(offer?.experience, 1000);
    expect(offer?.level, 2);
    expect(await database.get('campaigns', old), before);
    expect(await database.get('characters', 'ari'), card());
  });

  test('the library says where a saved character came from', () async {
    await saver.save(await saver.prepare(await played()));

    final row = (await database.get('characters', 'saved-0'))!;
    expect(SavedFrom.of(row)!.line, 'From campaign Ash Coast at level 2');
    expect(
      CharacterLibraryService.cardJson(row).containsKey(savedFromKey),
      isFalse,
    );
  });

  test(
    'replacing leaves other campaigns with the character as it was',
    () async {
      final old = await played();
      final other = await campaign('Other', 'ari');

      await saver.save(await saver.prepare(old), replace: true);

      expect(await database.list('characters'), hasLength(1));
      final row = (await database.get('characters', 'ari'))!;
      expect(SavedFrom.of(row)!.campaign, 'Ash Coast');
      expect(await shown(other), contains('10 GP'));
      expect(await shown(other), isNot(contains('Lantern')));
    },
  );

  test('a starter or deleted character is not offered for replacing', () async {
    final old = await played();
    await library.delete('ari');

    expect((await saver.prepare(old)).originalId, isNull);
  });

  testWidgets('Save this character saves from the sheet', (tester) async {
    final old = await played();
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCharactersPage(
          campaignId: old,
          title: 'Ash Coast',
          characters: CampaignCharactersService(
            database,
            rules: () async => rules,
          ),
          cast: CampaignCastService(
            database,
            characters: LocalCampaignStore.fromDatabase(database),
          ),
          saver: saver,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('save-character-ari')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('save-character-replace')), findsOneWidget);
    await tester.tap(find.byKey(const Key('save-character-new')));
    await tester.pumpAndSettle();

    expect(find.text('Saved Ari to your characters.'), findsOneWidget);
    expect(await database.get('characters', 'saved-0'), isNotNull);
  });
}
