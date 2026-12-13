import 'package:azerpg_client/screens/snapshot_restore_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

CampaignSnapshot _snapshot(String id, int sequence) => CampaignSnapshot(
    id: id, sequence: sequence, createdAt: DateTime.utc(2026, 12, 7, 12));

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
  }) async =>
      onRestore?.call(snapshotId);
}

void main() {
  testWidgets('lists snapshots and requires confirmation before restore', (
    tester,
  ) async {
    var restoreCalls = 0;
    final store = _SnapshotStore([_snapshot('snapshot-1', 3)],
        onRestore: (_) => restoreCalls += 1);
    await tester.pumpWidget(
      MaterialApp(
        home:
            SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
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
    store = _SnapshotStore([_snapshot('s1', 1), _snapshot('s2', 2)],
        onRestore: (_) => store.snapshots = [_snapshot('s1', 1)]);
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Turn 2'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(find.text('Restored to turn 1.'), findsOneWidget);
    expect(find.text('Turn 2'), findsNothing);
  });

  testWidgets('shows readable errors for store and other failures',
      (tester) async {
    final store = _SnapshotStore([_snapshot('s1', 1)],
        onRestore: (_) => throw const CampaignApiException(
            'Could not restore this campaign on the device'));
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Restore').first);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore').last);
    await tester.pumpAndSettle();

    expect(
        find.text(
            'Restore failed: Could not restore this campaign on the device'),
        findsOneWidget);

    final failingList =
        _SnapshotStore(const [], listError: StateError('database locked'));
    // Start a fresh page so its initState loads the failing list.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(MaterialApp(
      home: SnapshotRestorePage(
        campaignId: 'campaign-2',
        campaignStore: failingList,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Unable to load snapshots. Try again.'), findsOneWidget);
    expect(find.textContaining('Instance of'), findsNothing);
    expect(find.textContaining('database locked'), findsNothing);
  });

  testWidgets('answering the dialog after the page closed throws nothing',
      (tester) async {
    var restoreCalls = 0;
    final store = _SnapshotStore([_snapshot('s1', 1)],
        onRestore: (_) => restoreCalls += 1);
    final navigator = GlobalKey<NavigatorState>();
    final page = MaterialPageRoute<void>(
        builder: (_) => SnapshotRestorePage(
            campaignId: 'campaign-1', campaignStore: store));
    await tester.pumpWidget(
        MaterialApp(navigatorKey: navigator, home: const SizedBox()));
    navigator.currentState!.push(page);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Restore'));
    await tester.pumpAndSettle();
    expect(find.text('Restore snapshot?'), findsOneWidget);

    // Close the page under the open dialog, then answer the dialog (#542).
    navigator.currentState!.removeRoute(page);
    await tester.pumpAndSettle();
    expect(find.byType(SnapshotRestorePage), findsNothing);
    await tester.tap(find.descendant(
        of: find.byType(AlertDialog),
        matching: find.widgetWithText(FilledButton, 'Restore')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(restoreCalls, 0);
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

    Future<void> open(WidgetTester tester, CampaignStore store,
        {ThemeData? theme}) async {
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home:
            SnapshotRestorePage(campaignId: 'campaign-1', campaignStore: store),
      ));
      await tester.pumpAndSettle();
    }

    Future<void> restore(WidgetTester tester, Finder button) async {
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog),
          matching: find.widgetWithText(FilledButton, 'Restore')));
      await tester.pumpAndSettle();
    }

    testWidgets('a wide window shows the intro left, the bookmarks right',
        (tester) async {
      useSize(tester, const Size(800, 600));
      await open(
          tester, _SnapshotStore([_snapshot('s3', 3), _snapshot('s2', 2)]));

      expect(on(page0, find.textContaining('Every turn leaves a bookmark')),
          findsOneWidget);
      expect(on(page1, find.text('Turn 3')), findsOneWidget);
      expect(on(page1, find.widgetWithText(FilledButton, 'Restore')),
          findsNWidgets(2));
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Restore snapshot'), findsOneWidget);
      expect(on(page1, find.byIcon(Icons.bookmark)), findsNWidgets(2));
    });

    testWidgets('a bookmark shows a readable date', (tester) async {
      final snapshot = _snapshot('s3', 3);
      await open(tester, _SnapshotStore([snapshot]));

      const words = DefaultMaterialLocalizations();
      final local = snapshot.createdAt.toLocal();
      final tile = tester.widget<ListTile>(find.byType(ListTile));
      expect(
          (tile.subtitle! as Text).data,
          '${words.formatFullDate(local)} · '
          '${words.formatTimeOfDay(TimeOfDay.fromDateTime(local))}');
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
          theme: storybookTheme());

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final first = find.widgetWithText(Card, 'Turn 1');
      await tester.scrollUntilVisible(first, 200,
          maxScrolls: 200,
          scrollable: on(page0, find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await restore(tester,
          find.descendant(of: first, matching: find.byType(FilledButton)));
      expect(on(footer, find.text('Restored to turn 1.')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the ribbon goes back', (tester) async {
      final store = _SnapshotStore([_snapshot('s1', 1)]);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SnapshotRestorePage(
                    campaignId: 'campaign-1', campaignStore: store))),
            child: const Text('Open'),
          ),
        ),
      ));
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
