import 'dart:convert';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';

import 'support/app_storage.dart';

import 'support/png_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  Uint8List cardPng(String name) => (PngBuilder()
        ..image()
        ..tEXt('chara',
            charaPayload(charaCardV2(name: name, data: {'role': 'npc'}))))
      .build();

  test('PNG card imports offline, saves, and reloads after restart', () async {
    final name = 'Mara ${DateTime.now().microsecondsSinceEpoch}';
    var database = await LocalDatabase.open();
    final api = LocalCampaignStore.fromDatabase(database);

    final preview = await api.previewCharacter(
        format: 'png',
        content: base64Encode(cardPng(name)),
        sourceName: 'mara.png');
    final saved = await api.saveCharacter(
        character: preview.character, expectedRole: 'npc');
    await database.close();

    database = await LocalDatabase.open();
    final reloaded = (await LocalCharacterRepository(database).list())
        .singleWhere((c) => c['id'] == saved.id);
    await database.close();

    expect(reloaded['name'], name);
    expect(reloaded['provenance']['source_format'], 'png');
    expect(reloaded['extensions']['first_mes'], 'Mara looks up from her maps.');
  });

  group('character setup screen', () {
    late LocalDatabase database;

    Future<void> pumpSetup(WidgetTester tester, PlatformFile file) async {
      database = (await tester.runAsync(LocalDatabase.open))!;
      await tester.pumpWidget(MaterialApp(
          home: CharacterSetupPage(
        campaignStore: LocalCampaignStore.fromDatabase(database),
        role: CharacterRole.npc,
        pickFile: () async => file,
      )));
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
    }

    tearDown(() async => database.close());

    testWidgets('previews a PNG card without a backend', (tester) async {
      final png = cardPng('Mara');
      await pumpSetup(
          tester, PlatformFile(name: 'mara.png', size: png.length, bytes: png));

      expect(find.widgetWithText(TextField, 'Mara'), findsOneWidget);
      expect(find.text('Format: png'), findsOneWidget);
      expect(find.text('File: mara.png'), findsOneWidget);
      expect(find.text('Role: Primary NPC'), findsOneWidget);
    });

    testWidgets('shows a safe error for a damaged PNG and blocks saving',
        (tester) async {
      // Save changes sits at the bottom of a long form (#427). A tall view
      // keeps it on screen, so the tap lands without scrolling.
      tester.view
        ..physicalSize = const Size(800, 2400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final png = (PngBuilder()..tEXt('chara', 'not base64 !!!')).build();
      await pumpSetup(
          tester, PlatformFile(name: 'bad.png', size: png.length, bytes: png));

      expect(find.text('PNG has no embedded JSON character metadata'),
          findsOneWidget);
      // Naming the character and saving the edit must not clear the
      // source-card error.
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Mara');
      await tester.pump();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      // Only Save changes produces these; Attach would save too (#427).
      expect(find.text('Changes saved'), findsOneWidget);
      expect(find.text('Repair status: repaired'), findsOneWidget);
      expect(find.text('PNG has no embedded JSON character metadata'),
          findsOneWidget);
      await tester.ensureVisible(find.text('Attach character'));
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(
          find.text(
              'Correct the errors in the source card and import it again.'),
          findsOneWidget);
    });

    testWidgets('rejects oversized files before reading them', (tester) async {
      await pumpSetup(
          tester,
          PlatformFile(
              name: 'huge.png', size: 21 * 1024 * 1024, bytes: Uint8List(1)));

      expect(
          find.text(
              'This file is too large to be a character card (limit 20 MB).'),
          findsOneWidget);
      expect(find.textContaining('Format:'), findsNothing);
    });
  });
}
