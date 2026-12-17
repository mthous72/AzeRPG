import '../../engine/engine.dart'
    show CampaignType, RelationshipBand, pyPromptLine, readReplyObject;
import '../diagnostic_logger.dart';
import '../json_coerce.dart';
import '../model_router.dart';
import 'card_greetings.dart';

/// The longest part of each card field sent to the model.
const maxRelationshipSuggestFieldLength = 1500;

/// A campaign type suggested from an NPC's card (#667): an adventure, or a
/// relationship that starts at [band].
class RelationshipSuggestion {
  const RelationshipSuggestion.adventure() : band = null;

  const RelationshipSuggestion.relationship(String this.band);

  /// One of [RelationshipBand]'s values for a relationship; null for an
  /// adventure.
  final String? band;

  /// [CampaignType.relationship] with a band, else [CampaignType.adventure].
  String get campaignType =>
      band == null ? CampaignType.adventure : CampaignType.relationship;

  @override
  bool operator ==(Object other) =>
      other is RelationshipSuggestion && other.band == band;

  @override
  int get hashCode => band.hashCode;

  @override
  String toString() => 'RelationshipSuggestion($campaignType, $band)';
}

/// Suggests, from the main NPC's imported card, whether a new campaign is an
/// adventure or a relationship, and where a relationship starts (#667).
abstract interface class RelationshipSuggester {
  /// The suggestion for [card], a saved character's JSON, or null when the
  /// model's reply is not one of the fixed values. [playerName] fills the
  /// card's `{{user}}`. Throws when the model cannot be asked.
  Future<RelationshipSuggestion?> suggest(
    Map<String, dynamic> card, {
    String? playerName,
  });
}

/// Whether [card], a saved character's JSON, was imported from a card file
/// rather than typed in or generated: only those are read for a
/// suggestion (#667).
bool isImportedCard(Map<String, dynamic> card) {
  final provenance = jsonMap(card['provenance']);
  return provenance['imported_at'] is String &&
      provenance['source_format'] != 'generated';
}

/// One request to the provider and model chosen for character cards in the
/// default campaign settings, which a new campaign is made with.
class ModelRelationshipSuggester implements RelationshipSuggester {
  ModelRelationshipSuggester.routed(
    this._models, {
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) : _logger = logger;

  final TaskModels _models;
  final DiagnosticLogger _logger;

  @override
  Future<RelationshipSuggestion?> suggest(
    Map<String, dynamic> card, {
    String? playerName,
  }) async {
    try {
      final task = await _models.forDefaults(ModelTask.characters);
      final reply = await task.client.generate(
        model: task.modelOrDefault,
        systemPrompt: relationshipSuggestInstructions,
        userMessage: relationshipSuggestMessage(card, playerName: playerName),
      );
      final suggestion = parseRelationshipSuggestion(reply);
      // Only the fixed values are logged, never the card or the reply.
      _logger.event('relationship_suggested', {
        'type': suggestion?.campaignType ?? 'none',
        'start': suggestion?.band ?? 'none',
        'failed': false,
      });
      return suggestion;
    } catch (_) {
      _logger.event('relationship_suggested', {
        'type': 'none',
        'start': 'none',
        'failed': true,
      });
      rethrow;
    }
  }
}

/// The system message of the request.
const relationshipSuggestInstructions =
    "You read a character card for a story game and decide how the story "
    "between this character and the player's character begins. Choose "
    '"relationship" when the card says they already know each other, such '
    'as spouses, partners, family, friends, rivals or enemies, or when the '
    'story is about the relationship between them. Otherwise choose '
    '"adventure". For a relationship, choose where it starts: "hostile" '
    '(enemies or sworn foes), "wary" (they know each other and do not trust '
    'each other), "uncertain" (they meet for the first time), "warming" '
    '(already friendly) or "close" (old friends, partners, spouses or '
    'family). When unsure, choose "adventure". Return only JSON: '
    '{"type": "adventure"} or {"type": "relationship", "start": "<start>"}.';

String _field(String value, String npcName, String userName) => pyPromptLine(
  fillCardMacros(value, npcName: npcName, userName: userName),
  maxRelationshipSuggestFieldLength,
);

/// The name [relationshipSuggestMessage] gives the player's character:
/// [playerName], else "the player's character".
String relationshipSuggestPlayerName(String? playerName) =>
    (playerName?.trim().isNotEmpty ?? false)
    ? playerName!.trim()
    : "the player's character";

/// The card fields [relationshipSuggestMessage] sends, with their labels,
/// as the card has them: description, personality, scenario and first
/// message. Macros are not filled and nothing is cut.
List<(String, String)> relationshipSuggestFields(Map<String, dynamic> card) {
  final extensions = jsonMap(card['extensions']);
  final unmapped = jsonMap(extensions['unmapped_fields']);
  Object? extra(String key) =>
      extensions.containsKey(key) ? extensions[key] : unmapped[key];
  final personality = jsonStrings(card['personality']);
  final greetings = cardGreetings(card);
  return [
    ('Description', jsonText(card['description'])),
    (
      'Personality',
      personality.isEmpty
          ? jsonText(extra('personality'))
          : personality.join(', '),
    ),
    ('Scenario', jsonText(extra('scenario'))),
    ('First message', greetings.isEmpty ? '' : greetings.first),
  ];
}

/// The user message: the character's name and the card's description,
/// personality, scenario and first message, each on one line and cut to
/// [maxRelationshipSuggestFieldLength] characters, with the card's macros
/// filled. Blank fields are left out.
String relationshipSuggestMessage(
  Map<String, dynamic> card, {
  String? playerName,
}) {
  final npcName = jsonText(card['name']);
  final userName = relationshipSuggestPlayerName(playerName);
  return [
    'Character: ${_field(npcName, npcName, userName)}',
    "Player's character: ${pyPromptLine(userName, userName.length)}",
    for (final (label, value) in relationshipSuggestFields(card))
      if (value.trim().isNotEmpty)
        '$label: ${_field(value, npcName, userName)}',
  ].join('\n');
}

/// The suggestion in the model's [reply], or null when it is not one: the
/// object's `type` must be `adventure` or `relationship`, and a
/// relationship's `start` one of [RelationshipBand.values]. Case and
/// surrounding spaces are ignored; text or a code fence around the object
/// is too. Anything else, including a reply with no object, is no
/// suggestion.
RelationshipSuggestion? parseRelationshipSuggestion(String reply) {
  final Map<String, dynamic> object;
  try {
    object = readReplyObject(reply);
  } on FormatException {
    return null;
  }
  String? value(String key) => switch (object[key]) {
    final String text => text.trim().toLowerCase(),
    _ => null,
  };
  switch (value('type')) {
    case CampaignType.adventure:
      return const RelationshipSuggestion.adventure();
    case CampaignType.relationship:
      final start = value('start');
      if (start == null || !RelationshipBand.values.contains(start)) {
        return null;
      }
      return RelationshipSuggestion.relationship(start);
    default:
      return null;
  }
}
