import '../../engine/engine.dart' show readReplyObject;
import '../card_import/lorebook_reader.dart';
import '../diagnostic_logger.dart';
import '../inference_client.dart';
import '../model_router.dart';
import 'lorebook_review.dart';

/// The longest part of an entry's content sent to the model.
const maxSuggestContentLength = 300;

/// Suggests a choice for each lorebook entry (#356).
abstract interface class LorebookSuggester {
  /// Choices by entry index for [entries] of [characterName]'s card. Throws
  /// when the model cannot be asked or its reply cannot be read.
  Future<Map<int, LorebookChoice>> suggest(List<LorebookEntry> entries,
      {required String characterName});
}

/// One request to the provider and model chosen for character cards.
class ModelLorebookSuggester implements LorebookSuggester {
  /// Asks [models]' choice for character cards: [campaignId]'s, or the
  /// default campaign settings' when it is null.
  ModelLorebookSuggester.routed(this._models,
      {this.campaignId, DiagnosticLogger logger = const DiagnosticLogger()})
      : _logger = logger;

  final TaskModels _models;
  final DiagnosticLogger _logger;

  /// The campaign the card is for; null before one exists.
  final String? campaignId;

  @override
  Future<Map<int, LorebookChoice>> suggest(List<LorebookEntry> entries,
      {required String characterName}) async {
    final shown = entries.take(maxLorebookEntries).toList();
    try {
      final id = campaignId;
      final task = id == null
          ? await _models.forDefaults(ModelTask.characters)
          : await _models.forCampaign(id, ModelTask.characters);
      final String reply;
      try {
        reply = await task.client.generate(
          model: task.modelOrDefault,
          systemPrompt: lorebookSuggestInstructions,
          userMessage: lorebookSuggestMessage(shown, characterName),
        );
      } on InferenceException catch (error) {
        // A free limit's message names the provider's limits (#448).
        throw await task.explain(error);
      }
      final choices = parseLorebookSuggestions(
          reply, {for (final entry in shown) entry.index});
      _log(entries: shown.length, places: _places(choices), failed: false);
      return choices;
    } catch (_) {
      _log(entries: shown.length, places: 0, failed: true);
      rethrow;
    }
  }

  static int _places(Map<int, LorebookChoice> choices) =>
      choices.values.where((choice) => choice == LorebookChoice.place).length;

  void _log(
          {required int entries, required int places, required bool failed}) =>
      _logger.event('lorebook_places_suggested', {
        'entries': entries,
        'places': places,
        'failed': failed,
      });
}

/// The system message of the request.
const lorebookSuggestInstructions =
    "You sort the entries of a character card's lorebook. A place is a "
    'location someone could be in or travel to: a region, settlement, '
    'building, room or wild area. People, factions, items, events and history '
    'are not places. Return only JSON: '
    '{"entries": [{"index": <n>, "choice": "place" or "skip"}]}. '
    'List every entry once.';

final _spaces = RegExp(r'\s+');

String _line(String value) => value.trim().replaceAll(_spaces, ' ');

/// The user message: [characterName], then one line per entry:
/// `<index>. <name> (keywords: a, b): <content>`, each flattened to one
/// line, the content cut to [maxSuggestContentLength] characters.
String lorebookSuggestMessage(
    List<LorebookEntry> entries, String characterName) {
  final lines = <String>[
    'Character: ${_line(characterName)}',
    'Entries:',
  ];
  for (final entry in entries.take(maxLorebookEntries)) {
    var content = _line(entry.content);
    if (content.length > maxSuggestContentLength) {
      content = content.substring(0, maxSuggestContentLength).trimRight();
    }
    final keys = entry.keys.map(_line).where((key) => key.isNotEmpty);
    lines.add([
      '${entry.index}. ${_line(entry.name)}',
      if (keys.isNotEmpty) ' (keywords: ${keys.join(', ')})',
      ': $content',
    ].join());
  }
  return lines.join('\n');
}

/// The choices in the model's [reply] for the entries with [indexes]. Text
/// or a code fence around the object is ignored; items with an unknown
/// index or choice are left out, and an entry the reply does not mention is
/// skip. Throws a [FormatException] when the reply holds no object.
Map<int, LorebookChoice> parseLorebookSuggestions(
    String reply, Set<int> indexes) {
  final object = readReplyObject(reply);
  final choices = {for (final index in indexes) index: LorebookChoice.skip};
  final items = object['entries'];
  if (items is! List) return choices;
  for (final item in items) {
    if (item is! Map) continue;
    final index = switch (item['index']) {
      final int value => value,
      final double value when value == value.truncateToDouble() =>
        value.toInt(),
      final String value => int.tryParse(value.trim()),
      _ => null,
    };
    final choice = LorebookChoice.fromWire(
        item['choice'] is String ? (item['choice'] as String).trim() : null);
    if (index == null || choice == null || !indexes.contains(index)) continue;
    choices[index] = choice;
  }
  return choices;
}
