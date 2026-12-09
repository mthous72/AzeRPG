import 'dart:convert';

import 'openrouter_client.dart';

/// Writes a character from a short concept with a language model.
abstract interface class CharacterGenerator {
  /// A character with `name`, `description` and the given [role], ready to
  /// review. Throws when no character can be generated.
  Future<Map<String, dynamic>> generate({
    required String role,
    required String concept,
  });
}

/// Generates characters through OpenRouter with the stored key.
class OpenRouterCharacterGenerator implements CharacterGenerator {
  OpenRouterCharacterGenerator(this._client);

  final OpenRouterClient _client;

  @override
  Future<Map<String, dynamic>> generate({
    required String role,
    required String concept,
  }) async {
    final raw = await _client.generate(
      systemPrompt:
          'Return only valid JSON with name, description, aliases, goals, personality, and role. Role must be user or npc.',
      userMessage:
          'Create a $role character from this concept: ${concept.trim()}',
    );
    final normalized = raw
        .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();
    final generated = jsonDecode(normalized) as Map<String, dynamic>;
    generated['role'] = role;
    generated['provenance'] = {
      'source_format': 'generated',
      'generator': 'openrouter_direct',
    };
    return generated;
  }
}
