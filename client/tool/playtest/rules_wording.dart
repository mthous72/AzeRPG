// Other wordings of when a check is needed, to try against the one the app
// sends. Shared by the playtests that ask for a check decision.
import 'package:azerpg_client/engine/engine.dart';

const _wordings = {
  'new': '$checkNeededRule\n',
  // What the app sent before step 6 of docs/plans/dice-and-story-lookup.md, and
  // still sends in a fight.
  'before': '$checkNeededRuleInFight\n',
  // As `before`, but for what it says of moving.
  'safe': 'A check is needed only when the outcome is uncertain and failing would matter. Talking, moving where it is safe, looking around, and anything sure to work or sure to fail need none.\n',
  // As `new`, without what to do with an action of several parts.
  'risk':
      'A check is needed when the outcome is uncertain and failing would matter. Ask for one when the action risks a fall, harm, being caught or noticed, or losing something that matters: sneaking, climbing, swimming, keeping balance, slipping past someone or breaking free, forcing or lifting something heavy, or careful work under pressure.\n'
      'Talking, moving where it is safe, looking around, and anything sure to work or sure to fail need none.\n',
  // As `new`, and the risk is said before the decision.
  'first':
      '$checkNeededRule\n'
      'Begin the JSON object with "risk", before "check": the part of the action most likely to go wrong and what that would cost, in a few words, or null when no part could go wrong in a way that matters. When "risk" is not null, "check" is not null.\n',
};

/// [messages] as they are sent, with the wording called [name]: `app` is what
/// the app sends.
List<Map<String, String>> withRules(List<ChatMessage> messages, String name) {
  final sent = [for (final message in messages) message.toJson()];
  if (name == 'app') return sent;
  final wording = _wordings[name];
  if (wording == null) throw ArgumentError('No wording is called $name.');
  final system = sent.first['content']!;
  for (final rule in [checkNeededRule, checkNeededRuleInFight]) {
    if (system.contains('$rule\n')) {
      sent.first['content'] = system.replaceFirst('$rule\n', wording);
      return sent;
    }
  }
  throw StateError('The rule is not in the request.');
}
