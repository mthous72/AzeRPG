import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Sizes the test window at 1280x800, so the play screen is a two-page
/// spread with its panels (place, scene, status lines, session cost, the
/// pacing prompt and the default models notice) on the facing page (#747).
/// Narrower, it is one page and the panels are in the Story notes slip.
void usePlaySpread(WidgetTester tester) {
  // At the test window's pixel ratio of 3.
  tester.view.physicalSize = const Size(3840, 2400);
  addTearDown(tester.view.reset);
}
