// Opens the Settings screen from the home screen (#951).
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Taps the home screen's Settings entry and waits for the page. The page
/// shows a progress bar while its what's-new file loads, which never ends
/// inside the fake clock, so this pumps a while rather than until it settles.
Future<void> openSettings(WidgetTester tester) async {
  final entry = find.byKey(const Key('home-settings'));
  await tester.ensureVisible(entry);
  await tester.pump();
  await tester.tap(entry);
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Goes back from Settings to the home screen.
Future<void> closeSettings(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
}

/// Lets a change on the Settings screen show: a frame for the rebuild, then
/// time for what it starts (the theme fades). Not `pumpAndSettle`: see
/// [openSettings].
Future<void> pumpSettings(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(seconds: 1));
}
