import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:azerpg_client/services/campaigns/http_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';

void main() {
  testWidgets('requires both characters before creating a campaign',
      (tester) async {
    final client = HttpCampaignStore(
      baseUrl: 'http://example.test',
      httpClient: MockClient((request) async {
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        if (request.url.path.endsWith('/characters')) {
          final character = data['character'] as Map<String, dynamic>;
          return http.Response(
              jsonEncode({
                ...character,
                'id': character['role'] == 'user' ? 'player-id' : 'npc-id'
              }),
              201);
        }
        expect(data['user_character_id'], 'player-id');
        expect(data['primary_npc_id'], 'npc-id');
        return http.Response(
            jsonEncode({'id': 'campaign-id', 'title': data['title']}), 201);
      }),
    );
    CampaignSummary? created;
    await tester.pumpWidget(MaterialApp(
        home: CampaignCreationPage(
            campaignStore: client, onCreated: (value) => created = value)));
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Create and play'))
            .onPressed,
        isNull);
    await tester.enterText(
        find.widgetWithText(TextField, 'Campaign title'), 'Adventure');
    for (final name in ['Ari', 'Mara']) {
      await tester.tap(find.text('Set up').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(find.text('Create and play'));
    await tester.tap(find.text('Create and play'));
    await tester.pumpAndSettle();
    expect(created?.id, 'campaign-id');
  });
  for (final scenario in ['invalid', 'mismatch', 'skip', 'repair']) {
    testWidgets('import review handles $scenario', (tester) async {
      final role = scenario == 'mismatch' ? 'npc' : 'user';
      final invalid = scenario == 'invalid';
      final character = <String, dynamic>{
        'id': 'character-id',
        'name': 'Ari',
        'role': role,
        'description': 'Original',
        'provenance': {'source_format': 'json', 'source_name': 'card.json'},
      };
      final diagnostics = invalid
          ? [
              {
                'code': 'invalid_json',
                'severity': 'error',
                'message': 'Invalid JSON'
              }
            ]
          : <Map<String, String>>[];
      var saves = 0;
      Map<String, dynamic>? savedCharacter;
      final client = HttpCampaignStore(
        baseUrl: 'http://example.test',
        httpClient: MockClient((request) async {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          if (request.url.path.endsWith('/preview')) {
            return http.Response(
                jsonEncode(
                    {'character': character, 'diagnostics': diagnostics}),
                200);
          }
          saves++;
          savedCharacter = body['character'] as Map<String, dynamic>;
          return http.Response(jsonEncode(body['character']), 201);
        }),
      );
      await tester.pumpWidget(MaterialApp(
          home: CharacterSetupPage(
        campaignStore: client,
        role: CharacterRole.user,
        pickFile: () async => PlatformFile(
            name: 'card.json',
            size: 2,
            bytes: Uint8List.fromList(utf8.encode('{}'))),
      )));
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
      if (scenario == 'repair') {
        await tester.enterText(
            find.widgetWithText(TextField, 'Description'), 'Revised');
        await tester.ensureVisible(find.text('Save changes'));
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('Attach character'));
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      if (invalid) {
        expect(
            find.text(
                'Correct the errors in the source card and import it again.'),
            findsOneWidget);
      } else if (scenario == 'mismatch') {
        expect(
            find.text('This slot needs a player character.'), findsOneWidget);
        expect(find.text('Correct the highlighted fields before attaching.'),
            findsOneWidget);
      }
      expect(saves, scenario == 'skip' || scenario == 'repair' ? 1 : 0);
      if (scenario == 'repair') {
        expect(savedCharacter?['description'], 'Revised');
        expect(savedCharacter?['provenance']['repair_status'], 'repaired');
        expect(savedCharacter?['provenance']['source_name'], 'card.json');
      }
    });
  }
}
