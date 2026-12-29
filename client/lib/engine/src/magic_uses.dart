/// What a player picks to turn magic into magic (#1376): Font of Magic (SRD
/// 5.2.1 `classes.md`) and the Pearl of Power (`magic-items.md`).
///
/// The backend has no counterpart (ADR-009), so this has no parity fixtures.
library;

import 'dart:math' as math;

import 'character_sheet.dart';
import 'class_resources.dart';
import 'fight_round.dart' show UseGroup, UseOption;
import 'magic_items.dart';
import 'models.dart';
import 'proposal_applier.dart' show ProposalRejection;
import 'rests.dart';
import 'sheet_derivation.dart'
    show pactSlotResourcePrefix, spellSlotResourcePrefix;

/// The points a slot of each level costs, and the sorcerer level it takes.
const _created = {1: (2, 2), 2: (3, 3), 3: (5, 5), 4: (6, 7), 5: (7, 9)};

/// The highest slot a Pearl of Power gives back.
const _pearlLevel = 3;

final _convert = RegExp(r'^convert a level (\d) slot$');
final _create = RegExp(r'^create a level (\d) slot$');

/// Whether [source], as picked, is one of these.
bool isMagicUse(String source) {
  final name = source.trim().toLowerCase();
  return _convert.hasMatch(name) ||
      _create.hasMatch(name) ||
      name == pearlOfPower.name.toLowerCase();
}

/// The resources of [state] that are slots of [level].
List<String> _slots(MechanicalState state, int level) => [
  for (final prefix in [spellSlotResourcePrefix, pactSlotResourcePrefix])
    if (state.resources.containsKey('$prefix$level')) '$prefix$level',
];

int _sorcerer(CharacterSheet sheet) => [
  for (final entry in sheet.classes)
    if (entry.classKey == 'sorcerer') entry.level,
].fold(0, math.max);

/// The highest spent slot a pearl gives back, or null.
String? _pearlSlot(MechanicalState state) {
  for (var level = _pearlLevel; level >= 1; level--) {
    for (final key in _slots(state, level)) {
      if ((state.resourcesSpent[key] ?? 0) > 0) return key;
    }
  }
  return null;
}

/// [state] after [source] is used, and what it did. Throws a
/// [ProposalRejection] when it cannot be.
({MechanicalState state, String done}) useMagic(
  String source,
  MechanicalState state,
  CharacterSheet? sheet,
) {
  final name = source.trim().toLowerCase();
  if (name == pearlOfPower.name.toLowerCase()) {
    if (!attunedItems(state).any((one) => magicItem(one) == pearlOfPower)) {
      throw const ProposalRejection('they are not attuned to that pearl');
    }
    if (chargesLeft(state, pearlOfPower) < 1) {
      throw const ProposalRejection('the pearl was used since the last dawn');
    }
    final slot = _pearlSlot(state);
    if (slot == null) {
      throw const ProposalRejection('no slot of level 3 or lower is spent');
    }
    return (
      state: restoreResource(
        spendCharge(state, pearlOfPower, seed: '').state,
        slot,
        1,
      ),
      done: 'regains ${resourceWords(slot, 1)}',
    );
  }
  final level = sheet == null ? 0 : _sorcerer(sheet);
  final points = resourceKey(state, sorceryPointsResource);
  if (level < 2 || points == null) {
    throw const ProposalRejection('only a sorcerer has Font of Magic');
  }
  if (_convert.firstMatch(name) case final match?) {
    final slot = _slots(
      state,
      int.parse(match[1]!),
    ).where((key) => (state.remainingResources[key] ?? 0) > 0).firstOrNull;
    if (slot == null) {
      throw const ProposalRejection('no slot of that level is left');
    }
    // No more than the most they can have.
    final gained = math.min(
      int.parse(match[1]!),
      state.resourcesSpent[points] ?? 0,
    );
    if (gained < 1) {
      throw const ProposalRejection('their sorcery points are full');
    }
    return (
      state: restoreResource(spendResource(state, slot, 1), points, gained),
      done:
          'turns ${resourceWords(slot, 1)} into '
          '${resourceWords(points, gained)}',
    );
  }
  final wanted = int.parse(_create.firstMatch(name)![1]!);
  final (cost, least) = _created[wanted] ?? (0, 0);
  if (cost == 0 || level < least) {
    throw const ProposalRejection('they cannot create a slot of that level');
  }
  final slot = '$spellSlotResourcePrefix$wanted';
  if ((state.resourcesSpent[slot] ?? 0) < 1) {
    throw const ProposalRejection('no slot of that level is spent');
  }
  if ((state.remainingResources[points] ?? 0) < cost) {
    throw const ProposalRejection('not enough sorcery points are left');
  }
  return (
    state: restoreResource(spendResource(state, points, cost), slot, 1),
    done:
        'turns ${resourceWords(points, cost)} into '
        '${resourceWords(slot, 1)}',
  );
}

/// What a menu lists of these for [state] with [sheet]: each conversion that
/// would do something now, and the pearl of one who carries it.
List<UseOption> magicOptions(MechanicalState state, CharacterSheet sheet) {
  bool can(String source) {
    try {
      useMagic(source, state, sheet);
      return true;
    } on ProposalRejection {
      return false;
    }
  }

  return [
    for (var level = 1; level <= 9; level++)
      if (can('Convert a level $level slot'))
        (
          name: 'Convert a level $level slot',
          group: UseGroup.magic,
          detail: 'sorcery points',
          enabled: true,
        ),
    for (final MapEntry(key: level, value: (cost, _)) in _created.entries)
      if (can('Create a level $level slot'))
        (
          name: 'Create a level $level slot',
          group: UseGroup.magic,
          detail: '$cost points',
          enabled: true,
        ),
    if (carries(state, pearlOfPower))
      (
        name: pearlOfPower.name,
        group: UseGroup.magic,
        detail: switch (_pearlSlot(state)) {
          final slot? when can(pearlOfPower.name) => resourceWords(slot, 1),
          _ => '',
        },
        enabled: can(pearlOfPower.name),
      ),
  ];
}

/// Whether a proposal's [updates] only say again what using [source] did: the
/// slot or points it spent or gave back.
bool repeatsMagic(Map<dynamic, dynamic> updates, String source) {
  final name = source.trim().toLowerCase();
  final resource = '${updates['resource'] ?? ''}'.toLowerCase();
  final change = updates['change'];
  if (change != resourceSpentChange && change != resourceRestoredChange) {
    return false;
  }
  final spent = change == resourceSpentChange;
  final slot = resource.contains('slot');
  final points = resource.contains('sorcery');
  // A pearl spends no slot, so one the story spends is a spell cast.
  if (name == pearlOfPower.name.toLowerCase()) return !spent && slot;
  final level =
      (_convert.firstMatch(name) ?? _create.firstMatch(name))?.group(1) ?? '';
  final same = slot && resource.contains(level);
  return _convert.hasMatch(name)
      ? (spent ? same : points)
      : (spent ? points : same);
}
