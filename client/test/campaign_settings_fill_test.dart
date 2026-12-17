// Expand, Clear and Regenerate from cards on the campaign settings page
// (#719). The page uses the real generator over a mocked provider, and the
// device character library on a MemoryDatabase, so what the model is asked
// for and what the page does with the reply are both tested.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/screens/widgets/campaign_fill_review.dart';
import 'package:azerpg_client/screens/widgets/house_rules_field.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/settings/default_engine_rules_store.dart';
import 'package:azerpg_client/services/settings/default_house_rules_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

Map<String, dynamic> _card(String id, String name, String role) => {
  'id': id,
  'name': name,
  'role': role,
  'description': 'A person called $name.',
  'aliases': <String>[],
  'goals': ['Mend nets'],
  'personality': ['Gruff'],
  'extensions': <String, dynamic>{},
};

void main() {
  late InMemorySecureKeyStore keys;
  late MemoryDatabase database;
  late CampaignFillGenerator generator;
  final requests = <http.Request>[];
  late Map<String, Object?> answer;
  var status = 200;
  var failNext = 0;
  Object? thrown;
  var rawReply = '';
  Completer<void>? hold;

  setUp(() async {
    requests.clear();
    status = 200;
    failNext = 0;
    thrown = null;
    rawReply = '';
    hold = null;
    answer = {
      'story_tone': 'Quiet and salty',
      'world_rules': 'The tide rises nightly',
      'custom_instructions': 'Favor NPC reactions',
    };
    keys = InMemorySecureKeyStore();
    await keys.writeProviderKey('groq', 'groq-key');
    database = MemoryDatabase();
    generator = CampaignFillGenerator(
      testRouter(
        keys,
        defaults: const CampaignModelSettings(
          provider: 'groq',
          model: 'vision-1',
        ),
        httpClient: MockClient((request) async {
          requests.add(request);
          await hold?.future;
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
                  'message': {
                    'content': rawReply.isEmpty ? jsonEncode(answer) : rawReply,
                  },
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

  Future<void> seed(WidgetTester tester, {bool player = true}) =>
      tester.runAsync(() async {
        if (player) {
          await database.put('characters', 'ari', _card('ari', 'Ari', 'user'));
        }
        await database.put('characters', 'bram', _card('bram', 'Bram', 'npc'));
      });

  Future<void> open(
    WidgetTester tester, {
    bool offline = false,
    bool houseRules = false,
  }) async {
    tester.view.physicalSize = const Size(1400, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final settings = MemorySettingsRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(
          fillGenerator: offline ? null : generator,
          library: offline ? null : CharacterLibraryService(database),
          houseRules: houseRules ? DefaultHouseRulesStore(settings) : null,
          engineRules: houseRules ? DefaultEngineRulesStore(settings) : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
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

  Finder field(String id) => find.byKey(Key('campaign-field-$id'));
  Finder suggestion(String id) => find.byKey(Key('fill-suggestion-$id'));
  Finder regenerateButton() => find.byKey(const Key('settings-regenerate'));

  String textOf(WidgetTester tester, Finder finder) =>
      tester.widget<TextField>(finder).controller!.text;

  /// Opens the dialog and confirms with the default pick (the first
  /// character, Ari).
  Future<void> regenerate(WidgetTester tester) async {
    await tap(tester, regenerateButton());
    await tap(tester, find.byKey(const Key('fill-cards-confirm')));
  }

  const fields = {
    'story-tone': ('story_tone', 'Story and tone'),
    'world-rules': ('world_rules', 'World rules'),
    'custom-instructions': (
      'custom_instructions',
      'Custom system instructions',
    ),
  };

  group('Expand and Clear', () {
    for (final MapEntry(key: id, value: (key, label)) in fields.entries) {
      testWidgets('Expand builds on the text in $label; Undo and Clear', (
        tester,
      ) async {
        answer = {
          'story_tone': 'other tone',
          'world_rules': 'other rules',
          'custom_instructions': 'other style',
          key: 'Expanded $label',
        };
        await open(tester);
        await enter(tester, field(id), 'my own words');

        await tap(tester, find.byKey(Key('campaign-expand-$id')));
        expect(requests.length, 1);
        expect(fieldsToWrite(0), [key]);
        expect(sentFields(0)[key], 'my own words');
        expect(textOf(tester, field(id)), 'Expanded $label');
        // Keys for the other fields in the reply are ignored.
        for (final other in fields.keys.where((other) => other != id)) {
          expect(textOf(tester, field(other)), isEmpty);
        }

        await tap(tester, find.byKey(Key('campaign-undo-$id')));
        expect(textOf(tester, field(id)), 'my own words');

        await tap(tester, find.byKey(Key('campaign-clear-$id')));
        expect(textOf(tester, field(id)), isEmpty);
      });
    }

    testWidgets(
      'content boundaries have no Expand, clear, and are never sent',
      (tester) async {
        await open(tester, houseRules: true);
        await enter(tester, field('content-boundaries'), 'No gore please');
        expect(
          find.byKey(const Key('campaign-expand-content-boundaries')),
          findsNothing,
        );

        await enter(tester, field('story-tone'), 'Dark');
        await tap(tester, find.byKey(const Key('campaign-expand-story-tone')));
        expect(requests.length, 1);
        expect(requests.single.body, isNot(contains('No gore')));

        await tap(
          tester,
          find.byKey(const Key('campaign-clear-content-boundaries')),
        );
        expect(textOf(tester, field('content-boundaries')), isEmpty);
        await tap(
          tester,
          find.byKey(const Key('campaign-undo-content-boundaries')),
        );
        expect(textOf(tester, field('content-boundaries')), 'No gore please');
      },
    );

    testWidgets('house rules Clear empties the box; engine rules stay', (
      tester,
    ) async {
      await open(tester, houseRules: true);
      final box = find.byKey(const Key('house-rules'));
      await enter(tester, box, 'Never roll in social scenes.');
      await tap(tester, find.byKey(const Key('house-rules-clear')));
      expect(textOf(tester, box), isEmpty);
      expect(
        find.byKey(const Key('default-engine-rules-section')),
        findsOneWidget,
      );
    });

    testWidgets('offline: Expand is disabled and Regenerate is hidden', (
      tester,
    ) async {
      await open(tester, offline: true);
      expect(
        tester
            .widget<TextButton>(
              find.byKey(const Key('campaign-expand-story-tone')),
            )
            .onPressed,
        isNull,
      );
      expect(regenerateButton(), findsNothing);
      expect(find.byKey(const Key('settings-regenerate-help')), findsNothing);
      expect(find.text('Randomize settings'), findsOneWidget);
    });

    testWidgets('a helper line explains Regenerate from cards', (tester) async {
      await open(tester);
      expect(regenerateButton(), findsOneWidget);
      expect(find.byKey(const Key('settings-regenerate-help')), findsOneWidget);
    });
  });

  group('Regenerate from cards', () {
    testWidgets('runs only after the dialog confirm, from the chosen cards', (
      tester,
    ) async {
      await seed(tester);
      await open(tester);
      await enter(tester, field('story-tone'), 'old tone text');
      await enter(tester, field('world-rules'), 'old rules text');
      expect(requests, isEmpty);

      await tap(tester, regenerateButton());
      expect(find.text('Player character'), findsOneWidget);
      expect(find.text('NPC (optional)'), findsOneWidget);
      expect(requests, isEmpty);
      await tap(tester, find.text('Cancel'));
      expect(requests, isEmpty);

      await tap(tester, regenerateButton());
      await tap(tester, find.byKey(const Key('fill-cards-npc')));
      await tap(tester, find.text('Bram').last);
      await tap(tester, find.byKey(const Key('fill-cards-confirm')));

      expect(requests.length, 1);
      expect(fieldsToWrite(0), [
        'story_tone',
        'world_rules',
        'custom_instructions',
      ]);
      final cards = (userMessage(0)['cards'] as List).cast<Map>();
      expect(cards.map((card) => card['role']), ['player', 'npc']);
      expect(cards[0]['details'], contains('Ari'));
      expect(cards[1]['details'], contains('Bram'));
      expect(requests.single.body, isNot(contains('old tone text')));
      expect(requests.single.body, isNot(contains('old rules text')));
    });

    testWidgets('a lone NPC is sent as the player', (tester) async {
      await seed(tester, player: false);
      await open(tester);
      await regenerate(tester);
      expect(requests.length, 1);
      final cards = (userMessage(0)['cards'] as List).cast<Map>();
      expect(cards.map((card) => card['role']), ['player']);
    });

    testWidgets('Save never starts a request', (tester) async {
      await seed(tester);
      await open(tester);
      await tap(tester, find.text('Save settings'));
      expect(requests, isEmpty);
    });

    testWidgets('an empty library disables the confirm', (tester) async {
      await open(tester);
      await tap(tester, regenerateButton());
      expect(
        find.text('No saved characters. Create one first.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('fill-cards-confirm')))
            .onPressed,
        isNull,
      );
      expect(requests, isEmpty);
    });
  });

  group('the review', () {
    Future<void> review(WidgetTester tester) async {
      await seed(tester);
      await open(tester);
      await enter(tester, field('story-tone'), 'Mine tone');
      await enter(tester, field('world-rules'), 'Mine rules');
      await enter(tester, field('custom-instructions'), 'Mine style');
      await enter(tester, field('content-boundaries'), 'No gore');
      await regenerate(tester);
    }

    testWidgets('fields are unchanged until Accept; Accept replaces, Undo '
        'restores', (tester) async {
      await review(tester);
      expect(find.byKey(const Key('campaign-fill-review')), findsOneWidget);
      expect(
        find.textContaining('Accepting replaces the text'),
        findsOneWidget,
      );
      expect(textOf(tester, suggestion('story-tone')), 'Quiet and salty');
      expect(textOf(tester, field('story-tone')), 'Mine tone');

      await tap(tester, find.byKey(const Key('fill-accept')));
      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('story-tone')), 'Quiet and salty');
      expect(textOf(tester, field('world-rules')), 'The tide rises nightly');
      expect(
        textOf(tester, field('custom-instructions')),
        'Favor NPC reactions',
      );
      expect(textOf(tester, field('content-boundaries')), 'No gore');
      expect(
        find.text('Regenerated settings applied. Save to keep them.'),
        findsOneWidget,
      );

      await tap(tester, find.text('Undo'));
      expect(textOf(tester, field('story-tone')), 'Mine tone');
      expect(textOf(tester, field('world-rules')), 'Mine rules');
      expect(textOf(tester, field('custom-instructions')), 'Mine style');
    });

    testWidgets('Discard changes nothing', (tester) async {
      await review(tester);
      await tap(tester, find.byKey(const Key('fill-discard')));
      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('story-tone')), 'Mine tone');
      expect(textOf(tester, field('world-rules')), 'Mine rules');
    });

    testWidgets('clearing one suggestion keeps that field', (tester) async {
      await review(tester);
      await tap(tester, find.byKey(const Key('fill-clear-world-rules')));
      expect(suggestion('world-rules'), findsNothing);
      await tap(tester, find.byKey(const Key('fill-accept')));
      expect(textOf(tester, field('world-rules')), 'Mine rules');
      expect(textOf(tester, field('story-tone')), 'Quiet and salty');
    });

    testWidgets('a suggestion regenerates without the current text of its '
        'field', (tester) async {
      await review(tester);
      answer = {...answer, 'story_tone': 'A second tone'};
      await tap(tester, find.byKey(const Key('fill-regenerate-story-tone')));
      expect(requests.length, 2);
      expect(fieldsToWrite(1), ['story_tone']);
      expect(sentFields(1).containsKey('story_tone'), isFalse);
      expect(textOf(tester, suggestion('story-tone')), 'A second tone');
      expect(textOf(tester, field('story-tone')), 'Mine tone');
    });

    testWidgets('a reply that comes after Discard is dropped', (tester) async {
      await seed(tester);
      await open(tester);
      hold = Completer<void>();
      await tap(tester, regenerateButton());
      await tester.tap(find.byKey(const Key('fill-cards-confirm')));
      await tester.pump();
      await tester.pump();
      expect(tester.widget<FilledButton>(regenerateButton()).onPressed, isNull);

      hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campaign-fill-review')), findsOneWidget);

      // A per-suggestion regenerate held, then Discard.
      hold = Completer<void>();
      await tester.tap(find.byKey(const Key('fill-regenerate-story-tone')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('fill-discard')));
      await tester.pump();
      hold!.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('story-tone')), isEmpty);
    });

    testWidgets('Randomize settings undo and fill undo do not cross', (
      tester,
    ) async {
      await review(tester);
      await tap(tester, find.byKey(const Key('fill-accept')));
      expect(find.text('Undo randomize'), findsNothing);
      expect(find.text('Randomize settings'), findsOneWidget);
    });
  });

  group('failures', () {
    testWidgets('a provider error shows a message and keeps the fields', (
      tester,
    ) async {
      await seed(tester);
      await open(tester);
      await enter(tester, field('story-tone'), 'Mine tone');
      status = 500;
      await regenerate(tester);
      expect(
        find.textContaining('Could not regenerate from cards'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('campaign-fill-review')), findsNothing);
      expect(textOf(tester, field('story-tone')), 'Mine tone');
      expect(
        tester.widget<FilledButton>(regenerateButton()).onPressed,
        isNotNull,
      );
    });

    testWidgets('bad JSON shows a message and keeps the fields', (
      tester,
    ) async {
      await seed(tester);
      await open(tester);
      await enter(tester, field('story-tone'), 'Mine tone');
      rawReply = 'not json at all';
      await regenerate(tester);
      expect(find.byKey(const Key('settings-fill-message')), findsOneWidget);
      expect(textOf(tester, field('story-tone')), 'Mine tone');
    });

    group('failure messages (#720)', () {
      Finder retry() => find.byKey(const Key('settings-fill-retry'));

      testWidgets('no key keeps the fields and points to Providers', (
        tester,
      ) async {
        await keys.deleteProviderKey('groq');
        await seed(tester);
        await open(tester);
        await enter(tester, field('story-tone'), 'Mine tone');

        await regenerate(tester);

        expect(find.textContaining('Tools › Providers'), findsOneWidget);
        expect(textOf(tester, field('story-tone')), 'Mine tone');
        expect(retry(), findsNothing);
        expect(requests, isEmpty);
      });

      testWidgets('a refusal has no retry', (tester) async {
        rawReply = "I can't continue with this scene.";
        await seed(tester);
        await open(tester);
        await enter(tester, field('story-tone'), 'Mine tone');

        await regenerate(tester);

        expect(find.textContaining('declined to write this'), findsOneWidget);
        expect(textOf(tester, field('story-tone')), 'Mine tone');
        expect(retry(), findsNothing);
      });

      testWidgets('a 503 retries with the chosen cards and no dialog', (
        tester,
      ) async {
        failNext = 2;
        await seed(tester);
        await open(tester);
        await enter(tester, field('story-tone'), 'Mine tone');

        await regenerate(tester);

        expect(find.textContaining('Tap again to retry'), findsOneWidget);
        expect(retry(), findsOneWidget);
        expect(requests, hasLength(2));
        expect(textOf(tester, field('story-tone')), 'Mine tone');

        await tap(tester, retry());

        expect(find.byKey(const Key('fill-cards-confirm')), findsNothing);
        expect(find.byKey(const Key('campaign-fill-review')), findsOneWidget);
        expect(requests, hasLength(3));
        expect(userMessage(2)['cards'], userMessage(0)['cards']);
        expect(retry(), findsNothing);
        expect(textOf(tester, field('story-tone')), 'Mine tone');
      });

      testWidgets('a timeout keeps the fields', (tester) async {
        failNext = 2;
        thrown = TimeoutException('slow');
        await seed(tester);
        await open(tester);
        await enter(tester, field('world-rules'), 'Mine rules');

        await regenerate(tester);

        expect(find.byKey(const Key('settings-fill-message')), findsOneWidget);
        expect(retry(), findsOneWidget);
        expect(textOf(tester, field('world-rules')), 'Mine rules');
      });

      testWidgets('bad JSON can retry', (tester) async {
        rawReply = 'not json at all';
        await seed(tester);
        await open(tester);
        await enter(tester, field('story-tone'), 'Mine tone');

        await regenerate(tester);

        expect(find.textContaining('reply could not be read'), findsOneWidget);
        expect(textOf(tester, field('story-tone')), 'Mine tone');

        rawReply = '';
        await tap(tester, retry());

        expect(find.byKey(const Key('campaign-fill-review')), findsOneWidget);
      });

      testWidgets('a failed Expand keeps the text', (tester) async {
        failNext = 2;
        await seed(tester);
        await open(tester);
        await enter(tester, field('story-tone'), 'Mine tone');

        await tap(tester, find.byKey(const Key('campaign-expand-story-tone')));

        expect(
          find.textContaining('Could not expand Story and tone'),
          findsOneWidget,
        );
        expect(textOf(tester, field('story-tone')), 'Mine tone');
      });

      testWidgets('a failed regenerate of one suggestion keeps the review', (
        tester,
      ) async {
        await seed(tester);
        await open(tester);
        await regenerate(tester);
        failNext = 2;

        await tap(tester, find.byKey(const Key('fill-regenerate-story-tone')));

        expect(
          find.textContaining('Could not regenerate from cards'),
          findsOneWidget,
        );
        expect(suggestion('story-tone'), findsOneWidget);
        expect(textOf(tester, suggestion('story-tone')), 'Quiet and salty');
        expect(retry(), findsOneWidget);
      });
    });

    testWidgets('a reply with nothing usable says so', (tester) async {
      await seed(tester);
      await open(tester);
      rawReply = '{"story_tone":" "}';
      await regenerate(tester);
      expect(
        find.text('The model sent nothing that could be used. Try again.'),
        findsOneWidget,
      );
    });
  });

  group('widgets', () {
    testWidgets('HouseRulesField clearable shows Clear only when asked', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Rule one');
      addTearDown(controller.dispose);
      var clearable = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  HouseRulesField(controller: controller, clearable: clearable),
                  TextButton(
                    onPressed: () => setState(() => clearable = true),
                    child: const Text('on'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('house-rules-clear')), findsNothing);
      await tester.tap(find.text('on'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('house-rules-clear')));
      await tester.pump();
      expect(controller.text, isEmpty);
    });

    testWidgets('CampaignFillReview shows a custom intro and no type block', (
      tester,
    ) async {
      final controller = TextEditingController(text: 'Suggested');
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CampaignFillReview(
              intro: 'Custom intro line',
              texts: [
                FillTextSuggestion(id: 'x', label: 'X', controller: controller),
              ],
              onRegenerate: (_) {},
              onClear: (_) {},
              onAccept: () {},
              onDiscard: () {},
            ),
          ),
        ),
      );
      expect(find.text('Custom intro line'), findsOneWidget);
      expect(find.byKey(const Key('fill-type-start')), findsNothing);
      expect(suggestion('x'), findsOneWidget);
    });
  });
}
