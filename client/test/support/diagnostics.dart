import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the Behind the scenes page (#956) from the play toolbar, through
/// More when it is not an icon. Advanced mode only.
Future<void> openDiagnostics(WidgetTester tester) async {
  final entry = find.byKey(const Key('open-diagnostics'));
  if (entry.evaluate().isEmpty) {
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
  }
  await tester.tap(entry);
  await tester.pumpAndSettle();
}

/// Closes the Behind the scenes page.
Future<void> closeDiagnostics(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('close-diagnostics')));
  await tester.pumpAndSettle();
}

/// Taps Reload campaign, which is under More (#956).
Future<void> reloadCampaign(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('play-more')));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(MenuItemButton, 'Reload campaign'));
  await tester.pumpAndSettle();
}

/// Whether Reload campaign is offered: as a More menu item (#956).
Future<bool> reloadOffered(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('play-more')));
  await tester.pumpAndSettle();
  final offered = find
      .widgetWithText(MenuItemButton, 'Reload campaign')
      .evaluate()
      .isNotEmpty;
  await tester.tapAt(const Offset(1, 1));
  await tester.pumpAndSettle();
  return offered;
}
