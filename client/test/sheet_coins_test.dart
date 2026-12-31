// Gold, silver and copper on the character sheet (#1470).
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/characters/character_sheet_builder.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;

void main() {
  final rules = srd.loadSrdRules();

  CharacterSheetBuilder builder() =>
      CharacterSheetBuilder(rules: rules, initial: srd.sheet(gold: 10));

  test('a sheet with no silver or copper is stored as before', () {
    final json = srd.sheet(gold: 10).toJson();

    expect(json.containsKey('silver'), isFalse);
    expect(json.containsKey('copper'), isFalse);
  });

  test('coins are exchanged for the fewest that make the same money', () {
    final sheet = (builder()..setMoney(gold: 1, silver: 25, copper: 37)).sheet;

    expect((sheet.gold, sheet.silver, sheet.copper), (3, 8, 7));
    expect(moneyText(sheet.purse), '3 GP 8 SP 7 CP');
  });

  test('money set to gold alone leaves the other coins off', () {
    final sheet =
        (builder()
              ..setMoney(silver: 5)
              ..setMoney(gold: 2))
            .sheet;

    expect(
      CharacterSheet.validate(sheet.json).toJson(),
      isNot(contains('silver')),
    );
    expect(sheet.purse, 200);
  });

  test('the character carries every coin on the sheet', () {
    final sheet = (builder()..setMoney(gold: 7, silver: 6, copper: 5)).sheet;

    expect(
      deriveSheet(CharacterSheet.validate(sheet.json), rules).inventory,
      containsAllInOrder(['7 GP', '6 SP', '5 CP']),
    );
  });
}
