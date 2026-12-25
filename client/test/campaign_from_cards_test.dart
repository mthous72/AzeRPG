// A campaign made from cards with Advanced features off (#432): the
// player's character, any NPCs, and Play.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show CampaignType, PlayStyle, maxCampaignNpcs;
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/widgets/campaign_type_choice.dart';
import 'package:azerpg_client/screens/widgets/play_style_choice.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/same_name.dart';
import 'support/memory_database.dart';
import 'support/png_fixtures.dart';

/// A store on [database] that records what each campaign was created with.
class _RecordingStore extends LocalCampaignStore {
  _RecordingStore(MemoryDatabase database)
    : super(
        campaigns: LocalCampaignRepository(database),
        characters: LocalCharacterRepository(database),
        snapshots: LocalSnapshotRepository(database),
        settings: LocalSettingsRepository(database),
      );

  final calls = <Map<String, Object?>>[];

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = PlayStyle.rules,
    String campaignType = CampaignType.adventure,
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = 'uncertain',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) {
    calls.add({
      'title': title,
      'premise': premise,
      'user': userCharacterId,
      'primary': primaryNpcId,
      'others': additionalNpcIds,
      'playStyle': playStyle,
      'campaignType': campaignType,
      'contentLimits': contentLimits,
      'openingGreeting': openingGreeting,
      'openingUserGreeting': openingUserGreeting,
      'relationshipStart': relationshipStart,
      'storyTone': storyTone,
      'worldRules': worldRules,
      'copies': characterCopies,
    });
    return super.createCampaign(
      title: title,
      premise: premise,
      userCharacterId: userCharacterId,
      primaryNpcId: primaryNpcId,
      additionalNpcIds: additionalNpcIds,
      playStyle: playStyle,
      campaignType: campaignType,
      contentLimits: contentLimits,
      openingGreeting: openingGreeting,
      openingUserGreeting: openingUserGreeting,
      relationshipStart: relationshipStart,
      storyTone: storyTone,
      worldRules: worldRules,
      characterCopies: characterCopies,
    );
  }
}

PickedFile card(String name) {
  final bytes = utf8.encode(
    jsonEncode(
      charaCardV2(name: name, data: {'first_mes': '{{char}} greets {{user}}.'}),
    ),
  );
  return PickedFile(
    name: '${name.toLowerCase().trim()}.json',
    size: bytes.length,
    bytes: bytes,
  );
}

void main() {
  late MemoryDatabase database;
  late _RecordingStore store;
  late List<PickedFile> files;
  CampaignSummary? created;

  setUp(() {
    database = MemoryDatabase();
    store = _RecordingStore(database);
    files = [];
    created = null;
  });

  Future<void> open(WidgetTester tester) async {
    // A tall spread, so the book's lazy lists build every row.
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: store,
          onCreated: (campaign) => created = campaign,
          playStyles: true,
          contentLimits: true,
          advancedFeatures: false,
          pickFile: () async => files.isEmpty ? null : files.removeAt(0),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  /// Imports the card named [name] with the button [key].
  Future<void> importCard(WidgetTester tester, Key key, String name) async {
    files.add(card(name));
    await tapKey(tester, key);
    final use = find.text('Use this character');
    await tester.ensureVisible(use);
    await tester.pumpAndSettle();
    await tester.tap(use);
    await tester.pumpAndSettle();
    // A name already saved is asked about (#974): keep both, so the
    // campaign's own check on names is what is tested.
    await answerSameName(tester);
    expect(find.byType(CharacterSetupPage), findsNothing);
  }

  Future<void> importCharacter(WidgetTester tester, String name) =>
      importCard(tester, const Key('simple-character'), name);

  Future<void> addNpc(WidgetTester tester, String name) =>
      importCard(tester, const Key('simple-add-npc'), name);

  ButtonStyleButton button(WidgetTester tester, String key) =>
      tester.widget<ButtonStyleButton>(find.byKey(Key(key)));

  Future<void> play(WidgetTester tester) async {
    await tapKey(tester, const Key('simple-play'));
    expect(created, isNotNull);
  }

  testWidgets('opened for the player\'s own card (#1165), it asks for the '
      'file at once', (tester) async {
    var asked = 0;
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: store,
          onCreated: (_) {},
          advancedFeatures: false,
          importCardOnOpen: true,
          pickFile: () async {
            asked++;
            return null;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CharacterSetupPage), findsOneWidget);
    expect(asked, 1);
  });

  testWidgets('shows only the character, the NPCs and Play', (tester) async {
    await open(tester);

    expect(find.text('Your character'), findsOneWidget);
    expect(find.text('NPCs'), findsOneWidget);
    expect(
      find.text('None yet. The story can start without one.'),
      findsOneWidget,
    );
    expect(find.text('Add an NPC'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Campaign title'), findsNothing);
    expect(find.text('Premise'), findsNothing);
    expect(find.byType(CampaignTypeChoice), findsNothing);
    expect(find.byType(PlayStyleChoice), findsNothing);
    expect(find.byKey(const Key('content-limits-section')), findsNothing);
    expect(find.byKey(const Key('opening-greeting')), findsNothing);
    expect(find.text('Create and play'), findsNothing);
  });

  testWidgets('Play waits for the character', (tester) async {
    await open(tester);
    expect(button(tester, 'simple-play').onPressed, isNull);

    await addNpc(tester, 'Brann');
    expect(button(tester, 'simple-play').onPressed, isNull);

    await importCharacter(tester, 'Aria');
    expect(find.text('Aria'), findsOneWidget);
    expect(find.text('Change'), findsOneWidget);
    expect(button(tester, 'simple-play').onPressed, isNotNull);
  });

  testWidgets('with no NPC: no main NPC, a story, an adventure', (
    tester,
  ) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await play(tester);

    final call = store.calls.single;
    expect(call['title'], "Aria's story");
    expect(call['premise'], '');
    expect(call['primary'], isNull);
    expect(call['others'], isEmpty);
    expect(call['playStyle'], PlayStyle.narrative);
    expect(call['campaignType'], CampaignType.adventure);
    expect(call['contentLimits'], isNull);
    expect(call['openingGreeting'], isNull);
    expect(created!.title, "Aria's story");
  });

  testWidgets('the relationship choice is Strangers by default (#1067)', (
    tester,
  ) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    // With no NPC there is no one to feel anything.
    expect(find.byKey(const Key('relationship-start-choice')), findsNothing);
    await addNpc(tester, 'Brann');

    expect(
      find.text('Relationship: how do they feel about you?'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ListTile>(
            find.byKey(const Key('relationship-start-uncertain')),
          )
          .selected,
      isTrue,
    );
    await play(tester);

    expect(store.calls.single['campaignType'], CampaignType.relationship);
    expect(store.calls.single['playStyle'], PlayStyle.narrative);
    expect(store.calls.single['relationshipStart'], 'uncertain');
  });

  testWidgets('choosing Off makes an adventure (#1067)', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');
    await tapKey(tester, const Key('relationship-start-off'));
    await play(tester);

    expect(store.calls.single['campaignType'], CampaignType.adventure);
    expect(store.calls.single['playStyle'], PlayStyle.narrative);
    expect(store.calls.single['relationshipStart'], 'uncertain');
  });

  testWidgets('the default relationship is not an unsaved change (#1067)', (
    tester,
  ) async {
    await open(tester);

    expect(
      tester
          .widget<PopScope>(
            find
                .descendant(
                  of: find.byType(CampaignCreationPage),
                  matching: find.byWidgetPredicate((w) => w is PopScope),
                )
                .first,
          )
          .canPop,
      isTrue,
    );
  });

  testWidgets('choosing Close makes a relationship that starts close (#648)', (
    tester,
  ) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');
    await tapKey(tester, const Key('relationship-start-close'));
    await play(tester);

    expect(store.calls.single['campaignType'], CampaignType.relationship);
    expect(store.calls.single['playStyle'], PlayStyle.narrative);
    expect(store.calls.single['relationshipStart'], 'close');
  });

  testWidgets('choosing Strangers makes a relationship that starts as '
      'strangers (#648)', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');
    await tapKey(tester, const Key('relationship-start-uncertain'));
    await play(tester);

    expect(store.calls.single['campaignType'], CampaignType.relationship);
    expect(store.calls.single['relationshipStart'], 'uncertain');
  });

  testWidgets('both cards greet: the player picks the opening (#477)', (
    tester,
  ) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');

    expect(find.byKey(const Key('opening-greeting')), findsOneWidget);
    expect(find.text("From Brann's card"), findsOneWidget);
    expect(find.text('From your card (Aria)'), findsOneWidget);
    expect(find.text('Brann greets Aria.'), findsOneWidget);
    expect(find.text('Aria greets Brann.'), findsOneWidget);
    await tapKey(tester, const Key('opening-greeting-user-0'));
    await play(tester);

    expect(store.calls.single['openingUserGreeting'], 0);
    expect(store.calls.single['openingGreeting'], isNull);
  });

  testWidgets('removing the main NPC clears the pick (#477)', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');
    await tapKey(tester, const Key('opening-greeting-user-0'));

    await tapKey(tester, const Key('simple-npc-remove-0'));

    expect(find.byKey(const Key('opening-greeting')), findsNothing);
    await play(tester);
    expect(store.calls.single['openingUserGreeting'], isNull);
  });

  testWidgets('with one NPC: the main NPC', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');
    expect(find.text('Main NPC'), findsOneWidget);
    expect(find.text('Add another NPC'), findsOneWidget);
    await play(tester);

    final call = store.calls.single;
    expect(call['title'], 'Aria & Brann');
    final primary = call['primary'] as String;
    expect((await database.get('characters', primary))!['name'], 'Brann');
    expect(call['others'], isEmpty);
  });

  testWidgets('with three NPCs: the first is main, the others join', (
    tester,
  ) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    for (final name in ['Brann', 'Cora', 'Dov']) {
      await addNpc(tester, name);
    }
    expect(find.text('Main NPC'), findsOneWidget);
    expect(find.text('Joins the cast'), findsNWidgets(2));
    await play(tester);

    final call = store.calls.single;
    expect(call['title'], 'Aria, Brann & 2 more');
    Future<String> name(Object? id) async =>
        (await database.get('characters', id as String))!['name'] as String;
    expect(await name(call['primary']), 'Brann');
    expect(
      [for (final id in call['others'] as List) await name(id)],
      ['Cora', 'Dov'],
    );
  });

  testWidgets('Add is disabled at the limit', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    for (var i = 0; i < maxCampaignNpcs; i++) {
      await addNpc(tester, 'Npc $i');
    }

    expect(button(tester, 'simple-add-npc').onPressed, isNull);
    expect(
      find.text('A new campaign can start with up to 6 NPCs.'),
      findsOneWidget,
    );
    await play(tester);
    expect(store.calls.single['others'], hasLength(maxCampaignNpcs - 1));
  });

  testWidgets('Remove takes an NPC out; the next becomes main', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');
    await addNpc(tester, 'Brann');
    await addNpc(tester, 'Cora');

    await tapKey(tester, const Key('simple-npc-remove-0'));

    expect(find.text('Brann'), findsNothing);
    final main = find.byKey(const Key('simple-npc-0'));
    expect(
      find.descendant(of: main, matching: find.text('Cora')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: main, matching: find.text('Main NPC')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('simple-npc-1')), findsNothing);
    await play(tester);
    expect(store.calls.single['title'], 'Aria & Cora');
  });

  testWidgets('a name another character has is refused', (tester) async {
    await open(tester);
    await importCharacter(tester, 'Aria');

    await addNpc(tester, ' aria');
    expect(
      find.text(
        'Another character is already called aria. '
        'Choose a different card.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('simple-npc-0')), findsNothing);

    await addNpc(tester, 'Brann');
    expect(find.textContaining('already called'), findsNothing);
    await addNpc(tester, 'BRANN');
    expect(find.byKey(const Key('simple-npc-1')), findsNothing);

    // A new character card may not take an NPC's name either.
    await importCharacter(tester, 'Brann');
    expect(find.textContaining('already called Brann'), findsOneWidget);
    expect(find.text('Aria'), findsOneWidget);
  });

  for (final npcs in [
    <String>[],
    ['Brann'],
    ['Brann', 'Cora', 'Dov'],
  ]) {
    testWidgets('with ${npcs.length} NPCs, the campaign plays its opening', (
      tester,
    ) async {
      await open(tester);
      await importCharacter(tester, 'Aria');
      for (final name in npcs) {
        await addNpc(tester, name);
      }
      await play(tester);

      final provider = OfflineTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
      );
      final narration = <String>[];
      await tester.runAsync(() async {
        await for (final event in provider.stream(
          TurnTrace('r'),
          campaignId: created!.id,
          playerInput: '',
          opening: true,
        )) {
          if (event case TurnNarration(:final text)) narration.add(text);
        }
      });

      expect(
        narration.join(),
        npcs.isEmpty
            // With no NPC, the player's own card greets (#477).
            ? 'Aria greets you.'
            // The main NPC's first greeting.
            : 'Brann greets Aria.',
      );
    });
  }
}
