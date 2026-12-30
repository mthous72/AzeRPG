// Expand, Clear and Fill in the rest on the new campaign page (#718). The
// page uses the real generator over a mocked provider, so what the model is
// asked for and what the page does with the reply are both tested.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart'
    show CampaignType, PlayStyle, RelationshipBand;
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/screens/widgets/campaign_type_choice.dart';
import 'package:azerpg_client/screens/widgets/relationship_start_choice.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/relationship_kind_service.dart';
import 'package:azerpg_client/services/campaigns/relationship_pace_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

/// A store on a [MemoryDatabase] that records what each campaign was created
/// with.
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
  }) {
    calls.add({
      'title': title,
      'premise': premise,
      'playStyle': playStyle,
      'campaignType': campaignType,
      'relationshipStart': relationshipStart,
      'storyTone': storyTone,
      'worldRules': worldRules,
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

void main() {
  late InMemorySecureKeyStore keys;
  late _RecordingStore store;
  late MemoryDatabase database;
  late CampaignFillGenerator generator;
  final requests = <http.Request>[];
  late Map<String, Object?> answer;
  var status = 200;
  var failNext = 0;
  Object? thrown;
  String? rawReply;
  var created = <String>[];

  setUp(() async {
    requests.clear();
    created = [];
    status = 200;
    failNext = 0;
    thrown = null;
    rawReply = null;
    answer = {
      'title': 'Ash Coast',
      'premise': 'Ari carries a letter.',
      'story_tone': 'Quiet and salty',
      'world_rules': 'The tide rises nightly',
      'campaign_type': 'adventure',
      'relationship_start': 'wary',
      'play_style': 'narrative',
    };
    keys = InMemorySecureKeyStore();
    await keys.writeProviderKey('groq', 'groq-key');
    database = MemoryDatabase();
    store = _RecordingStore(database);
    generator = CampaignFillGenerator(
      testRouter(
        keys,
        defaults: const CampaignModelSettings(
          provider: 'groq',
          model: 'vision-1',
        ),
        httpClient: MockClient((request) async {
          requests.add(request);
          if (failNext > 0) {
            failNext--;
            final error = thrown;
            if (error != null) throw error;
            return http.Response('{}', 503);
          }
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': rawReply ?? jsonEncode(answer)},
                },
              ],
            }),
            status,
          );
        }),
      ),
      retryDelay: Duration.zero,
    );
  });

  Map<String, dynamic> userMessage(int index) => jsonDecode(
    (jsonDecode(requests[index].body)['messages'] as List).last['content']
        as String,
  ) as Map<String, dynamic>;

  List<String> fieldsToWrite(int index) =>
      (userMessage(index)['fields_to_write'] as List).cast<String>();

  Map<String, dynamic> sentFields(int index) =>
      userMessage(index)['fields'] as Map<String, dynamic>;

  Future<void> open(WidgetTester tester, {bool offline = false}) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: store,
          onCreated: (campaign) => created.add(campaign.title),
          playStyles: true,
          fillGenerator: offline ? null : generator,
          relationshipKind: RelationshipKindService(database),
          relationshipPace: RelationshipPaceService(MemoryDatabase()),
        ),
      ),
    );
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enter(WidgetTester tester, Finder finder, String text) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.enterText(finder, text);
    await tester.pumpAndSettle();
  }

  Future<void> attach(WidgetTester tester, String name, {String? age}) async {
    await tap(tester, find.text('Set up').first);
    await tester.enterText(find.widgetWithText(TextField, 'Name'), name);
    if (age != null) {
      await enter(tester, find.widgetWithText(TextField, 'Age'), age);
    }
    await tap(tester, find.text('Attach character'));
  }

  Finder field(String id) => find.byKey(Key('campaign-field-$id'));
  Finder suggestion(String id) => find.byKey(Key('fill-suggestion-$id'));
  Finder inReview(Finder finder) => find.descendant(
    of: find.byKey(const Key('campaign-fill-review')),
    matching: finder,
  );
  Finder inTypeBlock(Finder finder) => find.descendant(
    of: find.byKey(const Key('fill-type-start')),
    matching: finder,
  );

  String textOf(WidgetTester tester, Finder finder) =>
      tester.widget<TextField>(finder).controller!.text;

  Future<void> fill(WidgetTester tester) =>
      tap(tester, find.byKey(const Key('campaign-fill-rest')));

  /// The type choice's selected segment on the page, outside the review.
  Set<String> typeSelection(WidgetTester tester) => tester
      .widget<SegmentedButton<String>>(
        find.byKey(const Key('campaign-type-choice')).first,
      )
      .selected;

  group('the default type (#1067)', () {
    Future<Map<String, Object?>> create(WidgetTester tester) async {
      await enter(tester, field('title'), 'Ash Coast');
      await tap(tester, find.text('Create and play'));
      return store.calls.single;
    }

    testWidgets('two characters make a relationship, Story (no dice)', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');

      final call = await create(tester);
      expect(call['campaignType'], CampaignType.relationship);
      expect(call['relationshipStart'], RelationshipBand.uncertain);
      expect(call['playStyle'], PlayStyle.narrative);
    });

    testWidgets('one character makes an adventure, D&D 5e', (tester) async {
      await open(tester);
      await attach(tester, 'Ari');

      final call = await create(tester);
      expect(call['campaignType'], CampaignType.adventure);
      expect(call['playStyle'], PlayStyle.rules);
    });

    testWidgets('a play style chosen first stays with a second character', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await tap(tester, find.text('Story (no dice)'));
      await tap(tester, find.text('D&D 5e'));
      await attach(tester, 'Edrin');

      final call = await create(tester);
      expect(call['campaignType'], CampaignType.relationship);
      expect(call['playStyle'], PlayStyle.rules);
    });

    testWidgets('a chosen adventure stays when a character is edited', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.text('Adventure'));
      await tap(tester, find.text('Edit').last);
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Bree');
      await tap(tester, find.text('Save character'));
      expect(find.text('Bree'), findsWidgets);

      final call = await create(tester);
      expect(call['campaignType'], CampaignType.adventure);
      expect(call['playStyle'], PlayStyle.rules);
    });

    testWidgets('choosing a pace keeps the relationship in Fill in the rest', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.byKey(const Key('relationship-pace-slow')));

      await fill(tester);

      expect(fieldsToWrite(0), isNot(contains('campaign_type')));
    });
  });

  group('the kind of relationship (#1146)', () {
    Finder kind(String kind) => find.byKey(Key('relationship-kind-$kind'));

    Future<Object?> create(WidgetTester tester) async {
      await enter(tester, field('title'), 'Ash Coast');
      await tap(tester, find.text('Create and play'));
      return (await database.list('campaigns')).single['relationship_kind'];
    }

    testWidgets('is offered once there are two, and saved', (tester) async {
      await open(tester);
      await attach(tester, 'Ari');
      expect(kind('friendship'), findsNothing);
      await attach(tester, 'Edrin');
      await tap(tester, kind('friendship'));

      expect(await create(tester), 'friendship');
    });

    testWidgets('is not a romance without two adult ages', (tester) async {
      await open(tester);
      await attach(tester, 'Ari', age: '25');
      await attach(tester, 'Edrin');
      expect(find.textContaining('need an adult age'), findsOneWidget);
      await tap(tester, kind('romance'));

      expect(await create(tester), isNull);
    });

    testWidgets('can be a romance between two adults', (tester) async {
      await open(tester);
      await attach(tester, 'Ari', age: '25');
      await attach(tester, 'Edrin', age: '40');
      await tap(tester, kind('romance'));

      expect(await create(tester), 'romance');
    });
  });

  group('Expand and Clear', () {
    const fields = {
      'title': ('title', 'Campaign title'),
      'premise': ('premise', 'Premise'),
      'story-tone': ('story_tone', 'Story and tone'),
      'world-rules': ('world_rules', 'World rules'),
    };

    for (final MapEntry(key: id, value: (key, label)) in fields.entries) {
      testWidgets('Expand builds on the text in $label; Clear and Undo', (
        tester,
      ) async {
        await open(tester);
        await enter(tester, field(id), 'my own words');

        await tap(tester, find.byKey(Key('campaign-expand-$id')));

        expect(requests, hasLength(1));
        expect(fieldsToWrite(0), [key]);
        expect(sentFields(0)[key], 'my own words');
        expect(textOf(tester, field(id)), answer[key]);

        await tap(tester, find.byKey(Key('campaign-undo-$id')));
        expect(textOf(tester, field(id)), 'my own words');

        await tap(tester, find.byKey(Key('campaign-clear-$id')));
        expect(textOf(tester, field(id)), isEmpty);
        await tap(tester, find.byKey(Key('campaign-undo-$id')));
        expect(textOf(tester, field(id)), 'my own words');
        // Expand never created anything.
        expect(store.calls, isEmpty);
      });
    }

    testWidgets('offline: no Fill in the rest, Expand is off, Clear works', (
      tester,
    ) async {
      await open(tester, offline: true);
      await enter(tester, field('premise'), 'A letter');

      expect(find.byKey(const Key('campaign-fill-rest')), findsNothing);
      expect(find.byKey(const Key('campaign-fill-help')), findsNothing);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const Key('campaign-expand-premise')),
            )
            .onPressed,
        isNull,
      );
      await tap(tester, find.byKey(const Key('campaign-clear-premise')));
      expect(textOf(tester, field('premise')), isEmpty);
      expect(requests, isEmpty);
    });
  });

  group('Fill in the rest', () {
    testWidgets('a helper line explains it, and Expand and Clear have tips', (
      tester,
    ) async {
      await open(tester);
      expect(find.byKey(const Key('campaign-fill-help')), findsOneWidget);
      expect(find.text('Add detail to your text'), findsNothing);
      expect(
        tester
            .widget<Tooltip>(
              find.ancestor(
                of: find.byKey(const Key('campaign-expand-premise')),
                matching: find.byType(Tooltip),
              ),
            )
            .message,
        'Add detail to your text',
      );
      expect(
        tester
            .widget<Tooltip>(
              find.ancestor(
                of: find.byKey(const Key('campaign-clear-premise')),
                matching: find.byType(Tooltip),
              ),
            )
            .message,
        'Empty this field. Undo brings it back.',
      );
    });

    testWidgets('needs a character', (tester) async {
      await open(tester);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('campaign-fill-rest')))
            .onPressed,
        isNull,
      );
      await attach(tester, 'Ari');
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('campaign-fill-rest')))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets(
      'with one character it fills only the empty fields and keeps the '
      "player's text",
      (tester) async {
        await open(tester);
        await attach(tester, 'Ari');
        await enter(tester, field('title'), 'My own title');

        await fill(tester);

        expect(requests, hasLength(1));
        // One character: an adventure, so no type or start, and play style is
        // never filled.
        expect(
          fieldsToWrite(0),
          unorderedEquals(['premise', 'story_tone', 'world_rules']),
        );
        expect(sentFields(0)['title'], 'My own title');
        expect(requests.single.body, contains('Ari'));
        expect(suggestion('premise'), findsOneWidget);
        expect(suggestion('story-tone'), findsOneWidget);
        expect(suggestion('world-rules'), findsOneWidget);
        expect(suggestion('title'), findsNothing);
        expect(inReview(find.text('Ari carries a letter.')), findsOneWidget);
        expect(find.byKey(const Key('fill-type-start')), findsNothing);
        expect(textOf(tester, field('title')), 'My own title');
      },
    );

    testWidgets('nothing is applied before Accept, and Accept applies it', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await fill(tester);

      expect(textOf(tester, field('premise')), isEmpty);
      expect(textOf(tester, field('title')), isEmpty);
      expect(textOf(tester, field('story-tone')), isEmpty);
      expect(store.calls, isEmpty);
      expect(created, isEmpty);

      await tap(tester, find.byKey(const Key('fill-accept')));

      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('title')), 'Ash Coast');
      expect(textOf(tester, field('premise')), 'Ari carries a letter.');
      expect(textOf(tester, field('story-tone')), 'Quiet and salty');
      expect(textOf(tester, field('world-rules')), 'The tide rises nightly');
      // Still nothing saved until Create.
      expect(store.calls, isEmpty);
    });

    testWidgets('Discard leaves the form as it was', (tester) async {
      await open(tester);
      await attach(tester, 'Ari');
      await enter(tester, field('premise'), 'Mine');
      await fill(tester);

      await tap(tester, find.byKey(const Key('fill-discard')));

      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('premise')), 'Mine');
      expect(textOf(tester, field('title')), isEmpty);
      expect(store.calls, isEmpty);
    });

    testWidgets(
      'Accept keeps what the player typed while the review was open',
      (tester) async {
        await open(tester);
        await attach(tester, 'Ari');
        await fill(tester);
        await enter(tester, field('premise'), 'Typed meanwhile');

        await tap(tester, find.byKey(const Key('fill-accept')));

        expect(textOf(tester, field('premise')), 'Typed meanwhile');
        expect(textOf(tester, field('title')), 'Ash Coast');
      },
    );

    testWidgets('a suggestion can be edited, regenerated and cleared', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await fill(tester);

      await enter(tester, suggestion('premise'), 'Edited by hand');
      expect(textOf(tester, suggestion('premise')), 'Edited by hand');

      answer['premise'] = 'A second premise.';
      await tap(tester, find.byKey(const Key('fill-regenerate-premise')));
      expect(requests, hasLength(2));
      expect(fieldsToWrite(1), ['premise']);
      expect(textOf(tester, suggestion('premise')), 'A second premise.');
      // The other suggestions stay.
      expect(textOf(tester, suggestion('story-tone')), 'Quiet and salty');

      await tap(tester, find.byKey(const Key('fill-clear-premise')));
      expect(suggestion('premise'), findsNothing);
      expect(suggestion('story-tone'), findsOneWidget);

      // An edited suggestion is what Accept applies.
      await enter(tester, suggestion('world-rules'), 'Edited rules');
      await tap(tester, find.byKey(const Key('fill-accept')));
      expect(textOf(tester, field('premise')), isEmpty);
      expect(textOf(tester, field('world-rules')), 'Edited rules');
    });

    testWidgets('Create never asks the model', (tester) async {
      await open(tester);
      await attach(tester, 'Ari');
      await enter(tester, field('title'), 'Typed title');

      await tap(tester, find.text('Create and play'));

      expect(requests, isEmpty);
      expect(store.calls.single['title'], 'Typed title');
      expect(store.calls.single['storyTone'], '');
      expect(created, ['Typed title']);
    });

    testWidgets('a single character never gets a relationship', (tester) async {
      answer['campaign_type'] = 'relationship';
      await open(tester);
      await attach(tester, 'Ari');

      await fill(tester);

      expect(fieldsToWrite(0), isNot(contains('campaign_type')));
      expect(fieldsToWrite(0), isNot(contains('relationship_start')));
      expect(fieldsToWrite(0), isNot(contains('play_style')));
      expect(find.byKey(const Key('fill-type-start')), findsNothing);
      await tap(tester, find.byKey(const Key('fill-accept')));
      await tap(tester, find.text('Create and play'));
      expect(store.calls.single['campaignType'], CampaignType.adventure);
    });

    testWidgets(
      'an adventure shows the type with "does not apply" and no start choice',
      (tester) async {
        await open(tester);
        await attach(tester, 'Ari');
        await attach(tester, 'Edrin');

        await fill(tester);

        expect(
          fieldsToWrite(0),
          containsAll(['campaign_type', 'relationship_start']),
        );
        expect(fieldsToWrite(0), isNot(contains('play_style')));
        expect(find.byKey(const Key('fill-type-start')), findsOneWidget);
        expect(inTypeBlock(find.text('Adventure')), findsWidgets);
        expect(
          inTypeBlock(find.byKey(const Key('fill-start-na'))),
          findsOneWidget,
        );
        expect(
          find.text('Relationship start does not apply to an adventure.'),
          findsOneWidget,
        );
        expect(inTypeBlock(find.byType(RelationshipStartChoice)), findsNothing);

        await tap(tester, find.byKey(const Key('fill-accept')));
        expect(typeSelection(tester), {CampaignType.adventure});
        expect(find.byType(RelationshipStartChoice), findsNothing);

        await tap(tester, find.text('Create and play'));
        expect(store.calls.single['campaignType'], CampaignType.adventure);
        expect(
          store.calls.single['relationshipStart'],
          RelationshipBand.uncertain,
        );
        expect(store.calls.single['title'], 'Ash Coast');
      },
    );

    testWidgets(
      'a relationship shows type and start together, and Create stores them',
      (tester) async {
        answer['campaign_type'] = 'relationship';
        await open(tester);
        await attach(tester, 'Ari');
        await attach(tester, 'Edrin');

        await fill(tester);

        expect(
          inTypeBlock(find.text('Relationship, starting: Wary')),
          findsOneWidget,
        );
        expect(inTypeBlock(find.byType(CampaignTypeChoice)), findsOneWidget);
        expect(
          inTypeBlock(find.byType(RelationshipStartChoice)),
          findsOneWidget,
        );
        expect(find.byKey(const Key('fill-start-na')), findsNothing);
        // Not applied yet: still the default, starting at Strangers.
        expect(typeSelection(tester), {CampaignType.relationship});
        expect(
          tester
              .widget<ListTile>(
                find.byKey(const Key('relationship-start-uncertain')).first,
              )
              .selected,
          isTrue,
        );

        await tap(tester, find.byKey(const Key('fill-accept')));

        expect(typeSelection(tester), {CampaignType.relationship});
        expect(
          tester
              .widget<ListTile>(
                find.byKey(const Key('relationship-start-wary')),
              )
              .selected,
          isTrue,
        );
        await tap(tester, find.text('Create and play'));
        expect(store.calls.single, {
          'title': 'Ash Coast',
          'premise': 'Ari carries a letter.',
          'playStyle': PlayStyle.narrative,
          'campaignType': CampaignType.relationship,
          'relationshipStart': RelationshipBand.wary,
          'storyTone': 'Quiet and salty',
          'worldRules': 'The tide rises nightly',
        });
      },
    );

    testWidgets('the suggested type and start can be edited and regenerated', (
      tester,
    ) async {
      answer['campaign_type'] = 'relationship';
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await fill(tester);

      await tap(
        tester,
        inTypeBlock(find.byKey(const Key('relationship-start-close'))),
      );
      expect(
        inTypeBlock(find.text('Relationship, starting: Close')),
        findsOneWidget,
      );

      // A failed start keeps the previous one.
      answer['relationship_start'] = 'not-a-band';
      await tap(tester, find.byKey(const Key('fill-regenerate-type')));
      expect(requests, hasLength(3));
      expect(fieldsToWrite(1), ['campaign_type']);
      expect(fieldsToWrite(2), ['relationship_start']);
      expect(
        inTypeBlock(find.text('Relationship, starting: Close')),
        findsOneWidget,
      );

      // The type becomes an adventure: the start is dropped.
      answer['campaign_type'] = 'adventure';
      await tap(tester, find.byKey(const Key('fill-regenerate-type')));
      expect(requests, hasLength(4));
      expect(
        inTypeBlock(find.byKey(const Key('fill-start-na'))),
        findsOneWidget,
      );

      // Editing it back to a relationship starts at Strangers.
      await tap(tester, inTypeBlock(find.text('Relationship')));
      expect(
        inTypeBlock(find.text('Relationship, starting: Strangers')),
        findsOneWidget,
      );

      await tap(tester, find.byKey(const Key('fill-clear-type')));
      expect(find.byKey(const Key('fill-type-start')), findsNothing);
      expect(suggestion('premise'), findsOneWidget);
      await tap(tester, find.byKey(const Key('fill-accept')));
      // The cleared suggestion leaves the default.
      expect(typeSelection(tester), {CampaignType.relationship});
    });

    testWidgets('a type the player chose is never replaced', (tester) async {
      answer['campaign_type'] = 'relationship';
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.text('Adventure'));

      await fill(tester);

      expect(fieldsToWrite(0), isNot(contains('campaign_type')));
      expect(fieldsToWrite(0), isNot(contains('relationship_start')));
      expect(sentFields(0)['campaign_type'], CampaignType.adventure);
      expect(find.byKey(const Key('fill-type-start')), findsNothing);

      await tap(tester, find.byKey(const Key('fill-accept')));
      expect(typeSelection(tester), {CampaignType.adventure});
      await tap(tester, find.text('Create and play'));
      expect(store.calls.single['campaignType'], CampaignType.adventure);
    });

    testWidgets(
      'a chosen relationship keeps its type; only its start is suggested',
      (tester) async {
        answer['campaign_type'] = 'adventure';
        answer['relationship_start'] = 'close';
        await open(tester);
        await attach(tester, 'Ari');
        await attach(tester, 'Edrin');
        // Chose an adventure, then a relationship.
        await tap(tester, find.text('Adventure'));
        await tap(tester, find.text('Relationship'));

        await fill(tester);

        expect(fieldsToWrite(0), isNot(contains('campaign_type')));
        expect(fieldsToWrite(0), contains('relationship_start'));
        expect(inTypeBlock(find.byType(CampaignTypeChoice)), findsNothing);
        expect(
          inTypeBlock(find.text('Relationship, starting: Close')),
          findsOneWidget,
        );

        await tap(tester, find.byKey(const Key('fill-accept')));
        expect(typeSelection(tester), {CampaignType.relationship});
        await tap(tester, find.text('Create and play'));
        expect(store.calls.single['campaignType'], CampaignType.relationship);
        expect(store.calls.single['relationshipStart'], RelationshipBand.close);
      },
    );

    testWidgets('a start the player chose is kept', (tester) async {
      answer['campaign_type'] = 'adventure';
      await open(tester);
      await attach(tester, 'Ari');
      await attach(tester, 'Edrin');
      await tap(tester, find.byKey(const Key('relationship-start-hostile')));

      await fill(tester);

      // Choosing where it starts chooses a relationship too (#1067).
      expect(fieldsToWrite(0), isNot(contains('campaign_type')));
      expect(fieldsToWrite(0), isNot(contains('relationship_start')));
      expect(find.byKey(const Key('fill-type-start')), findsNothing);
      await tap(tester, find.byKey(const Key('fill-accept')));
      await tap(tester, find.text('Create and play'));
      expect(store.calls.single['relationshipStart'], RelationshipBand.hostile);
    });

    testWidgets('a provider failure shows a message and keeps the form', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await enter(tester, field('title'), 'Mine');
      status = 500;

      await fill(tester);

      expect(find.textContaining('Could not fill in the rest'), findsOneWidget);
      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('title')), 'Mine');
      // The button works again.
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('campaign-fill-rest')))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('a failed regenerate keeps the suggestions', (tester) async {
      await open(tester);
      await attach(tester, 'Ari');
      await fill(tester);
      status = 500;

      await tap(tester, find.byKey(const Key('fill-regenerate-premise')));

      expect(find.textContaining('Could not regenerate'), findsOneWidget);
      expect(textOf(tester, suggestion('premise')), 'Ari carries a letter.');
      expect(suggestion('title'), findsOneWidget);
    });

    group('failures (#720)', () {
      Finder retry() => find.byKey(const Key('campaign-fill-retry'));

      testWidgets('no key keeps the typed title and points to Providers', (
        tester,
      ) async {
        await keys.deleteProviderKey('groq');
        await open(tester);
        await attach(tester, 'Ari');
        await enter(tester, field('title'), 'Mine');

        await fill(tester);

        expect(find.textContaining('Tools › Providers'), findsOneWidget);
        expect(textOf(tester, field('title')), 'Mine');
        expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
        expect(retry(), findsNothing);
        expect(requests, isEmpty);
      });

      testWidgets('a refusal is worded for text and has no retry', (
        tester,
      ) async {
        rawReply = "I can't continue with this scene.";
        await open(tester);
        await attach(tester, 'Ari');
        await enter(tester, field('title'), 'Mine');

        await fill(tester);

        expect(find.textContaining('declined to write this'), findsOneWidget);
        expect(find.textContaining('another model'), findsOneWidget);
        expect(textOf(tester, field('title')), 'Mine');
        expect(retry(), findsNothing);
      });

      testWidgets('a 503 shows Try again, which fills the review', (
        tester,
      ) async {
        failNext = 2;
        await open(tester);
        await attach(tester, 'Ari');
        await enter(tester, field('title'), 'Mine');

        await fill(tester);

        expect(
          find.textContaining('Your text is kept. Tap again to retry.'),
          findsOneWidget,
        );
        expect(requests, hasLength(2));
        expect(retry(), findsOneWidget);
        expect(textOf(tester, field('title')), 'Mine');

        await tap(tester, retry());

        expect(find.byKey(const Key('campaign-fill-review')), findsOneWidget);
        expect(retry(), findsNothing);
        expect(textOf(tester, field('title')), 'Mine');
      });

      testWidgets('a timeout keeps the form', (tester) async {
        failNext = 2;
        thrown = TimeoutException('slow');
        await open(tester);
        await attach(tester, 'Ari');
        await enter(tester, field('premise'), 'Mine');

        await fill(tester);

        expect(
          find.textContaining('Could not fill in the rest'),
          findsOneWidget,
        );
        expect(retry(), findsOneWidget);
        expect(textOf(tester, field('premise')), 'Mine');
        expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      });

      testWidgets('bad JSON says it was not readable and can retry', (
        tester,
      ) async {
        rawReply = 'not json at all';
        await open(tester);
        await attach(tester, 'Ari');
        await enter(tester, field('title'), 'Mine');

        await fill(tester);

        expect(find.textContaining("reply could not be read"), findsOneWidget);
        expect(textOf(tester, field('title')), 'Mine');
        expect(retry(), findsOneWidget);

        rawReply = null;
        await tap(tester, retry());

        expect(find.byKey(const Key('campaign-fill-review')), findsOneWidget);
      });

      testWidgets('a failed Expand keeps the typed text', (tester) async {
        failNext = 2;
        await open(tester);
        await enter(tester, field('premise'), 'Typed words');

        await tap(tester, find.byKey(const Key('campaign-expand-premise')));

        expect(find.textContaining('Could not expand Premise'), findsOneWidget);
        expect(textOf(tester, field('premise')), 'Typed words');
      });

      testWidgets('a failed Regenerate keeps the suggestions and can retry', (
        tester,
      ) async {
        await open(tester);
        await attach(tester, 'Ari');
        await fill(tester);
        failNext = 2;

        await tap(tester, find.byKey(const Key('fill-regenerate-premise')));

        expect(find.textContaining('Could not regenerate'), findsOneWidget);
        expect(textOf(tester, suggestion('premise')), 'Ari carries a letter.');
        expect(suggestion('title'), findsOneWidget);

        answer = {...answer, 'premise': 'A new premise.'};
        await tap(tester, retry());

        expect(textOf(tester, suggestion('premise')), 'A new premise.');
        expect(retry(), findsNothing);
      });
    });

    testWidgets('a partly invalid reply shows the valid fields', (
      tester,
    ) async {
      answer = {'title': '', 'premise': 'Only this', 'story_tone': 7};
      await open(tester);
      await attach(tester, 'Ari');

      await fill(tester);

      expect(suggestion('premise'), findsOneWidget);
      expect(suggestion('title'), findsNothing);
      expect(suggestion('story-tone'), findsNothing);
      expect(suggestion('world-rules'), findsNothing);
    });

    testWidgets('a reply with nothing usable says so', (tester) async {
      answer = {};
      await open(tester);
      await attach(tester, 'Ari');

      await fill(tester);

      expect(
        find.text('No usable suggestions came back. Try again.'),
        findsOneWidget,
      );
    });

    testWidgets('with every field typed there is nothing to ask', (
      tester,
    ) async {
      await open(tester);
      await attach(tester, 'Ari');
      await enter(tester, field('title'), 'T');
      await enter(tester, field('premise'), 'P');
      await enter(tester, field('story-tone'), 'S');
      await enter(tester, field('world-rules'), 'W');

      await fill(tester);

      expect(requests, isEmpty);
      expect(
        find.text('Nothing to fill in. Every field has text.'),
        findsOneWidget,
      );
    });
  });

  group('leaving with unsaved text (#537)', () {
    testWidgets('story and tone and world rules count as changes', (
      tester,
    ) async {
      for (final id in ['story-tone', 'world-rules']) {
        await open(tester);
        expect(
          tester
              .widget<PopScope>(find.byWidgetPredicate((w) => w is PopScope))
              .canPop,
          isTrue,
        );

        await enter(tester, field(id), 'typed');

        expect(
          tester
              .widget<PopScope>(find.byWidgetPredicate((w) => w is PopScope))
              .canPop,
          isFalse,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
