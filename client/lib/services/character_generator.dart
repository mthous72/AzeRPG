import 'dart:convert';

import '../engine/engine.dart'
    show StockNameSwapper, withFillRules, withStockNameRule;
import 'characters/character_import_service.dart';
import 'inference_client.dart';
import 'model_router.dart';

/// Writes a character from a short concept with a language model.
abstract interface class CharacterGenerator {
  /// A character with `name`, `description` and the given [role], ready to
  /// review. Throws when no character can be generated.
  Future<Map<String, dynamic>> generate({
    required String role,
    required String concept,
  });
}

/// Generates characters with the provider and model chosen for character
/// cards (#446), with that provider's key.
class OpenRouterCharacterGenerator implements CharacterGenerator {
  /// Every character through [client] with its default model, as before
  /// #446.
  OpenRouterCharacterGenerator(ChatClient client)
    : this.routed(SingleClientModels(client));

  /// Characters with [models]' choice for character cards: [campaignId]'s,
  /// or the default campaign settings' when it is null.
  OpenRouterCharacterGenerator.routed(this._models, {this.campaignId});

  final TaskModels _models;

  /// The campaign the characters are for; null before one exists.
  final String? campaignId;

  static const _schema = <String, Object?>{
    'type': 'object',
    'properties': {
      'name': {'type': 'string'},
      'description': {'type': 'string'},
      'aliases': {
        'type': 'array',
        'items': {'type': 'string'},
      },
      'goals': {
        'type': 'array',
        'items': {'type': 'string'},
      },
      'personality': {'type': 'string'},
      'role': {
        'type': 'string',
        'enum': ['user', 'npc'],
      },
    },
    'required': [
      'name',
      'description',
      'aliases',
      'goals',
      'personality',
      'role',
    ],
    'additionalProperties': false,
  };

  @override
  Future<Map<String, dynamic>> generate({
    required String role,
    required String concept,
  }) async {
    final id = campaignId;
    final task = id == null
        ? await _models.forDefaults(ModelTask.characters)
        : await _models.forCampaign(id, ModelTask.characters);
    final String raw;
    try {
      task.client.checkFillText(concept);
      raw = await task.client.generateStructured(
        schema: _schema,
        model: task.modelOrDefault,
        systemPrompt: withFillRules(
          withStockNameRule(
            'Return only valid JSON with name, description, aliases, goals, personality, and role. Role must be user or npc.',
            concept,
          ),
        ),
        userMessage:
            'Create a $role character from this concept: ${concept.trim()}',
      );
      task.client.allowedFill(raw);
    } on InferenceException catch (error) {
      // A free limit's message names the provider's limits (#448).
      throw await task.explain(error);
    }
    final reply = jsonDecode(CharacterImportService.stripCodeFence(raw));
    // A stock name the model gave anyone is swapped (#1442).
    final generated =
        StockNameSwapper(concept).clean(reply) as Map<String, dynamic>;
    generated['role'] = role;
    generated['provenance'] = {
      'source_format': 'generated',
      'generator': 'openrouter_direct',
    };
    return generated;
  }
}
