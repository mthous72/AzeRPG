// Saving the characters one card describes to the library (#785), linked to
// the card, without duplicates when the card is imported again.
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/card_character_service.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/family_card.dart';
import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  late CardCharacterService service;
  var ids = 0;
  final now = DateTime.utc(2026, 12, 17, 9);

  setUp(() {
    database = MemoryDatabase();
    ids = 0;
    service = CardCharacterService(
      database,
      clock: () => now,
      newId: () => 'x${ids++}',
    );
  });

  Map<String, Map<String, dynamic>> rows() =>
      Map.of(database.tables['characters'] ?? const {});

  test('saveAll writes three linked characters and the card', () async {
    final card = parseFamilyCard();
    final cardId = card['id'] as String;

    final saved = await service.saveAll(card, familyCharacters);

    expect(saved.cardId, cardId);
    expect(saved.skipped, 0);
    expect(
      [for (final c in saved.added) c.name],
      ['Mara Ashford', 'Tobin Ashford', 'Old Hester'],
    );
    final stored = rows();
    expect(stored, hasLength(4));
    // The card is saved unchanged.
    expect(stored[cardId], card);

    final mara = stored[saved.added.first.id]!;
    expect(mara['name'], 'Mara Ashford');
    expect(mara['role'], 'npc');
    expect(mara['description'], "The smith's daughter.");
    expect(mara['personality'], ['proud']);
    expect(mara['goals'], ['Keep the forge']);
    expect(mara['aliases'], ['Mara']);
    final extensions = mara['extensions'] as Map;
    expect(extensions[sourceCardKey], {
      'id': cardId,
      'name': 'The Ashford Family',
      'fingerprint': cardFingerprint(card),
    });
    expect(cardFingerprint(card), startsWith('sha256:'));
    expect(
      extensions['first_mes'],
      '{{char}} looks up from the anvil. "Another customer?"',
    );
    // The blank alternate is left out.
    expect(extensions['alternate_greetings'], [
      '{{char}} waves you in from the rain.',
    ]);
    expect(mara['provenance'], {
      'source_format': 'card_split',
      'source_name': 'ashford.json',
      'imported_at': now.toIso8601String(),
      'repair_status': 'original',
    });
    expect(SourceCardLink.of(mara)!.id, cardId);
  });

  test('a character from a lorebook entry is marked card_lorebook', () async {
    final card = parseFamilyCard();
    final entry = readLorebook({
      'entries': [
        {
          'name': 'Captain Ilsa Brand',
          'keys': ['Ilsa', 'captain ilsa  brand'],
          'content': 'Harbor master.',
        },
      ],
    }).reviewable.single;
    final ilsa = characterFromLorebookEntry(entry);
    expect(ilsa.name, 'Captain Ilsa Brand');
    expect(ilsa.description, 'Harbor master.');
    expect(ilsa.aliases, ['Ilsa']);
    expect(ilsa.personality, isEmpty);

    final saved = await service.saveAll(card, [ilsa]);
    final row = rows()[saved.added.single.id]!;
    expect((row['provenance'] as Map)['source_format'], 'card_lorebook');
  });

  test('the same card imported again adds no duplicates', () async {
    final first = parseFamilyCard(clock: () => DateTime.utc(2026, 12, 1, 10));
    final second = parseFamilyCard(clock: () => DateTime.utc(2026, 12, 2, 10));
    expect(first['id'], isNot(second['id']));
    await service.saveAll(first, familyCharacters);
    final count = rows().length;

    final marked = await service.markSaved(second, familyCharacters);
    expect(marked.every((c) => c.alreadySaved), isTrue);

    final again = await service.saveAll(second, familyCharacters);
    expect(again.added, isEmpty);
    expect(again.skipped, 3);
    // The card's earlier row is reused, not written again.
    expect(again.cardId, first['id']);
    expect(rows(), hasLength(count));
    expect(rows().containsKey(second['id']), isFalse);
  });

  test(
    'a new character from a re-imported card links to its first row',
    () async {
      final first = parseFamilyCard(clock: () => DateTime.utc(2026, 12, 1, 10));
      final second = parseFamilyCard(
        clock: () => DateTime.utc(2026, 12, 2, 10),
      );
      await service.saveAll(first, familyCharacters.take(1).toList());

      final saved = await service.saveAll(second, familyCharacters);
      expect(saved.added, hasLength(2));
      expect(saved.skipped, 1);
      expect(SourceCardLink.of(rows()[saved.added.first.id]!)!.id, first['id']);
    },
  );

  test('splitting from the library after an import adds nothing', () async {
    final card = parseFamilyCard();
    await service.saveAll(card, familyCharacters);
    // The library's row of the card, as the library page passes it.
    final libraryCard = rows()[card['id']]!;

    final marked = await service.markSaved(libraryCard, familyCharacters);
    expect(marked.every((c) => c.alreadySaved), isTrue);
    final again = await service.saveAll(libraryCard, familyCharacters);
    expect(again.added, isEmpty);
    expect(again.skipped, 3);
    expect(rows(), hasLength(4));
  });

  test('the card is matched by its ID after it was edited', () async {
    final card = parseFamilyCard();
    await service.saveAll(card, familyCharacters);
    final edited = {...rows()[card['id']]!, 'description': 'Rewritten.'};

    final marked = await service.markSaved(edited, familyCharacters);
    expect(marked.every((c) => c.alreadySaved), isTrue);
  });

  test('two kept characters with one name save once', () async {
    final card = parseFamilyCard();
    final saved = await service.saveAll(card, [
      familyCharacters.first,
      familyCharacters.first.copyWith(name: ' mara   ASHFORD '),
    ]);
    expect(saved.added, hasLength(1));
    expect(saved.skipped, 1);
  });

  test('a card with no name is refused and nothing is written', () async {
    final card = {...parseFamilyCard(), 'name': unnamedCharacter};
    await expectLater(
      service.saveAll(card, familyCharacters),
      throwsA(
        isA<CampaignApiException>().having(
          (e) => e.message,
          'message',
          'Give the card a name before saving its characters.',
        ),
      ),
    );
    expect(rows(), isEmpty);
  });

  test('a failed save writes nothing', () async {
    database.failNextChanges = true;
    await expectLater(
      service.saveAll(parseFamilyCard(), familyCharacters),
      throwsA(anything),
    );
    expect(rows(), isEmpty);
  });

  test('SourceCardLink.of reads only a usable link', () {
    expect(SourceCardLink.of({}), isNull);
    expect(
      SourceCardLink.of({
        'extensions': {sourceCardKey: 'card'},
      }),
      isNull,
    );
    expect(
      SourceCardLink.of({
        'extensions': {
          sourceCardKey: {'id': '', 'name': 'A'},
        },
      }),
      isNull,
    );
    final link = SourceCardLink.of({
      'extensions': {
        sourceCardKey: {'id': 'c1', 'name': 'A', 'fingerprint': 'sha256:1'},
      },
    })!;
    expect(link.toJson(), {'id': 'c1', 'name': 'A', 'fingerprint': 'sha256:1'});
  });

  test('the fingerprint reads fields from unmapped_fields too', () {
    final card = parseFamilyCard();
    final extensions = Map<String, dynamic>.from(card['extensions'] as Map);
    final moved = {
      ...card,
      'id': 'other',
      'extensions': {
        'unmapped_fields': {
          'scenario': extensions['scenario'],
          'first_mes': extensions['first_mes'],
        },
      },
    };
    expect(cardFingerprint(moved), cardFingerprint(card));
    expect(
      cardFingerprint({...card, 'description': 'Changed.'}),
      isNot(cardFingerprint(card)),
    );
  });

  test('nameKey ignores case and spacing', () {
    expect(
      const ExtractedCharacter(name: '  Mara   Ashford ').nameKey,
      'mara ashford',
    );
    expect(
      const ExtractedCharacter(name: 'Mara')
          .copyWith(role: CharacterRole.user)
          .role,
      CharacterRole.user,
    );
  });
}
