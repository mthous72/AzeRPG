// Chooses a model for a slot on the model page (#1058).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the model page of the slot [slot], such as `turns`.
Future<void> openSlot(WidgetTester tester, String slot) =>
    _tapShown(tester, find.byKey(Key('$slot-slot')));

/// On the model page, shows [provider]'s models.
Future<void> showProvider(WidgetTester tester, String provider) async {
  await _tapShown(tester, find.byKey(const Key('model-page-provider')));
  await tester.tap(find.text(provider).last);
  await tester.pumpAndSettle();
}

/// Chooses [provider]'s default model for [slot].
Future<void> chooseProvider(
  WidgetTester tester,
  String slot,
  String provider,
) async {
  await openSlot(tester, slot);
  await showProvider(tester, provider);
  // Without OpenRouter's list the model is typed, and blank is the default.
  final typed = find.byKey(const Key('model-page-use-typed'));
  await _tapShown(
    tester,
    typed.evaluate().isEmpty
        ? find.byKey(const Key('model-page-default'))
        : typed,
  );
}

/// Chooses the slot's "none" row, such as No backup.
Future<void> chooseNone(WidgetTester tester, String slot) async {
  await openSlot(tester, slot);
  await _tapShown(tester, find.byKey(const Key('model-page-none')));
}

String slotValue(WidgetTester tester, String slot) =>
    tester.widget<Text>(find.byKey(Key('$slot-slot-value'))).data!;
