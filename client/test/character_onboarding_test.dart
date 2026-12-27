import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart' show explicitModeBuild;
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';

import 'support/fakes.dart';

/// Saves each character under an ID for its slot and records campaign input.
class _CreationStore extends FakeCharacterStore {
  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async => SavedCharacter({
    ...character,
    'id': character['role'] == 'user' ? 'player-id' : 'npc-id',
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
    createdUser = userCharacterId;
    createdPrimary = primaryNpcId;
    createdType = campaignType;
    createdGreeting = openingGreeting;
    createdUserGreeting = openingUserGreeting;
    return CampaignSummary(id: 'campaign-id', title: title);
  }

  String? createdUser;
  String? createdPrimary;
  String? createdType;
  int? createdGreeting;
  int? createdUserGreeting;
}

void main() {
  test('maps NPC-only and two-card greeting selections', () {
    const npcGreeting = (index: 1, fromUser: false);
    const playerGreeting = (index: 0, fromUser: true);
    expect(campaignGreetingArguments(hasPlayer: false, choice: npcGreeting), (
      openingGreeting: null,
      openingUserGreeting: 1,
    ));
    expect(campaignGreetingArguments(hasPlayer: true, choice: npcGreeting), (
      openingGreeting: 1,
      openingUserGreeting: null,
    ));
    expect(campaignGreetingArguments(hasPlayer: true, choice: playerGreeting), (
      openingGreeting: null,
      openingUserGreeting: 0,
    ));
  });

  testWidgets('creates a campaign with only the player character', (
    tester,
  ) async {
    final client = _CreationStore();
    CampaignSummary? created;
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: client,
          onCreated: (value) => created = value,
        ),
      ),
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Create and play'),
          )
          .onPressed,
      isNull,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign title'),
      'Adventure',
    );
    await tester.tap(find.text('Set up').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Ari');
    await tester.tap(find.text('Attach character'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create and play'));
    await tester.tap(find.text('Create and play'));
    await tester.pumpAndSettle();
    expect(created?.id, 'campaign-id');
    expect(client.createdUser, 'player-id');
    expect(client.createdPrimary, isNull);
  });

  testWidgets('creates a campaign with only the NPC character', (tester) async {
    final client = _CreationStore();
    CampaignSummary? created;
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: client,
          onCreated: (value) => created = value,
        ),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign title'),
      'Adventure',
    );
    await tester.tap(find.text('Set up').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Mara');
    await tester.tap(find.text('Attach character'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Create and play'));
    await tester.tap(find.text('Create and play'));
    await tester.pumpAndSettle();
    expect(created?.id, 'campaign-id');
    expect(client.createdUser, 'npc-id');
    expect(client.createdPrimary, isNull);
    expect(client.createdType, 'adventure');
  });

  testWidgets(
    'explains NPC-only campaigns and hides Relationship until both cards',
    (tester) async {
      final client = _CreationStore();
      // Tall, so the page's lazily built list shows the type choice (#718).
      tester.view.physicalSize = const Size(1400, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: client,
            onCreated: (_) {},
            playStyles: true,
          ),
        ),
      );
      await tester.tap(find.text('Set up').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Mara');
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'With only a main NPC, this card becomes your character; '
          'the narrator writes everyone else.',
        ),
        findsOneWidget,
      );
      expect(find.text('Relationship'), findsNothing);
      await tester.tap(find.text('Set up').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Ari');
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(find.text('Relationship'), findsOneWidget);
      // With a player card the note no longer applies.
      expect(
        find.text(
          'With only a main NPC, this card becomes your character; '
          'the narrator writes everyone else.',
        ),
        findsNothing,
      );
    },
  );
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
                'message': 'Invalid JSON',
              },
            ]
          : <Map<String, String>>[];
      final client = FakeCharacterStore(
        card: {'character': character, 'diagnostics': diagnostics},
      );
      if (scenario == 'repair') {
        // The Save button sits at the bottom of a long form (#401). A tall
        // view keeps it on screen, so the tap lands without scrolling.
        tester.view
          ..physicalSize = const Size(800, 2400)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: client,
            role: CharacterRole.user,
            pickFile: () async => PickedFile(
              name: 'card.json',
              size: 2,
              bytes: Uint8List.fromList(utf8.encode('{}')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
      if (scenario == 'repair') {
        await tester.enterText(
          find.widgetWithText(TextField, 'Description'),
          'Revised',
        );
        await tester.pump();
        expect(find.text('Unsaved changes'), findsOneWidget);
        await tester.ensureVisible(find.text('Save changes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Save changes'));
        await tester.pumpAndSettle();
        // Only Save changes produces these; Attach would save too (#401).
        expect(find.text('Changes saved'), findsOneWidget);
        expect(find.text('Repair status: repaired'), findsOneWidget);
      }
      await tester.ensureVisible(find.text('Attach character'));
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      if (invalid) {
        expect(
          find.text(
            'Correct the errors in the source card and import it again.',
          ),
          findsOneWidget,
        );
      } else if (scenario == 'mismatch') {
        // The slot sets the role (#326): an NPC card attaches as the player.
        expect(client.saved.single['role'], 'user');
      }
      expect(client.saved, hasLength(invalid ? 0 : 1));
      if (scenario == 'repair') {
        expect(client.saved.single['description'], 'Revised');
        expect(client.saved.single['provenance']['repair_status'], 'repaired');
        expect(client.saved.single['provenance']['source_name'], 'card.json');
      }
    });
  }
  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder on(Key page, Finder finder) =>
        find.descendant(of: find.byKey(page), matching: finder);

    Widget creation({ThemeData? theme}) => MaterialApp(
      theme: theme,
      home: CampaignCreationPage(
        campaignStore: _CreationStore(),
        onCreated: (_) {},
        playStyles: true,
        contentLimits: true,
      ),
    );

    testWidgets('a wide window shows the details left, the cast right', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 1400));
      await tester.pumpWidget(creation());
      await tester.pumpAndSettle();

      expect(
        on(page0, find.widgetWithText(TextField, 'Campaign title')),
        findsOneWidget,
      );
      expect(
        on(page0, find.byKey(const Key('campaign-type-choice'))),
        findsOneWidget,
      );
      expect(
        on(page0, find.byKey(const Key('content-limits-section'))),
        findsOneWidget,
      );
      expect(on(page1, find.text('Player character')), findsOneWidget);
      expect(on(page1, find.text('Main NPC')), findsOneWidget);
      expect(on(page1, find.text('Create and play')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(
        find.descendant(
          of: find.byType(OpenBook),
          matching: find.text('New campaign'),
        ),
        findsOneWidget,
      );
      expect(find.text('New campaign'), findsOneWidget);
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(creation(theme: storybookTheme()));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final scrollable = on(page0, find.byType(Scrollable)).first;

      // Open the content limits; romance is on, so every control shows.
      final limits = find.byKey(const Key('content-limits-section'));
      await tester.scrollUntilVisible(
        limits,
        200,
        maxScrolls: 200,
        scrollable: scrollable,
      );
      // The section's top can show with its title still at the screen's
      // edge, as with the longer play style help line (#668).
      await tester.ensureVisible(find.text('Content limits'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Content limits'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('content-limits-explicitness')),
        // A store build always fades to black (#251).
        explicitModeBuild ? findsOneWidget : findsNothing,
      );
      expect(tester.takeException(), isNull);

      final create = find.text('Create and play');
      await tester.scrollUntilVisible(
        create,
        200,
        maxScrolls: 200,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(create, findsOneWidget);
      expect(tester.takeException(), isNull);

      final setUp = find.widgetWithText(OutlinedButton, 'Set up').last;
      await tester.scrollUntilVisible(
        setUp,
        -100,
        maxScrolls: 200,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(setUp);
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSetupPage), findsOneWidget);
      expect(find.text('Main NPC'), findsOneWidget);
    });

    testWidgets(
      'Import passes Advanced features on, for a story (#430, #432)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: CampaignCreationPage(
              campaignStore: _CreationStore(),
              onCreated: (_) {},
              playStyles: true,
              contentLimits: true,
              advancedFeatures: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final import = find.byKey(const Key('simple-character'));
        await tester.ensureVisible(import);
        await tester.pumpAndSettle();
        await tester.tap(import);
        await tester.pumpAndSettle();

        final setup = tester.widget<CharacterSetupPage>(
          find.byType(CharacterSetupPage),
        );
        expect(setup.advancedFeatures, isFalse);
        expect(setup.narrative, isTrue);
      },
    );

    testWidgets('the ribbon goes back', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CampaignCreationPage(
                    campaignStore: _CreationStore(),
                    onCreated: (_) {},
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(CampaignCreationPage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CampaignCreationPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });

  group('leaving with unsaved choices (#537)', () {
    const discardTitle = 'Discard unsaved changes?';

    /// Opens creation over a first route. Creating replaces it with a
    /// stand-in for play, as the app does.
    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => CampaignCreationPage(
                    campaignStore: _CreationStore(),
                    onCreated: (campaign) => Navigator.of(context)
                        .pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => Text('Playing ${campaign.title}'),
                          ),
                        ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    final premise = find.widgetWithText(TextField, 'Premise');

    testWidgets('Back with a premise asks; Keep editing keeps it', (
      tester,
    ) async {
      await open(tester);
      await tester.enterText(premise, 'A lighthouse at the end of the world');
      await tester.pump();

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(CampaignCreationPage), findsOneWidget);
      expect(find.text('A lighthouse at the end of the world'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(CampaignCreationPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('a character chosen counts as a change', (tester) async {
      await open(tester);
      await tester.tap(find.text('Set up').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Ari');
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(find.text('Ari'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsOneWidget);
    });

    testWidgets('nothing chosen leaves without asking', (tester) async {
      await open(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(discardTitle), findsNothing);
      expect(find.byType(CampaignCreationPage), findsNothing);
    });

    testWidgets('Create and play leaves without asking', (tester) async {
      await open(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Campaign title'),
        'Adventure',
      );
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
      expect(find.text(discardTitle), findsNothing);
      expect(find.byType(CampaignCreationPage), findsNothing);
      expect(find.text('Playing Adventure'), findsOneWidget);
    });
  });
}
