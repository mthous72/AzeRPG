/// The library IDs of the starter characters, which say what they are, so any
/// list can put them last without reading the bundled cards.
library;

import '../characters/character_card.dart' show CharacterRole;

const _prefix = 'starter-character-';

/// The heading of the starter characters in a list.
const starterCharactersHeading = 'Starter characters';

/// The fixed library ID of the starter character [slug] as [role].
String starterCharacterId(String slug, CharacterRole role) =>
    '$_prefix${role.wire}-$slug';

/// Whether [id] is a starter character's.
bool isStarterCharacterId(Object? id) => id is String && id.startsWith(_prefix);

/// Orders starter characters after all others; 0 for two of the same kind.
int compareStartersLast(Object? a, Object? b) =>
    (isStarterCharacterId(a) ? 1 : 0) - (isStarterCharacterId(b) ? 1 : 0);
