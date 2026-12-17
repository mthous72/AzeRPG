// Favorite characters (#787): the store, deleting, and backups.
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/settings/favorite_characters_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  setUp(() => database = MemoryDatabase());

  test('starts with no favorites', () async {
    final store = FavoriteCharactersStore(database);
    await store.load();
    expect(store.ids, isEmpty);
    expect(store.isFavorite('a'), isFalse);
  });

  test('toggle stars, unstars and persists across a new store', () async {
    final store = FavoriteCharactersStore(database);
    await store.toggle('b');
    await store.toggle('a');
    expect(store.isFavorite('a'), isTrue);

    final reopened = FavoriteCharactersStore(database);
    await reopened.load();
    expect(reopened.ids, {'a', 'b'});
    expect(await database.getSetting<Object>(FavoriteCharactersStore.key), [
      'a',
      'b',
    ]);

    await reopened.toggle('a');
    final again = FavoriteCharactersStore(database);
    await again.load();
    expect(again.ids, {'b'});
  });

  test('notifies listeners on a change', () async {
    final store = FavoriteCharactersStore(database);
    var calls = 0;
    store.addListener(() => calls++);
    await store.toggle('a');
    await store.remove('a');
    await store.remove('a'); // not starred: no change
    expect(calls, 2);
  });

  test('an unreadable value is no favorites', () async {
    await database.putSetting(FavoriteCharactersStore.key, 'nonsense');
    final store = FavoriteCharactersStore(database);
    await store.load();
    expect(store.ids, isEmpty);
    await store.toggle('a');
    expect(store.ids, {'a'});
  });

  test('keeps at most maxFavorites', () async {
    final store = FavoriteCharactersStore(database);
    for (var i = 0; i < FavoriteCharactersStore.maxFavorites; i++) {
      await store.toggle('c$i');
    }
    await store.toggle('one-too-many');
    expect(store.ids.length, FavoriteCharactersStore.maxFavorites);
    expect(store.isFavorite('one-too-many'), isFalse);
  });

  test('deleting a character removes it from the favorites', () async {
    final store = FavoriteCharactersStore(database);
    final library = CharacterLibraryService(database, favorites: store);
    await database.put('characters', 'a', {'id': 'a', 'name': 'A'});
    await database.put('characters', 'b', {'id': 'b', 'name': 'B'});
    await store.toggle('a');
    await store.toggle('b');

    await library.delete('a');

    expect(store.ids, {'b'});
    expect(await database.getSetting<Object>(FavoriteCharactersStore.key), [
      'b',
    ]);
  });

  test('a full backup carries the favorites', () {
    expect(
      CampaignBundle.backupSettings,
      contains(FavoriteCharactersStore.key),
    );
    expect(
      CampaignBundle.readsSetting(FavoriteCharactersStore.key, ['a']),
      isTrue,
    );
    expect(
      CampaignBundle.readsSetting(FavoriteCharactersStore.key, [1]),
      isFalse,
    );
    expect(
      CampaignBundle.readsSetting(FavoriteCharactersStore.key, 'a'),
      isFalse,
    );
  });
}
