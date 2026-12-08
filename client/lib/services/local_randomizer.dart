import 'dart:math';

/// Produces reviewable character drafts without network access.
class LocalCharacterRandomizer {
  static const _firstNames = [
    'Ari',
    'Mara',
    'Rowan',
    'Sable',
    'Tarin',
    'Vesper'
  ];
  static const _roles = ['user', 'npc'];
  static const _archetypes = [
    'wanderer',
    'scholar',
    'guardian',
    'trickster',
    'artisan'
  ];
  static const _traits = [
    'curious',
    'cautious',
    'bold',
    'kind',
    'witty',
    'restless'
  ];

  Map<String, dynamic> generate(
      {int? seed, String role = 'user', String concept = ''}) {
    final random = Random(seed);
    final selectedRole = _roles.contains(role) ? role : 'user';
    final name = _firstNames[random.nextInt(_firstNames.length)];
    final archetype = _archetypes[random.nextInt(_archetypes.length)];
    final trait = _traits[random.nextInt(_traits.length)];
    final conceptText = concept.trim();
    return {
      'name': conceptText.isEmpty ? '$name the $archetype' : conceptText,
      'role': selectedRole,
      'description': 'A $archetype shaped by a $trait nature.',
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
