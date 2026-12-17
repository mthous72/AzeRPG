// Import lorebook on the Places page (#357): picking a World Info file,
// reviewing its entries, and the places that then appear in the list.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/characters/lorebook_suggester.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/places/lorebook_importer.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

class _Suggester implements LorebookSuggester {
  _Suggester({this.fails = false});

  final bool fails;
  final List<int> requests = [];
  final List<String> names = [];

  @override
  Future<Map<int, LorebookChoice>> suggest(
    List<LorebookEntry> entries, {
    required String characterName,
    bool characters = false,
  }) async {
    requests.add(entries.length);
    names.add(characterName);
    if (fails) throw StateError('no model');
    return {
      for (final entry in entries)
        entry.index: entry.name == 'Saltmere'
            ? LorebookChoice.place
            : LorebookChoice.skip,
    };
  }
}

PlatformFile fileOf(String name, Uint8List bytes) =>
    PlatformFile(name: name, size: bytes.length, bytes: bytes);

PlatformFile saltmere() => fileOf(
  'world_info_saltmere.json',
  File('../fixtures/lorebooks/world_info_saltmere.json').readAsBytesSync(),
);

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;

  setUp(() async {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    await saveCampaignRows(database, campaignId);
  });

  Future<void> open(
    WidgetTester tester,
    PlacesService places,
    Future<PlatformFile?> Function() pick,
  ) async {
    tester.view.physicalSize = const Size(900, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: PlacesPage(
          campaignId: campaignId,
          places: places,
          pickFile: pick,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> import(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('places-import-lorebook')));
    await tester.pumpAndSettle();
  }

  testWidgets('imports the chosen places and lore', (tester) async {
    await open(tester, PlacesService(database), () async => saltmere());
    await import(tester);

    // Titled with the file's name; without a model every entry starts as
    // lore, and what was skipped is said.
    expect(find.text('world_info_saltmere'), findsOneWidget);
    expect(find.textContaining('1 disabled, 1 without a name'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lorebook-entry-0-place')));
    await tester.tap(find.byKey(const Key('lorebook-entry-1-place')));
    await tester.tap(find.byKey(const Key('lorebook-entry-4-skip')));
    await tester.tap(find.byKey(const Key('lorebook-show-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();

    expect(find.text('Added 2 places and 2 lore entries.'), findsOneWidget);
    expect(find.text('Saltmere'), findsOneWidget);
    expect(find.text('The Lantern Inn'), findsOneWidget);
    final saved = await state.locations(campaignId);
    expect(saved.map((place) => place.name), ['Saltmere', 'The Lantern Inn']);
    final lore = [
      for (final fact in await state.campaignFacts(campaignId))
        if (fact.lore case final lore?) lore.entry,
    ];
    expect(lore, unorderedEquals(['The Brine Guild', 'The Long Storm']));
  });

  testWidgets('Skip saves nothing', (tester) async {
    await open(tester, PlacesService(database), () async => saltmere());
    await import(tester);
    await tester.tap(find.byKey(const Key('lorebook-skip')));
    await tester.pumpAndSettle();

    expect(await state.locations(campaignId), isEmpty);
    expect(await state.campaignFacts(campaignId), isEmpty);
  });

  testWidgets('a file that is not a lorebook is refused with a message', (
    tester,
  ) async {
    await open(
      tester,
      PlacesService(database),
      () async => fileOf(
        'notes.json',
        Uint8List.fromList(utf8.encode('{"name": "x"}')),
      ),
    );
    await import(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('This file is not a lorebook'), findsOneWidget);
  });

  testWidgets('a file over 5 MB is refused before it is read', (tester) async {
    await open(
      tester,
      PlacesService(database),
      () async =>
          PlatformFile(name: 'huge.json', size: maxLorebookFileBytes + 1),
    );
    await import(tester);

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.textContaining('up to 5 MB'), findsOneWidget);
  });

  testWidgets('a model sorts the entries, 100 a request', (tester) async {
    final suggester = _Suggester();
    final big = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'entries': {
            '0': {
              'key': ['Saltmere'],
              'content': 'A town.',
            },
            for (var i = 1; i < 150; i++)
              '$i': {
                'key': ['Note $i'],
              },
          },
        }),
      ),
    );
    await open(
      tester,
      PlacesService(database, lorebookSuggester: (_) => suggester),
      () async => fileOf('harbor.json', big),
    );
    await import(tester);

    expect(suggester.requests, [100, 50]);
    expect(suggester.names, ['harbor', 'harbor']);
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();
    expect((await state.locations(campaignId)).single.name, 'Saltmere');
    expect(await state.campaignFacts(campaignId), isEmpty);
  });

  testWidgets('when the model fails, the player sorts the entries', (
    tester,
  ) async {
    await open(
      tester,
      PlacesService(
        database,
        lorebookSuggester: (_) => _Suggester(fails: true),
      ),
      () async => saltmere(),
    );
    await import(tester);

    expect(find.textContaining('Could not sort the entries'), findsOneWidget);
    expect(find.byKey(const Key('lorebook-keep')), findsOneWidget);
  });

  testWidgets('importing again starts from the earlier choices', (
    tester,
  ) async {
    final suggester = _Suggester();
    final places = PlacesService(database, lorebookSuggester: (_) => suggester);
    await open(tester, places, () async => saltmere());
    await import(tester);
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();
    expect(suggester.requests, hasLength(1));

    await import(tester);
    // Not asked again: Saltmere was kept as a place, the rest skipped.
    expect(suggester.requests, hasLength(1));
    final saltmereChoice = tester.widget<SegmentedButton<LorebookChoice>>(
      find.descendant(
        of: find.byKey(const Key('lorebook-entry-0')),
        matching: find.byType(SegmentedButton<LorebookChoice>),
      ),
    );
    expect(saltmereChoice.selected, {LorebookChoice.place});
    await tester.tap(find.byKey(const Key('lorebook-keep')));
    await tester.pumpAndSettle();

    expect(
      find.text('The campaign already had everything kept from this lorebook.'),
      findsOneWidget,
    );
    expect(await state.locations(campaignId), hasLength(1));
  });
}
