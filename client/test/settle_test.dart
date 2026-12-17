import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/settle.dart';

void main() {
  testWidgets('waitFor returns once real async work flips the condition', (
    tester,
  ) async {
    var ready = false;
    await tester.runAsync(() async {
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 30))
            .then((_) => ready = true),
      );
    });
    await waitFor(tester, () => ready, reason: 'ready');
    expect(ready, isTrue);
  });

  testWidgets('waitFor fails naming the reason on timeout', (tester) async {
    await expectLater(
      waitFor(
        tester,
        () => false,
        reason: 'never',
        timeout: const Duration(milliseconds: 50),
      ),
      throwsA(
        isA<TestFailure>().having(
          (e) => e.message,
          'message',
          contains('waiting for never'),
        ),
      ),
    );
  });

  testWidgets('waitForFinder sees text that appears later', (tester) async {
    final show = ValueNotifier(false);
    await tester.pumpWidget(
      MaterialApp(
        home: ValueListenableBuilder<bool>(
          valueListenable: show,
          builder: (_, v, __) => Text(v ? 'hello' : ''),
        ),
      ),
    );
    show.value = true;
    await waitForFinder(tester, find.text('hello'));
  });

  test('waitUntil times out with the reason', () async {
    await expectLater(
      waitUntil(
        () => false,
        reason: 'nothing',
        timeout: const Duration(milliseconds: 20),
      ),
      throwsA(isA<TestFailure>()),
    );
  });
}
