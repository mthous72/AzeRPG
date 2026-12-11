/// Helpers for the play screen's recap fly-out (#419).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the play screen's recap fly-out (#419).
Future<void> openRecap(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open-recap')));
  await tester.pumpAndSettle();
}
