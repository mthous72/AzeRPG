import 'dart:convert';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaign_api_client.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
    final api = CampaignApiClient(baseUrl: '', localDatabase: database);

    final preview = await api.previewCharacter(
        format: 'png',
        content: base64Encode(cardPng(name)),
        sourceName: 'mara.png');
    final saved = await api.saveCharacter(
        character: preview['character'] as Map<String, dynamic>,
        expectedRole: 'npc');
    await database.close();

    database = await LocalDatabase.open();
    final reloaded = (await LocalCharacterRepository(database).list())
        .singleWhere((c) => c['id'] == saved['id']);
    await database.close();

    expect(reloaded['name'], name);
    expect(reloaded['provenance']['source_format'], 'png');
    expect(reloaded['extensions']['unmapped_fields']['first_mes'],
        'Mara looks up from her maps.');
  });

  group('character setup screen', () {
    late LocalDatabase database;

    Future<void> pumpSetup(WidgetTester tester, PlatformFile file) async {
      database = (await tester.runAsync(LocalDatabase.open))!;
      await tester.pumpWidget(MaterialApp(
          home: CharacterSetupPage(
        api: CampaignApiClient(baseUrl: '', localDatabase: database),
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
      expect(
          tester
              .widget<SegmentedButton<CharacterRole>>(
                  find.byType(SegmentedButton<CharacterRole>))
              .selected,
          {CharacterRole.npc});
    });

    testWidgets('shows a safe error for a damaged PNG and blocks saving',
        (tester) async {
      final png = (PngBuilder()..tEXt('chara', 'not base64 !!!')).build();
      await pumpSetup(
          tester, PlatformFile(name: 'bad.png', size: png.length, bytes: png));

      expect(find.text('Character card metadata is not valid Base64.'),
          findsOneWidget);
      // Naming the character and saving the edit must not clear the
      // source-card error.
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Mara');
      await tester.pump();
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Character card metadata is not valid Base64.'),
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
