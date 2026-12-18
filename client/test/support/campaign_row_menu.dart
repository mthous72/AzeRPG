// Helpers for a resume-list row's overflow menu (#952): a tap on the row
// plays, every other action is a labelled item in the menu at its end.
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// The finder of the overflow button of the row titled [title].
Finder rowMenuButton(String title) => find.byTooltip('Actions for $title');

/// Opens the overflow menu of the row titled [title].
Future<void> openRowMenu(WidgetTester tester, String title) async {
  await tester.tap(rowMenuButton(title));
  await tester.pumpAndSettle();
}

/// Opens the menu of the row titled [title] and taps its item labelled
/// [label] ("Delete", "Rename", "Export story", ...).
Future<void> tapRowAction(
  WidgetTester tester,
  String title,
  String label,
) async {
  await openRowMenu(tester, title);
  await tester.tap(find.text(label).hitTestable());
  await tester.pump();
}

/// Whether the row titled [title] offers [label] in its menu. Leaves the menu
/// closed.
Future<bool> rowOffers(WidgetTester tester, String title, String label) async {
  await openRowMenu(tester, title);
  final offered = find.text(label).evaluate().isNotEmpty;
  await tester.tapAt(const Offset(1, 1));
  await tester.pumpAndSettle();
  return offered;
}

/// Whether the overflow button of the row titled [title] can be opened.
bool rowMenuEnabled(WidgetTester tester, String title) => tester
    .widget<PopupMenuButton<dynamic>>(
      find.byWidgetPredicate(
        (widget) =>
            widget is PopupMenuButton && widget.tooltip == 'Actions for $title',
      ),
    )
    .enabled;
