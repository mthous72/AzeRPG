/// A character as they stand in a campaign (#1461), to take into another one.
///
/// What play did to a character is spread over the campaign's copy of the card
/// and the story's state for them. A new campaign reads only a card, so the
/// snapshot is a card with both folded into it: level, experience, gear, money
/// and attunement carry over, and hit points, spent slots and resources,
/// conditions and whatever else was passing start fresh.
library;

import '../../engine/engine.dart';
import '../campaigns/campaign_cards.dart';
import '../campaigns/level_up_service.dart' show cardWithSheet;
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../srd_rules_loader.dart';

/// No snapshot can be made; [message] is for the player.
class CharacterSnapshotException implements Exception {
  const CharacterSnapshotException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// What lasts only for the campaign it happened in.
const _passing = {
  'temporary_hit_points',
  'resources_spent',
  'hit_dice_spent',
  'death_save_successes',
  'death_save_failures',
  'condition_timers',
  'concentration',
  'charges_spent',
  'current_activity',
  'pursuit',
  'held_bonuses',
  'long_rest_ended',
  'died_at',
  'dead_turns',
  'revival_penalty',
};

/// [card], the campaign's card of a character, with what [story], the
/// campaign's state for them, did to them. [rules] is needed for a card with a
/// character sheet. Neither argument is changed.
///
/// The sheet's equipment and gold become what the character now carries, so a
/// later level-up or sheet edit does not bring the starting gear back. Coins
/// below gold are kept as equipment entries such as `6 SP`, which the engine
/// counts as money.
///
/// Throws a [CharacterSnapshotException] for a character who has died.
Map<String, dynamic> characterSnapshot(
  Map<String, dynamic> card,
  MechanicalState? story, {
  SrdRules? rules,
  EngineEnv env = const EngineEnv(),
}) {
  final before = jsonMap(card['mechanical']);
  MechanicalState? written;
  try {
    written = before.isEmpty ? null : MechanicalState.validate(before, env);
  } on EngineValueError {
    throw const CharacterSnapshotException(
      "This character's numbers cannot be read. Edit the character first.",
    );
  }
  final state = campaignMechanicalState(card: written, story: story, env: env);
  if (isDead(state)) {
    throw const CharacterSnapshotException(
      'This character has died, so there is nobody to take along.',
    );
  }

  final sheet = characterSheetOf(card);
  final mechanical = <String, dynamic>{...state.json}
    ..removeWhere((key, _) => _passing.contains(key))
    ..['conditions'] = <dynamic>[]
    ..['audit_history'] = <dynamic>[];
  var result = <String, dynamic>{...card, 'mechanical': mechanical};

  if (sheet == null) {
    final maximum = mechanical['hit_points_maximum'];
    if (maximum != null) mechanical['hit_points_current'] = maximum;
  } else {
    if (rules == null) {
      throw const CharacterSnapshotException(
        'The rules could not be loaded, so the character sheet cannot be '
        'updated.',
      );
    }
    // What is worn is written on the sheet, which decides from here.
    mechanical
      ..remove('gear_worn')
      ..remove('hit_points_current');
    final worn = wornSheet(sheet, state, rules: rules);
    final carried = story?.json.containsKey('inventory') ?? false;
    final now = carried ? _carrying(worn, state, rules) : worn;
    result = cardWithSheet(result, now, rules);
  }

  // Experience is kept only where it was counted. A level taken another way
  // never leaves less than that level starts at.
  final experience = state.experiencePoints;
  if (experience != null) {
    final level = characterSheetOf(result)?.level ?? state.level ?? 1;
    final floor = experienceForLevel(level);
    (result['mechanical'] as Map<String, dynamic>)['experience_points'] =
        experience < floor ? floor : experience;
  }
  return result;
}

/// [sheet] with the equipment and gold that [state] carries.
CharacterSheet _carrying(
  CharacterSheet sheet,
  MechanicalState state,
  SrdRules rules,
) {
  // The sheet's own lines by name, so each keeps its rules item and whether
  // it is equipped.
  final lines = <String, List<SheetItem>>{};
  for (final item in sheet.equipment) {
    (lines[gearKey(item.name)] ??= []).add(item);
  }
  final copper = copperOf(state);
  return CharacterSheet.validate({
    ...sheet.json,
    'equipment': [
      for (final entry in itemsOf(state))
        () {
          final held = parseItem(entry);
          final known = lines[gearKey(held.name)];
          final line = known == null || known.isEmpty
              ? null
              : known.removeAt(0);
          return {
            'item':
                line?.item ??
                rules.items
                    .where((item) => gearKey(item.name) == gearKey(held.name))
                    .firstOrNull
                    ?.key ??
                enchantedBase(held.name, rules)?.key,
            'name': held.name,
            'quantity': held.quantity < 1 ? 1 : held.quantity,
            'equipped': line?.equipped ?? false,
          };
        }(),
      for (final coins in moneyEntries(copper % 100))
        {'item': null, 'name': coins, 'quantity': 1, 'equipped': false},
    ],
    'gold': copper ~/ 100,
  });
}

/// Reads snapshots of the characters of campaigns on this device.
class CharacterSnapshots {
  CharacterSnapshots(
    this._database, {
    Future<SrdRules> Function()? rules,
    this.env = const EngineEnv(),
  }) : _rules = rules ?? SrdRulesLoader.shared.load;

  final LocalDatabaseApi _database;
  final Future<SrdRules> Function() _rules;
  final EngineEnv env;

  /// The player's character as they stand in [campaignId]. Nothing is
  /// written. Throws a [CharacterSnapshotException] when there is no such
  /// character to take, or it cannot be read.
  Future<Map<String, dynamic>> player(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    final id = campaign?['user_character_id'];
    if (id is! String || id.isEmpty) {
      throw const CharacterSnapshotException(
        'This campaign has no character of your own.',
      );
    }
    final card = await CampaignCards(_database, env: env).cardIn(campaign, id);
    if (card == null) {
      throw const CharacterSnapshotException(
        'This character is not on this device.',
      );
    }
    final MechanicalState? story;
    try {
      story = await EngineStateStore(_database).mechanicalState(campaignId, id);
    } on Object {
      // Going on without it would quietly lose everything play did.
      throw const CharacterSnapshotException(
        "This character's state in the campaign cannot be read.",
      );
    }
    SrdRules? rules;
    if (characterSheetOf(card) != null) {
      try {
        rules = await _rules();
      } on Object {
        rules = null;
      }
    }
    return characterSnapshot(card, story, rules: rules, env: env);
  }
}
