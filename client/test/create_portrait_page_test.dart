// The Create portrait page (#1395) on a phone-sized screen. The image
// service is a fake: no test calls a paid model.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/screens/widgets/character_portrait.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portraits/portrait_check.dart';
import 'package:azerpg_client/services/portraits/portrait_creator.dart';
import 'package:azerpg_client/services/portraits/portrait_prompt.dart';
import 'package:azerpg_client/services/portraits/portrait_ref.dart';
import 'package:azerpg_client/services/portraits/portrait_store.dart';
import 'package:azerpg_client/services/reports/reply_report_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/portraits.dart';
import 'support/settle.dart';

/// Scrolls the page on top until [finder] is built and in view: a phone
/// builds only what is near it.
Future<void> reach(WidgetTester tester, Finder finder) async {
  final page = tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;
  for (var at = 0.0; finder.evaluate().isEmpty; at += 300) {
    if (at > page.maxScrollExtent + 300) fail('Not on the page: $finder');
    page.jumpTo(at.clamp(0, page.maxScrollExtent));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> tapButton(WidgetTester tester, String key) async {
  final button = find.byKey(Key(key));
  await reach(tester, button);
  await tester.tap(button);
  await tester.pump();
}

void main() {
  late PortraitStore store;
  late FakeKeyStore keys;
  late FakeCharacterStore saves;
  late ReplyReportService reports;

  /// The paid requests, decoded, and the reports sent.
  late List<Map<String, dynamic>> paid;
  late List<Map<String, dynamic>> reported;

  /// What the next paid request answers; the picture when null.
  http.Response? answer;
  late bool priced;
  late Uint8List picture;

  final create = find.byKey(const Key('portrait-create'));

  Future<void> open(
    WidgetTester tester, {
    PortraitCheck? check,
    String? key = 'sk-or-v1-test',
    bool portrait = false,
    Object? age = 30,
    String description = 'A tall sailor with red hair.',
    Future<String?> Function(Map<String, dynamic>)? currentScene,
  }) async {
    // Kept by a build without the check.
    final (plain, folder) = tempPortraits();
    store = PortraitStore(rootFor: () async => folder.path, check: check);
    keys = FakeKeyStore(key: key);
    paid = [];
    reported = [];
    answer = null;
    priced = true;
    saves = FakeCharacterStore();
    final http.Client client = MockClient((request) async {
      if (request.url.host == 'reports.test') {
        reported.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('', 201);
      }
      if (request.method == 'GET') {
        return priced
            ? http.Response(
                jsonEncode({
                  'endpoints': [
                    {
                      'pricing': [
                        {
                          'billable': 'output_image',
                          'unit': 'image',
                          'cost_usd': 0.01,
                        },
                      ],
                    },
                  ],
                }),
                200,
              )
            : http.Response('', 500);
      }
      paid.add(jsonDecode(request.body) as Map<String, dynamic>);
      return answer ??
          http.Response(
            jsonEncode({
              'data': [
                {'b64_json': base64Encode(picture)},
              ],
              'usage': {'cost': 0.01},
            }),
            200,
          );
    });
    reports = ReplyReportService(
      LocalCacheStore.forDevice(database: MemoryDatabase()),
      client: client,
      address: 'https://reports.test',
    );
    var character = <String, dynamic>{
      'id': 'mara',
      'name': 'Mara Vale',
      'role': 'npc',
      'description': description,
      'extensions': {
        'story': {'age': ?age},
      },
    };
    await tester.runAsync(() async {
      picture = await picturePng(width: 512, height: 768);
      if (portrait) {
        final id = await plain.save(await portraitJpeg());
        character = withPortrait(character, id);
      }
    });
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PortraitScope(
        store: store,
        creator: PortraitCreator(
          OpenRouterClient(
            keyStore: keys,
            baseUrl: 'https://example.test/api/v1',
            httpClient: client,
          ),
        ),
        reports: reports,
        child: RepaintBoundary(
          key: const Key('shot'),
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: storybookTheme(),
            home: CharacterSetupPage(
              campaignStore: saves,
              role: CharacterRole.npc,
              narrative: true,
              initial: character,
              attachLabel: 'Save character',
              currentScene: currentScene,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapButton(tester, 'create-portrait');
    await waitForFinder(tester, find.byKey(const Key('portrait-prompt')));
    // The key and the price are read.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pumpAndSettle();
  }

  /// Writes the screen to the folder in PORTRAIT_SHOTS, to look at.
  Future<void> shot(WidgetTester tester, String name) async {
    final folder = Platform.environment['PORTRAIT_SHOTS'];
    if (folder == null) return;
    await tester.runAsync(() async {
      final image = await tester
          .renderObject<RenderRepaintBoundary>(find.byKey(const Key('shot')))
          .toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('$folder/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  setUpAll(() async {
    if (Platform.environment['PORTRAIT_SHOTS'] == null) return;
    TestWidgetsFlutterBinding.ensureInitialized();
    final manifest =
        jsonDecode(await rootBundle.loadString('FontManifest.json')) as List;
    for (final family in manifest) {
      final loader = FontLoader((family as Map)['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load((font as Map)['asset'] as String));
      }
      await loader.load();
    }
  });

  bool enabled(WidgetTester tester) =>
      tester.widget<FilledButton>(create).onPressed != null;

  Future<void> makeOne(WidgetTester tester) async {
    await tapButton(tester, 'portrait-create');
    await waitForFinder(tester, find.byKey(const Key('portrait-crop')));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => precacheImage(
        tester
            .widget<Image>(
              find.descendant(
                of: find.byKey(const Key('portrait-crop')),
                matching: find.byType(Image),
              ),
            )
            .image,
        tester.element(find.byKey(const Key('portrait-crop'))),
      ),
    );
    await tester.pumpAndSettle();
    // The page scrolls to the picture by itself.
    final shown = tester.getRect(find.byKey(const Key('portrait-crop')));
    expect(shown.top, inInclusiveRange(0, 200));
  }

  Future<String?> savedPortrait(WidgetTester tester) async {
    await tester.scrollUntilVisible(
      find.text('Save character'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save character'));
    await waitFor(tester, () => saves.saved.isNotEmpty);
    return portraitIdOf(saves.saved.single);
  }

  testWidgets('shows the prompt, who gets it and the price; sends nothing', (
    tester,
  ) async {
    await open(tester);
    expect(find.textContaining('A tall sailor with red hair.'), findsWidgets);
    expect(find.byKey(const Key('portrait-use-current')), findsNothing);
    await shot(tester, 'create-1-prompt');
    await reach(tester, find.textContaining('to OpenRouter and Meta'));
    await reach(tester, find.textContaining('costs about \$0.010'));
    await reach(tester, create);
    expect(enabled(tester), isTrue);
    expect(paid, isEmpty);
    await shot(tester, 'create-1-send');
  });

  testWidgets('one tap makes one picture, which is kept with the character', (
    tester,
  ) async {
    await open(tester);
    await reach(tester, find.byKey(const Key('portrait-prompt')));
    await tester.enterText(
      find.byKey(const Key('portrait-prompt')),
      'A sailor in a blue coat.',
    );
    await makeOne(tester);
    await shot(tester, 'create-2-picture');
    expect(paid.single['prompt'], 'A sailor in a blue coat.');
    await reach(tester, find.textContaining('This picture cost \$0.010'));
    await tapButton(tester, 'portrait-use');
    await waitForFinder(tester, find.byKey(const Key('remove-portrait')));
    await tester.pumpAndSettle();
    final id = await savedPortrait(tester);
    expect(await tester.runAsync(() => store.read(id!)), isNotNull);
    expect(paid, hasLength(1));
  });

  testWidgets('leaving keeps the portrait there was', (tester) async {
    await open(tester, portrait: true);
    await makeOne(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final before = await tester.runAsync(portraitJpeg);
    expect(await savedPortrait(tester), PortraitStore.idOf(before!));
  });

  testWidgets('the current portrait is sent only when chosen', (tester) async {
    await open(tester, portrait: true);
    await makeOne(tester);
    expect(paid.last.containsKey('input_references'), isFalse);
    await tapButton(tester, 'portrait-use-current');
    await tester.pumpAndSettle();
    await reach(tester, find.textContaining('current portrait go to'));
    await shot(tester, 'create-3-reference');
    await tapButton(tester, 'portrait-create');
    await waitFor(
      tester,
      () =>
          paid.length == 2 &&
          find.byType(LinearProgressIndicator).evaluate().isEmpty,
    );
    await tester.pumpAndSettle();
    expect(paid.last['input_references'], hasLength(1));
    expect(paid.last['prompt'], contains(portraitReferenceLine));
  });

  testWidgets('zooming in keeps a part of the picture', (tester) async {
    await open(tester);
    await makeOne(tester);
    final zoom = find.byKey(const Key('portrait-zoom'));
    await reach(tester, zoom);
    tester.widget<Slider>(zoom).onChanged!(3);
    await tester.pumpAndSettle();
    await shot(tester, 'create-4-crop');
    // The middle third has none of the white band above the first quarter.
    await tapButton(tester, 'portrait-use');
    await waitForFinder(tester, find.textContaining('blank'));
  });

  testWidgets('a failure says what happened and can be tried again', (
    tester,
  ) async {
    await open(tester);
    answer = http.Response('no credit', 402);
    await tapButton(tester, 'portrait-create');
    await waitForFinder(tester, find.textContaining('out of credit'));
    await tester.pumpAndSettle();
    expect(paid, hasLength(1));
    await shot(tester, 'create-5-failure');
    answer = null;
    await makeOne(tester);
    expect(paid, hasLength(2));
  });

  testWidgets('without a key it explains, and sends nothing', (tester) async {
    await open(tester, key: null);
    expect(find.byKey(const Key('portrait-no-key')), findsOneWidget);
    await reach(tester, create);
    expect(enabled(tester), isFalse);
    await shot(tester, 'create-6-no-key');
  });

  testWidgets('without a price nothing can be created', (tester) async {
    await open(tester);
    priced = false;
    await tapButton(tester, 'portrait-model-black-forest-labs/flux-3-1-image');
    await waitForFinder(tester, find.byKey(const Key('portrait-no-price')));
    await reach(tester, create);
    expect(enabled(tester), isFalse);
    priced = true;
    await tapButton(tester, 'portrait-retry-price');
    await waitForFinder(tester, find.byKey(const Key('portrait-price')));
    await reach(tester, create);
    // This fake has one price, with no name.
    expect(enabled(tester), isTrue);
  });

  testWidgets('a sexual prompt with no known age is not sent', (tester) async {
    await open(tester, age: null);
    await reach(tester, find.byKey(const Key('portrait-prompt')));
    await tester.enterText(
      find.byKey(const Key('portrait-prompt')),
      'She is topless.',
    );
    await tapButton(tester, 'portrait-create');
    await waitForFinder(tester, find.textContaining('This was not sent'));
    expect(paid, isEmpty);
  });

  testWidgets('a picture the check refuses is never shown', (tester) async {
    await open(tester, check: FakePortraitCheck(PortraitVerdict.refused));
    await tapButton(tester, 'portrait-create');
    await waitForFinder(tester, find.textContaining('looks sexual'));
    expect(find.textContaining('still charged'), findsOneWidget);
    expect(find.byKey(const Key('portrait-crop')), findsNothing);
  });

  testWidgets('a portrait the check refuses is not sent', (tester) async {
    await open(
      tester,
      portrait: true,
      check: FakePortraitCheck(PortraitVerdict.refused),
    );
    await tapButton(tester, 'portrait-use-current');
    await tapButton(tester, 'portrait-create');
    await waitForFinder(tester, find.textContaining('looks sexual'));
    expect(find.textContaining('charged for it'), findsNothing);
    expect(paid, isEmpty);
  });

  testWidgets('a picture can be reported, with its prompt only if chosen', (
    tester,
  ) async {
    await open(tester);
    await makeOne(tester);
    await tapButton(tester, 'portrait-report');
    await tester.pumpAndSettle();
    expect(find.text('Report this picture'), findsOneWidget);
    await shot(tester, 'create-7-report');
    await tester.tap(find.byKey(const Key('report-reason-sexual')));
    await tester.pumpAndSettle();
    await tapButton(tester, 'report-send');
    await waitFor(tester, () => reported.isNotEmpty);
    expect(reported.single['model'], portraitModels.first.id);
    expect(jsonEncode(reported.single), isNot(contains('sailor')));
  });

  testWidgets('offline mode has no Create portrait button', (tester) async {
    final (plain, _) = tempPortraits();
    tester.view
      ..physicalSize = const Size(360, 740)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PortraitScope(
        store: plain,
        child: MaterialApp(
          home: CharacterSetupPage(
            campaignStore: FakeCharacterStore(),
            role: CharacterRole.npc,
            narrative: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await reach(tester, find.byKey(const Key('choose-portrait')));
    expect(find.byKey(const Key('create-portrait')), findsNothing);
  });

  testWidgets('in a campaign the prompt shows what is happening now', (
    tester,
  ) async {
    var reads = 0;
    await open(
      tester,
      currentScene: (character) async {
        reads++;
        expect(character['name'], 'Mara Vale');
        return 'She hauls a rope on a storm-tossed deck.';
      },
    );
    await shot(tester, 'scene-1');
    expect(paid, isEmpty);
    await tapButton(tester, 'portrait-use-scene');
    await tester.pumpAndSettle();
    String prompt() => tester
        .widget<TextField>(find.byKey(const Key('portrait-prompt')))
        .controller!
        .text;
    expect(prompt(), contains('head and shoulders'));
    await tapButton(tester, 'portrait-use-scene');
    await tester.pumpAndSettle();
    expect(prompt(), contains('storm-tossed deck'));
    expect(reads, 2);
    await makeOne(tester);
    expect(paid.single['prompt'], contains('storm-tossed deck'));
  });

  testWidgets('with no scene it is a plain portrait, and says why', (
    tester,
  ) async {
    Future<String?> Function() next = () async => null;
    await open(tester, currentScene: (_) => next());
    expect(find.textContaining('do not name this character'), findsOneWidget);
    expect(find.textContaining('head and shoulders'), findsWidgets);
    next = () async => throw const InferenceException(
      'The provider is busy.',
      code: 'provider_unavailable',
    );
    await tapButton(tester, 'portrait-use-scene');
    await tester.pumpAndSettle();
    expect(find.textContaining('The provider is busy.'), findsOneWidget);
    await shot(tester, 'scene-2');
    await makeOne(tester);
    expect(paid, hasLength(1));
  });
}
