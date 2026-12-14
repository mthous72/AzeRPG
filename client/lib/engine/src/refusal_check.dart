/// Spotting a refusal the provider did not flag (#699): a model that
/// declines a turn usually says so in plain prose and ends the reply as
/// normal, so nothing in the stream says it was refused.
///
/// Only used while a campaign is in Explicit mode, where a refusal is the
/// likely reason for a reply that is not a story. The check is narrow on
/// purpose: it reads the start of the narration only, so a character who
/// says "I can't" in a story, which opens with a name, an action or a
/// quotation mark, is never taken for a refusal. The backend has no such
/// check (ADR-009), so it has no parity fixtures.
library;

import 'py_text.dart';

/// How far into the narration the refused task is named.
const refusalTaskWindow = 220;

final _opening = RegExp(
  r"^(?:i['’]?m sorry|i am sorry|sorry[,.]|i apologi[sz]e|i can(?:not|['’]t)|"
  r"i won['’]?t|i will not|i(?:['’]m| am) (?:unable|not able|not comfortable)|"
  r"i must (?:decline|refuse)|i['’]?d rather not|as an ai|unfortunately,? i)",
  caseSensitive: false,
);

final _task = RegExp(
  r'continue|writ(?:e|ing)|content|explicit|scene|role-?play|fulfil|assist|'
  r'help with|generat|produc|creat|request|comply',
  caseSensitive: false,
);

/// Whether [narration] opens with an out-of-character refusal of the
/// task: a first-person refusal, outside quotation marks, that names what
/// it declines within [refusalTaskWindow] characters.
bool looksLikeRefusal(String narration) {
  final text = narration.replaceFirst(RegExp(r'^[\s*_>#]+'), '');
  if (text.isEmpty || !_opening.hasMatch(text)) return false;
  return _task.hasMatch(cutText(text, refusalTaskWindow));
}
