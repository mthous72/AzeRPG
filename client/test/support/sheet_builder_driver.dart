// Drives the fifth edition sheet builder page in widget tests (#406).
import 'dart:io';

import 'package:azerpg_client/services/srd_rules_loader.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads assets from the files under `client/`, where tests run.
class FileAssetBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());

  @override
  Future<String> loadString(String key, {bool cache = true}) async =>
      File(key).readAsStringSync();
}

/// Makes the test window tall enough that the book's pages build all their
/// content (they build lazily, near what is shown).
void useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1600, 16000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A rules loader that reads the asset file.
SrdRulesLoader fileRulesLoader() => SrdRulesLoader(bundle: FileAssetBundle());

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens the dropdown [key] and picks the item showing [label].
Future<void> pick(WidgetTester tester, String key, String label) async {
  await tapKey(tester, key);
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

/// Builds a level 1 fighter on the open builder page: the class, a swap in
/// the standard array, the background's bonuses, two class skills and
/// equipment option A. The default species (Dragonborn) gives no skill.
Future<void> buildFighter(WidgetTester tester) async {
  await pick(tester, 'sheet-class', 'Fighter');
  await pick(tester, 'score-dexterity', '15');
  await tester.ensureVisible(find.text('+1 to all three'));
  await tester.tap(find.text('+1 to all three'));
  await tester.pumpAndSettle();
  await tapKey(tester, 'skill-athletics');
  await tapKey(tester, 'skill-perception');
  await tapKey(tester, 'class-equipment-A');
}
