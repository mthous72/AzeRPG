/// The limited-use class features a sheet counts (#1133), per the class
/// tables and features of SRD 5.2.1. Bardic Inspiration is counted in
/// `held_bonuses.dart`.
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'character_sheet.dart';

const rageResource = 'rage';
const channelDivinityResource = 'channel_divinity';
const wildShapeResource = 'wild_shape';
const secondWindResource = 'second_wind';
const actionSurgeResource = 'action_surge';
const focusPointsResource = 'focus_points';
const layOnHandsResource = 'lay_on_hands';
const sorceryPointsResource = 'sorcery_points';

/// Paladin's Smite: one Divine Smite a day without a slot (#1132).
const divineSmiteResource = 'divine_smite';

/// The resource keys a sheet derives here.
const classResourceKeys = {
  rageResource,
  channelDivinityResource,
  wildShapeResource,
  secondWindResource,
  actionSurgeResource,
  focusPointsResource,
  layOnHandsResource,
  sorceryPointsResource,
  divineSmiteResource,
};

/// What a short rest gives one use of back.
const shortRestRegainsOne = {
  rageResource,
  channelDivinityResource,
  wildShapeResource,
  secondWindResource,
};

/// What a short rest gives every use of back. Lay on Hands and Sorcery
/// Points return only on a long rest.
const shortRestRegainsAll = {actionSurgeResource, focusPointsResource};

/// The most of each feature [sheet]'s classes give, by resource key. Channel
/// Divinity from two classes is the larger count, not the sum.
Map<String, int> classResourcesOf(CharacterSheet sheet) {
  final counts = <String, int>{};
  void give(String key, int count) {
    if (count > (counts[key] ?? 0)) counts[key] = count;
  }

  // The count at [level]: the last of [steps], as (from level, count), that
  // [level] reaches.
  int at(int level, List<(int, int)> steps) {
    var count = 0;
    for (final (from, value) in steps) {
      if (level >= from) count = value;
    }
    return count;
  }

  for (final entry in sheet.classes) {
    final level = entry.level;
    switch (entry.classKey) {
      case 'barbarian':
        give(
          rageResource,
          at(level, const [(1, 2), (3, 3), (6, 4), (12, 5), (17, 6)]),
        );
      case 'cleric':
        give(
          channelDivinityResource,
          at(level, const [(2, 2), (6, 3), (18, 4)]),
        );
      case 'druid':
        give(wildShapeResource, at(level, const [(2, 2), (6, 3), (17, 4)]));
      case 'fighter':
        give(secondWindResource, at(level, const [(1, 2), (4, 3), (10, 4)]));
        give(actionSurgeResource, at(level, const [(2, 1), (17, 2)]));
      case 'monk':
        give(focusPointsResource, level >= 2 ? level : 0);
      case 'paladin':
        give(divineSmiteResource, level >= 2 ? 1 : 0);
        give(layOnHandsResource, 5 * level);
        give(channelDivinityResource, at(level, const [(3, 2), (11, 3)]));
      case 'sorcerer':
        give(sorceryPointsResource, level >= 2 ? level : 0);
    }
  }
  return counts;
}
