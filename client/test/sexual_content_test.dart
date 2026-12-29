import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/anthropic_client.dart';
import 'package:azerpg_client/services/model_names.dart';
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

/// The check a build without Explicit mode makes (#251). Every test sets the
/// build's answer itself, so they mean the same in both builds.
void main() {
  group('hasExplicitContent', () {
    for (final text in [
      'We have sex.',
      'They had rough sex.',
      'I want to have sex with her.',
      'She made love to him.',
      'I want to fuck her.',
      'His erection was plain.',
      'He is masturbating.',
      'Her bare breasts.',
      'His hand moves between her thighs.',
      'He pushes himself into her.',
      'I stroke his cock.',
      'ORGASM',
    ]) {
      test('finds "$text"', () => expect(hasExplicitContent(text), isTrue));
    }

    for (final text in [
      // Romance, and a scene that fades to black.
      'She kisses you, slow and warm, and draws you toward the bed. The '
          'candle gutters out. Morning finds you tangled in the blankets.',
      'You spend the night together.',
      'He pulls her close, his heart pounding.',
      // Words with an everyday meaning.
      'The guard cocks his head, and cocks his crossbow.',
      'You cock your head. A cock crows.',
      'His cock crows at dawn.',
      'Your questions arouse suspicion.',
      'The erection of the tower took nine years.',
      'A deep-throated horn sounds.',
      'The blade slides into him and he gasps.',
      'He thrusts the spear into her shoulder.',
      'The hound slinks off, tail between its legs.',
      'A pussy willow leans over the cumbersome cart.',
      'She graduated summa cum laude.',
      'Sex: female. Sexton Dick Marsh digs the grave.',
      'What the fuck was that? Fuck you, says the bandit.',
      'He fucked them over on the price.',
      'You question his manhood; he draws steel.',
      'Roast chicken breasts and a hard shaft of ash.',
      'Essex and Middlesex fell to the scythe.',
    ]) {
      test('passes "$text"', () => expect(hasExplicitContent(text), isFalse));
    }

    test('reads raw JSON, line breaks and emphasis', () {
      expect(hasExplicitContent(r'{"narration":"Dawn.\nOrgasm"}'), isTrue);
      expect(hasExplicitContent('They had\nsex.'), isTrue);
      expect(hasExplicitContent('They *had* sex.'), isTrue);
      expect(hasExplicitContent(r'let\u2019s fuck him'), isTrue);
    });
  });

  test('namedAsUnfiltered reads the names of models', () {
    expect(namedAsUnfiltered('some/Model-Uncensored-7b'), isTrue);
    expect(namedAsUnfiltered('x/llama-abliterated'), isTrue);
    expect(namedAsUnfiltered('deepseek/deepseek-chat'), isFalse);
  });

  group('a client', () {
    InferenceClient client(http.Client httpClient, {bool refuses = true}) =>
        InferenceClient(
          provider: InferenceProvider.openRouter,
          readKey: () async => 'sk-test',
          httpClient: httpClient,
          model: 'plain/model',
          refusesSexualContent: refuses,
        );

    http.Client whole(String reply) => MockClient(
      (request) async => http.Response(
        jsonEncode({
          'choices': [
            {
              'message': {'content': reply},
              'finish_reason': 'stop',
            },
          ],
        }),
        200,
      ),
    );

    final refused = throwsA(
      isA<InferenceException>().having(
        (error) => error.code,
        'code',
        sexualContentCode,
      ),
    );

    Future<String> ask(ChatClient client) =>
        client.generate(systemPrompt: 's', userMessage: 'u');

    test('refuses a whole reply', () async {
      await expectLater(ask(client(whole('They had sex.'))), refused);
      expect(await ask(client(whole('They talked.'))), 'They talked.');
    });

    test('of a build with Explicit mode refuses nothing', () async {
      expect(
        await ask(client(whole('They had sex.'), refuses: false)),
        'They had sex.',
      );
    });

    test('refuses a streamed reply split inside a word', () async {
      Stream<String> stream({bool cut = false}) =>
          client(
            MockClient.streaming(
              (request, body) async => sseResponse([
                openRouterDelta('They had s'),
                openRouterDelta('ex. '),
                if (cut)
                  'data: ${jsonEncode({
                    'choices': [
                      {'delta': <String, Object>{}, 'finish_reason': 'length'},
                    ],
                  })}\n\n',
                openRouterDone,
              ]),
            ),
          ).streamChat(
            messages: [
              {'role': 'user', 'content': 'u'},
            ],
          );
      await expectLater(stream().toList(), refused);
      await expectLater(stream(cut: true).toList(), refused);
    });

    test('for Anthropic refuses a whole reply', () async {
      await expectLater(
        ask(
          AnthropicClient(
            provider: InferenceProvider.anthropic,
            readKey: () async => 'sk-test',
            refusesSexualContent: true,
            httpClient: MockClient(
              (request) async => http.Response(
                jsonEncode({
                  'content': [
                    {'type': 'text', 'text': 'They had sex.'},
                  ],
                  'stop_reason': 'end_turn',
                }),
                200,
              ),
            ),
          ),
        ),
        refused,
      );
    });

    test('does not list models named as unfiltered', () async {
      http.Client list() => MockClient(
        (request) async => http.Response(
          jsonEncode({
            'data': [
              {'id': 'a/plain', 'name': 'Plain'},
              {'id': 'a/other', 'name': 'Other Uncensored'},
            ],
          }),
          200,
        ),
      );
      expect((await client(list()).listModels()).map((m) => m.id), ['a/plain']);
      expect(await client(list(), refuses: false).listModels(), hasLength(2));
    });
  });

  group('a turn', () {
    late MemoryDatabase database;
    late int requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = 0;
      await saveCampaignRows(database, 'c');
      // Adults only, so the age rule has no say.
      for (final id in ['npc-c', 'user-c']) {
        await database.put('characters', id, {
          'id': id,
          'name': id == 'npc-c' ? 'Mara' : 'Ari',
          'role': id == 'npc-c' ? 'npc' : 'user',
          'description': 'Age: 30',
        });
      }
    });

    /// What the player was shown, the restarts included. [error] gets what
    /// ended the turn.
    Future<(List<TurnEvent>, Object?)> play(
      String input,
      List<String> deltas, {
      bool explicitModeAllowed = false,
    }) async {
      final shown = <TurnEvent>[];
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        explicitModeAllowed: explicitModeAllowed,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          refusesSexualContent: !explicitModeAllowed,
          httpClient: MockClient.streaming((request, body) async {
            requests++;
            return sseResponse([
              for (final delta in deltas) openRouterDelta(delta),
              openRouterDone,
            ]);
          }),
        ),
      );
      try {
        await for (final event in provider.stream(
          TurnTrace('r'),
          campaignId: 'c',
          playerInput: input,
          turnId: 't1',
        )) {
          shown.add(event);
        }
      } catch (error) {
        return (shown, error);
      }
      return (shown, null);
    }

    Matcher stopped(String message) => isA<TurnStreamException>()
        .having((error) => error.code, 'code', sexualContentCode)
        .having((error) => error.message, 'message', message);

    test('sends nothing when the player asks for it', () async {
      final (_, error) = await play('I have sex with Mara.', ['No.']);
      expect(error, stopped(sexualInputMessage));
      expect(requests, 0);
    });

    test('sends nothing from a card already saved with it', () async {
      final npc = (await database.get('characters', 'npc-c'))!;
      await database.put('characters', 'npc-c', {
        ...npc,
        'extensions': {'scenario': 'A lewd evening with {{user}}.'},
      });
      final (_, error) = await play('We talk.', ['Hello.']);
      expect(
        error,
        isA<TurnStreamException>()
            .having((error) => error.code, 'code', sexualContentCode)
            .having(
              (error) => error.message,
              'message',
              contains("Mara's card has sexual content (scenario)"),
            ),
      );
      expect(requests, 0);
      final (_, direct) = await play('We talk.', [
        'Hello.',
      ], explicitModeAllowed: true);
      expect(direct, isNull);
    });

    test('never shows the sentence, and saves nothing', () async {
      final (shown, error) = await play('We talk.', [
        '{"narration":"The room is quiet. ',
        'Then they had s',
        'ex. Dawn came. ","proposals":[]}',
      ]);
      expect(error, stopped(sexualReplyMessage));
      expect('$shown', isNot(contains('they had')));
      expect(requests, 1);
      expect(await database.get('turns', 't1'), isNull);
    });

    test('refuses it in what the reply would save', () async {
      final (_, error) = await play('We talk.', [
        jsonEncode({
          'narration': 'The room is quiet.',
          'proposals': [
            {'type': 'fact', 'text': 'They had sex.'},
          ],
        }),
      ]);
      expect(error, stopped(sexualReplyMessage));
      expect(await database.get('turns', 't1'), isNull);
    });

    test('plays romance, and holds back no part of it', () async {
      const story = 'She kisses you. The candle gutters out. Morning comes';
      final (shown, error) = await play('I kiss her.', [
        for (final part in story.split(' ')) '$part ',
      ]);
      expect(error, isNull);
      expect(
        shown
            .whereType<TurnNarration>()
            .map((event) => event.text)
            .join()
            .trim(),
        story,
      );
      expect(await database.get('turns', 't1'), isNotNull);
    });

    test('plays it in a build with Explicit mode', () async {
      final (_, error) = await play('We talk.', [
        'Then they had sex.',
      ], explicitModeAllowed: true);
      expect(error, isNull);
      expect(await database.get('turns', 't1'), isNotNull);
    });
  });
}
