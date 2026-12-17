import 'dart:math';

/// Produces reviewable character drafts without network access.
class LocalCharacterRandomizer {
  static const _firstNames = [
    'Ari',
    'Mara',
    'Rowan',
    'Sable',
    'Tarin',
    'Vesper',
  ];
  static const _roles = ['user', 'npc'];
  static const _archetypes = [
    'wanderer',
    'scholar',
    'guardian',
    'trickster',
    'artisan',
  ];
  static const _traits = [
    'curious',
    'cautious',
    'bold',
    'kind',
    'witty',
    'restless',
  ];

  /// A random character for [role]. The name is always generated; a
  /// [description] the player wrote is kept, and an empty one is generated.
  Map<String, dynamic> generate({
    int? seed,
    String role = 'user',
    String description = '',
  }) {
    final random = Random(seed);
    final selectedRole = _roles.contains(role) ? role : 'user';
    final name = _firstNames[random.nextInt(_firstNames.length)];
    final archetype = _archetypes[random.nextInt(_archetypes.length)];
    final trait = _traits[random.nextInt(_traits.length)];
    final written = description.trim();
    return {
      'name': '$name the $archetype',
      'role': selectedRole,
      'description': written.isEmpty
          ? 'A $archetype shaped by a $trait nature.'
          : written,
      'aliases': <String>[],
      'goals': ['Discover what lies beyond the familiar.'],
      'personality': [trait],
      'provenance': {
        'source_format': 'generated',
        'repair_status': 'inferred',
        'generator': 'local_randomizer',
        'seed': seed,
      },
      'extensions': <String, dynamic>{},
    };
  }
}
