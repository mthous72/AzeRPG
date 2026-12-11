/// Turns say where the scene is (#347, ADR-011): a `move` proposal names a
/// known place, which becomes the campaign's current place. Being there
/// means the player saw it, so the place is revealed and marked visited.
///
/// The backend has no counterpart to this (ADR-009: new engine features
/// are built here), so this has no parity fixtures.
library;

import 'errors.dart';
import 'location_proposals.dart';
import 'locations.dart';
import 'models.dart';
import 'py_text.dart';
import 'schema.dart';

/// The proposal type that says where the scene is now (#347).
const moveProposal = 'move';

/// Added to the engine's instructions after `locationContract`.
const moveContract = 'When the scene moves to another place, add a proposal: '
    '{"type": "move", "updates": {"name": "<the place\'s name>"}, "reason": "<why>"}\n'
    'Name a known place, or one this turn proposes. Propose at most one move a turn: '
    'the place the turn ends at.';

/// Repair words for [MoveChanges.repairs]: what a turn's move proposals
/// needed to be read (#407). Never model text.
abstract final class MoveRepair {
  /// The place was under `place`, `location`, `destination` or `to`.
  static const nameKeyFixed = 'move_name_key_fixed';

  /// Fields a move does not have were ignored.
  static const fieldsIgnored = 'move_fields_ignored';
}

/// Every [MoveRepair] word.
const moveRepairs = {MoveRepair.nameKeyFixed, MoveRepair.fieldsIgnored};

/// The fields a move may name its place under when it has no `name`, in
/// the order they are tried.
const _nameKeys = ['place', 'location', 'destination', 'to'];

/// What a turn's move proposals did.
class MoveChanges {
  const MoveChanges({
    this.placeId,
    this.previousId,
    this.place,
    this.appliedIds = const [],
    this.rejected = const [],
    this.map,
    this.repairs = const {},
  });

  /// The current place after the turn, or null when there is none.
  final String? placeId;

  /// The current place before the turn, if it still exists.
  final String? previousId;

  /// The place as it is to be saved, when the move changed it (visited,
  /// revealed). Null when nothing about the place changed.
  final Location? place;

  /// The IDs of the move proposals that were applied: at most one.
  final List<String> appliedIds;

  /// Reuses [RejectedLocationProposal]: same shape, and the problem never
  /// holds the model's own text.
  final List<RejectedLocationProposal> rejected;

  /// The places after the move.
  final LocationMap? map;

  /// The [MoveRepair] words for what the proposals needed (#407).
  final Set<String> repairs;

  /// Whether the turn changed the current place.
  bool get moved => placeId != null && placeId != previousId;

  /// `Now at: <name>` when the turn moved to a place the player may know.
  List<String> get summaries {
    final id = placeId;
    if (!moved || id == null) return const [];
    return [
      if (map?[id] case final here? when here.playerVisible)
        'Now at: ${here.name}',
    ];
  }
}

/// [turn]'s move proposals, checked against [map] (the places after the
/// turn's location proposals). [currentId] is the place the last turn
/// ended at; it is dropped when [map] no longer has it.
///
/// A move names a known place by name or alias. When it has no `name`, the
/// first text among `place`, `location`, `destination` and `to` is its name
/// (#407); other fields are ignored. One that names no known place is
/// rejected, so a move never makes up a place. When several are good the
/// last one wins, as the place the turn ended at, and the earlier ones are
/// rejected. The place moved to is made player-visible
/// and visited. A move to the current place is applied too: it changes
/// nothing more than that.
///
/// This never throws for a bad proposal, so the turn can still be saved.
/// Proposals of other types are ignored.
MoveChanges applyMoveProposals(
  Turn turn, {
  LocationMap? map,
  String? currentId,
  EngineEnv env = const EngineEnv(),
}) {
  final previousId =
      currentId != null && map?[currentId] != null ? currentId : null;
  final proposals = [
    for (final proposal in turn.proposedUpdates)
      if (proposal.type == moveProposal) proposal,
  ];
  final rejected = <RejectedLocationProposal>[];
  final repairs = <String>{};
  TurnProposal? chosen;
  Location? target;
  for (final proposal in proposals) {
    final payload = proposal.payload;
    var name = payload['name'];
    var nameKey = 'name';
    if (name == null) {
      for (final key in _nameKeys) {
        if (payload[key] case final String value) {
          name = value;
          nameKey = key;
          repairs.add(MoveRepair.nameKeyFixed);
          break;
        }
      }
    }
    if (payload.keys.any((key) => key != 'name' && key != nameKey)) {
      repairs.add(MoveRepair.fieldsIgnored);
    }
    if (name is! String || pyStrip(name).isEmpty) {
      rejected.add(RejectedLocationProposal(proposal, 'it names no place'));
      continue;
    }
    final found = map?.find(name);
    if (found == null) {
      rejected.add(
          RejectedLocationProposal(proposal, 'no known place has that name'));
      continue;
    }
    if (chosen != null) {
      rejected
          .add(RejectedLocationProposal(chosen, 'a later move replaced it'));
    }
    chosen = proposal;
    target = found;
  }
  if (chosen == null || target == null || map == null) {
    return MoveChanges(
      placeId: previousId,
      previousId: previousId,
      rejected: rejected,
      map: map,
      repairs: repairs,
    );
  }

  if (target.discovery == LocationDiscovery.visited && target.playerVisible) {
    return MoveChanges(
      placeId: target.id,
      previousId: previousId,
      appliedIds: [chosen.id],
      rejected: rejected,
      map: map,
      repairs: repairs,
    );
  }
  try {
    final place = Location.validate({
      ...target.json,
      'discovery': LocationDiscovery.visited,
      'visibility': Visibility.player,
      'updated_at': env.now(),
    }, env);
    final next = LocationMap([
      for (final location in map.locations)
        location.id == place.id ? place : location,
    ]);
    return MoveChanges(
      placeId: place.id,
      previousId: previousId,
      place: place,
      appliedIds: [chosen.id],
      rejected: rejected,
      map: next,
      repairs: repairs,
    );
  } on EngineValueError {
    // LocationMapError is one.
    return MoveChanges(
      placeId: previousId,
      previousId: previousId,
      rejected: [
        ...rejected,
        RejectedLocationProposal(chosen, 'not a valid move'),
      ],
      map: map,
      repairs: repairs,
    );
  }
}

/// The current place for the scene context, `Current place: <name>`, when
/// [map] has the place [id] and the player may know it; '' otherwise.
String currentPlaceText(LocationMap? map, String? id) {
  if (map == null || id == null) return '';
  final place = map[id];
  if (place == null || !place.playerVisible) return '';
  return 'Current place: ${promptPlaceName(place.name)}';
}
