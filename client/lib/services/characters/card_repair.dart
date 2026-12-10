import 'dart:convert';

import '../openrouter_client.dart';
import 'character_card.dart';
import 'character_card_editor.dart';
import 'character_import_service.dart';

/// The most fixes one request may suggest.
const maxRepairSuggestions = 20;

/// The longest reason kept for a fix, in characters.
const maxRepairReasonLength = 300;

/// The reason shown for a fix the model gave none for.
const defaultRepairReason = 'Suggested fix.';

/// A new value for one field of a card, proposed by a language model. The
/// player decides whether to use it; nothing changes until they do.
class CardRepairSuggestion {
  const CardRepairSuggestion(this.field, this.value, {required this.reason});

  final CardField field;

  /// The value as the editor's form holds it: list items one per line (or
  /// comma-separated for aliases), numbers as digits.
  final String value;
  final String reason;

  @override
  bool operator ==(Object other) =>
      other is CardRepairSuggestion &&
      other.field == field &&
      other.value == value &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(field, value, reason);

  @override
  String toString() => 'CardRepairSuggestion(${field.key}: $value)';
}

/// Proposes fixes for a character card.
abstract interface class CardRepairer {
  /// Fixes for the card whose form holds [fields], for [slot], given the
  /// problems found in it. Throws when the model cannot be asked or its
  /// reply cannot be read; an empty list means it suggests nothing.
  Future<List<CardRepairSuggestion>> suggest({
    required Map<CardField, String> fields,
    required List<CardDiagnostic> diagnostics,
    required Map<CardField, String> warnings,
    required CharacterRole slot,
  });
}

/// The instructions that ask for fixes, naming each field the editor has.
final String cardRepairInstructions = [
  'You repair tabletop roleplaying character cards. You are given a card\'s fields and the problems found in it. '
      'Propose a value only for a field that is missing, wrong, conflicting or out of range, and keep the card\'s own facts: '
      'never invent a different character.',
  'Return only JSON: {"proposals": [{"field": "<field>", "value": <value>, "reason": "<one short sentence>"}]}. '
      'Use {"proposals": []} when nothing needs fixing. Propose at most $maxRepairSuggestions.',
  'The fields are:',
  for (final field in CardField.values) '- ${field.key}: ${_describe(field)}',
].join('\n');

String _describe(CardField field) => switch (field.kind) {
      CardFieldKind.text => field == CardField.hitDice
          ? 'text, such as "3d8", at most 50 characters'
          : field == CardField.name
              ? 'text, at most 200 characters'
              : 'text',
      CardFieldKind.list => 'a list of short strings',
      CardFieldKind.number => field.max == null
          ? 'a whole number, ${field.min} or more'
          : 'a whole number from ${field.min} to ${field.max}',
    };

/// The user message that gives the model the card and its problems.
String cardRepairMessage({
  required Map<CardField, String> fields,
  required List<CardDiagnostic> diagnostics,
  required Map<CardField, String> warnings,
  required CharacterRole slot,
}) =>
    jsonEncode({
      'role': slot == CharacterRole.user
          ? 'the player character'
          : 'a non-player character',
      'fields': {
        for (final field in CardField.values) field.key: fields[field] ?? '',
      },
      'problems': [
        for (final diagnostic in diagnostics)
          {
            if (diagnostic.fieldPath case final path?) 'field': path,
            'problem': diagnostic.message ?? diagnostic.code ?? 'problem',
          },
        for (final entry in warnings.entries)
          {'field': entry.key.key, 'problem': entry.value},
      ],
    });

/// The fixes in a model's [reply] that the editor can use, for a card
/// whose form holds [current].
///
/// A fix for an unknown field, with a value the field cannot hold, for a
/// field already proposed, or that leaves the field as it is, is left
/// out. Throws a [FormatException] when the reply is not the JSON asked
/// for.
List<CardRepairSuggestion> parseCardRepair(
    String reply, Map<CardField, String> current) {
  final Object? decoded;
  try {
    decoded = jsonDecode(CharacterImportService.stripCodeFence(reply));
  } on FormatException {
    throw const FormatException('The repair reply is not JSON');
  }
  final proposals = switch (decoded) {
    {'proposals': final List<dynamic> list} => list,
    _ => throw const FormatException('The repair reply has no proposals'),
  };
  final byKey = {for (final field in CardField.values) field.key: field};
  final seen = <CardField>{};
  final suggestions = <CardRepairSuggestion>[];
  for (final proposal in proposals) {
    if (suggestions.length >= maxRepairSuggestions) break;
    if (proposal is! Map) continue;
    final field = byKey[proposal['field']];
    if (field == null || seen.contains(field)) continue;
    final value = _value(field, proposal['value']);
    if (value == null || value == (current[field] ?? '').trim()) continue;
    seen.add(field);
    final reason = proposal['reason'];
    final trimmed = reason is String ? reason.trim() : '';
    suggestions.add(CardRepairSuggestion(field, value,
        reason: trimmed.isEmpty
            ? defaultRepairReason
            : trimmed.length > maxRepairReasonLength
                ? '${trimmed.substring(0, maxRepairReasonLength)}…'
                : trimmed));
  }
  return suggestions;
}

/// [raw] as [field]'s form text, or null when the field cannot hold it.
String? _value(CardField field, Object? raw) {
  switch (field.kind) {
    case CardFieldKind.number:
      final number = switch (raw) {
        final int value => value,
        final double value when value == value.roundToDouble() => value.toInt(),
        final String value => int.tryParse(value.trim()),
        _ => null,
      };
      if (number == null ||
          (field.min != null && number < field.min!) ||
          (field.max != null && number > field.max!)) {
        return null;
      }
      return '$number';
    case CardFieldKind.list:
      final items = switch (raw) {
        final List<dynamic> list => [
            for (final item in list)
              if (item is String && item.trim().isNotEmpty) item.trim(),
          ],
        final String text => [
            for (final item in text.split('\n'))
              if (item.trim().isNotEmpty) item.trim(),
          ],
        _ => null,
      };
      if (items == null || items.isEmpty) return null;
      return items.join(field == CardField.aliases ? ', ' : '\n');
    case CardFieldKind.text:
      if (raw is! String || raw.trim().isEmpty) return null;
      final text = raw.trim();
      final limit = switch (field) {
        CardField.name => 200,
        CardField.hitDice => 50,
        _ => null,
      };
      if (limit != null && text.length > limit) return null;
      if (field == CardField.name && isUnnamedCharacter(text)) return null;
      return text;
  }
}

/// Asks OpenRouter for fixes with the stored key.
class OpenRouterCardRepairer implements CardRepairer {
  OpenRouterCardRepairer(this._client);

  final OpenRouterClient _client;

  @override
  Future<List<CardRepairSuggestion>> suggest({
    required Map<CardField, String> fields,
    required List<CardDiagnostic> diagnostics,
    required Map<CardField, String> warnings,
    required CharacterRole slot,
  }) async {
    final reply = await _client.generate(
      systemPrompt: cardRepairInstructions,
      userMessage: cardRepairMessage(
          fields: fields,
          diagnostics: diagnostics,
          warnings: warnings,
          slot: slot),
    );
    return parseCardRepair(reply, fields);
  }
}
