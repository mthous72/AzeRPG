/// What a campaign remembers beyond its primary NPC's state: memories,
/// relationships and world facts that belong to any of its characters or
/// to the world. Turns propose them, and the engine checks each proposal
/// before it is kept.
///
/// The backend keeps these only inside the primary NPC's state, and has no
/// counterpart to this (ADR-009: new engine features are built here), so
/// this has no parity fixtures.
///
/// The turn prompt lists up to [maxFactsInPrompt] facts of each kind: first
/// those that refer to a name in play ([NamesInPlay], #472), then those that
/// did on one of the last [stickyFactTurns] turns (#473), then the most
/// recently changed of the rest, printed oldest first.
library;

import 'errors.dart';
import 'models.dart';
import 'names_in_play.dart';
import 'py_text.dart';
import 'schema.dart';

/// The proposal type that records a character's memory.
const memoryProposal = 'memory';

/// The proposal type that sets how one character feels about another.
const relationshipProposal = 'relationship';

/// The proposal type that records a fact about the world.
const worldFactProposal = 'world_fact';

/// The proposal types this file applies.
const factProposalTypes = {
  memoryProposal,
  relationshipProposal,
  worldFactProposal,
};

/// The most fact proposals one turn may apply. The rest are left out.
const maxFactsPerTurn = 5;

/// The most facts of each kind the prompt lists: those referring to a name
/// in play first, then those that did on one of the last [stickyFactTurns]
/// turns, then the latest ones.
const maxFactsInPrompt = 8;

/// How many turns before the action a turn's window reads, input and
/// narration, for names in play (#472).
const factWindowTurns = 2;

/// For how many turns a fact that referred to a name in play stays in the
/// prompt with no new mention: a fact matched in the window of any of the
/// last [stickyFactTurns] turns is listed after this turn's matches (#473).
const stickyFactTurns = 3;

/// The longest text an outcome summary quotes from a fact.
const _summaryLength = 120;

/// The longest text the prompt gives from one fact.
const _promptLength = 300;

/// The kinds of campaign fact, as stored in a row's `kind`.
abstract final class FactKind {
  static const memory = 'memory';
  static const relationship = 'relationship';
  static const worldFact = 'world_fact';
  static const values = [memory, relationship, worldFact];
}

/// Added to the engine's instructions on a turn played on the device, so
/// the model knows how to propose campaign facts.
const campaignFactsContract =
    'The engine also keeps memories, relationships and world facts for the whole campaign. '
    'When this turn\'s narration establishes one that should last, add a proposal for it:\n'
    '{"type": "memory", "updates": {"character": "<name of the character who remembers>", "content": "<what they remember>", "visibility": "player" or "director", "importance": <0.0 to 1.0>}, "reason": "<why>"}\n'
    '{"type": "relationship", "updates": {"from": "<character name>", "to": "<another character name>", "value": <-1.0 hostile to 1.0 close>, "label": "<a few words>", "visibility": "player" or "director"}, "reason": "<why>"}\n'
    '{"type": "world_fact", "updates": {"statement": "<the fact>", "status": "known", "unknown" or "private", "visibility": "player" or "director"}, "reason": "<why>"}\n'
    'Characters are named as the character context names them, and only those characters may be named. '
    'Use "player" visibility only for what the player character saw or was told; use "director" for anything the player must not learn yet. '
    'Propose at most $maxFactsPerTurn a turn, and do not repeat a known fact.';

/// A memory, relationship or world fact kept for a campaign: one row of
/// the `campaign_facts` table.
///
/// A memory belongs to the character who remembers it ([ownerId]); a
/// relationship to its subject, so [ownerId] is the record's `subject_id`;
/// a world fact to no one.
class CampaignFact {
  CampaignFact._(this.campaignId, this.kind, this.ownerId, this.record);

  CampaignFact.memory(String campaignId, String ownerId, Memory memory)
      : this._(campaignId, FactKind.memory, ownerId, memory);

  CampaignFact.relationship(String campaignId, Relationship relationship)
      : this._(campaignId, FactKind.relationship, relationship.subjectId,
            relationship);

  CampaignFact.worldFact(String campaignId, WorldFact fact)
      : this._(campaignId, FactKind.worldFact, null, fact);

  /// The fact in a stored row, validated. Throws an [EngineValueError] when
  /// the row is not a fact of a known kind, or its owner does not match.
  factory CampaignFact.read(Map<String, dynamic> row,
      [EngineEnv env = const EngineEnv()]) {
    final campaignId = row['campaign_id'];
    final owner = row['owner_id'];
    final record = row['record'];
    if (campaignId is! String || campaignId.isEmpty) {
      throw const InvalidInputError('A campaign fact names no campaign.');
    }
    final fact = switch (row['kind']) {
      FactKind.memory when owner is String && owner.isNotEmpty =>
        CampaignFact.memory(campaignId, owner, Memory.validate(record, env)),
      FactKind.relationship => CampaignFact.relationship(
          campaignId, Relationship.validate(record, env)),
      FactKind.worldFact when owner == null =>
        CampaignFact.worldFact(campaignId, WorldFact.validate(record, env)),
      _ => throw const InvalidInputError('A campaign fact is not readable.'),
    };
    if (fact.ownerId != owner) {
      throw const InvalidInputError("A campaign fact's owner does not match.");
    }
    return fact;
  }

  final String campaignId;

  /// One of [FactKind.values].
  final String kind;

  /// The character the fact belongs to, or null for a world fact.
  final String? ownerId;

  /// The [Memory], [Relationship] or [WorldFact].
  final EngineModel record;

  String get id => record.json['id'] as String;

  /// The row's ID: unique across campaigns, as the other engine rows are.
  String get rowId => '$campaignId:$id';

  String get visibility => record.json['visibility'] as String;

  /// Whether the player may be told the fact: its visibility is `player`,
  /// and a world fact is not `private`.
  bool get playerVisible =>
      visibility == Visibility.player &&
      !(record is WorldFact &&
          (record as WorldFact).status == FactStatus.private);

  /// When the fact was recorded or last changed.
  String get changedAt => switch (record) {
        Relationship(:final updatedAt) => updatedAt,
        Memory(:final createdAt) => createdAt,
        WorldFact(:final createdAt) => createdAt,
        _ => '',
      };

  /// The stored row's payload.
  Map<String, dynamic> toJson() => {
        'id': rowId,
        'campaign_id': campaignId,
        'kind': kind,
        'owner_id': ownerId,
        'record': record.json,
      };
}

/// A fact proposal the engine did not apply, and why.
class RejectedFactProposal {
  const RejectedFactProposal(this.proposal, this.problem);

  final TurnProposal proposal;

  /// For logs: it never holds the model's own text.
  final String problem;
}

/// What a turn's fact proposals changed.
class FactChanges {
  const FactChanges({
    this.recorded = const [],
    this.appliedIds = const [],
    this.rejected = const [],
  });

  /// The facts to store: new ones, and relationships the turn changed.
  final List<CampaignFact> recorded;

  /// The IDs of the proposals that were applied.
  final List<String> appliedIds;

  final List<RejectedFactProposal> rejected;

  /// What the player is told the turn changed, one line a fact. A fact the
  /// player may not know is not mentioned.
  List<String> summaries(Map<String, String> names) => [
        for (final fact in recorded)
          if (fact.playerVisible)
            if (describeFact(fact, names) case final line?) line,
      ];
}

/// The facts [turn] proposes, checked against [existing], the campaign's
/// stored facts. [characters] are the characters a proposal may name, by
/// name (any case) or ID: the campaign's player character and primary NPC.
///
/// A memory needs a character and its content; a relationship two
/// different characters and a value; a world fact its statement. A
/// proposal with any other field, or one the fact's model refuses, is
/// rejected, and so is a memory or world fact already recorded. A
/// relationship replaces the one between the same two characters, keeping
/// its ID. At most [maxFactsPerTurn] proposals are applied.
///
/// This never throws for a bad proposal, so the turn can still be saved.
/// Proposals of other types are ignored.
FactChanges applyFactProposals(
  Turn turn, {
  required List<Character> characters,
  List<CampaignFact> existing = const [],
  EngineEnv env = const EngineEnv(),
}) {
  final known = [...existing];
  final recorded = <String, CampaignFact>{};
  final appliedIds = <String>[];
  final rejected = <RejectedFactProposal>[];
  for (final proposal in turn.proposedUpdates) {
    if (!factProposalTypes.contains(proposal.type)) continue;
    if (appliedIds.length >= maxFactsPerTurn) {
      rejected.add(RejectedFactProposal(
          proposal, 'more than $maxFactsPerTurn in a turn'));
      continue;
    }
    try {
      final fact = _fact(turn, proposal, characters, known, env);
      known
        ..removeWhere((other) => other.id == fact.id)
        ..add(fact);
      recorded[fact.id] = fact;
      appliedIds.add(proposal.id);
    } on _Rejection catch (rejection) {
      rejected.add(RejectedFactProposal(proposal, rejection.problem));
    } on EngineValueError {
      rejected.add(RejectedFactProposal(proposal, 'not a valid change'));
    }
  }
  return FactChanges(
    recorded: recorded.values.toList(),
    appliedIds: appliedIds,
    rejected: rejected,
  );
}

class _Rejection implements Exception {
  const _Rejection(this.problem);

  final String problem;
}

CampaignFact _fact(Turn turn, TurnProposal proposal, List<Character> characters,
    List<CampaignFact> known, EngineEnv env) {
  final payload = proposal.payload;
  final allowed = switch (proposal.type) {
    memoryProposal => const {
        'character',
        'content',
        'visibility',
        'importance'
      },
    relationshipProposal => const {
        'from',
        'to',
        'value',
        'label',
        'visibility'
      },
    _ => const {'statement', 'status', 'visibility'},
  };
  if (!payload.keys.every(allowed.contains)) {
    throw const _Rejection('it has fields a fact does not');
  }
  Character character(String key) {
    final reference = payload[key];
    if (reference is! String) throw _Rejection('it names no "$key" character');
    final wanted = pyStrip(reference).toLowerCase();
    for (final candidate in characters) {
      if (candidate.id == reference ||
          pyStrip(candidate.name).toLowerCase() == wanted) {
        return candidate;
      }
    }
    throw _Rejection('its "$key" is not a character of the campaign');
  }

  // Visibility is left to the model's choice, and is director when it
  // gives none: a fact is never shown to the player by default.
  final common = {
    if (payload.containsKey('visibility')) 'visibility': payload['visibility'],
    'source_turn_id': turn.id,
  };
  switch (proposal.type) {
    case memoryProposal:
      final owner = character('character');
      final memory = Memory.validate({
        ...common,
        'content': payload['content'],
        if (payload.containsKey('importance'))
          'importance': payload['importance'],
      }, env);
      final same = _same(memory.content);
      if (known.any((fact) =>
          fact.ownerId == owner.id &&
          fact.record is Memory &&
          _same((fact.record as Memory).content) == same)) {
        throw const _Rejection('it is already recorded');
      }
      return CampaignFact.memory(turn.campaignId, owner.id, memory);
    case relationshipProposal:
      final from = character('from');
      final to = character('to');
      if (from.id == to.id) {
        throw const _Rejection('a character cannot relate to itself');
      }
      if (!payload.containsKey('value')) {
        throw const _Rejection('it has no value');
      }
      final earlier = [
        for (final fact in known)
          if (fact.record case final Relationship relationship
              when relationship.subjectId == from.id &&
                  relationship.objectId == to.id)
            relationship,
      ];
      final relationship = Relationship.validate({
        ...common,
        if (earlier.isNotEmpty) 'id': earlier.last.id,
        'subject_id': from.id,
        'object_id': to.id,
        'value': payload['value'],
        if (payload.containsKey('label')) 'label': payload['label'],
      }, env);
      return CampaignFact.relationship(turn.campaignId, relationship);
    default:
      final fact = WorldFact.validate({
        ...common,
        'statement': payload['statement'],
        if (payload.containsKey('status')) 'status': payload['status'],
      }, env);
      final same = _same(fact.statement);
      if (known.any((other) =>
          other.record is WorldFact &&
          _same((other.record as WorldFact).statement) == same)) {
        throw const _Rejection('it is already recorded');
      }
      return CampaignFact.worldFact(turn.campaignId, fact);
  }
}

/// [text] as two facts are compared: trimmed, in one case, with its spaces
/// run together.
String _same(String text) =>
    pyStrip(text).toLowerCase().split(RegExp(r'\s+')).join(' ');

/// How a relationship's [value] is told to the player.
String relationshipWord(double value) => switch (value) {
      <= -0.6 => 'hostile',
      < -0.2 => 'wary',
      <= 0.2 => 'neutral',
      < 0.6 => 'friendly',
      _ => 'close',
    };

/// [fact] in plain words, as the player is told what a turn changed, with
/// characters named from [names] (ID to name). Null for a fact naming a
/// character [names] does not have.
///
/// This says nothing of the fact's visibility: the caller decides who may
/// read it.
String? describeFact(CampaignFact fact, Map<String, String> names) =>
    _describe(fact, names, _summaryLength, news: true);

String? _describe(CampaignFact fact, Map<String, String> names, int length,
    {required bool news}) {
  String short(String text) => _short(text, length);
  switch (fact.record) {
    case final Memory memory:
      final owner = names[fact.ownerId];
      if (owner == null) return null;
      return '$owner remembers: ${short(memory.content)}';
    case final Relationship relationship:
      final from = names[relationship.subjectId];
      final to = names[relationship.objectId];
      if (from == null || to == null) return null;
      final label = pyStrip(relationship.label);
      final word = relationshipWord(relationship.value);
      return '$from toward $to: $word'
          '${label.isEmpty ? '' : ' (${short(label)})'}';
    case final WorldFact worldFact:
      final statement = short(worldFact.statement);
      return news ? 'New fact: $statement' : statement;
  }
  return null;
}

/// The campaign facts the player may know, for the turn prompt: up to
/// [maxFactsInPrompt] of each kind, oldest first, or '' when there are
/// none. Facts are kept in three tiers, each the most recently changed
/// first: those that refer to something [inPlay] (a character in play by
/// ID, or a name in play in their text), then those that refer to something
/// [sticky] (in play on one of the last [stickyFactTurns] turns), then the
/// rest. With nothing in play or sticky, these are simply the latest of each
/// kind.
/// Characters are named from [names]; a fact naming a character that is
/// gone is left out. Each fact's text is cut to [_promptLength] characters.
String knownFactsText(
  List<CampaignFact> facts,
  Map<String, String> names, {
  NamesInPlay inPlay = NamesInPlay.none,
  NamesInPlay sticky = NamesInPlay.none,
}) {
  List<String> lines(String kind) {
    final visible = [
      for (final fact in facts)
        if (fact.kind == kind && fact.playerVisible)
          if (_describe(fact, names, _promptLength, news: false)
              case final line?)
            (fact, line),
    ]..sort((a, b) {
        final byTime = a.$1.changedAt.compareTo(b.$1.changedAt);
        return byTime != 0 ? byTime : a.$1.id.compareTo(b.$1.id);
      });
    final keep = <String>{};
    for (final tier in [
      [
        for (final (fact, _) in visible.reversed)
          if (_inPlay(fact, inPlay)) fact,
      ],
      [
        for (final (fact, _) in visible.reversed)
          if (_inPlay(fact, sticky)) fact,
      ],
      [for (final (fact, _) in visible.reversed) fact],
    ]) {
      for (final fact in tier) {
        if (keep.length >= maxFactsInPrompt) break;
        keep.add(fact.id);
      }
    }
    return [
      for (final (fact, line) in visible)
        if (keep.contains(fact.id)) '- $line',
    ];
  }

  return [
    for (final (title, kind) in const [
      ('Known memories:', FactKind.memory),
      ('Known relationships:', FactKind.relationship),
      ('Known world facts:', FactKind.worldFact),
    ])
      if (lines(kind) case final items when items.isNotEmpty)
        [title, ...items].join('\n'),
  ].join('\n');
}

/// Whether [fact] refers to something [inPlay]: a character in play by ID,
/// or a name in play in its full (uncut) text.
bool _inPlay(CampaignFact fact, NamesInPlay inPlay) {
  if (inPlay.isEmpty) return false;
  return switch (fact.record) {
    final Memory memory => inPlay.characterIds.contains(fact.ownerId) ||
        inPlay.mentionedIn(memory.content),
    final Relationship relationship =>
      inPlay.characterIds.contains(relationship.subjectId) ||
          inPlay.characterIds.contains(relationship.objectId) ||
          inPlay.mentionedIn(relationship.label),
    final WorldFact worldFact => inPlay.mentionedIn(worldFact.statement),
    _ => false,
  };
}

/// [text] trimmed and cut to [length] characters.
String _short(String text, int length) {
  final trimmed = pyStrip(text);
  return pyLen(trimmed) <= length
      ? trimmed
      : '${pyStrip(pySlice(trimmed, 0, length - 3))}...';
}
