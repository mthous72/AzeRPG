// Other wordings of when a check is needed, to try against the one the app
// sends. Shared by the playtests that ask for a check decision.
import 'package:azerpg_client/engine/engine.dart';

const _now =
    'A check is needed only when the outcome is uncertain and failing would matter. Talking, moving, looking around, and anything sure to work or sure to fail need none.\n';

const _parts =
    'A check is needed when the outcome is uncertain and failing would matter. Ask for one when the action risks a fall, harm, being caught or noticed, or losing something that matters: sneaking, climbing, swimming, keeping balance, slipping past someone or breaking free, forcing or lifting something heavy, or careful work under pressure.\n'
    'An action often has several parts with talk between them. Look at each part, and ask for the one most likely to go wrong.\n'
    'Talking, moving where it is safe, looking around, and anything sure to work or sure to fail need none.\n';

const _wordings = {
  'now': _now,
  // Only what it says of moving.
  'safe': 'A check is needed only when the outcome is uncertain and failing would matter. Talking, moving where it is safe, looking around, and anything sure to work or sure to fail need none.\n',
  'risk':
      'A check is needed when the outcome is uncertain and failing would matter. Ask for one when the action risks a fall, harm, being caught or noticed, or losing something that matters: sneaking, climbing, swimming, keeping balance, slipping past someone or breaking free, forcing or lifting something heavy, or careful work under pressure.\n'
      'Talking, moving where it is safe, looking around, and anything sure to work or sure to fail need none.\n',
  // As `risk`, and what to do with an action of several parts.
  'parts': _parts,
  // As `parts`, and the risk is said before the decision.
  'first':
      '$_parts'
      'Begin the JSON object with "risk", before "check": the part of the action most likely to go wrong and what that would cost, in a few words, or null when no part could go wrong in a way that matters. When "risk" is not null, "check" is not null.\n',
};

/// [messages] as they are sent, with the wording called [name].
List<Map<String, String>> withRules(List<ChatMessage> messages, String name) {
  final wording = _wordings[name];
  if (wording == null) throw ArgumentError('No wording is called $name.');
  final sent = [for (final message in messages) message.toJson()];
  final system = sent.first['content']!;
  if (!system.contains(_now)) throw StateError('The app\'s wording changed.');
  sent.first['content'] = system.replaceFirst(_now, wording);
  return sent;
}
