/// A character card's greetings (`first_mes` and `alternate_greetings`), the
/// one a campaign opens with, and the card macros filled in it (#325).
library;

import '../json_coerce.dart';

/// A character card's greetings by position: `first_mes` first (or '' when it
/// has none), then each of `alternate_greetings` in order. Blank entries are
/// kept as '' so a saved index keeps pointing at the same greeting.
///
/// Read from `extensions.first_mes` / `extensions.alternate_greetings`
/// (direct import) and, for a field missing there, from
/// `extensions.unmapped_fields.*` (cards saved by the editor or brought in
/// with a campaign import). Non-string alternates are read as ''.
List<String> cardGreetings(Map<String, dynamic>? characterRow) {
  final extensions = jsonMap(characterRow?['extensions']);
  final unmapped = jsonMap(extensions['unmapped_fields']);
  Object? field(String key) =>
      extensions.containsKey(key) ? extensions[key] : unmapped[key];
  final alternates = field('alternate_greetings');
  return [
    jsonText(field('first_mes')),
    if (alternates is List)
      for (final alternate in alternates) jsonText(alternate),
  ];
}

/// A card's scenario as written, or '' when it has none: the first of
/// `extensions.scenario` and `extensions.unmapped_fields.scenario` that is
/// text and not blank.
String cardScenario(Map<String, dynamic>? characterRow) {
  final extensions = jsonMap(characterRow?['extensions']);
  for (final value in [
    extensions['scenario'],
    jsonMap(extensions['unmapped_fields'])['scenario'],
  ]) {
    if (value is String && value.trim().isNotEmpty) return value;
  }
  return '';
}

/// The greeting a campaign opens with, from the primary NPC's card [npc]
/// (at [chosen]) or the player character's card [user] (at
/// [chosenFromUser], #477): the user's when [chosenFromUser] is set and that
/// card has one, else the NPC's, else the user's. Null when neither card has
/// one.
({String text, bool fromUser})? openingCardGreeting({
  Map<String, dynamic>? user,
  Map<String, dynamic>? npc,
  int? chosen,
  int? chosenFromUser,
}) {
  final npcGreeting = chooseCardGreeting(
    cardGreetings(npc),
    chosen: chosenFromUser == null ? chosen : null,
  );
  final userGreeting = chooseCardGreeting(
    cardGreetings(user),
    chosen: chosenFromUser,
  );
  final fromUser =
      (chosenFromUser != null && userGreeting != null) || npcGreeting == null;
  final text = fromUser ? userGreeting : npcGreeting;
  return text == null ? null : (text: text, fromUser: fromUser);
}

/// A card's example messages (`mes_example`, #1031) as written, or '' when
/// it has none: the first of `extensions.mes_example` and
/// `extensions.unmapped_fields.mes_example` that is text and not blank.
String cardExampleDialogue(Map<String, dynamic>? characterRow) {
  final extensions = jsonMap(characterRow?['extensions']);
  for (final value in [
    extensions['mes_example'],
    jsonMap(extensions['unmapped_fields'])['mes_example'],
  ]) {
    if (value is String && value.trim().isNotEmpty) return value;
  }
  return '';
}

/// The greeting to open with: the one at [chosen] when it is in range and not
/// blank, else the first non-blank greeting (first_mes, then alternates), else
/// null.
String? chooseCardGreeting(List<String> greetings, {int? chosen}) {
  if (chosen != null &&
      chosen >= 0 &&
      chosen < greetings.length &&
      greetings[chosen].trim().isNotEmpty) {
    return greetings[chosen];
  }
  for (final greeting in greetings) {
    if (greeting.trim().isNotEmpty) return greeting;
  }
  return null;
}

final _npcMacro = RegExp(r'\{\{char\}\}|<bot>', caseSensitive: false);
final _userMacro = RegExp(r'\{\{user\}\}|<user>', caseSensitive: false);

/// [text] with `{{user}}` and `<USER>` replaced by [userName], ignoring
/// case, then trimmed; `{{char}}` and other macros are left as they are. For
/// a lorebook file (#357), which has no character of its own.
String fillUserMacro(String text, {required String userName}) =>
    text.replaceAll(_userMacro, userName).trim();

/// [text] with `{{char}}` and `<BOT>` replaced by [npcName] and `{{user}}` and
/// `<USER>` replaced by [userName], ignoring case, then trimmed. Other macros
/// are left as they are.
String fillCardMacros(
  String text, {
  required String npcName,
  required String userName,
}) =>
    text.replaceAll(_npcMacro, npcName).replaceAll(_userMacro, userName).trim();

/// A greeting from the player character's card ([fromUser]) or the primary
/// NPC's, its macros filled from that card's side (#477): in the player's
/// card, `{{char}}` is [userName] and `{{user}}` is [npcName], or "you" for a
/// campaign with no primary NPC.
String fillGreetingMacros(
  String text, {
  required bool fromUser,
  required String userName,
  required String? npcName,
}) => fromUser
    ? fillCardMacros(text, npcName: userName, userName: npcName ?? 'you')
    : fillCardMacros(text, npcName: npcName ?? 'the NPC', userName: userName);

/// A greeting a campaign may open with (#477): the one at [index] of
/// `cardGreetings` of the player character's card when [fromUser], else of
/// the primary NPC's.
typedef OpeningGreetingChoice = ({bool fromUser, int index});

/// The greetings [user] and [npc] offer, the NPC's first, skipping blank
/// ones. Either card may be null.
List<OpeningGreetingChoice> openingGreetingChoices({
  Map<String, dynamic>? user,
  Map<String, dynamic>? npc,
}) {
  List<OpeningGreetingChoice> of(Map<String, dynamic>? card, bool fromUser) {
    if (card == null) return const [];
    final greetings = cardGreetings(card);
    return [
      for (var index = 0; index < greetings.length; index++)
        if (greetings[index].trim().isNotEmpty)
          (fromUser: fromUser, index: index),
    ];
  }

  return [...of(npc, false), ...of(user, true)];
}
