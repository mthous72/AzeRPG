// Copies of one saved character (#974): a saved name is found to ask about,
// copies are listed once in the pickers and removed from storage once.
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_copies.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/favorite_characters_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

/// Elara as the card importer saves her, imported at [at].
Map<String, dynamic> _elara({String? id, String at = '2026-12-11T20:10Z'}) => {
  'id': ?id,
  'name': 'Elara',
  'role': 'npc',
  'description': 'A librarian.',
  'aliases': <String>[],
  'extensions': {'first_mes': 'Hush.'},
  'provenance': {
    'source_format': 'json',
    'source_name': 'Elara_Librarian.json',
    'imported_at': at,
    'repair_status': 'needs_review',
  },
};

Map<String, dynamic> _linked(String id, String cardId) => {
  'id': id,
  'name': 'Wren',
  'role': 'npc',
  'description': 'Elara\'s apprentice.',
  'extensions': {
    sourceCardKey: SourceCardLink(
      id: cardId,
      name: 'Elara',
      fingerprint: 'sha256:elara',
    ).toJson(),
  },
};

void main() {
  late MemoryDatabase database;

  setUp(() => database = MemoryDatabase());

  LocalCampaignStore store() => LocalCampaignStore(
    campaigns: LocalCampaignRepository(database),
    characters: LocalCharacterRepository(database),
  );

  group('characterCopyKey', () {
    test('ignores the ID, the import provenance and card link IDs', () {
      expect(
        characterCopyKey(_elara(id: 'a')),
        characterCopyKey(_elara(id: 'b', at: '2026-12-12T08:00Z')),
      );
      expect(
        characterCopyKey(_linked('w1', 'card-1')),
        characterCopyKey(_linked('w2', 'card-2')),
      );
    });

    test('tells apart an edited copy and another role', () {
      final key = characterCopyKey(_elara(id: 'a'));
      expect(
        characterCopyKey({..._elara(id: 'b'), 'description': 'A scholar.'}),
        isNot(key),
      );
      expect(
        characterCopyKey({..._elara(id: 'b'), 'role': 'user'}),
        isNot(key),
      );
    });
  });

  group('charactersNamed', () {
    test('finds saved characters of the role by name, oldest first', () async {
      await database.put('characters', 'b', _elara(id: 'b', at: '2026-12-12'));
      await database.put('characters', 'a', {
        ..._elara(id: 'a', at: '2026-12-11'),
        'name': ' elara ',
      });
      await database.put('characters', 'p', {
        ..._elara(id: 'p'),
        'role': 'user',
      });
      await database.put('characters', 'x', {
        ..._elara(id: 'x'),
        'name': 'Ela',
      });

      final named = await store().charactersNamed('ELARA', 'npc');

      expect([for (final n in named) n.character.id], ['a', 'b']);
    });

    test(
      'names the campaigns that read it with no copy of their own',
      () async {
        await database.put('characters', 'e', _elara(id: 'e'));
        await saveCampaignRows(
          database,
          'a',
          campaign: {'primary_npc_id': 'e'},
        );
        await database.put('campaigns', 'b', {
          'id': 'b',
          'title': 'Own Copy',
          'user_character_id': 'u',
          'primary_npc_id': 'e',
          'character_copies': {'e': _elara(id: 'e')},
        });

        final named = await store().charactersNamed('Elara', 'npc');

        expect(named.single.readBy, ['Ash Coast']);
      },
    );

    test('saving with a saved ID overwrites that character', () async {
      await database.put('characters', 'e', _elara(id: 'e'));

      await store().saveCharacter(
        character: {
          ..._elara(id: 'e'),
          'description': 'A scholar.',
        },
        expectedRole: 'npc',
      );

      final rows = await database.list('characters');
      expect(rows.single['description'], 'A scholar.');
    });
  });

  group('removeDuplicates', () {
    test(
      'keeps the oldest copy and moves card links and stars to it',
      () async {
        final favorites = FavoriteCharactersStore(database);
        final library = CharacterLibraryService(database, favorites: favorites);
        await database.put(
          'characters',
          'new',
          _elara(id: 'new', at: '2026-12-12'),
        );
        await database.put(
          'characters',
          'old',
          _elara(id: 'old', at: '2026-12-11'),
        );
        await database.put('characters', 'w', _linked('w', 'new'));
        await favorites.toggle('new');

        expect(await library.removeDuplicates(), 1);

        expect(await database.get('characters', 'new'), isNull);
        expect(await database.get('characters', 'old'), isNotNull);
        expect(
          SourceCardLink.of((await database.get('characters', 'w'))!)?.id,
          'old',
        );
        expect(favorites.ids, {'old'});
        expect(await library.removeDuplicates(), 0);
      },
    );

    test('keeps a copy a campaign uses', () async {
      final library = CharacterLibraryService(database);
      await database.put(
        'characters',
        'old',
        _elara(id: 'old', at: '2026-12-11'),
      );
      await database.put(
        'characters',
        'mid',
        _elara(id: 'mid', at: '2026-12-12'),
      );
      await database.put(
        'characters',
        'new',
        _elara(id: 'new', at: '2026-12-13'),
      );
      await saveCampaignRows(
        database,
        'a',
        campaign: {'primary_npc_id': 'new'},
      );

      expect(await library.removeDuplicates(), 1);

      expect(await database.get('characters', 'mid'), isNull);
      expect(await database.get('characters', 'old'), isNotNull);
      expect(await database.get('characters', 'new'), isNotNull);
    });

    test('runs once, so a duplicate saved later stays', () async {
      final library = CharacterLibraryService(database);
      await database.put('characters', 'a', _elara(id: 'a', at: '2026-12-11'));
      await database.put('characters', 'b', _elara(id: 'b', at: '2026-12-12'));

      expect(await library.removeDuplicatesOnce(), 1);
      await database.put('characters', 'c', _elara(id: 'c', at: '2026-12-13'));
      expect(await library.removeDuplicatesOnce(), 0);

      expect(await database.list('characters'), hasLength(2));
    });

    test('leaves characters that differ', () async {
      final library = CharacterLibraryService(database);
      await database.put('characters', 'a', _elara(id: 'a'));
      await database.put('characters', 'b', {
        ..._elara(id: 'b'),
        'description': 'A scholar.',
      });

      expect(await library.removeDuplicates(), 0);
      expect(await database.list('characters'), hasLength(2));
    });
  });

  group('pickers', () {
    test('distinctCharacters keeps the oldest copy and skips taken ones', () {
      final rows = [
        _elara(id: 'new', at: '2026-12-12'),
        _linked('w', 'c'),
        _elara(id: 'old', at: '2026-12-11'),
      ];

      expect(
        [for (final row in distinctCharacters(rows, (r) => r)) row['id']],
        ['w', 'old'],
      );
      expect(
        [
          for (final row in distinctCharacters(
            rows,
            (r) => r,
            taken: [_elara(id: 'chosen')],
          ))
            row['id'],
        ],
        ['w'],
      );
    });

    test(
      'the cast offers each saved NPC once, and no copy of a member',
      () async {
        await saveCampaignRows(database, 'a');
        await database.put(
          'characters',
          'e1',
          _elara(id: 'e1', at: '2026-12-11'),
        );
        await database.put(
          'characters',
          'e2',
          _elara(id: 'e2', at: '2026-12-12'),
        );
        final cast = CampaignCastService(database, characters: store());

        final before = await cast.load('a');
        expect([for (final c in before.candidates) c.id], ['e1']);

        await database.put('campaigns', 'a', {
          ...(await database.get('campaigns', 'a'))!,
          'additional_npc_ids': ['e2'],
        });
        final after = await cast.load('a');
        expect(after.candidates, isEmpty);
      },
    );
  });
}
