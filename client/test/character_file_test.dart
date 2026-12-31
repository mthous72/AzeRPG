// A character file that keeps what the character gained in play (#1463).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/level_up_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/card_import/card_play_values.dart';
import 'package:azerpg_client/services/characters/character_card_png.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/characters/character_snapshot.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:flutter_test/flutter_test.dart';

import 'engine/srd_support.dart' as srd;
import 'support/memory_database.dart';

void main() {
  final rules = srd.loadSrdRules();

  LocalCampaignStore cleanInstall() => LocalCampaignStore(
    campaigns: LocalCampaignRepository(MemoryDatabase()),
    rules: () async => rules,
  );

  /// Ari after a campaign, as saved to the library.
  Map<String, dynamic> saved() => characterSnapshot(
    cardWithSheet(
      {
        'id': 'ari',
        'name': 'Ari',
        'role': 'user',
        'description': 'A sellsword.',
      },
      srd.sheet(level: 2, gold: 10),
      rules,
    ),
    MechanicalState.validate({
      'experience_points': 1000,
      'inventory': ['Ring of Protection', 'Arrows (x12)', '7 GP', '6 SP'],
      'attuned': ['ring of protection'],
    }),
    rules: rules,
  );

  Future<Map<String, dynamic>> imported(String format, String content) async {
    final card = await cleanInstall().previewCharacter(
      format: format,
      content: content,
      sourceName: 'ari.$format',
    );
    expect(card.diagnostics.where((d) => d.isError), isEmpty);
    return card.character;
  }

  for (final format in ['json', 'png']) {
    test(
      'a $format file keeps experience, gear, money and attunement',
      () async {
        final before = saved();
        final content = format == 'json'
            ? utf8.decode(CharacterLibraryService.cardJsonBytes(before))
            : base64Encode(cardPng(CharacterLibraryService.cardJson(before)));

        final after = await imported(format, content);

        final state = MechanicalState.validate(after['mechanical']);
        final was = MechanicalState.validate(before['mechanical']);
        expect(characterSheetOf(after)!.level, 2);
        expect(state.experiencePoints, 1000);
        expect(state.inventory, was.inventory);
        expect(state.attuned, ['ring of protection']);
        expect(copperOf(state), 760);
        // What the sheet gives is worked out again, not left out.
        expect(state.resources, was.resources);
        expect(state.proficiencies, was.proficiencies);
        expect(state.hitPointsCurrent, state.hitPointsMaximum);
      },
    );
  }

  test('a card with no sheet keeps them too', () async {
    final after = await imported(
      'json',
      jsonEncode({
        'name': 'Bo',
        'role': 'user',
        'mechanical': {
          'experience_points': 450,
          'inventory': ['Rope', '3 GP'],
          'attuned': ['wand'],
        },
      }),
    );

    expect(after['mechanical'], {
      'experience_points': 450,
      'inventory': ['Rope', '3 GP'],
      'attuned': ['wand'],
    });
  });

  test('numbers and item lists from a file are bounded', () async {
    final huge = '9' * 40;
    final card = await cleanInstall().previewCharacter(
      format: 'json',
      sourceName: 'bo.json',
      content: jsonEncode({
        'name': 'Bo',
        'role': 'user',
        'mechanical': {
          'experience_points': 999999999999,
          'inventory': [
            'Arrows (x$huge)',
            '$huge GP',
            7,
            'x' * 500,
            for (var i = 0; i < 500; i++) 'Rope $i',
          ],
          'attuned': ['a', 'b', 'c', 'd'],
        },
      }),
    );

    final state = MechanicalState.validate(card.character['mechanical']);
    expect(state.experiencePoints, maxExperience);
    expect(state.inventory.length, lessThanOrEqualTo(maxInventoryEntries));
    expect(state.inventory.take(2), [
      'Arrows (x$maxImportedQuantity)',
      '$maxImportedNumber GP',
    ]);
    expect(state.attuned, hasLength(maxAttuned));
    expect(() => copperOf(state), returnsNormally);
    expect(card.diagnostics, isNotEmpty);
    expect(card.diagnostics.where((d) => d.isError), isEmpty);
  });

  test("a sheet's numbers from a file are bounded", () async {
    final sheet = srd.sheet(level: 2).toJson()
      ..['gold'] = 999999999999999
      ..['equipment'] = [
        for (var i = 0; i < 300; i++)
          {
            'item': null,
            'name': 'Rope $i',
            'quantity': 999999999999,
            'equipped': false,
          },
      ];

    final after = await imported(
      'json',
      jsonEncode({'name': 'Bo', 'role': 'user', characterSheetKey: sheet}),
    );

    final read = characterSheetOf(after)!;
    expect(read.gold, maxImportedNumber);
    expect(read.equipment, hasLength(maxInventoryEntries));
    expect(read.equipment.first.quantity, maxImportedQuantity);
  });

  test('an exported file holds nothing said in a campaign', () {
    final json = CharacterLibraryService.cardJson({
      'name': 'Bo',
      'mechanical': {
        'experience_points': 5,
        'audit_history': [
          {'reason': 'secret'},
        ],
        'current_activity': 'secret',
        'pursuit': 'secret',
      },
    });

    expect(json['mechanical'], {'experience_points': 5});
  });
}
