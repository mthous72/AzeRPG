import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Answers Save a duplicate when the setup page asks about a name already
/// saved (#974); does nothing when it does not ask.
Future<void> answerSameName(WidgetTester tester) async {
  final duplicate = find.byKey(const Key('same-name-duplicate'));
  if (duplicate.evaluate().isEmpty) return;
  await tester.tap(duplicate);
  await tester.pumpAndSettle();
}
