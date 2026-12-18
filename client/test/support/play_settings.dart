// Opens the play screen's settings sheet and one of its sections (#953).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the play settings sheet from the toolbar, or from More when the
/// toolbar is narrow, and waits for it.
Future<void> openPlaySettings(WidgetTester tester) async {
  final entry = find.byKey(const Key('play-settings'));
  if (entry.evaluate().isNotEmpty) {
    await tester.tap(entry);
  } else {
    await tester.tap(find.byKey(const Key('play-more')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Play settings'));
  }
  await tester.pumpAndSettle();
}

/// Opens the settings sheet and opens the section with [sectionKey]: one of
/// `play-style`, `open-house-rules`, `content-limits`, `campaign-model`,
/// `npc-actions` or `campaign-new-places`. The section's editor has loaded
/// when this returns.
Future<void> openPlaySetting(WidgetTester tester, String sectionKey) async {
  await openPlaySettings(tester);
  await expandPlaySetting(tester, sectionKey);
}

/// Opens a section of the settings sheet that is already showing.
Future<void> expandPlaySetting(WidgetTester tester, String sectionKey) async {
  final header = find.descendant(
    of: find.byKey(Key(sectionKey)),
    matching: find.byType(ListTile),
  );
  await tester.ensureVisible(header);
  await tester.pumpAndSettle();
  await tester.tap(header);
  await tester.pumpAndSettle();
}

/// Taps a section's Save button, scrolling the sheet to it first. Settles
/// first: a field just typed into scrolls itself into view, which would undo
/// the scroll to the button.
Future<void> tapPlaySettingSave(WidgetTester tester, String saveKey) async {
  await tester.pumpAndSettle();
  final save = find.byKey(Key(saveKey));
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  await tester.tap(save);
  await tester.pumpAndSettle();
}

/// Closes the settings sheet.
Future<void> closePlaySettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Close'));
  await tester.pumpAndSettle();
}
