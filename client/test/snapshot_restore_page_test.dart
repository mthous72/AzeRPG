import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Snapshot [id] after turn [sequence], with "Action N" and "Narration N."
/// unless [playerInput] and [narration] are given; [noTurn] gives it none.
CampaignSnapshot _snapshot(
  String id,
  int sequence, {
  String? playerInput,
  String? narration,
  bool noTurn = false,
}) => CampaignSnapshot(
  id: id,
  sequence: sequence,
  createdAt: DateTime.utc(2026, 12, 7, 12),
  playerInput: noTurn ? null : playerInput ?? 'Action $sequence',
  narration: noTurn ? null : narration ?? 'Narration $sequence.',
);

/// The text of the [Text] keyed [key] in the card titled [title], or null
/// when the card has none.
String? _textIn(WidgetTester tester, String title, String key) {
  final found = find.descendant(
    of: find.widgetWithText(Card, title),
    matching: find.byKey(Key(key)),
  );
  return found.evaluate().isEmpty ? null : tester.widget<Text>(found).data;
}

/// A store whose snapshots are [snapshots], and whose restore runs
/// [onRestore].
class _SnapshotStore extends FakeCampaignStore {
  _SnapshotStore(this.snapshots, {this.onRestore, this.listError});

  List<CampaignSnapshot> snapshots;
  final Object? listError;
  final void Function(String snapshotId)? onRestore;

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    if (listError case final error?) throw error;
    return snapshots;
  }

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async => onRestore?.call(snapshotId);
}

void main() {
  testWidgets('lists snapshots and requires confirmation before restore', (
    tester,
  ) async {
    var restoreCalls = 0;
    final store = _SnapshotStore([
      _snapshot('snapshot-1', 3),
    ], onRestore: (_) => restoreCalls += 1);
    await tester.pumpWidget(
      MaterialApp(
        home: SnapshotRestorePage(
          campaignId: 'campaign-1',
          campaignStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Turn 3'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    expect(find.text('Restore snapshot?'), findsOneWidget);
    expect(restoreCalls, 0);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(restoreCalls, 0);
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();
    expect(restoreCalls, 1);
    expect(find.text('Restored to turn 3.'), findsOneWidget);
  });

  testWidgets('refreshes the list after a successful restore', (tester) async {
    late _SnapshotStore store;
    store = _SnapshotStore([
      _snapshot('s1', 1),
      _snapshot('s2', 2),
    ], onRestore: (_) => store.snapshots = [_snapshot('s1', 1)]);
    await tester.pumpWidget(
      MaterialApp(
        home: SnapshotRestorePage(
          campaignId: 'campaign-1',
          campaignStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Turn 2'), findsOneWidget);

    // Newest first: turn 1 is the last bookmark (#550).
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(find.text('Restored to turn 1.'), findsOneWidget);
    expect(find.text('Turn 2'), findsNothing);
  });

  testWidgets('shows readable errors for store and other failures', (
    tester,
  ) async {
    final store = _SnapshotStore(
      [_snapshot('s1', 1)],
      onRestore: (_) => throw const CampaignApiException(
        'Could not restore this campaign on the device',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: SnapshotRestorePage(
          campaignId: 'campaign-1',
          campaignStore: store,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Restore failed: Could not restore this campaign on the device',
      ),
      findsOneWidget,
    );

    final failingList = _SnapshotStore(
      const [],
      listError: StateError('database locked'),
    );
    // Start a fresh page so its initState loads the failing list.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: SnapshotRestorePage(
          campaignId: 'campaign-2',
          campaignStore: failingList,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to load snapshots. Try again.'), findsOneWidget);
    expect(find.textContaining('Instance of'), findsNothing);
    expect(find.textContaining('database locked'), findsNothing);
  });

  testWidgets('answering the dialog after the page closed throws nothing', (
    tester,
  ) async {
    var restoreCalls = 0;
    final store = _SnapshotStore([
      _snapshot('s1', 1),
    ], onRestore: (_) => restoreCalls += 1);
    final navigator = GlobalKey<NavigatorState>();
    final page = MaterialPageRoute<void>(
      builder: (_) =>
          SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
    );
    await tester.pumpWidget(
      MaterialApp(navigatorKey: navigator, home: const SizedBox()),
    );
    navigator.currentState!.push(page);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Restore snapshot?'), findsOneWidget);

    // Close the page under the open dialog, then answer the dialog (#542).
    navigator.currentState!.removeRoute(page);
    await tester.pumpAndSettle();
    expect(find.byType(SnapshotRestorePage), findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Restore'),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(restoreCalls, 0);
  });

  group('excerpts (#550)', () {
    Future<void> open(
      WidgetTester tester,
      List<CampaignSnapshot> snapshots, {
      Size size = const Size(800, 600),
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: SnapshotRestorePage(
            campaignId: 'campaign-1',
            campaignStore: _SnapshotStore(snapshots),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('each entry quotes its own action and narration', (
      tester,
    ) async {
      await open(tester, [
        _snapshot(
          's1',
          1,
          playerInput: 'I open the gate.',
          narration: 'It creaks open.',
        ),
        _snapshot(
          's2',
          2,
          playerInput: 'I call out.',
          narration: 'Nobody answers.',
        ),
      ]);

      expect(
        _textIn(tester, 'Turn 1', 'snapshot-action'),
        '“I open the gate.”',
      );
      expect(
        _textIn(tester, 'Turn 1', 'snapshot-narration'),
        'It creaks open.',
      );
      expect(_textIn(tester, 'Turn 2', 'snapshot-action'), '“I call out.”');
      expect(
        _textIn(tester, 'Turn 2', 'snapshot-narration'),
        'Nobody answers.',
      );
    });

    testWidgets('the opening scene shows narration only', (tester) async {
      await open(tester, [
        _snapshot(
          's1',
          1,
          playerInput: '',
          narration: 'The tavern is loud tonight.',
        ),
      ]);

      expect(_textIn(tester, 'Turn 1', 'snapshot-action'), isNull);
      expect(
        _textIn(tester, 'Turn 1', 'snapshot-narration'),
        'The tavern is loud tonight.',
      );
      expect(find.textContaining('“'), findsNothing);
    });

    testWidgets('a snapshot with no turn reads "Before the first turn"', (
      tester,
    ) async {
      await open(tester, [
        _snapshot('s0', 0, noTurn: true),
        _snapshot('s1', 1),
      ], size: const Size(800, 1600));

      final card = find.widgetWithText(Card, 'Before the first turn');
      expect(card, findsOneWidget);
      for (final key in const ['snapshot-action', 'snapshot-narration']) {
        expect(_textIn(tester, 'Before the first turn', key), isNull);
      }
      expect(find.text('Turn 0'), findsNothing);

      await tester.tap(
        find.descendant(of: card, matching: find.byType(FilledButton)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('before the first turn.'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Restore'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Restored to before the first turn.'), findsOneWidget);
    });

    testWidgets('entries are newest first', (tester) async {
      await open(tester, [
        _snapshot('s0', 0, noTurn: true),
        _snapshot('s1', 1),
        _snapshot('s3', 3),
        _snapshot('s2', 2),
      ], size: const Size(800, 1600));

      expect(
        [
          for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
            (tile.title! as Text).data,
        ],
        ['Turn 3', 'Turn 2', 'Turn 1', 'Before the first turn'],
      );
    });

    testWidgets('a long action and a long narration are ellipsized', (
      tester,
    ) async {
      final action = 'I ${'carefully ' * 20}climb the wall.';
      final narration = 'The wall is high. ' * 40;
      await open(tester, [
        _snapshot('s1', 1, playerInput: action, narration: narration),
      ], size: const Size(400, 800));

      final quoted = _textIn(tester, 'Turn 1', 'snapshot-action')!;
      expect(quoted, startsWith('“I carefully'));
      expect(quoted, endsWith('…”'));
      // The quote marks around at most 80 characters.
      expect(quoted.length, lessThanOrEqualTo(snapshotActionLength + 2));
      final actionText = tester.widget<Text>(
        find.byKey(const Key('snapshot-action')),
      );
      expect(actionText.maxLines, 1);
      expect(actionText.overflow, TextOverflow.ellipsis);

      final narrationText = tester.widget<Text>(
        find.byKey(const Key('snapshot-narration')),
      );
      expect(narrationText.maxLines, 2);
      expect(narrationText.overflow, TextOverflow.ellipsis);
      final paragraph = tester.renderObject<RenderParagraph>(
        find.descendant(
          of: find.byKey(const Key('snapshot-narration')),
          matching: find.byType(RichText),
        ),
      );
      expect(paragraph.didExceedMaxLines, isTrue);
      expect(tester.takeException(), isNull);
    });

    test('an action is quoted on one line, cut at 80 characters', () {
      expect(
        snapshotActionExcerpt('  I wait.\n\nThen   I run. '),
        '“I wait. Then I run.”',
      );
      final exact = 'a' * snapshotActionLength;
      expect(snapshotActionExcerpt(exact), '“$exact”');
      expect(
        snapshotActionExcerpt('${exact}b'),
        '“${'a' * (snapshotActionLength - 1)}…”',
      );
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');
    const footer = Key('open-book-footer');

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    Finder on(Key key, Finder finder) =>
        find.descendant(of: find.byKey(key), matching: finder);

    Future<void> open(
      WidgetTester tester,
      CampaignStore store, {
      ThemeData? theme,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: SnapshotRestorePage(
            campaignId: 'campaign-1',
            campaignStore: store,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> restore(WidgetTester tester, Finder button) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Restore'),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a wide window shows the intro left, the bookmarks right', (
      tester,
    ) async {
      useSize(tester, const Size(800, 600));
      await open(
        tester,
        _SnapshotStore([_snapshot('s3', 3), _snapshot('s2', 2)]),
      );

      expect(
        on(page0, find.textContaining('Every turn leaves a bookmark')),
        findsOneWidget,
      );
      expect(on(page1, find.text('Turn 3')), findsOneWidget);
      expect(
        on(page1, find.widgetWithText(FilledButton, 'Restore')),
        findsNWidgets(2),
      );
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Restore snapshot'), findsOneWidget);
      expect(on(page1, find.byIcon(Icons.bookmark)), findsNWidgets(2));
    });

    testWidgets('a bookmark shows a readable date', (tester) async {
      final snapshot = _snapshot('s3', 3);
      await open(tester, _SnapshotStore([snapshot]));

      const words = DefaultMaterialLocalizations();
      final local = snapshot.createdAt.toLocal();
      expect(
        tester.widget<Text>(find.byKey(const Key('snapshot-date'))).data,
        '${words.formatFullDate(local)} · '
        '${words.formatTimeOfDay(TimeOfDay.fromDateTime(local))}',
      );
      expect(find.textContaining('.000'), findsNothing);
    });

    testWidgets('the message after a restore is in the footer', (tester) async {
      useSize(tester, const Size(800, 600));
      await open(tester, _SnapshotStore([_snapshot('s3', 3)]));
      expect(find.byKey(footer), findsNothing);

      await restore(tester, find.widgetWithText(FilledButton, 'Restore').first);

      expect(on(footer, find.text('Restored to turn 3.')), findsOneWidget);
      for (final page in const [page0, page1]) {
        expect(on(page, find.text('Restored to turn 3.')), findsNothing);
      }
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await open(
        tester,
        _SnapshotStore([
          for (var sequence = 20; sequence >= 1; sequence--)
            _snapshot('s$sequence', sequence),
        ]),
        theme: storybookTheme(),
      );

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final first = find.widgetWithText(Card, 'Turn 1');
      await tester.scrollUntilVisible(
        first,
        200,
        maxScrolls: 200,
        scrollable: on(page0, find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await restore(
        tester,
        find.descendant(of: first, matching: find.byType(FilledButton)),
      );
      expect(on(footer, find.text('Restored to turn 1.')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the ribbon goes back', (tester) async {
      final store = _SnapshotStore([_snapshot('s1', 1)]);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SnapshotRestorePage(
                    campaignId: 'campaign-1',
                    campaignStore: store,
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
      expect(find.byType(SnapshotRestorePage), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(SnapshotRestorePage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}
