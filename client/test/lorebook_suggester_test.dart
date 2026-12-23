// The request that sorts a card's lorebook into places (#356), lore (#474)
// and entries to skip. No
// real model is asked: the client and the model router are fakes.
import 'package:azerpg_client/engine/engine.dart' show withAdultsOnlyRule;
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/characters/lorebook_suggester.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:flutter_test/flutter_test.dart';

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

final _entries = readLorebook({
  'entries': [
    {
      'name': 'Ashford Market',
      'keys': ['market', 'Ashford Square'],
      'content': 'Stalls\nunder   awnings.',
    },
    {'name': 'Captain Ilsa Brand', 'content': 'x' * 400},
    {'name': 'The Drowned Chapel', 'content': 'Half sunk.'},
  ],
}).reviewable;

const _reply =
    '{"entries": [{"index": 0, "choice": "place"}, '
    '{"index": 1, "choice": "lore"}, {"index": 2, "choice": "place"}]}';

void main() {
  test('asks the default character model without a campaign', () async {
    final client = _ReplyClient(_reply);
    final models = _Models(client);
    final logs = <DiagnosticRecord>[];

    final choices = await ModelLorebookSuggester.routed(
      models,
      logger: DiagnosticLogger(sink: logs.add),
    ).suggest(_entries, characterName: 'Wren');

    expect(models.asked, ['defaults:characters']);
    expect(client.requests.single.model, 'test/default');
    expect(
      client.requests.single.system,
      withAdultsOnlyRule(lorebookSuggestInstructions),
    );
    expect(choices, {
      0: LorebookChoice.place,
      1: LorebookChoice.lore,
      2: LorebookChoice.place,
    });
    final event = logs.single.fields;
    expect(event['event'], 'lorebook_places_suggested');
    expect(event['entries'], 3);
    expect(event['places'], 2);
    expect(event['lore'], 1);
    expect(event['failed'], false);
    // Counts and a flag only: no entry text.
    expect(event.keys.toSet(), {
      'level',
      'logger',
      'event',
      'entries',
      'places',
      'lore',
      'characters',
      'failed',
    });
    expect(event['characters'], 0);
  });

  group('characters (#785)', () {
    const reply =
        '{"entries": [{"index": 0, "choice": "place"}, '
        '{"index": 1, "choice": "character"}, {"index": 2, "choice": "lore"}]}';

    test('with characters, a character choice is kept and counted', () async {
      final client = _ReplyClient(reply);
      final logs = <DiagnosticRecord>[];
      final choices = await ModelLorebookSuggester.routed(
        _Models(client),
        logger: DiagnosticLogger(sink: logs.add),
      ).suggest(_entries, characterName: 'Wren', characters: true);

      expect(
        client.requests.single.system,
        withAdultsOnlyRule(lorebookSuggestInstructionsWithCharacters),
      );
      expect(choices, {
        0: LorebookChoice.place,
        1: LorebookChoice.character,
        2: LorebookChoice.lore,
      });
      expect(logs.single.fields['characters'], 1);
      expect(logs.single.fields['lore'], 1);
    });

    test('without characters, a character choice is lore', () async {
      final client = _ReplyClient(reply);
      final choices = await ModelLorebookSuggester.routed(_Models(client))
          .suggest(_entries, characterName: 'Wren');

      expect(
        client.requests.single.system,
        withAdultsOnlyRule(lorebookSuggestInstructions),
      );
      expect(choices[1], LorebookChoice.lore);
      expect(
        parseLorebookSuggestions(reply, {0, 1, 2}, characters: true)[1],
        LorebookChoice.character,
      );
      expect(
        parseLorebookSuggestions(reply, {0, 1, 2})[1],
        LorebookChoice.lore,
      );
    });

    test('the instructions with characters name all four choices', () {
      for (final word in [
        '"place"',
        '"lore"',
        '"character"',
        '"skip"',
        'named person',
      ]) {
        expect(lorebookSuggestInstructionsWithCharacters, contains(word));
      }
      expect(lorebookSuggestInstructions, isNot(contains('"character"')));
    });
  });

  test('the instructions name all three choices', () {
    for (final word in ['"place"', '"lore"', '"skip"', 'Lore is', 'Skip']) {
      expect(lorebookSuggestInstructions, contains(word));
    }
  });

  test("asks the campaign's character model with a campaign", () async {
    final models = _Models(_ReplyClient(_reply));
    await ModelLorebookSuggester.routed(
      models,
      campaignId: 'c1',
    ).suggest(_entries, characterName: 'Wren');
    expect(models.asked, ['campaign:c1:characters']);
  });

  test('an unreadable reply throws and is logged as failed', () async {
    final logs = <DiagnosticRecord>[];
    final suggester = ModelLorebookSuggester.routed(
      _Models(_ReplyClient('No JSON here.')),
      logger: DiagnosticLogger(sink: logs.add),
    );
    await expectLater(
      suggester.suggest(_entries, characterName: 'Wren'),
      throwsFormatException,
    );
    expect(logs.single.fields['failed'], true);
    expect(logs.single.fields['places'], 0);
    expect(logs.single.fields['lore'], 0);
  });

  test('the message flattens each entry and cuts its content', () {
    final message = lorebookSuggestMessage(_entries, 'Wren\nHalloway');
    final lines = message.split('\n');
    expect(lines[0], 'Character: Wren Halloway');
    expect(
      lines[2],
      '0. Ashford Market (keywords: market, Ashford Square): Stalls under awnings.',
    );
    expect(
      lines[3],
      '1. Captain Ilsa Brand: ${'x' * (maxSuggestContentLength - 3)}...',
    );
    expect(lines[4], '2. The Drowned Chapel: Half sunk.');
    expect(lines, hasLength(5));
  });

  group('parseLorebookSuggestions', () {
    const indexes = {0, 1, 2};

    test('reads a fenced reply with text around it', () {
      expect(
        parseLorebookSuggestions(
          'Here you go:\n```json\n$_reply\n```\nDone.',
          indexes,
        ),
        {
          0: LorebookChoice.place,
          1: LorebookChoice.lore,
          2: LorebookChoice.place,
        },
      );
    });

    test('ignores unknown indexes; missing and unknown choices are lore', () {
      expect(
        parseLorebookSuggestions(
          '{"entries": [{"index": 9, "choice": "place"}, '
          '{"index": "1", "choice": "skip"}, '
          '{"index": 2, "choice": "note"}, "junk", '
          '{"choice": "place"}]}',
          indexes,
        ),
        {
          0: LorebookChoice.lore,
          1: LorebookChoice.skip,
          2: LorebookChoice.lore,
        },
      );
    });

    test('a reply without an object throws', () {
      expect(
        () => parseLorebookSuggestions('[1, 2]', indexes),
        throwsFormatException,
      );
      expect(
        () => parseLorebookSuggestions('nothing', indexes),
        throwsFormatException,
      );
    });
  });
}
