// Model profiles (#1162): the settings Qwen4 35B A3B is sent on story
// requests, and that every other model and provider is sent what it was.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/model_profiles.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const _qwen = 'qwen/qwen4-35b-a3b';
const _otherModel = 'anthropic/claude-haiku-5.5';
const _messages = [
  {'role': 'system', 'content': 'Rules.'},
  {'role': 'user', 'content': 'Player action: look'},
];

typedef _Reply = http.StreamedResponse Function(int request);

/// Plays turns against a fake OpenRouter and keeps each request's body.
class _Game {
  _Game({_Reply? reply, this.model = _qwen}) {
    final client = MockClient.streaming((request, body) async {
      bodies.add(
        jsonDecode(await utf8.decoder.bind(body).join())
            as Map<String, dynamic>,
      );
      return (reply ?? (_) => ok())(bodies.length);
    });
    turns = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: client,
      ),
    );
  }

  final String model;
  final database = MemoryDatabase();
  final bodies = <Map<String, dynamic>>[];
  late final DirectTurnProvider turns;

  static http.StreamedResponse ok([String? text, String? host]) => sseResponse([
    openRouterDelta(text ?? storyReply('The gate creaks.')),
    if (host != null)
      'data: ${jsonEncode({
        'provider': host,
        'choices': [],
        'usage': {'prompt_tokens': 5, 'completion_tokens': 2},
      })}',
    openRouterDone,
  ]);

  Future<void> save(String id, [Map<String, Object?> settings = const {}]) =>
      saveCampaignRows(
        database,
        id,
        campaign: {
          'prompt_settings': {
            'model_settings': {'model': model, ...settings},
          },
        },
      );

  Future<TurnTrace> play(String campaign, String turn) async {
    final trace = TurnTrace('r');
    await turns
        .stream(
          trace,
          campaignId: campaign,
          playerInput: 'I look around.',
          turnId: turn,
        )
        .drain<void>();
    await turns.summariesSettled();
    return trace;
  }
}

void main() {
  test('on OpenRouter, only named models have a profile', () {
    for (final id in [_qwen, '$_qwen:nitro', ' Qwen/Qwen4-35B-A3B ']) {
      expect(
        modelProfileFor(InferenceProvider.openRouter, id),
        same(qwen4Profile),
        reason: id,
      );
    }
    for (final (provider, id) in [
      (InferenceProvider.openRouter, _otherModel),
      (InferenceProvider.openRouter, 'qwen/qwen4-max'),
      (InferenceProvider.openRouter, 'qwen/qwen3.6-35b-a3b'),
      (InferenceProvider.openAi, _qwen),
      (
        const InferenceProvider(
          id: 'custom-local',
          name: 'Local',
          baseUrl: 'http://x/v1',
        ),
        _qwen,
      ),
    ]) {
      expect(
        modelProfileFor(provider, id),
        same(ModelProfile.none),
        reason: '${provider.id} $id',
      );
    }
  });

  test('DeepSeek V4.1 Flash gets a larger limit only to reason (#1239)', () {
    const flash = 'deepseek/deepseek-v4.1-flash';
    for (final id in [
      flash,
      '$flash-1214',
      '$flash:nitro',
      '~deepseek/deepseek-flash-latest',
    ]) {
      expect(
        modelProfileFor(InferenceProvider.openRouter, id),
        same(deepSeekFlashProfile),
        reason: id,
      );
    }
    for (final id in [
      'deepseek/deepseek-v4-flash',
      '$flash-preview',
      '~deepseek/deepseek-v4-flash-latest',
    ]) {
      expect(
        modelProfileFor(InferenceProvider.openRouter, id),
        same(ModelProfile.none),
        reason: id,
      );
    }
    expect(defaultOutputTokensFor('openrouter', flash), 2048);
    expect(defaultOutputTokensFor('openrouter', flash, reasoning: true), 12288);
  });

  test('a story request asks for that limit (#1239, #1478)', () async {
    for (final (reasoning, limit, asked) in [
      (false, 2048, {'enabled': false}),
      (true, 12288, {'effort': 'low'}),
    ]) {
      final game = _Game(model: 'deepseek/deepseek-v4.1-flash');
      await game.save('c1', {'reasoning': reasoning});

      await game.play('c1', 't1');

      expect(game.bodies.first['max_tokens'], limit, reason: '$reasoning');
      expect(game.bodies.first['reasoning'], asked);
      expect(
        (game.bodies.first['response_format'] as Map)['type'],
        'json_schema',
      );
    }
  });

  test('a Claude model that always thinks gets larger limits', () async {
    for (final (provider, id) in [
      (InferenceProvider.openRouter, 'anthropic/claude-opus-5.6'),
      (InferenceProvider.openRouter, 'anthropic/claude-sonnet-5.6:nitro'),
      (InferenceProvider.openRouter, 'anthropic/claude-sonnet-5.5'),
      (InferenceProvider.openRouter, 'anthropic/claude-fable-5.2'),
      (InferenceProvider.openRouter, '~anthropic/claude-opus-latest'),
      (InferenceProvider.anthropic, 'claude-opus-5-6'),
      (InferenceProvider.anthropic, 'claude-opus-5-5'),
    ]) {
      expect(
        modelProfileFor(provider, id),
        same(thinkingClaudeProfile),
        reason: id,
      );
      expect(defaultOutputTokensFor(provider.id, id), 4096, reason: id);
      expect(
        defaultOutputTokensFor(provider.id, id, reasoning: true),
        12288,
        reason: id,
      );
    }
    for (final id in ['claude-haiku-5-5', _qwen]) {
      expect(
        modelProfileFor(InferenceProvider.anthropic, id),
        same(ModelProfile.none),
        reason: id,
      );
    }
    expect(defaultOutputTokensFor('anthropic', null), 2048);

    // The player's own limit still wins.
    for (final (saved, sent) in [(null, 4096), (1000, 1000)]) {
      final game = _Game(model: 'anthropic/claude-opus-5.6');
      await game.save('c1', {'max_output_tokens': ?saved});
      await game.play('c1', 't1');
      expect(game.bodies.first['max_tokens'], sent);
    }
  });

  test('the default output limit is the profile\'s, else the app\'s', () {
    expect(defaultOutputTokensFor('openrouter', _qwen), 4096);
    expect(defaultOutputTokensFor('openrouter', _qwen, reasoning: true), 12288);
    expect(defaultOutputTokensFor('openrouter', _otherModel), 2048);
    // The default model is Qwen4 (#1192).
    expect(defaultOutputTokensFor('openrouter', null), 4096);
    expect(defaultOutputTokensFor('openrouter', ' '), 4096);
    expect(defaultOutputTokensFor('openai', _qwen), 2048);
  });

  group('Google AI Studio (#1164)', () {
    const google = InferenceProvider(
      id: InferenceProvider.googleAiStudioId,
      name: 'Google AI Studio',
      baseUrl: 'https://google.test/v1',
      reasoning: ReasoningControl.googleEffort,
    );

    test("has Qwen4's limits on reasoning", () {
      for (final model in ['gemini-3-flash-preview', 'gemma-4-31b-it']) {
        final profile = modelProfileFor(google, model);
        expect(profile.maxOutputTokens, qwen4Profile.maxOutputTokens);
        expect(
          profile.reasoningMaxOutputTokens,
          qwen4Profile.reasoningMaxOutputTokens,
        );
        expect(profile.lightSummaries, qwen4Profile.lightSummaries);
      }
      expect(
        modelProfileFor(google, 'gemini-3-flash-preview').reasoningEffort,
        qwen4Profile.reasoningEffort,
      );
      // Gemma refuses it.
      expect(modelProfileFor(google, 'gemma-4-31b-it').reasoningEffort, isNull);

      const id = InferenceProvider.googleAiStudioId;
      expect(defaultOutputTokensFor(id, null), 4096);
      expect(defaultOutputTokensFor(id, 'gemma-4-31b-it'), 4096);
      expect(defaultOutputTokensFor(id, null, reasoning: true), 12288);
    });

    test('a story request sends the effort in its own field', () async {
      final bodies = <Map<String, dynamic>>[];
      Future<Map<String, dynamic>> ask(
        String model, {
        required bool light,
      }) async {
        final client = InferenceClient(
          provider: google,
          readKey: () async => 'g',
          httpClient: MockClient.streaming((request, body) async {
            bodies.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return _Game.ok();
          }),
        );
        await client
            .streamStory(
              messages: _messages,
              profile: modelProfileFor(google, model),
              sessionId: 's',
              schema: turnReplySchema(),
              model: model,
              lightReasoning: light,
            )
            .drain<void>();
        return bodies.last;
      }

      final light = await ask('gemini-3-flash-preview', light: true);
      expect(light['reasoning_effort'], 'minimal');
      // Only what Google takes: none of OpenRouter's fields, and no schema.
      for (final field in ['reasoning', 'session_id', 'response_format']) {
        expect(light.keys, isNot(contains(field)));
      }
      final full = await ask('gemini-3-flash-preview', light: false);
      expect(full['reasoning_effort'], 'low');
      expect(full.keys, isNot(contains('reasoning')));
      final gemma = await ask('gemma-4-31b-it', light: false);
      expect(gemma.keys, isNot(contains('reasoning_effort')));
    });
  });

  group('a Qwen4 story turn', () {
    test('sends the schema, session and limits', () async {
      final game = _Game();
      await game.save('c');
      await game.play('c', 't1');

      final body = game.bodies.single;
      expect(body['model'], _qwen);
      expect(body['temperature'], 0.7);
      expect(body['max_tokens'], 4096);
      expect(body['reasoning'], {'enabled': false});
      // Samplers did not help (#1162), and some hosts lack some of them.
      for (final sampler in [
        'top_p',
        'top_k',
        'min_p',
        'presence_penalty',
        'repetition_penalty',
      ]) {
        expect(body.keys, isNot(contains(sampler)));
      }
      final format = body['response_format'] as Map<String, dynamic>;
      expect(format['type'], 'json_schema');
      expect(
        (format['json_schema'] as Map<String, dynamic>)['schema'],
        jsonDecode(jsonEncode(turnReplySchema())),
      );
    });

    test('asks for low effort when the campaign lets it reason', () async {
      final game = _Game();
      await game.save('c', {'reasoning': true});
      await game.play('c', 't1');

      final body = game.bodies.single;
      expect(body['reasoning'], {'effort': 'low'});
      expect(body['temperature'], 0.7);
      expect(body['max_tokens'], 12288);
    });

    test("keeps the player's temperature and output limit", () async {
      final game = _Game();
      await game.save('c', {'temperature': 0.3, 'max_output_tokens': 900});
      await game.play('c', 't1');

      expect(game.bodies.single['temperature'], 0.3);
      expect(game.bodies.single['max_tokens'], 900);
    });

    test('has one random session ID a campaign', () async {
      final game = _Game();
      await game.save('first-campaign');
      await game.save('second-campaign');
      await game.play('first-campaign', 't1');
      await game.play('first-campaign', 't2');
      await game.play('second-campaign', 't3');

      final ids = [for (final body in game.bodies) body['session_id']];
      expect(
        ids[0],
        isA<String>().having(
          (id) => id.length,
          'length',
          inInclusiveRange(12, 256),
        ),
      );
      expect(ids[1], ids[0]);
      expect(ids[2], isNot(ids[0]));
      // Nothing of the campaign's is in it.
      for (final id in ids) {
        expect(id, isNot(contains('campaign')));
      }
    });

    test('still plays where the schema is refused, and drops it', () async {
      final game = _Game(
        reply: (request) => request == 1
            ? http.StreamedResponse(
                Stream.value(utf8.encode('{"error":"response_format"}')),
                400,
              )
            : _Game.ok(),
      );
      await game.save('c');
      final trace = await game.play('c', 't1');
      await game.play('c', 't2');

      expect(trace.savedTurnId, 't1');
      expect(
        [for (final b in game.bodies) b.containsKey('response_format')],
        [true, false, false],
      );
      // Everything else is still sent.
      expect(game.bodies[1]['max_tokens'], 4096);
      expect(game.bodies[1]['session_id'], game.bodies[0]['session_id']);
    });

    test('asks for updates it left out in their own schema', () async {
      final game = _Game(
        reply: (request) => request == 1
            ? _Game.ok('Only prose, no object.', 'DeepInfra')
            : _Game.ok('{"proposals": []}', 'Venice'),
      );
      await game.save('c');
      final trace = await game.play('c', 't1');

      expect(trace.updatesRecovered, isTrue);
      expect(trace.requests, ['story@DeepInfra', 'updates@Venice']);
      final followUp = game.bodies[1];
      expect(
        ((followUp['response_format'] as Map)['json_schema'] as Map)['schema'],
        jsonDecode(jsonEncode(turnReplySchema(updatesOnly: true))),
      );
      expect(followUp['session_id'], game.bodies[0]['session_id']);
    });
  });

  group('a story cut short at an unescaped quote mark', () {
    // The quote mark after the tag ends the narration; blanks follow.
    const cut = '{"narration": "He looks up. {{c1}}"\n \n \n \n';

    Future<(TurnTrace, List<TurnEvent>)> play(_Game game) async {
      await game.save('c');
      final trace = TurnTrace('r');
      final events = await game.turns
          .stream(trace, campaignId: 'c', playerInput: 'Hi.', turnId: 't1')
          .toList();
      return (trace, events);
    }

    test('is discarded and asked for again', () async {
      final game = _Game(
        reply: (request) => request == 1 ? _Game.ok(cut) : _Game.ok(),
      );
      final (trace, events) = await play(game);

      expect(game.bodies, hasLength(2));
      expect(trace.requestFailures, ['story:cut_at_quote']);
      expect(trace.cutOff, isFalse);
      expect(trace.savedTurnId, 't1');
      final restart = events.indexWhere((event) => event is TurnRestart);
      final shown = [
        for (final event in events.skip(restart + 1))
          if (event is TurnNarration) event.text,
      ].join();
      expect(shown, 'The gate creaks.');
    });

    test('every time is kept, as a reply cut off is', () async {
      final game = _Game(reply: (_) => _Game.ok(cut));
      final (trace, _) = await play(game);

      expect(game.bodies, hasLength(1 + DirectTurnProvider.maxCutResends));
      expect(trace.cutOff, isTrue);
      expect(trace.savedTurnId, 't1');
    });

    test('whole on the last try keeps its updates (#1211)', () async {
      // The spoken line is missing, but the object is complete.
      final game = _Game(
        reply: (_) => _Game.ok(
          '{"narration": "He looks up. {{c1}}"\n \n, "proposals": []}',
        ),
      );
      final (trace, _) = await play(game);

      expect(game.bodies, hasLength(1 + DirectTurnProvider.maxCutResends));
      expect(trace.requestFailures, [
        for (var i = 0; i < DirectTurnProvider.maxCutResends; i++)
          'story:cut_at_quote',
      ]);
      expect(trace.cutOff, isFalse);
      expect(trace.savedTurnId, 't1');
    });

    // The quote mark that closes a line ends the narration: no tag is left.
    String blankRun(int blanks) =>
        '{"narration": "{{c1}}\\"Go now."${' ' * blanks}';

    test('with only blanks after it is asked for again', () async {
      final game = _Game(
        // In pieces, as it streams.
        reply: (request) => request == 1
            ? sseResponse([
                openRouterDelta(blankRun(0)),
                for (var i = 0; i < 30; i++) openRouterDelta(' \t\r\n' * 5),
                openRouterDone,
              ])
            : _Game.ok(),
      );
      final (trace, events) = await play(game);

      expect(game.bodies, hasLength(2));
      expect(trace.requestFailures, ['story:blank_run']);
      expect(events.whereType<TurnRestart>(), hasLength(1));
      expect(trace.cutOff, isFalse);
      expect(trace.savedTurnId, 't1');
    });

    test('is not mistaken for a reply with some space in it', () async {
      final game = _Game(
        reply: (_) => _Game.ok(
          '${blankRun(DirectTurnProvider.maxBlanks - 1)}, "proposals": []}',
        ),
      );
      final (trace, _) = await play(game);

      expect(game.bodies, hasLength(1));
      expect(trace.requestFailures, isEmpty);
    });

    test('a story that itself ends on blanks is kept', () async {
      final game = _Game(
        reply: (_) => sseResponse([
          openRouterDelta('{"narration": "He waits.${' ' * 300}'),
          openRouterDelta('Then he goes.", "proposals": []}'),
          openRouterDone,
        ]),
      );
      final (trace, _) = await play(game);

      expect(game.bodies, hasLength(1));
      expect(trace.requestFailures, isEmpty);
    });

    test('is not looked for in another model\'s replies', () async {
      final game = _Game(
        model: 'deepseek/deepseek-v4',
        reply: (_) => _Game.ok(
          '{"narration": "He looks up. {{c1}}",${' ' * 300}"proposals": []}',
        ),
      );
      final (trace, _) = await play(game);

      expect(game.bodies, hasLength(1));
      expect(trace.requestFailures, isEmpty);
    });

    test('is told from a tag that closes a line', () {
      for (final text in [
        'The rope holds. {{c2}}',
        'He nods.\n\n{{?}} ',
        '{{c1}}',
      ]) {
        expect(endsOnOpeningTag(text), isTrue, reason: text);
      }
      for (final text in [
        '{{c1}}"Go."{{c1}}',
        '{{c1}}"Go." {{?}}',
        '{{c1}}“Go.”{{c1}}',
        '{{c1}}"Go."{{/c1}}',
        'She waits.{{/c1}}',
        'The rope holds.',
        '',
      ]) {
        expect(endsOnOpeningTag(text), isFalse, reason: text);
      }
    });
  });

  test('any other model is sent exactly the fields it was', () async {
    final game = _Game(model: 'deepseek/deepseek-v4');
    await game.save('c');
    await game.play('c', 't1');

    final body = game.bodies.single;
    expect(body.keys.toSet(), {
      'model',
      'messages',
      'temperature',
      'max_tokens',
      'stream',
      'reasoning',
      'usage',
    });
    expect(body['temperature'], 0.7);
    expect(body['max_tokens'], 2048);
    expect(body['reasoning'], {'enabled': false});
  });

  test('with no profile, streamStory sends what streamChat does', () async {
    final bodies = <String>[];
    final client = InferenceClient(
      provider: InferenceProvider.openRouter,
      readKey: () async => 'sk-test',
      httpClient: MockClient.streaming((request, body) async {
        bodies.add(await utf8.decoder.bind(body).join());
        return _Game.ok();
      }),
    );
    await client.streamChat(messages: _messages, model: 'm').drain<void>();
    await client
        .streamStory(
          messages: _messages,
          model: 'm',
          profile: ModelProfile.none,
          sessionId: 's',
          schema: turnReplySchema(),
          narrates: true,
        )
        .drain<void>();
    expect(bodies[1], bodies[0]);
  });

  test('a presence penalty goes with story text only', () async {
    final bodies = <Map<String, dynamic>>[];
    final client = InferenceClient(
      provider: InferenceProvider.openRouter,
      readKey: () async => 'sk-test',
      httpClient: MockClient.streaming((request, body) async {
        bodies.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        return _Game.ok();
      }),
    );
    for (final narrates in [true, false]) {
      await client
          .streamStory(
            messages: _messages,
            profile: const ModelProfile(presencePenalty: 0.5),
            sessionId: 's',
            narrates: narrates,
          )
          .drain<void>();
    }
    expect(bodies[0]['presence_penalty'], 0.5);
    expect(bodies[1].keys, isNot(contains('presence_penalty')));
    // Not a host this profile pins.
    expect(bodies[0].keys, isNot(contains('session_id')));
  });

  test('proposals inside the narration make a reply unreadable', () {
    final reply = readTurnReply(
      jsonEncode({
        'narration': 'He waits.\n\n{{proposals": [{"type": "npc_state"}]',
        'proposals': <Object>[],
      }),
    );
    expect(reply.problem, TurnReplyProblem.proposalsInNarration);
    expect(reply.narration, isEmpty);
    // JSON the player typed, quoted back.
    expect(
      readTurnReply(
        jsonEncode({
          'narration': 'You say {"narration": "x", "proposals": []}.',
          'proposals': <Object>[],
        }),
      ).problem,
      isNull,
    );
    expect(
      readTurnReply(
        jsonEncode({
          'narration': '"Your proposals: [three] of them," he read.',
          'proposals': <Object>[],
        }),
      ).problem,
      isNull,
    );
  });

  group('the turn reply schema', () {
    test('puts the narration first and names every proposal type', () {
      final schema = turnReplySchema();
      final properties = schema['properties']! as Map<String, Object?>;
      expect(properties.keys, ['narration', 'proposals']);
      final list = properties['proposals']! as Map<String, Object?>;
      final fields =
          (list['items']! as Map<String, Object?>)['properties']!
              as Map<String, Object?>;
      expect((fields['type']! as Map)['enum'], knownTurnProposalTypes);
      // Any fields: the engine checks them.
      expect(fields['updates'], {'type': 'object'});
      expect(list['maxItems'], maxSchemaProposals);
    });

    test('for updates alone has no narration', () {
      final schema = turnReplySchema(updatesOnly: true);
      expect((schema['properties']! as Map).keys, ['proposals']);
      expect(schema['required'], ['proposals']);
    });
  });

  group('a request log', () {
    test('keeps host names, never other text', () {
      final trace = TurnTrace('r')
        ..recordRequest('story', 'Io Net')
        ..recordRequest('story', null)
        ..recordRequest('story', 'a,b\n"text"');
      expect(trace.requests, ['story@Io Net', 'story@-', 'story@other']);
      expect(TurnTrace.joinedInOrder(const []), isNull);
    });

    test('names what a failed request was for', () async {
      final game = _Game(
        reply: (_) => http.StreamedResponse(const Stream.empty(), 401),
      );
      await game.save('c');
      final trace = TurnTrace('r');
      await expectLater(
        game.turns
            .stream(trace, campaignId: 'c', playerInput: 'Hi.', turnId: 't')
            .drain<void>(),
        throwsA(isA<TurnStreamException>()),
      );
      expect(trace.requests, isEmpty);
      expect(trace.requestFailures, ['story:provider_auth']);
    });
  });
}
