// Choosing which of the primary NPC card's greetings opens a new campaign
// (#325), or one of the player card's (#477).
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

/// Saves the NPC with [npcExtensions] as its card's extra fields, and
/// records the greeting the campaign is created with.
class _GreetingStore extends FakeCharacterStore {
  Map<String, dynamic> npcExtensions = const {};
  Map<String, dynamic> userExtensions = const {};
  int? openingGreeting;
  int? openingUserGreeting;
  bool created = false;

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async => SavedCharacter({
    ...character,
    'id': expectedRole == 'user' ? 'player-id' : 'npc-id',
    'extensions': expectedRole == 'npc' ? npcExtensions : userExtensions,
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
    created = true;
    this.openingGreeting = openingGreeting;
    this.openingUserGreeting = openingUserGreeting;
    return CampaignSummary(id: 'campaign-id', title: title);
  }
}

const _choice = Key('opening-greeting');

void main() {
  late _GreetingStore store;

  setUp(() => store = _GreetingStore());

  Future<void> open(WidgetTester tester) async {
    // A tall spread, so the book's lazy lists build every row.
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(campaignStore: store, onCreated: (_) {}),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Campaign title'),
      'Ash Coast',
    );
  }

  /// Sets up the character in the first slot still to set up, or, with
  /// [change], the primary NPC again.
  Future<void> attach(
    WidgetTester tester,
    String name, {
    bool change = false,
  }) async {
    final button = change
        ? find.text('Change').last
        : find.text('Set up').first;
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
    await tester.ensureVisible(find.text('Attach character'));
    await tester.tap(find.text('Attach character'));
    await tester.pumpAndSettle();
  }

  Future<void> create(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Create and play'));
    await tester.tap(find.text('Create and play'));
    await tester.pumpAndSettle();
  }

  testWidgets('offers each greeting, macros filled, and saves the choice', (
    tester,
  ) async {
    store.npcExtensions = {
      'first_mes': '{{char}} looks up at {{user}}.',
      'alternate_greetings': ['<BOT> waves to <USER>.', '   '],
    };
    await open(tester);
    await attach(tester, 'Ari');
    await attach(tester, 'Edrin');

    expect(find.byKey(_choice), findsOneWidget);
    expect(find.text('Opening greeting'), findsOneWidget);
    expect(find.byKey(const Key('opening-greeting-0')), findsOneWidget);
    expect(find.byKey(const Key('opening-greeting-1')), findsOneWidget);
    expect(find.byKey(const Key('opening-greeting-2')), findsNothing);
    expect(find.text('Edrin looks up at Ari.'), findsOneWidget);
    expect(find.text('Edrin waves to Ari.'), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('opening-greeting-0')))
          .selected,
      isTrue,
    );

    await tester.ensureVisible(find.text('Alternate 1'));
    await tester.tap(find.text('Alternate 1'));
    await tester.pump();
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('opening-greeting-1')))
          .selected,
      isTrue,
    );
    await create(tester);

    expect(store.created, isTrue);
    expect(store.openingGreeting, 1);
  });

  testWidgets('both cards offer their greetings; the player picks theirs', (
    tester,
  ) async {
    store.npcExtensions = {'first_mes': '{{char}} waves.'};
    store.userExtensions = {
      'first_mes': '{{char}} looks for {{user}}.',
      'alternate_greetings': ['   '],
    };
    await open(tester);
    await attach(tester, 'Ari');
    await attach(tester, 'Edrin');

    expect(find.byKey(_choice), findsOneWidget);
    expect(find.text("From Edrin's card"), findsOneWidget);
    expect(find.text('From your card (Ari)'), findsOneWidget);
    expect(find.text('Edrin waves.'), findsOneWidget);
    // In the player's card, {{char}} is the player and {{user}} the NPC.
    expect(find.text('Ari looks for Edrin.'), findsOneWidget);
    expect(find.byKey(const Key('opening-greeting-user-1')), findsNothing);
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('opening-greeting-0')))
          .selected,
      isTrue,
    );

    final mine = find.byKey(const Key('opening-greeting-user-0'));
    await tester.ensureVisible(mine);
    await tester.tap(mine);
    await tester.pump();
    expect(tester.widget<ListTile>(mine).selected, isTrue);
    await create(tester);

    expect(store.openingUserGreeting, 0);
    expect(store.openingGreeting, isNull);
  });

  testWidgets('only the player card greets: no choice, no headings', (
    tester,
  ) async {
    store.userExtensions = {
      'first_mes': 'One.',
      'alternate_greetings': ['Two.'],
    };
    await open(tester);
    await attach(tester, 'Ari');
    await attach(tester, 'Edrin');

    expect(find.byKey(_choice), findsOneWidget);
    expect(find.textContaining('From '), findsNothing);
    await create(tester);

    expect(store.openingUserGreeting, 0);
    expect(store.openingGreeting, isNull);
  });

  testWidgets('a card with one greeting offers no choice', (tester) async {
    store.npcExtensions = {'first_mes': 'Hello.'};
    await open(tester);
    await attach(tester, 'Ari');
    await attach(tester, 'Edrin');

    expect(find.byKey(_choice), findsNothing);
    await create(tester);

    expect(store.created, isTrue);
    expect(store.openingGreeting, isNull);
  });

  testWidgets('changing the NPC resets the choice', (tester) async {
    store.npcExtensions = {
      'first_mes': 'First.',
      'alternate_greetings': ['Second.'],
    };
    await open(tester);
    await attach(tester, 'Ari');
    await attach(tester, 'Edrin');
    await tester.ensureVisible(find.text('Alternate 1'));
    await tester.tap(find.text('Alternate 1'));
    await tester.pump();

    store.npcExtensions = {
      'first_mes': '',
      'alternate_greetings': ['Other.', 'Another.'],
    };
    await attach(tester, 'Mara', change: true);

    expect(find.text('Other.'), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('opening-greeting-1')))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ListTile>(find.byKey(const Key('opening-greeting-2')))
          .selected,
      isFalse,
    );

    store.npcExtensions = {'first_mes': 'Only one.'};
    await attach(tester, 'Lio', change: true);
    expect(find.byKey(_choice), findsNothing);
    await create(tester);

    expect(store.openingGreeting, isNull);
  });
}
