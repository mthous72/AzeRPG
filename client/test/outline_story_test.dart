// An outline request says how the story starts and where it is now (#1041).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turns/campaign_opening.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const id = 'c';

/// A refusal as OpenRouter gives one: plain prose, with nothing to flag it.
const refusal = "I'm sorry, but I can't create this content.";

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
  'scenes_per_act': 1,
  'beats_per_scene': 1,
};

final reply = jsonEncode({
  'acts': [
    {
      'title': 'The Storm Road',
      'purpose': 'Get to the harbour.',
      'scenes': [
        {
          'title': 'The Gate',
          'objective': 'Get past the gate.',
          'director_notes': 'It closes at dusk.',
          'beats': [
            {
              'title': 'Offer',
              'objective': 'Decide whether to trust Edrin.',
              'player_summary': 'Edrin offers a way through.',
              'director_notes': 'Edrin is paid off.',
            },
          ],
        },
      ],
    },
  ],
});

void main() {
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;

  setUp(() async {
    database = MemoryDatabase();
    requests = [];
    await saveCampaignRows(database, id);
  });

  /// The system and user messages of the outline request.
  Future<(String, String)> ask() async {
    await OutlineService(
      database: database,
      mode: ProviderMode.direct,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([openRouterDelta(reply), openRouterDone]);
        }),
      ),
    ).generate(id, parameters);
    final messages = requests.single['messages'] as List;
    return (
      (messages.first as Map)['content'] as String,
      (messages.last as Map)['content'] as String,
    );
  }

  /// The story part's line [label], decoded, or null when it has none.
  String? part(String system, String label) {
    final prefix = '- $label: ';
    final found = system.split('\n').where((line) => line.startsWith(prefix));
    return found.isEmpty
        ? null
        : jsonDecode(found.single.substring(prefix.length)) as String;
  }

  Future<void> npc(Map<String, dynamic> extensions) =>
      database.put('characters', 'npc-$id', {
        'id': 'npc-$id',
        'name': 'Edrin',
        'role': 'npc',
        'description': 'The harbor master.',
        'extensions': {
          'story': {'age': 45},
          ...extensions,
        },
      });

  Future<void> turn(int sequence, String input, String narration) =>
      database.put('turns', 't$sequence', {
        'id': 't$sequence',
        'campaign_id': id,
        'sequence': sequence,
        'player_input': input,
        'narration': narration,
        if (input.isEmpty) openingKey: 'card',
      });

  test('a blank premise sends no Premise line, and the card says how the '
      'story starts', () async {
    await saveCampaignRows(database, id, campaign: {'premise': ''});
    await npc({
      'scenario': '{{char}} finds {{user}} at the gate.',
      'first_mes': '"You are late, {{user}}," {{char}} says.',
    });

    final (system, user) = await ask();

    expect(user, isNot(contains('Premise:')));
    expect(part(system, 'scenario'), 'Edrin finds Ari at the gate.');
    expect(part(system, 'opening'), '"You are late, Ari," Edrin says.');
    expect(system, contains(outlineStoryContinues));
    expect(part(system, 'so far'), isNull);
  });

  test('a long scenario is shortened, not dropped, and given once', () async {
    await npc({'scenario': 'A storm. ${'x' * 5000}'});

    final (system, _) = await ask();

    final scenario = part(system, 'scenario')!;
    expect(scenario, startsWith('A storm. '));
    expect(scenario, endsWith('...'));
    expect(scenario.length, maxOutlineScenarioLength);
    expect('A storm. '.allMatches(system).length, 1);
    expect(system, isNot(contains(outlineStoryContinues)));
  });

  test('fields under unmapped_fields are pruned one by one', () async {
    await npc({
      'unmapped_fields': {
        'scenario': 'The tide is out.',
        'mes_example': 'EXAMPLE ${'x' * 900}',
        'system_prompt': 'SYSTEM',
        'tags': ['harbour'],
      },
    });

    final (system, _) = await ask();

    expect(part(system, 'scenario'), 'The tide is out.');
    expect(system, contains('"tags":["harbour"]'));
    expect(system, isNot(contains('EXAMPLE')));
    expect(system, isNot(contains('SYSTEM')));
  });

  test('the greeting the player picked is the opening', () async {
    await saveCampaignRows(database, id, campaign: {'opening_greeting': 1});
    await npc({
      'first_mes': 'The first greeting.',
      'alternate_greetings': ['The picked greeting.'],
    });

    final (system, _) = await ask();

    expect(part(system, 'opening'), 'The picked greeting.');
    expect(system, isNot(contains('The first greeting.')));
  });

  test(
    'a story in progress gives its opening, summary and latest turns',
    () async {
      await npc({'first_mes': 'The card greeting.'});
      await turn(0, '', 'The narrated opening.');
      for (var n = 1; n <= 5; n++) {
        await turn(n, 'I take step $n.', 'Result $n.');
      }
      await EngineStateStore(database).saveStorySummary(
        id,
        const StoredStorySummary(
          summary: 'Ari reached the gate.',
          throughSequence: 2,
          throughTurnId: 't2',
        ),
      );

      final (system, _) = await ask();

      expect(part(system, 'opening'), 'The narrated opening.');
      expect(system, isNot(contains('The card greeting.')));
      final soFar = part(system, 'so far')!;
      expect(soFar, startsWith('Ari reached the gate.'));
      expect(soFar, contains('Player: I take step 3.\nNarration: Result 3.'));
      expect(soFar, endsWith('Player: I take step 5.\nNarration: Result 5.'));
      expect(soFar, isNot(contains('step 2.')));
    },
  );

  test('a game master story fills {{user}} with another NPC, and a written '
      'premise stands in for the greeting', () async {
    Future<void> story(String premise) => saveCampaignRows(
      database,
      id,
      campaign: {
        'premise': premise,
        'story_kind': StoryKind.gameMaster,
        'user_character_id': null,
        'additional_npc_ids': ['npc-bram'],
        'opening_greeting': 0,
      },
    );
    await story('');
    await database.put('characters', 'npc-bram', {
      'id': 'npc-bram',
      'name': 'Bram',
      'role': 'npc',
      'description': 'A smuggler.',
    });
    await npc({
      'scenario': '{{char}} owes {{user}}.',
      'first_mes': '{{char}} waits for {{user}}.',
    });

    final (system, _) = await ask();

    expect(part(system, 'scenario'), 'Edrin owes Bram.');
    expect(part(system, 'opening'), 'Edrin waits for Bram.');

    requests.clear();
    await story('A debt comes due.');
    final (written, user) = await ask();

    expect(user, contains('Premise: A debt comes due.'));
    expect(part(written, 'opening'), isNull);
  });

  test('story tone and world rules are given', () async {
    await saveCampaignRows(
      database,
      id,
      campaign: {
        'prompt_settings': {
          'story_tone': 'Grim and slow.',
          'world_rules': 'Iron burns the fae.',
        },
      },
    );

    final (system, _) = await ask();

    expect(part(system, 'story and tone'), 'Grim and slow.');
    expect(part(system, 'world rules'), 'Iron burns the fae.');
  });

  test('the newest turn keeps its end when it is too long', () {
    final text = outlineSoFarText(
      turns: [
        (input: 'I wait.', narration: 'Old.'),
        (input: 'I run.', narration: '${'y' * 9000} The bridge falls.'),
      ],
    );

    expect(text.length, lessThanOrEqualTo(maxOutlineSoFarLength));
    expect(text, startsWith('Player: I wait.\nNarration: Old.'));
    expect(text, contains('Player: I run.\nNarration: ...y'));
    expect(text, endsWith('The bridge falls.'));
  });

  test('every turn a summary leaves out is given, long ones shortened', () {
    // The most there are before a summary takes some: 8 kept and 9 more.
    final text = outlineSoFarText(
      summary: 'S' * 3000,
      turns: [
        for (var n = 1; n <= 17; n++)
          (input: 'Step $n. ${'i' * 400}', narration: '${'y' * 3000} End $n.'),
      ],
    );

    expect(text.length, lessThanOrEqualTo(maxOutlineSoFarLength));
    for (var n = 1; n <= 17; n++) {
      expect(text, contains('Player: Step $n. '));
      expect(text, contains('End $n.'));
    }
  });

  test('past the shortest length the oldest turns are left out', () {
    final text = outlineSoFarText(
      turns: [
        for (var n = 1; n <= 100; n++)
          (input: 'Step $n.', narration: '${'y' * 500} End $n.'),
      ],
    );

    expect(text.length, lessThanOrEqualTo(maxOutlineSoFarLength));
    expect(text, isNot(contains('Step 1.')));
    expect(text, contains('End 100.'));
  });

  Future<OutlineDraft> outline(_Models models, {int acts = 1}) =>
      OutlineService(
        database: database,
        mode: ProviderMode.direct,
        models: models,
        explicitModeAllowed: true,
      ).generate(id, {...parameters, 'act_count': acts});

  Matcher refused(String words) => throwsA(
    isA<OutlineException>()
        .having((e) => e.code, 'code', ChatClient.refusedCode)
        .having((e) => e.message, 'message', contains(words)),
  );

  Future<void> explicit() => saveCampaignRows(
    database,
    id,
    campaign: {
      'content_limits': {'explicit_mode': true},
    },
  );

  test('a refused outline is asked for on the fallback for refusals', () async {
    await explicit();
    final models = _Models(first: 'refused', second: reply);

    await outline(models, acts: 2);

    // The model that refused is not asked for the second act.
    expect(models.asked, ['first/model', 'second/model', 'second/model']);
  });

  test('with no fallback, or one that also refuses, it says so', () async {
    await explicit();
    await expectLater(
      outline(_Models(first: 'refused')),
      refused('or a fallback for refusals'),
    );
    final both = _Models(first: 'refused', second: 'refused');
    await expectLater(outline(both), refused('declined this outline too'));
    expect(both.asked, ['first/model', 'second/model']);
  });

  test(
    'outside Explicit mode, prose is only a reply that cannot be read',
    () async {
      final models = _Models(first: 'refused', second: reply);

      await expectLater(
        outline(models),
        throwsA(
          isA<OutlineException>().having(
            (e) => e.code,
            'code',
            outlineInvalidReply,
          ),
        ),
      );
      expect(models.asked, ['first/model']);
    },
  );
}

/// The outline's model and the fallback for refusals, each with a client
/// that answers [_Models.answers] and counts its requests.
class _Models implements TaskModels {
  _Models({required this.first, this.second});

  final String first;
  final String? second;
  final asked = <String>[];

  TaskModel _task(String model, String answer) => TaskModel(
    client: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        await body.toBytes();
        asked.add(model);
        return sseResponse([
          openRouterDelta(answer == 'refused' ? refusal : answer),
          openRouterDone,
        ]);
      }),
      model: model,
    ),
    defaultModel: model,
    model: model,
  );

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      _task('first/model', first);

  @override
  Future<TaskModel> forDefaults(ModelTask task) => forCampaign(id, task);

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async {
    final answer = second;
    return answer == null
        ? TurnBackup.none
        : TurnBackup(
            BackupState.ready,
            providerId: 'openrouter',
            providerName: 'OpenRouter',
            task: _task('second/model', answer),
          );
  }
}
