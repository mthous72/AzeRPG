import 'dart:convert';

import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/card_link_importer.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/app_storage.dart';
import 'support/png_fixtures.dart';
import 'support/settle.dart';

/// "Import from link" on the character step (#973), in the full editor and
/// in the import-only step (#433). Responses come from a [MockClient].
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage();

  const link = 'https://files.catbox.moe/mara.json';

  LocalDatabase? database;
  late List<Uri> requested;
  SavedCharacter? result;
  late bool popped;

  setUp(() {
    requested = [];
    result = null;
    popped = false;
  });

  tearDown(() async {
    await database?.close();
    database = null;
  });

  CardLinkImporter importer(http.Response Function() respond) =>
      CardLinkImporter(
        client: MockClient((request) async {
          requested.add(request.url);
          return respond();
        }),
      );

  http.Response cardResponse() =>
      http.Response(jsonEncode(charaCardV2(name: 'Mara')), 200);

  Future<void> pumpPage(
    WidgetTester tester, {
    required CardLinkImporter cardLinks,
    required bool advancedFeatures,
  }) async {
    tester.view
      ..physicalSize = const Size(1400, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    database = (await tester.runAsync(LocalDatabase.open))!;
    final store = LocalCampaignStore.fromDatabase(database!);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<SavedCharacter>(
                  MaterialPageRoute(
                    builder: (_) => CharacterSetupPage(
                      campaignStore: store,
                      role: CharacterRole.npc,
                      narrative: true,
                      advancedFeatures: advancedFeatures,
                      cardLinks: cardLinks,
                      // The first pick (import-only) is cancelled.
                      pickFile: () async => null,
                    ),
                  ),
                );
                popped = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  /// Taps Import from link, pastes [text] and imports it. The download and
  /// the parse answer in real time, so it waits until the page is idle.
  Future<void> importLink(WidgetTester tester, String text) async {
    await tester.tap(find.byKey(const Key('import-from-link')));
    await tester.pumpAndSettle();
    expect(find.text('Card link'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('card-link-field')), text);
    await tester.pump();
    await tester.tap(find.byKey(const Key('card-link-import')));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  group('full editor', () {
    testWidgets('a link fills the editor and is kept as the source', (
      tester,
    ) async {
      await pumpPage(
        tester,
        cardLinks: importer(cardResponse),
        advancedFeatures: true,
      );
      expect(find.text('Import from link'), findsOneWidget);

      await importLink(tester, link);

      expect(requested.single.toString(), link);
      expect(find.widgetWithText(TextField, 'Mara'), findsWidgets);
      expect(find.text('Link: $link'), findsOneWidget);
    });

    testWidgets('a failed link says why, without the response', (tester) async {
      await pumpPage(
        tester,
        cardLinks: importer(() => http.Response('secret page', 403)),
        advancedFeatures: true,
      );

      await importLink(tester, link);

      expect(find.text(CardLinkProblem.refused.message), findsOneWidget);
      expect(find.textContaining('secret'), findsNothing);
      expect(find.text('Link: $link'), findsNothing);
    });

    testWidgets('Cancel fetches nothing', (tester) async {
      await pumpPage(
        tester,
        cardLinks: importer(cardResponse),
        advancedFeatures: true,
      );
      await tester.tap(find.byKey(const Key('import-from-link')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel').last);
      await tester.pumpAndSettle();

      expect(requested, isEmpty);
      expect(find.text('Card link'), findsNothing);
    });

    testWidgets('Import is off until a link is entered', (tester) async {
      await pumpPage(
        tester,
        cardLinks: importer(cardResponse),
        advancedFeatures: true,
      );
      await tester.tap(find.byKey(const Key('import-from-link')));
      await tester.pumpAndSettle();

      final import = find.byKey(const Key('card-link-import'));
      expect(tester.widget<FilledButton>(import).onPressed, isNull);
      await tester.enterText(find.byKey(const Key('card-link-field')), '  ');
      await tester.pump();
      expect(tester.widget<FilledButton>(import).onPressed, isNull);
    });
  });

  group('import-only step', () {
    testWidgets('a link after a cancelled pick is reviewed and saved with '
        'its link', (tester) async {
      await pumpPage(
        tester,
        cardLinks: importer(cardResponse),
        advancedFeatures: false,
      );
      expect(find.text('Choose a file'), findsOneWidget);

      await importLink(tester, link);

      expect(find.byKey(const Key('import-review-name')), findsOneWidget);
      expect(find.text('Use this character'), findsOneWidget);
      expect(find.text('Choose another'), findsOneWidget);

      await tester.tap(find.text('Use this character'));
      await tester.pump();
      await waitFor(tester, () => popped, reason: 'the page to close');
      await tester.pumpAndSettle();

      expect(result?.name, 'Mara');
      final provenance = result!.json['provenance'] as Map;
      expect(provenance['source_name'], link);
      expect(provenance['source_format'], 'json');
    });

    testWidgets('a link to an unsupported site says so', (tester) async {
      await pumpPage(
        tester,
        cardLinks: importer(cardResponse),
        advancedFeatures: false,
      );

      await importLink(tester, 'https://janitorai.com/characters/abc');

      expect(requested, isEmpty);
      expect(find.text(CardLinkProblem.unsupported.message), findsOneWidget);
      expect(find.text('Use this character'), findsNothing);
      expect(find.text('Import from link'), findsOneWidget);
    });
  });
}
