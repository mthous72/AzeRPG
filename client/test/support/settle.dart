import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// One poll round: a short real-time wait (for ffi database and mock-client
/// work that the fake clock cannot advance), then a frame.
Future<void> _pollRound(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 2)),
  );
  await tester.pump();
}

/// Waits, in real time, until [done] holds; fails with [reason] on timeout.
/// Pumps a frame between checks, so fake-time work (animations) advances.
Future<void> waitFor(
  WidgetTester tester,
  bool Function() done, {
  String reason = 'the condition',
  Duration timeout = const Duration(seconds: 10),
}) async {
  final watch = Stopwatch()..start();
  while (!done()) {
    if (watch.elapsed > timeout) {
      fail('Timed out after ${timeout.inSeconds}s waiting for $reason');
    }
    await _pollRound(tester);
  }
}

/// Waits until [finder] matches at least one widget.
Future<void> waitForFinder(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 10),
}) => waitFor(
  tester,
  () => finder.evaluate().isNotEmpty,
  reason: finder.describeMatch(Plurality.one),
  timeout: timeout,
);

/// Default idle check: no turn running. Looks for what the play screen
/// shows while one does (spinner, turn progress bar, the Stop button,
/// Thinking...). The status line moved to Behind the scenes (#956), so Stop
/// stands in for it. The Send button is no signal: it stays
/// disabled after a failed or offline turn.
bool pageIdle() {
  if (find.byType(CircularProgressIndicator).evaluate().isNotEmpty) {
    return false;
  }
  if (find.byKey(const Key('turn-progress')).evaluate().isNotEmpty) {
    return false;
  }
  if (find.text('Thinking…').evaluate().isNotEmpty) return false;
  return find.byKey(const Key('stop-turn')).evaluate().isEmpty;
}

/// Lets the turn and the reload after it finish: pumpAndSettle, then waits
/// (real time, polling) until the page is idle, then pumpAndSettle.
/// [until] replaces the default idle check (no turn running, see [pageIdle]).
Future<void> settle(
  WidgetTester tester, {
  bool Function()? until,
  Duration timeout = const Duration(seconds: 10),
}) async {
  await tester.pumpAndSettle();
  await waitFor(
    tester,
    until ?? pageIdle,
    reason: 'the page to be idle',
    timeout: timeout,
  );
  await tester.pumpAndSettle();
}

/// Controller-level variant for plain `test` (no tester).
Future<void> waitUntil(
  bool Function() done, {
  String reason = 'the condition',
  Duration timeout = const Duration(seconds: 10),
}) async {
  final watch = Stopwatch()..start();
  while (!done()) {
    if (watch.elapsed > timeout) {
      fail('Timed out after ${timeout.inSeconds}s waiting for $reason');
    }
    await Future<void>.delayed(const Duration(milliseconds: 2));
  }
}
