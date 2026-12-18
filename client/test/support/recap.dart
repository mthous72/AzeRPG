/// Helpers for the play screen's recap fly-out (#419).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the play screen's recap, now the Story page (#955), and checks it opened, so
/// tests that then close it can't pass when it never opened (#594).
Future<void> openRecap(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open-recap')));
  await tester.pumpAndSettle();
  expect(
    find.byKey(const Key('close-recap')),
    findsOneWidget,
    reason: 'the Story page should be open',
  );
}
