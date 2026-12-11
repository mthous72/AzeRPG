import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

/// Test configuration for every test under client/test/ (#427).
///
/// Flutter runs [testExecutable] around each test file in this directory and
/// below. It does not apply to client/integration_test/.
///
/// A tap that misses its widget fails the test, instead of only printing a
/// "would not hit test" warning. Missed taps let #401 and #427 pass without
/// doing what they claimed. To tap a widget that is off screen, size the view
/// (see character_card_import_test.dart) or scroll and pump first.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  WidgetController.hitTestWarningShouldBeFatal = true;
  await testMain();
}
