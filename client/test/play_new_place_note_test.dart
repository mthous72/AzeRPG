// A turn that found a new place (#805): with New places on Ask me, a note
// under the turn offers to put it on the map or skip it.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _id = 'c';

String uuid(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  late MemoryDatabase db;
  late PlacesService places;
  late EngineStateStore state;

  Future<void> suggest(
    int n,
    String name, {
    String turn = 't2',
    int? parent,
    String? suggestion = 'suggested',
  }) {
    return state.saveLocation(
      _id,
      Location.validate({
        'id': uuid(n),
        'name': name,
        'source': LocationSource.play,
        'source_turn_id': turn,
        'visibility': 'player',
        if (parent != null) 'parent_id': uuid(parent),
        'suggestion': suggestion,
        'created_at': '2026-12-01T00:00:0${n}Z',
      }),
    );
  }

  Future<void> pumpPlay(
    WidgetTester tester, {
    bool advanced = true,
    Size size = const Size(1200, 1600),
    double textScale = 1,
    Future<void> Function()? seed,
  }) async {
    await tester.runAsync(() async {
      db = MemoryDatabase();
      state = EngineStateStore(db);
      places = PlacesService(db);
      await saveCampaignRows(db, _id);
      for (final n in [1, 2]) {
        await db.put('turns', 't$n', {
          'id': 't$n',
          'campaign_id': _id,
          'sequence': n,
          'player_input': 'act $n',
          'narration': 'Story $n.',
        });
      }
      await seed?.call();
    });
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: HangingProvider.gated().client,
          places: places,
          advancedFeatures: advanced,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder note(int n) => find.byKey(Key('new-place-${uuid(n)}'));

  Future<void> tapIn(WidgetTester tester, int n, String label) async {
    await tester.tap(
      find.descendant(
        of: note(n),
        matching: find.widgetWithText(TextButton, label),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<List<String>> onMap() async => [
    for (final p in await state.locations(_id)) p.name,
  ];

  testWidgets('shows New place with Add to map and Skip', (tester) async {
    await pumpPlay(tester, seed: () => suggest(1, 'The Old Oak'));

    expect(note(1), findsOneWidget);
    expect(find.text('New place: The Old Oak.'), findsOneWidget);
    expect(find.text('Add to map'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.bySemanticsLabel('Add The Old Oak to the map'), findsOneWidget);
    expect(find.bySemanticsLabel('Skip The Old Oak'), findsOneWidget);
  });

  testWidgets('Add to map puts it on the map and the note goes', (
    tester,
  ) async {
    await pumpPlay(tester, seed: () => suggest(1, 'The Old Oak'));

    await tapIn(tester, 1, 'Add to map');

    expect(note(1), findsNothing);
    expect(find.text('Added The Old Oak to the map.'), findsOneWidget);
    expect((await tester.runAsync(onMap))!, ['The Old Oak']);
    expect(
      (await tester.runAsync(() => places.suggestions.suggested(_id)))!,
      isEmpty,
    );
  });

  testWidgets('Skip keeps it off the map, and it is remembered', (
    tester,
  ) async {
    await pumpPlay(tester, seed: () => suggest(1, 'The Old Oak'));

    await tapIn(tester, 1, 'Skip');

    expect(note(1), findsNothing);
    expect(find.text('Skipped The Old Oak.'), findsOneWidget);
    expect((await tester.runAsync(onMap))!, isEmpty);
    final skipped = (await tester.runAsync(
      () => places.suggestions.skipped(_id),
    ))!;
    expect(skipped.single.name, 'The Old Oak');
  });

  testWidgets('a place inside a suggested place says it adds that one too', (
    tester,
  ) async {
    await pumpPlay(
      tester,
      seed: () async {
        await suggest(1, 'The Old Oak');
        await suggest(2, 'The Hollow', parent: 1);
      },
    );

    expect(note(1), findsOneWidget);
    expect(
      find.text(
        'New place: The Hollow. It is inside The Old Oak, which is '
        'added too.',
      ),
      findsOneWidget,
    );

    await tapIn(tester, 2, 'Add to map');

    expect((await tester.runAsync(onMap))!, ['The Old Oak', 'The Hollow']);
    expect(note(1), findsNothing);
    expect(note(2), findsNothing);
    expect(
      find.text('Added The Hollow to the map, with The Old Oak.'),
      findsOneWidget,
    );
  });

  testWidgets('a place an earlier turn suggested has no note, and stays', (
    tester,
  ) async {
    await pumpPlay(
      tester,
      seed: () async {
        await suggest(1, 'The Old Oak', turn: 't1');
        await suggest(2, 'The Mill');
      },
    );

    expect(note(1), findsNothing);
    expect(note(2), findsOneWidget);
    expect(
      (await tester.runAsync(() => places.suggestions.suggested(_id)))!,
      hasLength(2),
    );
  });

  testWidgets('a skipped place has no note', (tester) async {
    await pumpPlay(
      tester,
      seed: () => suggest(1, 'The Old Oak', suggestion: 'skipped'),
    );
    expect(note(1), findsNothing);
  });

  testWidgets('with Advanced features off there is no note', (tester) async {
    await pumpPlay(
      tester,
      advanced: false,
      seed: () => suggest(1, 'The Old Oak'),
    );
    expect(note(1), findsNothing);
  });

  testWidgets('fits a phone at large text, with both buttons reachable', (
    tester,
  ) async {
    await pumpPlay(
      tester,
      size: const Size(360, 640),
      textScale: 2,
      seed: () async {
        await suggest(1, 'The Old Oak');
        await suggest(
          2,
          'The Hollow Under The Great Standing Stones',
          parent: 1,
        );
      },
    );

    expect(tester.takeException(), isNull);
    expect(note(2), findsOneWidget);
    await tester.ensureVisible(
      find.descendant(
        of: note(2),
        matching: find.widgetWithText(TextButton, 'Skip'),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('with no suggestions there is no note', (tester) async {
    await pumpPlay(tester);
    expect(find.textContaining('New place:'), findsNothing);
  });
}
