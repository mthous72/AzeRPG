// Fighting Styles chosen on the sheet (#1348).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' show sheetJson;

CharacterSheet sheet(
  String cls,
  int level,
  List<String> styles, {
  String? subclass,
}) => CharacterSheet.validate({
  ...sheetJson(cls: cls, level: level, subclass: subclass),
  if (styles.isNotEmpty) 'fighting_styles': styles,
});

void main() {
  test('the classes say how many', () {
    expect(fightingStyleAllowance(sheet('fighter', 1, [])), 1);
    expect(
      fightingStyleAllowance(sheet('fighter', 7, [], subclass: 'champion')),
      2,
    );
    expect(fightingStyleAllowance(sheet('paladin', 1, [])), 0);
    expect(fightingStyleAllowance(sheet('paladin', 2, [])), 1);
  });

  test('a style beyond them does nothing', () {
    final one = sheet('fighter', 1, ['defense', 'archery']);
    expect(hasStyle(one, 'defense'), isTrue);
    expect(hasStyle(one, 'archery'), isFalse);
  });

  test('a sheet with none is stored as before', () {
    expect(
      sheet('fighter', 1, []).toJson(),
      isNot(contains('fighting_styles')),
    );
  });
}
