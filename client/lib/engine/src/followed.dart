/// Following more characters than the primary NPC in a player's relationship
/// campaign (#1158): a rival, a friend or a second love interest, each with
/// their own feeling about the player character, and feelings among them.
///
/// Each followed character's feeling is a relationship fact to the player
/// character, with its history kept in their state as a game master pair's
/// second feeling is (`pair_feeling.dart`).
library;

import 'campaign_facts.dart' show CampaignFact, relationshipProposal;
import 'models.dart';
import 'py_text.dart';
import 'relationship_status.dart';

/// The most characters followed besides the primary NPC.
const maxFollowedNpcs = 2;

String _list(List<String> names) => names.length < 2
    ? names.join()
    : '${names.sublist(0, names.length - 1).join(', ')} and ${names.last}';

/// Added to a relationship campaign that follows [names] too.
String followedInstructions(List<String> names, String playerName) =>
    'The story also follows how ${_list(names)} '
    '${names.length == 1 ? 'feels' : 'feel'} about $playerName. '
    'Play each as their own person, who wants things for themselves and may '
    'disagree, hold back or say no.';

/// Where the model keeps how the followed character [name] feels.
String followedScoreContract(String name, String playerName) =>
    'Keep how $name feels about $playerName in a "relationship" proposal '
    'from "$name" to "$playerName", with visibility "player", from -1.0 '
    '(hostile) to 1.0 (close), changing it in small steps, and only when what '
    'happens between them justifies it.';

/// Where the model keeps what the NPCs [names] feel about each other.
String followedBetweenContract(List<String> names) =>
    'Where one of ${_list(names)} comes to feel something about another of '
    'them, such as jealousy, resentment or trust, keep it in a "relationship" '
    'proposal from one to the other, from -1.0 to 1.0, changing it in small '
    'steps, with visibility "director" unless it is shown openly.';

/// [turn] with each feeling of one of [npcs] about another moved no further
/// than the pace's step from where [facts] has it. A feeling about anyone
/// else is left as it is.
Turn withCappedFeelings(
  Turn turn,
  List<Character> npcs,
  Iterable<CampaignFact> facts, {
  required double step,
  required double? rise,
}) {
  Character? named(Object? reference) {
    if (reference is! String) return null;
    final wanted = pyStrip(reference).toLowerCase();
    for (final npc in npcs) {
      if (npc.id == reference || pyStrip(npc.name).toLowerCase() == wanted) {
        return npc;
      }
    }
    return null;
  }

  var changed = false;
  final proposals = <Map<String, dynamic>>[];
  for (final proposal in turn.proposedUpdates) {
    var json = proposal.toJson();
    final value = proposal.payload['value'];
    if (proposal.type == relationshipProposal && value is num) {
      final from = named(proposal.payload['from']);
      final to = named(proposal.payload['to']);
      if (from != null && to != null && from.id != to.id) {
        double? before;
        for (final fact in facts) {
          if (fact.record case final Relationship record
              when record.subjectId == from.id && record.objectId == to.id) {
            before = record.value;
          }
        }
        final limited = limitRelationshipScore(
          value,
          before,
          step: step,
          rise: rise,
        );
        if (limited != value) {
          changed = true;
          json = {
            ...json,
            'payload': {...proposal.payload, 'value': limited},
          };
        }
      }
    }
    proposals.add(json);
  }
  return changed ? turn.copyWith({'proposed_updates': proposals}) : turn;
}

/// A followed character as a turn's prompt states them: their name, how they
/// feel now, and their state with its history.
typedef FollowedFeeling = ({String name, double? score, NpcState? state});

/// The turn instructions for [followed]: how each feels about [playerName]
/// now, and why.
List<String> followedNowInstructions(
  List<FollowedFeeling> followed,
  String playerName,
) => [
  for (final other in followed) ...[
    relationshipNowInstructions(other.name, playerName, other.score),
    if (relationshipRecentInstructions(other.state, other.name, playerName)
        case final recent when recent.isNotEmpty)
      recent,
  ],
];
