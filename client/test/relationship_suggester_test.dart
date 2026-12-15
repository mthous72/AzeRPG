// The request that suggests a campaign type and where a relationship starts
// from an imported card (#667). No real model is asked: the client and the
// model router are fakes.
import 'package:azerpg_client/services/characters/relationship_suggester.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

class _ReplyClient extends FakeOpenRouterClient {
  _ReplyClient(this.reply, {this.fails = false});

  final String reply;
  final bool fails;
  final List<({String system, String user, String? model})> requests = [];

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async {
    requests.add((system: systemPrompt, user: userMessage, model: model));
    if (fails) throw InferenceException('unreachable');
    return reply;
  }
}

class _Models implements TaskModels {
  _Models(this.client);

  final _ReplyClient client;
  final List<String> asked = [];

  TaskModel get _model =>
      TaskModel(client: client, defaultModel: 'test/default');

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async {
    asked.add('campaign:$campaignId:${task.name}');
    return _model;
  }

  @override
  Future<TaskModel> forDefaults(ModelTask task) async {
    asked.add('defaults:${task.name}');
    return _model;
  }

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;
}

/// A saved character imported from a Chara Card v2 file.
Map<String, dynamic> _card({
  String name = 'Edrin',
  String description = 'A blacksmith.',
  Object personality = const ['Gruff', 'Loyal'],
  String? scenario,
  String? firstMessage,
}) =>
    {
      'id': 'npc-1',
      'name': name,
      'role': 'npc',
      'description': description,
      'personality': personality,
      'extensions': {
        if (scenario != null) 'scenario': scenario,
        if (firstMessage != null) 'first_mes': firstMessage,
      },
      'provenance': {
        'source_format': 'chara_card_v2_json',
        'source_name': 'edrin.json',
        'imported_at': '2026-12-13T00:00:00.000Z',
        'repair_status': 'original',
      },
    };

void main() {
  group('parseRelationshipSuggestion', () {
    test('reads each fixed value', () {
      expect(parseRelationshipSuggestion('{"type": "adventure"}'),
          const RelationshipSuggestion.adventure());
      for (final band in ['hostile', 'wary', 'uncertain', 'warming', 'close']) {
        final suggestion = parseRelationshipSuggestion(
            '{"type": "relationship", "start": "$band"}');
        expect(suggestion, RelationshipSuggestion.relationship(band));
        expect(suggestion!.campaignType, 'relationship');
      }
    });

    test('ignores case, spaces, a fence and text around the object', () {
      expect(
          parseRelationshipSuggestion('Here you go:\n```json\n'
              '{"type": " Relationship ", "start": "CLOSE"}\n```'),
          const RelationshipSuggestion.relationship('close'));
    });

    test('an adventure ignores any start', () {
      expect(
          parseRelationshipSuggestion(
              '{"type": "adventure", "start": "close"}'),
          const RelationshipSuggestion.adventure());
    });

    test('anything else is no suggestion', () {
      for (final reply in [
        '',
        'close',
        'Relationship, close',
        '[]',
        '{}',
        '{"type": "romance"}',
        '{"type": "relationship"}',
        '{"type": "relationship", "start": "strangers"}',
        '{"type": "relationship", "start": "married"}',
        '{"type": "relationship", "start": 0.75}',
        '{"type": 1}',
      ]) {
        expect(parseRelationshipSuggestion(reply), isNull, reason: reply);
      }
    });
  });

  group('relationshipSuggestMessage', () {
    test('sends the card fields with the macros filled', () {
      final message = relationshipSuggestMessage(
          _card(
            personality: const ['Gruff', 'Loyal'],
            scenario: '{{char}} is the wife of {{user}}.',
            firstMessage: '<BOT> smiles at <USER>.\n\nWelcome   home.',
          ),
          playerName: 'Ari');

      expect(
          message,
          'Character: Edrin\n'
          "Player's character: Ari\n"
          'Description: A blacksmith.\n'
          'Personality: Gruff, Loyal\n'
          'Scenario: Edrin is the wife of Ari.\n'
          'First message: Edrin smiles at Ari. Welcome home.');
    });

    test('without a player name; blank fields left out', () {
      final message = relationshipSuggestMessage(
          _card(description: '', personality: const <String>[]));

      expect(
          message,
          'Character: Edrin\n'
          "Player's character: the player's character");
    });

    test('reads the scenario saved by the editor, and cuts long fields', () {
      final card = _card(description: 'x' * 3000)
        ..['extensions'] = {
          'unmapped_fields': {'scenario': 'In a tower.'},
        };

      final message = relationshipSuggestMessage(card);

      expect(message, contains('Scenario: In a tower.'));
      expect(
          message,
          contains(
              'Description: ${'x' * (maxRelationshipSuggestFieldLength - 3)}...\n'));
    });
  });

  test('only imported cards are read', () {
    expect(isImportedCard(_card()), isTrue);
    expect(isImportedCard({'name': 'Typed'}), isFalse);
    expect(
        isImportedCard({
          'name': 'Generated',
          'provenance': {
            'source_format': 'generated',
            'generator': 'openrouter_direct'
          },
        }),
        isFalse);
  });

  test('asks the default character model and logs no card text', () async {
    final client = _ReplyClient('{"type": "relationship", "start": "close"}');
    final models = _Models(client);
    final logs = <DiagnosticRecord>[];

    final suggestion = await ModelRelationshipSuggester.routed(models,
            logger: DiagnosticLogger(sink: logs.add))
        .suggest(_card(scenario: 'Edrin is your wife.'), playerName: 'Ari');

    expect(suggestion, const RelationshipSuggestion.relationship('close'));
    expect(models.asked, ['defaults:characters']);
    expect(client.requests.single.model, 'test/default');
    expect(client.requests.single.system, relationshipSuggestInstructions);
    expect(client.requests.single.user, contains('Edrin is your wife.'));
    expect(logs.single.fields, containsPair('event', 'relationship_suggested'));
    expect(logs.single.fields, containsPair('type', 'relationship'));
    expect(logs.single.fields, containsPair('start', 'close'));
    expect(logs.single.fields, containsPair('failed', false));
    expect(logs.single.fields.values.join(' '), isNot(contains('wife')));
  });

  test('an invalid reply is no suggestion', () async {
    final logs = <DiagnosticRecord>[];
    final suggestion = await ModelRelationshipSuggester.routed(
            _Models(_ReplyClient('They seem close.')),
            logger: DiagnosticLogger(sink: logs.add))
        .suggest(_card());

    expect(suggestion, isNull);
    expect(logs.single.fields, containsPair('type', 'none'));
  });

  test('a failed request throws and is logged without card text', () async {
    final logs = <DiagnosticRecord>[];
    final suggester = ModelRelationshipSuggester.routed(
        _Models(_ReplyClient('', fails: true)),
        logger: DiagnosticLogger(sink: logs.add));

    await expectLater(suggester.suggest(_card(scenario: 'Edrin is your wife.')),
        throwsA(isA<InferenceException>()));
    expect(logs.single.fields, containsPair('failed', true));
    expect(logs.single.fields.values.join(' '), isNot(contains('wife')));
  });
}
