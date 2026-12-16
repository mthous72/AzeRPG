import 'package:material_ui/material_ui.dart';

import '../../services/settings/favorite_characters_store.dart';

/// The star on a saved character's row (#787): tap to add it to the
/// favorites, or to take it out. It sits in a row's `trailing`, so tapping it
/// neither picks the row nor closes the picker, and it is a real button for
/// touch, mouse, keyboard and screen readers.
class FavoriteStar extends StatelessWidget {
  const FavoriteStar(
      {required this.favorites,
      required this.characterId,
      required this.name,
      super.key});

  final FavoriteCharactersStore favorites;
  final String characterId;
  final String name;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: favorites,
        builder: (context, _) {
          final starred = favorites.isFavorite(characterId);
          return IconButton(
            key: Key('favorite-$characterId'),
            tooltip: starred
                ? 'Remove $name from favorites'
                : 'Add $name to favorites',
            isSelected: starred,
            icon: const Icon(Icons.star_border),
            selectedIcon: const Icon(Icons.star),
            onPressed: () => favorites.toggle(characterId),
          );
        },
      );
}

/// The heading of the starred characters in a picker.
const favoritesHeading = 'Favorites';

/// [items] with the favorites first, each group keeping its order, which is
/// by name (#787). [isFavorite] says which are starred.
List<T> favoritesFirst<T>(List<T> items, bool Function(T item) isFavorite) => [
      for (final item in items)
        if (isFavorite(item)) item,
      for (final item in items)
        if (!isFavorite(item)) item,
    ];

/// The heading of [item]'s group in a picker: [favoritesHeading] for a
/// favorite, [otherHeading] for the rest, and null (no headings at all) when
/// nothing in [all] is a favorite, so a list without favorites looks as it
/// did before.
String? favoriteSection<T>(T item, List<T> all,
    bool Function(T item) isFavorite, String otherHeading) {
  if (!all.any(isFavorite)) return null;
  return isFavorite(item) ? favoritesHeading : otherHeading;
}
