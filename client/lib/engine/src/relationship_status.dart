/// How the relationship between the player character and the primary NPC
/// is going, in words the player may see: a band such as "warming to you",
/// how it moved on a turn, and what else a turn changed that the player
/// may know.
///
/// The backend has no relationship campaigns (ADR-009: new engine
/// features are built here), so this has no parity fixtures.
library;

import 'campaign_facts.dart' show CampaignFact;
import 'journal.dart' show JournalEventType;
import 'models.dart';
import 'npc_state.dart';
import 'py_text.dart';
import 'relationship_kind.dart' show RelationshipKind;
import 'schema.dart';

/// How the NPC feels about the player character, from least to most warm.
/// Each band covers part of the relationship score, which runs from -1.0
/// to 1.0:
///
/// | Band | Score |
/// | --- | --- |
/// | [hostile] | -1.0 to -0.5 |
/// | [wary] | above -0.5 to -0.15 |
/// | [uncertain] | above -0.15, below 0.15; also no score yet |
/// | [warming] | 0.15, below 0.5 |
/// | [close] | 0.5 to 1.0 |
abstract final class RelationshipBand {
  static const hostile = 'hostile';
  static const wary = 'wary';
  static const uncertain = 'uncertain';
  static const warming = 'warming';
  static const close = 'close';

  /// The lowest score that is [close].
  static const closeFrom = 0.5;

  /// Least to most warm.
  static const values = [hostile, wary, uncertain, warming, close];

  /// The band of [score]; [uncertain] when there is none.
  static String of(double? score) {
    if (score == null) return uncertain;
    if (score <= -0.5) return hostile;
    if (score <= -0.15) return wary;
    if (score < 0.15) return uncertain;
    if (score < closeFrom) return warming;
    return close;
  }

  /// [band]'s place in [values]: higher is warmer.
  static int rank(String band) => values.indexOf(band);

  /// How [npc] feels about the player in [band], as a phrase that follows
  /// the NPC's name, such as "is warming to you", in words that fit the
  /// [kind] of relationship (#1147).
  static String phrase(String band, {String kind = RelationshipKind.open}) =>
      phraseAbout(band, 'you', kind: kind);

  /// Like [phrase], about [name] instead of the player: how one NPC feels
  /// about another (#783), such as "is wary of Teo".
  static String phraseAbout(
    String band,
    String name, {
    String kind = RelationshipKind.open,
  }) => switch ((kind, band)) {
    (RelationshipKind.friendship, warming) => 'likes $name',
    (RelationshipKind.friendship, close) => 'cares deeply about $name',
    (RelationshipKind.romance, hostile) => 'is bitter toward $name',
    (RelationshipKind.romance, wary) => 'is guarded with $name',
    (RelationshipKind.romance, warming) => 'is falling for $name',
    (RelationshipKind.romance, close) => 'is in love with $name',
    (RelationshipKind.rivalry, hostile) => 'despises $name',
    (RelationshipKind.rivalry, wary) => 'distrusts $name',
    (RelationshipKind.rivalry, warming) => 'is coming to respect $name',
    (RelationshipKind.rivalry, close) => 'respects $name',
    (RelationshipKind.family, hostile) => 'is bitter toward $name',
    (RelationshipKind.family, wary) => 'is guarded with $name',
    (RelationshipKind.family, warming) => 'is opening up to $name',
    (RelationshipKind.family, close) => 'is devoted to $name',
    (_, hostile) => 'is hostile toward $name',
    (_, wary) => 'is wary of $name',
    (_, warming) => 'is warming to $name',
    (_, close) => 'is close to $name',
    _ => 'is unsure about $name',
  };

  /// The score a relationship campaign that starts in [band] is seeded
  /// with (#648): the middle of the band. Null for [uncertain], the
  /// default, which seeds nothing, and for a value that is not a band.
  static double? seed(String band) => switch (band) {
    hostile => -0.75,
    wary => -0.325,
    warming => 0.325,
    close => 0.75,
    _ => null,
  };

  /// The score the player sets when they set the relationship to [band]
  /// during play (#648): the middle of the band, as [seed] has it, and 0.0
  /// for [uncertain]. Null for a value that is not a band.
  static double? middle(String band) => band == uncertain ? 0.0 : seed(band);

  /// [stored] when it is one of [values], else [uncertain]: where a
  /// relationship starts, read from a campaign row.
  static String start(Object? stored) =>
      stored is String && values.contains(stored) ? stored : uncertain;
}

/// The key a seeded relationship score is kept under in the primary NPC's
/// `relationships` (#648): one of the player's fallback names, so the
/// score holds when the player character is renamed (#515).
const relationshipSeedKey = 'player';

/// [state], the primary NPC [npcId]'s state or null when it has none, with
/// the relationship score seeded for a relationship that starts in [band]
/// (see [RelationshipBand.seed]). The seed is applied as an approved
/// proposal, so it is in the update history: [warmestBand] counts it as
/// already reached, and turn 1 writes no milestone for it. [state] as it
/// is (null too) for [RelationshipBand.uncertain].
NpcState? seedRelationshipStart(
  NpcState? state,
  String npcId,
  String band, {
  EngineEnv env = const EngineEnv(),
}) {
  final score = RelationshipBand.seed(band);
  if (score == null) return state;
  final base = state ?? NpcState.validate({'character_id': npcId}, env);
  final relationships = {...base.relationships, relationshipSeedKey: score};
  return NpcStateEngine(env: env).apply(
    base,
    NpcStateUpdateProposal.validate({
      'updates': {'relationships': relationships},
      'source': 'player',
      'reason': _relationshipSeedReason,
      'status': NpcProposalStatus.approved,
    }, env),
  );
}

/// [stored], the state kept of the second NPC [npcId] of a game master pair
/// or null when there is none, made to agree with [score], how the
/// relationship fact says they feel about [otherName] (#1159). The fact is
/// what the player sees and may edit: a story with no state yet starts from
/// it, and an edit of it counts as the player setting the relationship.
NpcState? syncedFeeling(
  NpcState? stored,
  String npcId,
  String otherName,
  double? score, {
  EngineEnv env = const EngineEnv(),
}) {
  if (score == null) return stored;
  final held = playerScore(stored?.relationships, otherName);
  if (held != null && (held - score).abs() <= _moved) return stored;
  final base = stored ?? NpcState.validate({'character_id': npcId}, env);
  return NpcStateEngine(env: env).apply(
    base,
    NpcStateUpdateProposal.validate({
      'updates': {
        'relationships': {...base.relationships, otherName: score},
      },
      'source': 'player',
      'reason': stored == null
          ? _relationshipSeedReason
          : relationshipSetReason,
      'status': NpcProposalStatus.approved,
    }, env),
  );
}

/// Added to a relationship campaign's engine instructions when the
/// relationship did not start between strangers (#648): how [npcName]
/// felt about [playerName] when the story began, so the model narrates a
/// relationship that already exists. It is history: how they feel now, with
/// the score, is stated each turn ([relationshipNowInstructions], #1045).
/// Empty for [RelationshipBand.uncertain].
String relationshipStartInstructions(
  String npcName,
  String playerName,
  String band,
) {
  if (RelationshipBand.seed(band) == null) return '';
  final felt = _feeling(band).replaceFirst('is ', 'was ');
  return '$npcName and $playerName are not strangers: when the story began, '
      '$npcName $felt $playerName. '
      'Narrate a relationship that already exists, with a shared history, never a first meeting. '
      'How $npcName feels now may have changed since.';
}

/// Added to the turn that tells the ending the player chose once the arc
/// is finished (#1156).
String arcEndingInstructions(String npcName, String playerName) =>
    'The story of $npcName and $playerName is complete, and this turn ends '
    'it. Answer the action, then close with a short epilogue that shows '
    'where the two of them stand now, as $npcName feels about $playerName '
    'now: do not make it warmer or colder than that. Leave the door open '
    'for more. Do not decide what $playerName does, says or feels beyond '
    'the action given.';

/// Added to a relationship campaign's turn instructions on every turn
/// (#1045): how [npcName] feels about [otherName] now, with the score the
/// model moves in small steps. [score] is null when none is recorded yet,
/// which reads as [RelationshipBand.uncertain] at 0.0.
String relationshipNowInstructions(
  String npcName,
  String otherName,
  double? score,
) =>
    'How $npcName feels about $otherName now: '
    '$npcName ${_feeling(RelationshipBand.of(score))} $otherName '
    '(a relationship score of ${pyFloatRepr(score ?? 0.0)}). '
    'Narrate the relationship as it is now, and change the score from there.';

/// How an NPC in [band] feels, as words that go before the player
/// character's name, such as "is wary of".
String _feeling(String band) => switch (band) {
  RelationshipBand.hostile => 'is hostile toward',
  RelationshipBand.wary => 'is wary of',
  RelationshipBand.uncertain => 'is unsure about',
  RelationshipBand.warming => 'is warming to',
  _ => 'is close to',
};

const _relationshipSeedReason = 'Where the relationship starts';

/// The reason a model's proposal is recorded with when it gave none (see
/// `applyNpcProposals`).
const _unexplainedReason = 'accepted turn outcome';

/// The reason kept on the proposal that records a relationship status the
/// player set during play (#648).
const relationshipSetReason = 'The player set the relationship';

/// [state], the primary NPC [npcId]'s state or null when it has none, with
/// how they feel about the player character [playerName] set to [band] by
/// the player during play (#648), like a director's change: the score is
/// replaced with the band's middle ([RelationshipBand.middle]) under
/// [relationshipSeedKey], and every other score kept for the player
/// character (under [playerName] or a fallback name) is taken out, so the
/// new band is the one read.
///
/// It is applied as an approved proposal from the player, so it is in the
/// update history: the band counts as reached ([warmestBand]), the status
/// line does not tell it as a move ([lastRelationshipMove]), and the next
/// turns' prompts say the player set it ([relationshipSetInstructions]).
/// Throws an [ArgumentError] when [band] is not one of
/// [RelationshipBand.values].
NpcState setRelationshipBand(
  NpcState? state,
  String npcId,
  String playerName,
  String band, {
  EngineEnv env = const EngineEnv(),
}) {
  final score = RelationshipBand.middle(band);
  if (score == null) throw ArgumentError.value(band, 'band', 'is not a band');
  final base = state ?? NpcState.validate({'character_id': npcId}, env);
  final wanted = playerName.trim().toLowerCase();
  bool forPlayer(String key) {
    final name = key.trim().toLowerCase();
    return name == wanted || _playerNames.contains(name);
  }

  final relationships = <String, Object?>{
    for (final entry in base.relationships.entries)
      if (!forPlayer(entry.key)) entry.key: entry.value,
    relationshipSeedKey: score,
  };
  return NpcStateEngine(env: env).apply(
    base,
    NpcStateUpdateProposal.validate({
      'updates': {'relationships': relationships},
      'source': 'player',
      'reason': relationshipSetReason,
      'status': NpcProposalStatus.approved,
    }, env),
  );
}

/// Whether [proposal] is the player's setting of the relationship during
/// play ([setRelationshipBand]).
bool _isPlayerSet(NpcStateUpdateProposal proposal) =>
    proposal.source == 'player' && proposal.reason == relationshipSetReason;

/// Added to a relationship campaign's turn instructions while the
/// relationship in [state] is the one the player set during play (#648),
/// that is until a later proposal changes the relationships: how
/// [npcName] feels about [playerName] now, with the score, so the model
/// plays it and moves the score on from it. Empty otherwise, so a
/// campaign whose player set nothing sends what it always has.
String relationshipSetInstructions(
  NpcState? state,
  String npcName,
  String playerName,
) {
  if (state == null) return '';
  NpcStateUpdateProposal? last;
  for (final proposal in state.updateHistory) {
    if (proposal.updates['relationships'] is Map) last = proposal;
  }
  if (last == null || !_isPlayerSet(last)) return '';
  final score = playerScore(
    state.json['relationships'] as Map<String, Object?>?,
    playerName,
  );
  if (score == null) return '';
  return 'The player has set how $npcName feels about $playerName: '
      '$npcName ${_feeling(RelationshipBand.of(score))} $playerName now '
      '(a relationship score of ${pyFloatRepr(score)}). '
      'Narrate the relationship as it is now, and change the score from there.';
}

/// A score moves when it changes by more than this.
const _moved = 0.001;

/// An emotion's change is told the player when it is at least this large.
const relationshipEmotionStep = 0.2;

/// A memory is cut to this many characters when the player is told of it.
const relationshipMemoryLength = 200;

/// The names under which a model may record how the NPC feels about the
/// player character besides the character's own name.
const _playerNames = {'player', 'the player', 'you', 'user'};

/// How the NPC feels about the player character named [playerName] in
/// [relationships], or null when it holds no such score. The name is
/// matched without regard to case or surrounding spaces.
double? playerScore(Map<String, Object?>? relationships, String playerName) {
  if (relationships == null) return null;
  final wanted = playerName.trim().toLowerCase();
  double? fallback;
  for (final entry in relationships.entries) {
    final value = entry.value;
    if (value is! num) continue;
    final key = entry.key.trim().toLowerCase();
    if (key == wanted) return value.toDouble();
    if (_playerNames.contains(key)) fallback ??= value.toDouble();
  }
  return fallback;
}

/// Added to a relationship campaign's engine instructions: where the model
/// keeps how [npcName] feels about [playerName], so the player can be
/// shown it.
String relationshipScoreContract(String npcName, String playerName) =>
    'Keep how $npcName feels about $playerName in an "npc_state" proposal\'s "relationships", '
    'under the name "$playerName", from -1.0 (hostile) to 1.0 (close). '
    'Change it in small steps, and only when what happens between them justifies it. '
    '"relationships" replaces the whole object, so repeat every other entry you want to keep.';

/// The furthest a relationship score moves in one turn (#1046). "Small
/// steps" is in the prompt; this holds the model to it.
const relationshipStep = 0.15;

/// How many turns of climbing one turn's fall can undo above neutral
/// (#1142).
const fallPerRise = 4;

/// How many turns of climbing a fight or crisis faced together is worth
/// (#1142).
const bondSteps = 8;

/// A fight or crisis counts only when none of this many latest changes of the
/// score was one, so a model that calls every turn a crisis does not undo
/// the pace.
const bondSpacing = 5;

/// The reason the engine records a change of the score with when the two came
/// through a fight or crisis together. It marks the change in the history.
const bondReason = 'They came through danger together.';

/// The highest score about [otherName] that a fight or crisis faced together
/// brought [state] to, since the player last set the relationship; null when
/// none has. A turn takes little from a score at or below it (#1142).
double? bondFloor(NpcState? state, String otherName) {
  double? floor;
  for (final proposal in state?.updateHistory ?? const []) {
    if (_isPlayerSet(proposal)) floor = null;
    if (proposal.reason != bondReason) continue;
    final relationships = proposal.updates['relationships'];
    if (relationships is! Map) continue;
    final score = playerScore(relationships.cast<String, Object?>(), otherName);
    if (score != null && (floor == null || score > floor)) floor = score;
  }
  return floor;
}

/// Whether a fight or crisis was among the last [bondSpacing] changes of the
/// score about [otherName] in [state].
bool bondedRecently(NpcState? state, String otherName) {
  var changes = 0;
  for (final proposal in (state?.updateHistory ?? const []).reversed) {
    final relationships = proposal.updates['relationships'];
    if (relationships is! Map) continue;
    if (playerScore(relationships.cast<String, Object?>(), otherName) == null) {
      continue;
    }
    if (proposal.reason == bondReason) return true;
    if (++changes >= bondSpacing) break;
  }
  return false;
}

/// [score], a model's new score, moved no further than [step] from [from],
/// the score as the turn found it, where null reads as 0.0. A score outside
/// -1 to 1 is returned as it is, for validation to refuse.
///
/// With [rise], a climb goes only that far in a turn above neutral (#1142),
/// and a fall from above neutral only [fallPerRise] times as far. Below
/// neutral it still climbs back, and falls, by [step]. At or below [floor], a
/// score above neutral falls only as far as it climbs in a turn.
num limitRelationshipScore(
  num score,
  double? from, {
  double step = relationshipStep,
  double? rise,
  double? floor,
}) {
  if (score.isNaN || score < -1 || score > 1) return score;
  final base = from ?? 0.0;
  final up = rise ?? step;
  var highest = base + up;
  if (base < 0 && rise != null) {
    final repaired = base + step < 0 ? base + step : 0.0;
    if (repaired > highest) highest = repaired;
  }
  var down = step;
  if (rise != null && base > 0 && rise * fallPerRise < down) {
    down = rise * fallPerRise;
  }
  var lowest = base - down;
  if (rise != null && floor != null && base > 0 && floor > 0) {
    final held = (base < floor ? base : floor) - rise;
    if (held > lowest) lowest = held;
  }
  // The tolerance lets a move of exactly one step through.
  if (score <= highest + 1e-9 && score >= lowest - 1e-9) return score;
  final limited = score > base ? highest : lowest;
  // Without the float tail, which would reach the prompt.
  return (limited * 10000).round() / 10000;
}

/// [proposed], a model's `relationships`, with the scores about [otherName]
/// (under that name or a fallback name) limited to [step] from the score in
/// [before], the map as the turn found it. When [proposed] leaves every such
/// score out, those in [before] are kept: the map is replaced whole, so
/// leaving one out would move it to nothing at once.
Map<String, Object?> limitRelationships(
  Map<Object?, Object?> proposed,
  Map<String, Object?> before,
  String otherName, {
  double step = relationshipStep,
  double? rise,
  double? floor,
}) {
  final wanted = otherName.trim().toLowerCase();
  bool about(Object? key) {
    final name = '$key'.trim().toLowerCase();
    return name == wanted || _playerNames.contains(name);
  }

  final from = playerScore(before, otherName);
  final limited = <String, Object?>{
    for (final MapEntry(:key, :value) in proposed.entries)
      '$key': value is num && about(key)
          ? limitRelationshipScore(
              value,
              from,
              step: step,
              rise: rise,
              floor: floor,
            )
          : value,
  };
  if (from != null && !limited.keys.any(about)) {
    for (final entry in before.entries) {
      if (about(entry.key)) limited[entry.key] = entry.value;
    }
  }
  return limited;
}

/// How many of the latest changes a turn is told of (#1047).
const relationshipRecentCount = 3;

/// Each change's reason is cut to this many characters (#1047).
const relationshipReasonLength = 160;

/// Added to a relationship campaign's turn instructions (#1047): the latest
/// [relationshipRecentCount] changes in how [npcName] feels about
/// [otherName], oldest first, each with the reason recorded for it in
/// [state]'s update history, so the model knows why they stand where they
/// do. The seeded start and a change with no reason of its own are left out.
/// Empty when there is none. The reasons were written by the model for no
/// reader, so this goes in the protected instructions only.
String relationshipRecentInstructions(
  NpcState? state,
  String npcName,
  String otherName,
) {
  final changes = <String>[];
  double? current;
  for (final proposal in state?.updateHistory ?? const []) {
    final relationships = proposal.updates['relationships'];
    if (relationships is! Map) continue;
    final after = playerScore(relationships.cast<String, Object?>(), otherName);
    if (after == null) continue;
    final moved = after - (current ?? 0.0);
    current = after;
    if (moved.abs() <= _moved) continue;
    // The mark of a fight or crisis is not shown, so a model cannot copy it
    // into a proposal of its own.
    if (proposal.reason == bondReason ||
        proposal.reason == _relationshipSeedReason ||
        proposal.reason == _unexplainedReason) {
      continue;
    }
    final reason = pyPromptLine(proposal.reason, relationshipReasonLength);
    if (reason.isEmpty) continue;
    changes.add('- ${moved > 0 ? 'Closer' : 'More distant'}: $reason');
  }
  if (changes.isEmpty) return '';
  final recent = changes.length > relationshipRecentCount
      ? changes.sublist(changes.length - relationshipRecentCount)
      : changes;
  return 'Recent changes in how $npcName feels about $otherName, oldest first:\n'
      '${recent.join('\n')}';
}

/// How the relationship stood before and after one turn.
class RelationshipMove {
  const RelationshipMove(this.before, this.after);

  /// The score before and after the turn, or null when there was none.
  final double? before;
  final double? after;

  String get band => RelationshipBand.of(after);

  /// 1 when the NPC feels warmer about the player than before, -1 when
  /// cooler, and 0 when the score did not move.
  int get direction {
    final delta = (after ?? 0) - (before ?? 0);
    if (delta > _moved) return 1;
    if (delta < -_moved) return -1;
    return 0;
  }
}

/// How the turn whose applied proposals are [turnIds] moved the
/// relationship recorded in [state], from the proposals in its update
/// history. A turn that changed nothing gives a move with no direction,
/// and so does one after which the player set the relationship
/// ([setRelationshipBand]): that is no move of the turn's.
RelationshipMove lastRelationshipMove(
  NpcState? state,
  String playerName,
  Iterable<String> turnIds,
) {
  final ids = turnIds.toSet();
  double? current;
  double? before;
  var seen = false;
  var setSince = false;
  for (final proposal in state?.updateHistory ?? const []) {
    if (!seen && ids.contains(proposal.id)) {
      before = current;
      seen = true;
    }
    final relationships = proposal.updates['relationships'];
    if (relationships is Map) {
      current = playerScore(relationships.cast<String, Object?>(), playerName);
      if (seen && !ids.contains(proposal.id) && _isPlayerSet(proposal)) {
        setSince = true;
      }
    }
  }
  final after = state == null
      ? null
      : playerScore(
          state.json['relationships'] as Map<String, Object?>?,
          playerName,
        );
  return RelationshipMove(seen && !setSince ? before : after, after);
}

/// The warmest band the relationship reached in [state]'s update history
/// before the proposal [untilId], or in the whole history when it is
/// null. A relationship with no score yet is [RelationshipBand.uncertain].
String warmestBand(NpcState? state, String playerName, {String? untilId}) {
  var warmest = RelationshipBand.rank(RelationshipBand.uncertain);
  for (final proposal in state?.updateHistory ?? const []) {
    if (proposal.id == untilId) break;
    final relationships = proposal.updates['relationships'];
    if (relationships is! Map) continue;
    final band = RelationshipBand.of(
      playerScore(relationships.cast<String, Object?>(), playerName),
    );
    final rank = RelationshipBand.rank(band);
    if (rank > warmest) warmest = rank;
  }
  return RelationshipBand.values[warmest];
}

/// Whether a turn that moved the relationship from [before] to [after]
/// reached a warmer band than it ever had: a milestone for the journal.
/// Only [RelationshipBand.warming] and warmer count.
bool isRelationshipMilestone(
  NpcState? before,
  NpcState? after,
  String playerName,
) {
  final band = RelationshipBand.of(
    after == null
        ? null
        : playerScore(
            after.json['relationships'] as Map<String, Object?>?,
            playerName,
          ),
  );
  final rank = RelationshipBand.rank(band);
  if (rank < RelationshipBand.rank(RelationshipBand.warming)) return false;
  final current = RelationshipBand.of(
    before == null
        ? null
        : playerScore(
            before.json['relationships'] as Map<String, Object?>?,
            playerName,
          ),
  );
  return rank >
      [
        RelationshipBand.rank(warmestBand(before, playerName)),
        RelationshipBand.rank(current),
      ].reduce((a, b) => a > b ? a : b);
}

/// How far past the edge of a band the score has to be before the journal says
/// the relationship left it (#1148). The score moves in small steps, so
/// without this a relationship at an edge would be a turning point every few
/// turns.
const relationshipEdge = 0.05;

/// Where the journal has a relationship (#1148), saved beside the NPC's state.
/// It is saved, and not worked out from the update history, because that
/// history is cut in a long campaign, is missing from some imported states,
/// and holds IDs and sources a model wrote.
class RelationshipStanding {
  const RelationshipStanding({
    required this.band,
    required this.warmest,
    required this.score,
  });

  /// The standing [json] holds, or null when it is not one.
  static RelationshipStanding? read(Object? json) => switch (json) {
    {
      'band': final String band,
      'warmest': final String warmest,
      'score': final num score,
    }
        when RelationshipBand.values.contains(band) &&
            RelationshipBand.values.contains(warmest) =>
      RelationshipStanding(
        band: band,
        warmest: warmest,
        score: score.toDouble(),
      ),
    _ => null,
  };

  /// The band the journal counts the relationship as being in.
  final String band;

  /// The warmest band it has been in.
  final String warmest;

  /// The score when this was saved. Another score in the state means that it
  /// was changed outside a turn, as when the player sets the relationship.
  final double score;

  Map<String, dynamic> toJson() => {
    'band': band,
    'warmest': warmest,
    'score': score,
  };
}

/// What a turn that moved the relationship from [before] to [after] was for
/// the journal (#1148), and the standing to save with [after]. [saved] is the
/// one saved with [before]. The event is null when it was no turning point:
///
/// - [JournalEventType.relationshipMilestone]: see [isRelationshipMilestone];
/// - [JournalEventType.relationshipSetback]: it fell to a colder band;
/// - [JournalEventType.relationshipRecovery]: it climbed to a warmer band
///   that is no milestone, such as one it had fallen from.
///
/// The last two need the score to be [relationshipEdge] past the band's edge.
({String? event, RelationshipStanding? standing}) relationshipTurningPoint(
  NpcState? before,
  NpcState? after,
  String playerName, {
  RelationshipStanding? saved,
}) {
  final score = playerScore(after?.relationships, playerName);
  if (score == null) return (event: null, standing: null);
  int rank(double? score) => RelationshipBand.rank(RelationshipBand.of(score));

  final was = playerScore(before?.relationships, playerName);
  final from =
      saved != null && was != null && (saved.score - was).abs() <= _moved
      ? RelationshipBand.rank(saved.band)
      : rank(was);
  final warmest = [
    RelationshipBand.rank(warmestBand(before, playerName)),
    rank(was),
    if (saved != null) RelationshipBand.rank(saved.warmest),
  ].reduce((a, b) => a > b ? a : b);

  final reached = rank(score);
  final up = rank(score - relationshipEdge);
  final down = rank(score + relationshipEdge);
  final milestone =
      reached > warmest && isRelationshipMilestone(before, after, playerName);
  final to = milestone
      ? reached
      : up > from
      ? up
      : down < from
      ? down
      : from;
  return (
    event: milestone
        ? JournalEventType.relationshipMilestone
        : to < from
        ? JournalEventType.relationshipSetback
        : to > from
        ? JournalEventType.relationshipRecovery
        : null,
    standing: RelationshipStanding(
      band: RelationshipBand.values[to],
      warmest: RelationshipBand.values[to > warmest ? to : warmest],
      score: score,
    ),
  );
}

/// The status line of a relationship campaign: how [npcName] feels about
/// the player now, and how the last turn moved it. It has no numbers.
///
/// A game master story's line is about another NPC, [about] (#783), and so
/// is worded for them instead of for "you". [kind] picks the words (#1147).
String relationshipStatusLine(
  String npcName,
  RelationshipMove move, {
  String? about,
  String kind = RelationshipKind.open,
}) {
  final line =
      '$npcName ${RelationshipBand.phraseAbout(move.band, about ?? 'you', kind: kind)}';
  // Rivals come to respect each other, not closer.
  final rivals = kind == RelationshipKind.rivalry;
  return switch (move.direction) {
    1 => '$line (${rivals ? 'on better terms' : 'closer'} this turn)',
    -1 => '$line (${rivals ? 'on worse terms' : 'more distant'} this turn)',
    _ => line,
  };
}

/// What a turn that changed [npcName]'s state from [before] to [after]
/// changed that the player may know, in plain words: how the relationship
/// with the player character moved, the memories the player may see that
/// the NPC gained (the memory facts the turn recorded, [recorded], #600:
/// an NPC's memories are campaign facts, not part of its state), and
/// emotions that changed by at least
/// [relationshipEmotionStep]. Private notes, goals and memories only the
/// director may see are never told. Empty when nothing the player may
/// know changed.
List<String> relationshipChanges(
  NpcState? before,
  NpcState? after,
  String npcName,
  String playerName, {
  List<CampaignFact> recorded = const [],
}) {
  if (after == null) return const [];
  double? score(NpcState? state) => state == null
      ? null
      : playerScore(
          state.json['relationships'] as Map<String, Object?>?,
          playerName,
        );
  final move = RelationshipMove(score(before), score(after));
  final emotionsBefore = before?.emotions ?? const <String, double>{};
  return [
    if (move.direction == 1) '$npcName trusts you more.',
    if (move.direction == -1) '$npcName trusts you less.',
    if (move.direction != 0 &&
        RelationshipBand.of(move.before) != RelationshipBand.of(move.after))
      '$npcName ${RelationshipBand.phrase(move.band).replaceFirst('is ', 'is now ')}.',
    for (final fact in recorded)
      if (fact.ownerId == after.characterId &&
          fact.record is Memory &&
          fact.playerVisible)
        '$npcName remembers: ${_cut((fact.record as Memory).content)}',
    for (final name in after.emotions.keys.toList()..sort())
      if (_emotionChange(emotionsBefore[name], after.emotions[name]!)
          case final change?)
        '$npcName feels $change ${pyStrip(name).toLowerCase()}.',
  ];
}

/// "more" or "less" for an emotion that moved from [before] to [after] by
/// at least [relationshipEmotionStep], or null.
String? _emotionChange(double? before, double after) {
  final delta = after - (before ?? 0);
  if (delta >= relationshipEmotionStep - _moved) return 'more';
  if (delta <= -relationshipEmotionStep + _moved) return 'less';
  return null;
}

String _cut(String text) {
  final trimmed = pyStrip(text);
  return trimmed.length <= relationshipMemoryLength
      ? trimmed
      : '${cutText(trimmed, relationshipMemoryLength)}…';
}
