// The provider cost and data rate notices (#1059).
import 'package:azerpg_client/screens/widgets/cost_notices.dart';
import 'package:azerpg_client/screens/widgets/update_dialog.dart';
import 'package:azerpg_client/services/settings/notice_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  final opened = <Uri>[];

  setUp(() {
    database = MemoryDatabase();
    opened.clear();
  });

  /// A screen with one button for each notice, over a fresh store.
  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    NoticeScope(
      key: UniqueKey(),
      store: NoticeStore(database),
      child: MaterialApp(
        home: Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => showProviderCostNotice(context),
                child: const Text('providers'),
              ),
              TextButton(
                onPressed: () => downloadUpdate(context, (uri) async {
                  opened.add(uri);
                  return true;
                }, 'https://example.com/app.apk'),
                child: const Text('download'),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  final providerNotice = find.byKey(const Key('provider-cost-notice'));
  final dataNotice = find.byKey(const Key('data-rate-notice'));
  final hide = find.byKey(const Key('notice-hide'));

  testWidgets('the provider notice shows until its box is ticked', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, find.text('providers'));
    expect(find.textContaining('monitoring your usage'), findsOneWidget);
    expect(find.textContaining('AzeRPG takes no'), findsOneWidget);
    expect(find.textContaining('Carrier data rates'), findsOneWidget);

    await tap(tester, find.byKey(const Key('notice-close')));
    await tap(tester, find.text('providers'));
    expect(providerNotice, findsOneWidget);

    await tap(tester, hide);
    expect(providerNotice, findsNothing);

    // The choice is saved: a new store reads it.
    await pump(tester);
    await tap(tester, find.text('providers'));
    expect(providerNotice, findsNothing);
  });

  testWidgets('a download waits for the data rate notice', (tester) async {
    await pump(tester);
    await tap(tester, find.text('download'));
    expect(find.textContaining('Carrier data rates may apply'), findsOneWidget);
    expect(opened, isEmpty);

    await tap(tester, find.byKey(const Key('notice-cancel')));
    expect(opened, isEmpty);

    await tap(tester, find.text('download'));
    await tap(tester, find.byKey(const Key('notice-continue')));
    expect(opened, hasLength(1));

    await tap(tester, find.text('download'));
    expect(dataNotice, findsOneWidget);
  });

  testWidgets('ticking the box downloads and hides only that notice', (
    tester,
  ) async {
    await pump(tester);
    await tap(tester, find.text('download'));
    await tap(tester, hide);
    expect(dataNotice, findsNothing);
    expect(opened, hasLength(1));

    await pump(tester);
    await tap(tester, find.text('download'));
    expect(dataNotice, findsNothing);
    expect(opened, hasLength(2));

    await tap(tester, find.text('providers'));
    expect(providerNotice, findsOneWidget);
  });
}
