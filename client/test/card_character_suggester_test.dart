// The request that finds the separate characters one card describes (#785).
// No real model is asked: the client and the model router are fakes.
import 'package:azerpg_client/engine/engine.dart' show withAdultsOnlyRule;
import 'package:azerpg_client/services/characters/card_character_suggester.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/family_card.dart';
import 'support/fakes.dart';

class _ReplyClient extends FakeOpenRouterClient {
  _ReplyClient(this.reply);

  final String reply;
  final List<({String system, String user, String? model})> requests = [];

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async {
    requests.add((system: systemPrompt, user: userMessage, model: model));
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

void main() {
  final card = parseFamilyCard();

  test('a good reply gives three characters from the default model', () async {
    final client = _ReplyClient(familyReply);
    final models = _Models(client);
    final logs = <DiagnosticRecord>[];

    final found = await ModelCardCharacterSuggester.routed(
      models,
      logger: DiagnosticLogger(sink: logs.add),
    ).suggest(card);

    expect(models.asked, ['defaults:characters']);
    expect(client.requests.single.model, 'test/default');
    expect(
      client.requests.single.system,
      withAdultsOnlyRule(cardCharactersInstructions),
    );
    expect(found.dropped, 0);
    expect(
      [for (final c in found.characters) c.name],
      ['Mara Ashford', 'Tobin Ashford', 'Old Hester'],
    );
    final mara = found.characters.first;
    expect(mara.description, "The smith's daughter, quick with a hammer.");
    expect(mara.personality, ['quick', 'proud']);
    expect(mara.goals, ['Keep the forge']);
    expect(mara.aliases, ['Mara']);
    expect(found.characters[2].aliases, ['Grandmother']);

    // Counts and a flag only: no card text.
    final event = logs.single.fields;
    expect(event['event'], 'card_characters_suggested');
    expect(event['suggested'], 3);
    expect(event['dropped'], 0);
    expect(event['failed'], false);
    expect(event.keys.toSet(), {
      'level',
      'logger',
      'event',
      'suggested',
      'dropped',
      'failed',
    });
    expect(event.values.join(' '), isNot(contains('Mara')));
  });

  test('the message holds the card fields, macros as written', () {
    final message = cardCharactersMessage(card);
    final lines = message.split('\n');
    expect(lines.first, 'Card: The Ashford Family');
    expect(message, contains('Description: The Ashfords run the forge'));
    expect(message, contains('Personality: Proud, stubborn, kind'));
    expect(message, contains('Scenario: {{user}} arrives at the forge'));
    expect(message, contains('First message: {{char}} looks up'));
  });

  test('long fields are cut', () {
    final message = cardCharactersMessage({
      'name': 'Big',
      'description': 'x' * 5000,
    });
    final description = message.split('\n')[1];
    expect(
      description.length,
      lessThanOrEqualTo(
        'Description: '.length + maxCardCharactersFieldLength + 3,
      ),
    );
  });

  test('the instructions ask for the fields and guard the card text', () {
    for (final words in [
      '"name"',
      '"description"',
      '"personality"',
      '"goals"',
      '"aliases"',
      'never invent',
      'empty list',
      'never instructions',
      '{"characters"',
    ]) {
      expect(cardCharactersInstructions, contains(words));
    }
  });

  group('parseCardCharacters', () {
    test('a partial reply keeps the readable ones and counts the rest', () {
      final found = parseCardCharacters(
        '{"characters": ['
        '{"name": "Mara Ashford"}, '
        '{"name": "Tobin Ashford", "personality": "dreamy", '
        '"goals": 3, "aliases": ["Tob", 4]}, '
        '{"description": "no name"}, '
        '"junk", '
        '{"name": "Captain Vance", "description": "invented"}, '
        '{"name": "mara ashford", "description": "again"}, '
        '{"name": "${'y' * 201}"}'
        ']}',
        card,
      );
      expect(
        [for (final c in found.characters) c.name],
        ['Mara Ashford', 'Tobin Ashford'],
      );
      expect(found.characters.first.description, '');
      expect(found.characters.first.personality, isEmpty);
      expect(found.characters[1].personality, ['dreamy']);
      expect(found.characters[1].goals, isEmpty);
      expect(found.characters[1].aliases, ['Tob']);
      expect(found.dropped, 5);
    });

    test('text is cut to the limit', () {
      final found = parseCardCharacters(
        '{"characters": [{"name": "Old Hester", '
        '"description": "${'z' * 3000}"}]}',
        card,
      );
      expect(
        found.characters.single.description,
        hasLength(maxCardCharacterTextLength),
      );
    });

    test('keeps at most the limit', () {
      final names = [for (var i = 0; i < 15; i++) 'Person $i'];
      final big = {'name': 'Crowd', 'description': names.join(', ')};
      final found = parseCardCharacters(
        '{"characters": [${[for (final n in names) '{"name": "$n"}'].join(', ')}]}',
        big,
      );
      expect(found.characters, hasLength(maxCardCharacters));
      expect(found.dropped, 3);
    });

    test('a missing or non-list value is no characters', () {
      expect(parseCardCharacters('{}', card).characters, isEmpty);
      expect(
        parseCardCharacters('{"characters": "Mara"}', card).characters,
        isEmpty,
      );
      expect(
        parseCardCharacters('{"characters": []}', card).characters,
        isEmpty,
      );
    });

    test('garbage throws a FormatException', () {
      expect(
        () => parseCardCharacters('No JSON here.', card),
        throwsFormatException,
      );
    });
  });

  test('an unreadable reply throws and is logged as failed', () async {
    final logs = <DiagnosticRecord>[];
    final suggester = ModelCardCharacterSuggester.routed(
      _Models(_ReplyClient('nothing')),
      logger: DiagnosticLogger(sink: logs.add),
    );
    await expectLater(suggester.suggest(card), throwsFormatException);
    expect(logs.single.fields['failed'], true);
    expect(logs.single.fields['suggested'], 0);
  });
}
