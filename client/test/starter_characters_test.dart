// The starter characters: the bundled Character Card V3 files, their sheets,
// and adding them to the library.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/screens/character_library_page.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/card_greetings.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_kind.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/srd_rules_loader.dart';
import 'package:azerpg_client/services/starter_characters/starter_characters.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';

/// Serves the bundled files from `client/assets`, as the app's bundle does.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

Map<String, dynamic> _file(String slug) =>
    jsonDecode(File('$starterCharactersFolder/$slug.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  late MemoryDatabase database;
  late StarterCharacterLibrary library;
  late List<StarterCharacter> all;
  late SrdRules rules;

  setUp(() async {
    database = MemoryDatabase();
    final loader = SrdRulesLoader(bundle: _FileBundle());
    library = StarterCharacterLibrary(
      database,
      bundle: _FileBundle(),
      rules: loader,
    );
    all = await library.load();
    rules = await loader.load();
  });

  test('there are six adventurers and nine relationship characters', () {
    expect(all.where((c) => c.isAdventure), hasLength(6));
    expect(all.where((c) => !c.isAdventure), hasLength(9));
    expect(all.map((c) => c.name).toSet(), hasLength(15));
    final ids = {
      for (final c in all)
        for (final role in CharacterRole.values) c.idFor(role),
    };
    expect(ids, hasLength(30));
    // Every card file is in the index.
    final files = Directory(starterCharactersFolder)
        .listSync()
        .map((f) => f.uri.pathSegments.last)
        .where((name) => name != 'index.json')
        .toSet();
    expect(files, {for (final c in all) '${c.slug}.json'});
  });

  test('each shows its type and whether it has a sheet (#1367)', () async {
    for (final c in all) {
      await library.add(c, CharacterRole.npc);
      final row = c.rowFor(CharacterRole.npc, rules);
      expect(
        characterKindLine(row),
        c.isAdventure ? 'Adventure · D&D sheet' : 'Relationship · No D&D stats',
        reason: c.slug,
      );
    }
  });

  test('each file is a complete Character Card V3', () {
    for (final c in all) {
      final card = _file(c.slug);
      expect(card['spec'], 'chara_card_v3', reason: c.slug);
      expect(card['spec_version'], '3.0', reason: c.slug);
      final data = card['data'] as Map<String, dynamic>;
      for (final field in [
        'name',
        'description',
        'personality',
        'scenario',
        'first_mes',
        'mes_example',
        'creator',
        'creator_notes',
        'character_version',
        'system_prompt',
        'post_history_instructions',
        'nickname',
      ]) {
        expect(data[field], isA<String>(), reason: '${c.slug} $field');
        expect(data[field], isNotEmpty, reason: '${c.slug} $field');
      }
      expect(data['alternate_greetings'], hasLength(2), reason: c.slug);
      expect(data['group_only_greetings'], isNotEmpty, reason: c.slug);
      expect(data['tags'], contains('SFW'), reason: c.slug);
      expect(data['tags'], isNot(contains('NSFW')), reason: c.slug);
    }
  });

  test('the importer reads each card whole, with no diagnostics', () {
    for (final c in all) {
      expect(
        (c.card['provenance'] as Map)['repair_status'],
        'original',
        reason: c.slug,
      );
      expect(cardGreetings(c.card), hasLength(3), reason: c.slug);
      expect(cardScenario(c.card), isNotEmpty, reason: c.slug);
      expect(c.card['goals'], hasLength(3), reason: c.slug);
      expect(storyDetailsOf(c.card), isNotNull, reason: c.slug);
      expect(lorebookOf(c.card)!.reviewable, hasLength(4), reason: c.slug);
      final review = StoredLorebookReview.of(c.card)!;
      expect(review.places, hasLength(2), reason: c.slug);
      expect(review.lore, hasLength(2), reason: c.slug);
    }
  });

  test('every character is an adult', () {
    for (final c in all) {
      final story = (c.card['extensions'] as Map)['story'] as Map;
      expect(characterAge(c.card), story['age'], reason: c.slug);
      expect(characterAge(c.card), greaterThanOrEqualTo(18), reason: c.slug);
      expect(isMinor(c.card), isFalse, reason: c.slug);
    }
  });

  test('each adventurer has a full, valid sheet, and nobody else has one', () {
    for (final c in all) {
      final sheet = characterSheetOf(c.card);
      if (!c.isAdventure) {
        expect(sheet, isNull, reason: c.slug);
        continue;
      }
      expect(checkSheet(sheet!, rules), isEmpty, reason: c.slug);
      // Casters have every cantrip and prepared spell their level allows.
      final level = rules.classNamed(sheet.classKey)!.level(sheet.level);
      expect(
        sheet.spells,
        hasLength(level.cantrips + level.preparedSpells),
        reason: c.slug,
      );
      expect(
        sheet.improvements.values.fold(0, (a, b) => a + b),
        improvementPoints(rules.classNamed(sheet.classKey)!, sheet.level),
        reason: c.slug,
      );
      for (final item in sheet.equipment) {
        if (item.item case final key?) {
          expect(rules.item(key), isNotNull, reason: '${c.slug} $key');
        }
      }
      // The numbers in the file, which other apps read, match the sheet.
      final row = c.rowFor(CharacterRole.npc, rules);
      final stats = sheetMechanical(deriveSheet(sheet, rules), const {});
      expect(
        (_file(c.slug)['data'] as Map)['mechanical'],
        stats,
        reason: c.slug,
      );
      expect((row['mechanical'] as Map)['armor_class'], stats['armor_class']);
    }
  });

  test('adding saves one character for each role and keeps edits', () async {
    final pip = all.firstWhere((c) => c.slug == 'pip-underbough');
    await library.add(pip, CharacterRole.npc);
    await library.add(pip, CharacterRole.user);
    expect(await library.added(), {
      pip.idFor(CharacterRole.npc),
      pip.idFor(CharacterRole.user),
    });
    final id = pip.idFor(CharacterRole.user);
    final row = (await database.get('characters', id))!;
    expect(row['role'], 'user');
    await database.put('characters', id, {...row, 'description': 'Mine'});

    await library.add(pip, CharacterRole.user);
    expect((await database.get('characters', id))!['description'], 'Mine');
  });

  test('one deleted while a campaign uses it can be added again', () async {
    final pip = all.firstWhere((c) => c.slug == 'pip-underbough');
    final id = pip.idFor(CharacterRole.user);
    await library.add(pip, CharacterRole.user);
    await database.put('campaigns', 'c', {
      'id': 'c',
      'title': 'The Heist',
      'user_character_id': id,
    });
    final characters = CharacterLibraryService(database);
    expect(await characters.delete(id), ['The Heist']);
    expect(await library.added(), isEmpty);

    await library.add(pip, CharacterRole.user);
    expect(await library.added(), {id});
    expect((await characters.list()).map((c) => c.id), [id]);
  });

  for (final size in const [Size(1200, 1600), Size(360, 800)]) {
    testWidgets('the Characters page offers them at ${size.width}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterLibraryPage(
            library: CharacterLibraryService(database),
            // Read again here: a future kept from setUp never completes
            // under the test's fake clock.
            starters: StarterCharacterLibrary(database, bundle: _FileBundle()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library-starters')));
      await tester.pumpAndSettle();
      expect(find.text('For D&D adventures'), findsOneWidget);

      final add = find.byKey(const Key('starter-character-add-noor-haddad'));
      await tester.scrollUntilVisible(
        add,
        300,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(add);
      await tester.pumpAndSettle();
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add as an NPC'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Added as an NPC.'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pageBack();
      await tester.pumpAndSettle();
      final noor = all.firstWhere((c) => c.slug == 'noor-haddad');
      expect(
        find.byKey(Key('library-${noor.idFor(CharacterRole.npc)}')),
        findsOneWidget,
      );
    });
  }

  testWidgets('added ones are listed after the player\'s own characters', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1200, 1600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final amara = all.firstWhere((c) => c.slug == 'amara-okafor');
    final amaraId = amara.idFor(CharacterRole.npc);
    await tester.runAsync(() async {
      await library.add(amara, CharacterRole.npc);
      await database.put('characters', 'zed', {
        'id': 'zed',
        'name': 'Zed',
        'role': 'npc',
      });
    });
    Future<void> open(AssetBundle bundle) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterLibraryPage(
            key: UniqueKey(),
            library: CharacterLibraryService(database),
            starters: StarterCharacterLibrary(database, bundle: bundle),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;

    await open(_FileBundle());
    expect(top('library-zed'), lessThan(top('library-starters-heading')));
    expect(top('library-starters-heading'), lessThan(top('library-$amaraId')));
  });

  testWidgets('a failed read says so and can be tried again', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CharacterLibraryPage(
          library: CharacterLibraryService(database),
          starters: StarterCharacterLibrary(database, bundle: _NoBundle()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-starters')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('starter-characters-error')), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _NoBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      throw FlutterError('no asset $key');
}
