// Direct and offline turns run through the engine on the device (#266):
// the engine's prompt, narration streamed out of a structured reply, and
// NPC state proposals applied in the turn's own transaction.
import 'dart:convert';

import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/campaign_opening.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const campaignId = 'c';
const npcId = 'npc-c';
const userId = 'user-c';

const trustProposal = {
  'type': 'npc_state',
  'updates': {
    'emotions': {'trust': 0.5},
    'goals': ['Keep the gate shut'],
    'memory': {'content': 'Ari asked about the gate.', 'visibility': 'player'},
  },
  'reason': 'Ari was polite.',
};

/// A structured reply, as the output contract asks for it.
String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// [text] cut into chunks of [size] characters.
List<String> pieces(String text, [int size = 7]) => [
  for (var start = 0; start < text.length; start += size)
    text.substring(
      start,
      start + size < text.length ? start + size : text.length,
    ),
];

/// What a played turn gave out.
class Played {
  final narration = <String>[];
  final outcomes = <String>[];
  final usage = <TurnUsage>[];
  final prompts = <TurnPrompt>[];

  /// Every event in order, to check where the prompt came.
  final events = <TurnEvent>[];
  final trace = TurnTrace('r');
}

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late List<Map<String, dynamic>> requests;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    requests = [];
    await saveCampaignRows(database, campaignId);
  });

  /// A direct provider whose model sends each of [replies] in turn, cut
  /// into small chunks. Most replies here are plain prose, so a reply
  /// with no JSON object gets no follow-up request unless [recover] (#694).
  DirectTurnProvider direct(
    List<String> replies, {
    LocalDatabaseApi? on,
    int chunk = 7,
    bool checks = false,
    bool cutOff = false,
    bool recover = false,
    Set<int> failing = const {},
    String? usage,
  }) {
    var next = 0;
    final keyStore = FakeKeyStore(key: 'sk-test');
    return DirectTurnProvider(
      store: on == null ? store : LocalTurnStore(on, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        model: previousDefaultModel,
        keyStore: keyStore,
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          // A request in [failing], by its index, fails with a 500.
          if (failing.contains(requests.length - 1)) {
            return http.StreamedResponse(Stream.value(utf8.encode('{}')), 500);
          }
          final parts = pieces(replies[next++], chunk);
          return sseResponse([
            for (final (index, piece) in parts.indexed)
              // With [cutOff], the provider stops each reply at its
              // output limit, in its last chunk.
              openRouterDelta(
                piece,
                finishReason: cutOff && index == parts.length - 1
                    ? 'length'
                    : null,
              ),
            ?usage,
            openRouterDone,
          ]);
        }),
      ),
      narrativeChecks: checks,
      recoverMissingUpdates: recover,
    );
  }

  Future<Played> play(
    TurnProvider provider,
    String input, {
    String? turnId,
    String campaign = campaignId,
    bool opening = false,
  }) async {
    final played = Played();
    await for (final event in provider.stream(
      played.trace,
      campaignId: campaign,
      playerInput: input,
      turnId: turnId,
      opening: opening,
    )) {
      played.events.add(event);
      switch (event) {
        case TurnNarration(:final text):
          played.narration.add(text);
        case TurnStateOutcome(:final summary):
          played.outcomes.add(summary);
        case final TurnUsage usage:
          played.usage.add(usage);
        case TurnPromptSent(:final prompt):
          played.prompts.add(prompt);
        case TurnActivity():
        case TurnRestart():
          break;
      }
    }
    return played;
  }

  Matcher failsWith(String code) => throwsA(
    isA<TurnStreamException>().having((error) => error.code, 'code', code),
  );

  Map<String, Map<String, dynamic>> table(String name) =>
      database.tables[name] ?? const {};

  List<String> contents() => [
    for (final message in requests.last['messages'] as List<dynamic>)
      messageText(message),
  ];
  group('reasoning and cut-off replies (#481)', () {
    test('asks OpenRouter for light reasoning on every turn request: for the default Claude model, thinking off (#694)', () async {
      await play(
        direct(['{"check": null}', reply('The gate opens.')], checks: true),
        'open the gate',
      );

      expect(requests, hasLength(2));
      for (final request in requests) {
        expect(request['reasoning'], {'enabled': false});
      }
    });

    test("the campaign's reasoning setting sends no reasoning field", () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {'reasoning': true},
          },
        },
      );

      await play(direct([reply('The gate opens.')]), 'open the gate');

      expect(requests.single.containsKey('reasoning'), isFalse);
    });

    test(
      'a reply cut off after the story keeps the story, not the updates',
      () async {
        // The JSON stops inside the proposals, as the limit left it.
        final whole = reply('Edrin nods.', [trustProposal]);
        final cut = whole.substring(0, whole.indexOf('"updates"'));

        final played = await play(
          direct([cut], cutOff: true),
          'ask Edrin',
          turnId: 't1',
        );

        expect(played.narration.join(), 'Edrin nods.');
        expect(played.outcomes, [DirectTurnProvider.cutOffNotice]);
        expect(played.trace.cutOff, isTrue);
        expect(played.trace.savedTurnId, 't1');
        expect(table('turns')['t1']!['narration'], 'Edrin nods.');
        expect(
          await EngineStateStore(database).npcState(campaignId, npcId),
          isNull,
        );
      },
    );

    test('a reply cut off before any story fails the turn', () async {
      await expectLater(
        play(direct(['{"narr'], cutOff: true), 'ask Edrin'),
        failsWith(ChatClient.truncatedCode),
      );
      expect(table('turns'), isEmpty);
    });
  });

  group('replies with no JSON object (#694)', () {
    /// The follow-up's reply, with [trustProposal].
    final updates = jsonEncode({
      'proposals': [trustProposal],
    });

    test(
      'one follow-up recovers the updates; the narration stays as shown',
      () async {
        final played = await play(
          direct(
            ['Edrin nods slowly.', updates],
            recover: true,
            usage: openRouterUsage(promptTokens: 100, cost: 0.001),
          ),
          'ask Edrin',
          turnId: 't1',
        );

        expect(played.narration.join(), 'Edrin nods slowly.');
        // As for a reply that carried them: no notice.
        expect(played.outcomes, ['Applied state updates: 1']);
        expect(played.trace.objectMissing, isTrue);
        expect(played.trace.updatesRecovered, isTrue);
        expect(played.trace.proposalsRead, 1);
        // The saved turn has the narration shown, and the updates applied.
        expect(table('turns')['t1']!['narration'], 'Edrin nods slowly.');
        final state = await EngineStateStore(database)
            .npcState(campaignId, npcId);
        expect(state?.emotions['trust'], 0.5);
        // Both requests are counted as the turn's.
        expect(played.usage, hasLength(2));
      },
    );

    test(
      'the follow-up is the same prompt, the narration, then the ask',
      () async {
        await play(
          direct(['Edrin nods.', updates], recover: true),
          'ask Edrin',
        );

        expect(requests, hasLength(2));
        final story = requests[0]['messages'] as List;
        final followUp = requests[1]['messages'] as List;
        expect(followUp.take(story.length), story);
        expect(followUp.skip(story.length), [
          {'role': 'assistant', 'content': 'Edrin nods.'},
          {'role': 'user', 'content': DirectTurnProvider.recoverUpdatesRequest},
        ]);
        expect(requests[1]['model'], requests[0]['model']);
        expect(requests[1]['max_tokens'], requests[0]['max_tokens']);
        // Light reasoning, whatever the campaign's setting: reasoning is
        // what left the object out.
        expect(requests[1]['reasoning'], {'enabled': false});
      },
    );

    test("the follow-up's narration is never used", () async {
      final played = await play(
        direct([
          'Edrin nods.',
          jsonEncode({
            'narration': 'Something else entirely.',
            'proposals': [trustProposal],
          }),
        ], recover: true),
        'ask Edrin',
        turnId: 't1',
      );

      expect(played.narration.join(), 'Edrin nods.');
      expect(table('turns')['t1']!['narration'], 'Edrin nods.');
      expect(played.trace.updatesRecovered, isTrue);
    });

    test(
      'an unreadable follow-up saves the turn and tells the player',
      () async {
        final played = await play(
          direct(['Edrin nods.', 'Edrin nods again, warmly.'], recover: true),
          'ask Edrin',
          turnId: 't1',
        );

        expect(played.narration.join(), 'Edrin nods.');
        expect(played.outcomes, [DirectTurnProvider.missingUpdatesNotice]);
        expect(played.trace.objectMissing, isTrue);
        expect(played.trace.updatesRecovered, isFalse);
        expect(table('turns')['t1']!['narration'], 'Edrin nods.');
        expect(
          await EngineStateStore(database).npcState(campaignId, npcId),
          isNull,
        );
      },
    );

    test(
      'a failed follow-up is not sent again, and the player is told',
      () async {
        final played = await play(
          direct(['Edrin nods.'], recover: true, failing: {1}),
          'ask Edrin',
          turnId: 't1',
        );

        expect(requests, hasLength(2));
        expect(played.outcomes, [DirectTurnProvider.missingUpdatesNotice]);
        expect(table('turns')['t1']!['narration'], 'Edrin nods.');
      },
    );

    test(
      'a proposal the engine refuses is refused as in a normal reply',
      () async {
        final played = await play(
          direct([
            'Edrin nods.',
            jsonEncode({
              'proposals': [
                {
                  'type': 'npc_state',
                  'updates': {
                    'emotions': {'trust': 7},
                  },
                },
              ],
            }),
          ], recover: true),
          'ask Edrin',
        );

        expect(played.trace.updatesRecovered, isTrue);
        expect(played.trace.npcProposalsRejected, 1);
        expect(
          await EngineStateStore(database).npcState(campaignId, npcId),
          isNull,
        );
      },
    );

    test(
      'without recovery, the player is told and nothing more is sent',
      () async {
        final played = await play(direct(['Edrin nods.']), 'ask Edrin');

        expect(requests, hasLength(1));
        expect(played.outcomes, [DirectTurnProvider.missingUpdatesNotice]);
        expect(played.trace.objectMissing, isTrue);
      },
    );

    test(
      'a reply with its object, even with no proposals, sends no follow-up',
      () async {
        for (final whole in [
          reply('Edrin nods.'),
          'Edrin nods.\n\n{"narration": "Edrin nods.", "proposals": []}',
        ]) {
          requests.clear();
          final played = await play(
            direct([whole], recover: true),
            'ask Edrin',
          );

          expect(requests, hasLength(1), reason: whole);
          expect(played.outcomes, isEmpty, reason: whole);
          expect(played.trace.objectMissing, isFalse, reason: whole);
        }
      },
    );

    test('a cut-off reply gets the cut-off notice only', () async {
      final played = await play(
        direct(['Edrin nods and turns', updates], recover: true, cutOff: true),
        'ask Edrin',
      );

      expect(requests, hasLength(1));
      expect(played.outcomes, [DirectTurnProvider.cutOffNotice]);
      expect(played.trace.objectMissing, isFalse);
    });
  });

  group('session cost', () {
    test('asks OpenRouter for usage and reports it with the model', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'model_settings': {'model': 'test/model'},
          },
        },
      );

      final played = await play(
        direct(
          ['The gate opens.'],
          usage: openRouterUsage(
            promptTokens: 1200,
            completionTokens: 80,
            cost: 0.0042,
          ),
        ),
        'open the gate',
      );

      expect(requests.single['usage'], {'include': true});
      expect(played.usage, [
        const TurnUsage(
          model: 'test/model',
          promptTokens: 1200,
          completionTokens: 80,
          cost: 0.0042,
        ),
      ]);
      expect(played.narration.join(), 'The gate opens.');
    });

    test('reports nothing when OpenRouter sends no usage', () async {
      final played = await play(direct(['The gate opens.']), 'open the gate');

      expect(played.usage, isEmpty);
    });

    test('a replayed turn reports no usage: nothing was requested', () async {
      final provider = direct([
        'The gate opens.',
      ], usage: openRouterUsage(promptTokens: 10, cost: 0.001));
      final first = await play(provider, 'open the gate', turnId: 't1');
      final again = await play(provider, 'open the gate', turnId: 't1');

      expect(first.usage, hasLength(1));
      expect(again.usage, isEmpty);
      expect(requests, hasLength(1));
    });
  });

  group('the prompt a turn sent (#471)', () {
    List<Object?> asJson(TurnPrompt prompt) => jsonDecode(
      jsonEncode([for (final message in prompt.messages) message.toJson()]),
    ) as List<Object?>;
    // The messages a request sent, each its role and its text: the system
    // message's text parts (#532) joined back.
    List<Object?> sent(Object? messages) => [
      for (final message in messages as List)
        {'role': (message as Map)['role'], 'content': messageText(message)},
    ];

    test(
      'a player turn reports its prompt once, before the narration',
      () async {
        final played = await play(
          direct([reply('The gate opens.')]),
          'open the gate',
        );

        expect(played.prompts, hasLength(1));
        final at = played.events.indexWhere((event) => event is TurnPromptSent);
        final narrated = played.events.indexWhere(
          (event) => event is TurnNarration,
        );
        expect(at, lessThan(narrated));
        expect(asJson(played.prompts.single), sent(requests.last['messages']));
        expect(
          played.prompts.single.messages.last.parts,
          containsAllInOrder([
            'Player action: open the gate',
            echoDirective('Ari'),
          ]),
        );
      },
    );

    test('a generated opening reports its prompt', () async {
      final played = await play(
        direct([reply('Rain lashes the quay.')]),
        '',
        turnId: 'o1',
        opening: true,
      );

      expect(played.prompts, hasLength(1));
      expect(
        played.prompts.single.messages.last.content,
        endsWith(
          '${openingInstruction(userName: 'Ari', npcName: 'Edrin')}\n\n${stockNameNote()}',
        ),
      );
      expect(asJson(played.prompts.single), sent(requests.single['messages']));
    });

    test(
      'a rewritten card greeting reports its prompt; a replay none',
      () async {
        await database.put('characters', npcId, {
          'id': npcId,
          'name': 'Edrin',
          'role': 'npc',
          'description': 'The harbor master.',
          'extensions': {'first_mes': 'Hello {{user}}.'},
        });
        // Since #477 the greeting is rewritten by the model: a story prompt.
        final provider = direct([
          reply('Edrin greets Ari.'),
          reply('The gate opens.'),
        ]);

        final greeted = await play(provider, '', turnId: 'o1', opening: true);
        await play(provider, 'open the gate', turnId: 't1');
        final replayed = await play(provider, 'open the gate', turnId: 't1');

        expect(greeted.prompts, hasLength(1));
        expect(
          greeted.prompts.single.messages.last.content,
          contains('Hello Ari.'),
        );
        expect(replayed.trace.replayed, isTrue);
        expect(replayed.prompts, isEmpty);
      },
    );

    test(
      'with checks, the story prompt is reported, not the check request',
      () async {
        final played = await play(
          direct(['{"check": null}', reply('You wait.')], checks: true),
          'wait',
        );

        expect(requests, hasLength(2));
        expect(played.prompts, hasLength(1));
        expect(asJson(played.prompts.single), sent(requests[1]['messages']));
      },
    );
  });

  group('direct prompt', () {
    test('protected layers are system text; the campaign is user text', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'story_tone': 'Grim.',
            'custom_instructions': 'Rhyme everything.',
            'content_boundaries': 'No gore.',
            'model_settings': {
              'model': 'test/model',
              'temperature': 0.2,
              'max_output_tokens': 900,
            },
          },
        },
      );

      await play(direct(['The gate opens.']), 'open the gate');

      // One system message, then one user message (#527).
      final messages = requests.single['messages'] as List<dynamic>;
      expect(
        [for (final message in messages) message['role']],
        ['system', 'user'],
      );
      final system = contents().first;
      expect(system, startsWith('[engine]\n'));
      expect(system, contains(structuredOutputContract));
      expect(system, contains('[sx5]\n${Sx5Framework.builtIn.instructions}'));
      expect(system, contains('[rules]\n$rulesInstructions'));
      // Every turn asks for third-person narration with no closing menu.
      expect(system, contains("Write the narration as the story's narrator."));
      // The safety layer: the boundaries, then the always-on content limits.
      // It ends the fixed text; the engine's per-turn text follows (#532).
      expect(
        system,
        contains(
          '[safety]\nNo gore.\n\n${contentLimitsText(campaignContentLimits(null))}\n\n'
          '[${ContextAssembly.turnHeading}]\n',
        ),
      );
      // A model that is not Anthropic's is sent plain text, with no cache
      // marker (#532).
      expect(messages.first['content'], isA<String>());
      expect(jsonEncode(requests.single), isNot(contains('cache_control')));
      expect(
        jsonEncode(requests.single),
        isNot(contains(ChatMessage.cachedPrefixKey)),
      );
      expect(system, isNot(contains('Rhyme everything.')));
      final context = contents()[1];
      expect(context, contains('[campaign]\nAsh Coast\nA storm is coming.'));
      expect(context, contains('Grim.'));
      expect(context, contains('Rhyme everything.'));
      expect(context, contains('User character: Ari\nA courier.'));
      expect(context, contains('Primary NPC: Edrin\nThe harbor master.'));
      expect(
        contents().last,
        contains(
          '\n\nPlayer action: open the gate\n\nDo not echo the player action.',
        ),
      );
      expect(requests.single['model'], 'test/model');
      expect(requests.single['temperature'], 0.2);
      expect(requests.single['max_tokens'], 900);
    });

    test(
      "a campaign's own copy of a character is what the prompt uses (#515)",
      () async {
        final library = jsonEncode(await database.get('characters', userId));
        final row = (await database.get('campaigns', campaignId))!;
        await database.put('campaigns', campaignId, {
          ...row,
          'character_copies': {
            userId: {
              'id': userId,
              'name': 'Ari the Bold',
              'role': 'user',
              'description': 'A sailor now.',
            },
          },
        });

        await play(direct(['The gate opens.']), 'open the gate');

        final context = contents()[1];
        expect(
          context,
          contains('User character: Ari the Bold\nA sailor now.'),
        );
        expect(context, isNot(contains('A courier.')));
        expect(jsonEncode(await database.get('characters', userId)), library);
      },
    );

    test('unset model settings use the OpenRouter client defaults', () async {
      await play(direct(['The gate opens.']), 'open the gate');

      expect(requests.single['model'], previousDefaultModel);
      expect(requests.single['temperature'], 0.7);
      expect(requests.single['max_tokens'], 2048);
    });

    test('earlier turns come between the context and the action (#527)', () async {
      final provider = direct(['The quay is empty.', 'The gate opens.']);
      await play(provider, 'look around');
      await play(provider, 'open the gate');

      final sent = contents();
      expect(sent, hasLength(2));
      final user = sent.last;
      final earlier = user.indexOf('\n\n[Recent turns]\n');
      expect(earlier, greaterThan(user.indexOf('[campaign]\n')));
      expect(user.substring(earlier), contains('look around'));
      expect(user.substring(earlier), contains('The quay is empty.'));
      expect(
        user,
        contains(
          '\n\nPlayer action: open the gate\n\nDo not echo the player action.',
        ),
      );
    });

    test(
      'a stored story summary comes first in the story so far (#475)',
      () async {
        final provider = direct([
          'The quay is empty.',
          'The gate opens.',
          'Rain.',
        ]);
        await play(provider, 'look around');
        final first = table('turns').values.single;
        Future<void> summarize(String turnId) => database.applyChanges(
          LocalChanges(
            rows: [
              EngineStateStore.storySummaryRow(
                campaignId,
                StoredStorySummary(
                  summary: 'Ari reached the quay.',
                  throughSequence: 1,
                  throughTurnId: turnId,
                ),
              ),
            ],
          ),
        );

        // A summary whose turn is gone is not used.
        await summarize('gone');
        await play(provider, 'open the gate');
        expect(contents()[1], contains('\n\n[Recent turns]\n'));
        expect(contents()[1], isNot(contains('[Story so far]')));

        await summarize(first['id'] as String);
        await play(provider, 'walk in');
        expect(
          contents()[1],
          contains(
            '\n\n[Story so far]\n${storySummaryLabel(1)}\n'
            'Ari reached the quay.\n\n[Recent turns]',
          ),
        );
      },
    );

    OutlineDraft draft() => const DeterministicOutlineProvider().build(
      OutlineRequest.validate({
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'campaign_id': campaignId,
        'act_count': 1,
      }),
    );

    test(
      'the approved outline\'s scene and beat are part of the context',
      () async {
        final accepted = startOutline(
          draft(),
          source: 'review',
          reason: 'Good.',
        ).copyWith({'review_status': OutlineReviewStatus.accepted});
        await EngineStateStore(database).saveOutline(accepted);
        final position = outlinePosition(accepted)!;

        await play(direct(['The gate opens.']), 'open the gate');

        expect(position.beat.status, BeatStatus.active);
        expect(
          contents()[1],
          contains(
            '[scene]\n'
            'Scene: ${position.scene.title}\n'
            'Objective: ${position.scene.objective}\n'
            'Beat: ${position.beat.title}\n'
            'Objective: ${position.beat.objective}',
          ),
        );
      },
    );

    test(
      'an outline the player has not accepted does not steer the turn',
      () async {
        final state = EngineStateStore(database);
        await state.saveOutline(draft());

        await play(direct(['The gate opens.']), 'open the gate');
        expect(contents()[1], isNot(contains('Objective:')));

        await state.saveOutline(
          draft().copyWith({'review_status': OutlineReviewStatus.rejected}),
        );
        await play(direct(['The gate opens.']), 'open the gate');
        expect(contents()[1], isNot(contains('Objective:')));
      },
    );

    test('a newer draft does not replace the approved outline', () async {
      final state = EngineStateStore(database);
      final first = draft();
      final accepted = first.copyWith({
        'review_status': OutlineReviewStatus.accepted,
        'scenes': [
          for (final scene in first.scenes)
            {...scene.json, 'title': 'Approved ${scene.title}'},
        ],
      });
      await state.saveOutline(accepted);
      await state.saveOutline(
        draft().copyWith({'version': 2, 'previous_version': 1}),
      );

      await play(direct(['The gate opens.']), 'open the gate');

      expect(contents()[1], contains('Scene: Approved '));
    });

    test('a campaign without an outline has no scene or beat', () async {
      await play(direct(['The gate opens.']), 'open the gate');

      expect(contents()[1], isNot(contains('Objective:')));
    });
  });

  group('direct reply', () {
    test('only the narration of a structured reply is streamed', () async {
      final played = await play(
        direct([
          reply('Edrin nods.\n"The gate stays shut."', [trustProposal]),
        ]),
        'ask Edrin',
        turnId: 't1',
      );

      expect(played.narration.length, greaterThan(1));
      expect(played.narration.join(), 'Edrin nods.\n"The gate stays shut."');
      expect(
        table('turns')['t1']!['narration'],
        'Edrin nods.\n"The gate stays shut."',
      );
      expect(played.trace.savedTurnId, 't1');
    });

    test('a relationship turn does not list the NPC changes (#479)', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'campaign_type': 'relationship'},
      );

      final played = await play(
        direct([
          reply('Edrin nods.', [trustProposal]),
        ]),
        'ask Edrin',
        turnId: 't1',
      );

      expect(played.outcomes, isEmpty);
      // The change is still made: the NPC state page shows it.
      final state = await EngineStateStore(database)
          .npcState(campaignId, npcId);
      expect(state!.emotions, {'trust': 0.5});
    });

    test('proposals are applied and saved with the turn', () async {
      final played = await play(
        direct([
          reply('Edrin nods.', [trustProposal]),
        ]),
        'ask Edrin',
        turnId: 't1',
      );

      expect(played.outcomes, ['Applied state updates: 1']);
      final state = await EngineStateStore(database)
          .npcState(campaignId, npcId);
      expect(state!.emotions, {'trust': 0.5});
      expect(state.goals, ['Keep the gate shut']);
      // The memory is stored once, as a campaign fact the NPC owns (#600),
      // not in its state.
      expect(state.memories, isEmpty);
      expect(state.updateHistory.single.updates.containsKey('memory'), isFalse);
      final facts = await EngineStateStore(database).campaignFacts(campaignId);
      final fact = facts.single;
      expect(fact.ownerId, npcId);
      expect(fact.kind, FactKind.memory);
      expect(fact.visibility, 'player');
      expect((fact.record as Memory).content, 'Ari asked about the gate.');
      expect(fact.record.json['source_turn_id'], 't1');
      final turn = table('turns')['t1']!;
      final proposed = turn['proposed_updates'] as List<dynamic>;
      expect(proposed.single['type'], 'npc_state');
      expect(turn['applied_update_ids'], [proposed.single['id']]);
      expect(turn['created_at'], isA<String>());
      // The turn's restore point keeps the state as it is after the turn.
      final kept =
          table('snapshots')['snapshot-t1']!['state'] as Map<String, dynamic>;
      expect(jsonEncode(kept), contains('Keep the gate shut'));
    });

    test(
      'the next prompt carries what the player may know of the state',
      () async {
        final provider = direct([
          reply('Edrin nods.', [trustProposal]),
          reply('Edrin waits.'),
        ]);
        await play(provider, 'ask Edrin');
        final second = await play(provider, 'wait');

        expect(contents()[1], contains('NPC public goals: Keep the gate shut'));
        // The memory is one of the known facts, listed once, and the
        // character layer has no memory section of its own (#600).
        final prompt = contents()[1];
        expect(prompt, contains('Known memories:'));
        expect(prompt, isNot(contains('NPC memories')));
        expect(
          'Ari asked about the gate.'.allMatches(prompt),
          hasLength(1),
          reason: 'the memory is sent once',
        );
        expect(second.outcomes, isEmpty);
        // A turn that changes nothing leaves the state as it was.
        final state = await EngineStateStore(database)
            .npcState(campaignId, npcId);
        expect(state!.emotions, {'trust': 0.5});
      },
    );

    test('a reply with no proposals saves no NPC state', () async {
      final played = await play(
        direct([reply('The quay is empty.')]),
        'look',
        turnId: 't1',
      );

      expect(played.narration.join(), 'The quay is empty.');
      expect(played.outcomes, isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);
      expect(table('turns')['t1']!['proposed_updates'], isEmpty);
    });

    test('a plain-text reply is the narration', () async {
      final played = await play(
        direct(['The quay is empty.'], chunk: 100),
        'look',
        turnId: 't1',
      );

      expect(played.narration.join(), 'The quay is empty.');
      expect(table('turns')['t1']!['narration'], 'The quay is empty.');
    });

    test(
      'an NPC update the engine refuses is dropped and the turn is saved',
      () async {
        // A score outside -1 to 1 is refused whole, never clamped (#519).
        final refused = {
          'type': 'npc_state',
          'updates': {
            'emotions': {'trust': 5},
          },
          'reason': 'Too much.',
        };

        final played = await play(
          direct([
            reply('Edrin nods.', [trustProposal, refused]),
          ]),
          'ask Edrin',
          turnId: 't1',
        );

        expect(played.narration.join(), 'Edrin nods.');
        expect(played.outcomes, ['Applied state updates: 1']);
        expect(played.trace.npcProposalsRejected, 1);
        expect(played.trace.proposalEnvelopesRejected, 0);
        final turn = table('turns')['t1']!;
        expect(turn['narration'], 'Edrin nods.');
        final proposed = turn['proposed_updates'] as List<dynamic>;
        expect(proposed, hasLength(2), reason: 'both are kept as proposed');
        // Only the good update is applied, and only it is in the history.
        final goodId = proposed.first['id'];
        expect(turn['applied_update_ids'], [goodId]);
        final state = await EngineStateStore(database)
            .npcState(campaignId, npcId);
        expect(state!.emotions, {'trust': 0.5});
        expect([for (final update in state.updateHistory) update.id], [goodId]);
        expect(table('snapshots'), contains('snapshot-t1'));
      },
    );

    test(
      'an NPC update holding NaN is dropped and the turn is saved (#605)',
      () async {
        // "nan" reads as a number that JSON cannot store, so the engine
        // refuses the update rather than fail the turn when it is saved.
        final nan = {
          'type': 'npc_state',
          'updates': {
            'emotions': {'fear': 'nan'},
          },
          'reason': 'Not a number.',
        };

        final played = await play(
          direct([
            reply('Edrin nods.', [trustProposal, nan]),
          ]),
          'ask Edrin',
          turnId: 't1',
        );

        expect(played.narration.join(), 'Edrin nods.');
        expect(played.trace.npcProposalsRejected, 1);
        final turn = table('turns')['t1']!;
        expect(turn['narration'], 'Edrin nods.');
        final proposed = turn['proposed_updates'] as List<dynamic>;
        expect(turn['applied_update_ids'], [proposed.first['id']]);
        final state = await EngineStateStore(database)
            .npcState(campaignId, npcId);
        expect(state!.emotions, {'trust': 0.5});
      },
    );

    test(
      'an NPC update with an unknown field is dropped and the turn is saved',
      () async {
        final played = await play(
          direct([
            reply('Edrin frowns.', [
              {
                'type': 'npc_state',
                'updates': {'mood': 'grim'},
              },
            ]),
          ]),
          'ask Edrin',
          turnId: 't1',
        );

        expect(played.outcomes, isEmpty);
        expect(played.trace.npcProposalsRejected, 1);
        final turn = table('turns')['t1']!;
        expect(turn['narration'], 'Edrin frowns.');
        expect(turn['applied_update_ids'], isEmpty);
        // Nothing was applied, so no NPC state is saved.
        expect(table(EngineTables.npcStates), isEmpty);
      },
    );

    test('a proposal with a reason that is too long is dropped', () async {
      // The envelope allows a reason of up to 1,000 characters.
      final tooLong = {...trustProposal, 'reason': 'x' * 2000};

      final played = await play(
        direct([
          reply('Edrin nods.', [tooLong, trustProposal]),
        ]),
        'ask Edrin',
        turnId: 't1',
      );

      expect(played.trace.proposalEnvelopesRejected, 1);
      expect(played.trace.npcProposalsRejected, 0);
      final turn = table('turns')['t1']!;
      final proposed = turn['proposed_updates'] as List<dynamic>;
      expect(proposed.single['reason'], 'Ari was polite.');
      expect(turn['applied_update_ids'], [proposed.single['id']]);
      final state = await EngineStateStore(database)
          .npcState(campaignId, npcId);
      expect(state!.updateHistory, hasLength(1));
    });

    test('a proposal with a number too large to store is dropped', () async {
      // 1e999 reads as infinity, which cannot be stored as JSON.
      final raw =
          '{"narration": "Edrin nods.", "proposals": '
          '[{"type": "weather", "payload": {"wind": 1e999}}, '
          '${jsonEncode(trustProposal)}]}';

      final played = await play(direct([raw]), 'ask Edrin', turnId: 't1');

      expect(played.trace.proposalEnvelopesRejected, 1);
      final turn = table('turns')['t1']!;
      expect(turn['narration'], 'Edrin nods.');
      final proposed = turn['proposed_updates'] as List<dynamic>;
      expect(proposed.single['type'], 'npc_state');
      expect(turn['applied_update_ids'], [proposed.single['id']]);
    });

    test('an NPC state holding NaN is never saved (#605)', () async {
      // #519 added a last-resort guard in save for a NaN already in the NPC
      // state. The engine no longer reads one, so even one put in after the
      // campaign is read, as a bug elsewhere might, makes the update fail
      // to apply: it is dropped and the turn is kept.
      final campaign = Campaign.validate({
        'id': campaignId,
        'title': 'Ash Coast',
        'user_character_id': userId,
        'primary_npc_id': npcId,
        'primary_npc_state': {
          'character_id': npcId,
          'emotions': {'fear': 0.5},
        },
      });
      (campaign.json['primary_npc_state']['emotions'] as Map)['fear'] =
          double.nan;
      final trace = TurnTrace('r');

      await DeviceTurnEngine(store).save(
        context: TurnContext(
          campaign: campaign,
          row: const {},
          user: null,
          npc: null,
        ),
        existing: const [],
        id: 't1',
        playerInput: 'ask Edrin',
        raw: reply('Edrin nods.', [
          {
            'type': 'npc_state',
            'updates': {
              'goals': ['Keep the gate shut'],
            },
          },
        ]),
        shown: 'Edrin nods.',
        trace: trace,
      );

      expect(trace.npcProposalsRejected, 1);
      expect(table('turns')['t1']!['applied_update_ids'], isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);
    });

    test('the turn event counts the proposals that were dropped', () async {
      final records = <DiagnosticRecord>[];
      final client = TurnStreamClient.withProvider(
        direct([
          reply('Edrin nods.', [
            trustProposal,
            {
              'type': 'npc_state',
              'updates': {'mood': 'grim'},
            },
            {...trustProposal, 'reason': 'x' * 2000},
          ]),
        ]),
        mode: ProviderMode.direct,
        logger: DiagnosticLogger(sink: records.add),
      );

      await client
          .streamTurnEvents(campaignId: campaignId, playerInput: 'ask Edrin')
          .drain<void>();

      final event = records
          .map((record) => record.fields)
          .singleWhere((fields) => fields['event'] == 'turn_stream');
      expect(event['outcome'], 'ok');
      expect(event['npc_proposals_rejected'], 1);
      expect(event['proposal_envelopes_rejected'], 1);
    });

    test('a structured reply that cannot be read fails the turn', () async {
      await expectLater(
        play(direct(['{"narration": "Edrin nods.", "proposals": [']), 'ask'),
        failsWith('model_invalid_output'),
      );

      expect(table('turns'), isEmpty);
    });

    test('an empty reply fails the turn', () async {
      await expectLater(
        play(direct(['']), 'ask'),
        failsWith('provider_empty_stream'),
      );

      expect(table('turns'), isEmpty);
    });

    test('a failed save keeps neither the turn nor the state', () async {
      final provider = direct([
        reply('Edrin nods.', [trustProposal]),
        reply('Edrin nods.', [trustProposal]),
      ]);
      database.failNextChanges = true;

      await expectLater(
        play(provider, 'ask Edrin', turnId: 't1'),
        throwsStateError,
      );
      expect(table('turns'), isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);

      // The retry plays the turn once.
      final played = await play(provider, 'ask Edrin', turnId: 't1');
      expect(played.outcomes, ['Applied state updates: 1']);
      expect(table('turns').keys, ['t1']);
    });

    test('a replayed turn sends nothing and changes nothing', () async {
      final provider = direct([
        reply('Edrin nods.', [trustProposal]),
      ]);
      await play(provider, 'ask Edrin', turnId: 't1');

      final again = await play(provider, 'ask Edrin', turnId: 't1');

      expect(again.narration, ['Edrin nods.']);
      expect(again.trace.replayed, isTrue);
      expect(requests, hasLength(1));
    });
  });

  group('direct turn that cannot start', () {
    test('a campaign that is not stored sends nothing', () async {
      await expectLater(
        play(direct(['x']), 'look', campaign: 'missing'),
        failsWith(DeviceTurnEngine.campaignNotFound),
      );

      expect(requests, isEmpty);
    });

    test('a missing character sends nothing', () async {
      database.tables['characters']!.remove(npcId);

      await expectLater(
        play(direct(['x']), 'look'),
        failsWith(TurnContextError.characterMissing),
      );

      expect(requests, isEmpty);
    });

    test('a character in the wrong slot sends nothing', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'primary_npc_id': 'user-c'},
      );

      await expectLater(
        play(direct(['x']), 'look'),
        failsWith(TurnContextError.characterMissing),
      );
    });

    test('stored state the engine cannot read sends nothing', () async {
      await database.put(EngineTables.npcStates, '$campaignId:$npcId', {
        'id': '$campaignId:$npcId',
        'campaign_id': campaignId,
        'character_id': npcId,
        'state': {'character_id': npcId, 'emotions': 'calm'},
      });

      await expectLater(
        play(direct(['x']), 'look'),
        failsWith(DeviceTurnEngine.campaignInvalid),
      );

      expect(requests, isEmpty);
    });

    test('an empty action is refused and saves nothing', () async {
      await expectLater(
        play(direct(['The quay is empty.']), ''),
        failsWith(DeviceTurnEngine.turnInvalid),
      );

      expect(table('turns'), isEmpty);
    });
  });

  group('stored rows in the device shape', () {
    test('fields the engine does not know are left out', () async {
      await database.put('characters', npcId, {
        'id': npcId,
        'name': '  Edrin  ',
        'role': 'npc',
        'description': 'The harbor master.',
        'aliases': ['Ed'],
        'mechanical': {'class': 'warden'},
        'extensions': {'card': 'v2'},
        'source_name': 'edrin.png',
      });
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'title': 'T' * 300,
          'created_at': '2026-01-01',
          'last_played': 12,
        },
      );

      await play(direct(['The gate opens.']), 'open the gate');

      expect(contents()[1], contains('[campaign]\n${'T' * 200}\n'));
      expect(contents()[1], contains('Primary NPC: Edrin\n'));
    });

    test('model settings outside the limits are left unset', () {
      final settings = enginePromptSettings({
        'content_boundaries': ' No gore. ',
        'model_settings': {
          'model': '  ',
          'temperature': 9,
          'max_output_tokens': 4,
        },
        'prompt_version': 0,
      });

      expect(settings['content_boundaries'], ' No gore. ');
      expect(settings['model_settings'], {
        'model': null,
        'temperature': null,
        'max_output_tokens': null,
      });
      expect(CampaignPromptSettings.validate(settings).promptVersion, 1);
    });

    test('model settings inside the limits are kept', () {
      final settings = enginePromptSettings({
        'model_settings': {
          'model': ' test/model ',
          'temperature': 2,
          'max_output_tokens': 128,
        },
      });

      final model = CampaignPromptSettings.validate(settings).modelSettings;
      expect(model.model, 'test/model');
      expect(model.temperature, 2.0);
      expect(model.maxOutputTokens, 128);
    });

    test('missing settings are the defaults', () {
      expect(
        CampaignPromptSettings.validate(enginePromptSettings(null)).json,
        CampaignPromptSettings.validate(const <String, dynamic>{}).json,
      );
    });
  });

  group('one-character campaigns (#729)', () {
    late MemoryDatabase local;
    late LocalCampaignStore campaigns;

    setUp(() {
      local = MemoryDatabase();
      campaigns = LocalCampaignStore.fromDatabase(local);
    });

    /// Saves one card through the store, as the creation page does, and
    /// starts a campaign with only that card. [greeting] is the stored
    /// opening greeting: the page stores the choice of a lone NPC card as
    /// the player's own, because that card is the player's.
    Future<String> start({
      required bool npc,
      Map<String, dynamic> extensions = const {},
      int? greeting,
      String type = CampaignType.adventure,
    }) async {
      final role = npc ? 'npc' : 'user';
      final name = npc ? 'Mara' : 'Ari';
      final card = await campaigns.saveCharacter(
        character: {
          'name': name,
          'role': role,
          'description': 'A guide.',
          if (extensions.isNotEmpty) 'extensions': extensions,
        },
        expectedRole: role,
      );
      final campaign = await campaigns.createCampaign(
        title: '$name alone',
        premise: '',
        userCharacterId: card.id,
        campaignType: type,
        openingUserGreeting: greeting,
      );
      await turnDrawsOff(local, campaign.id);
      return campaign.id;
    }

    Future<Map<String, dynamic>> row(String id) async =>
        (await local.get('campaigns', id))!;

    for (final npc in [false, true]) {
      final name = npc ? 'Mara' : 'Ari';
      final kind = npc ? 'an NPC-only' : 'a player-only';

      test('$kind campaign opens and resumes with no NPC', () async {
        final id = await start(npc: npc);
        final stored = await row(id);
        expect(stored.containsKey('primary_npc_id'), isFalse);
        if (npc) {
          // The campaign plays its own copy, as the player; the saved card
          // stays an NPC in the library.
          expect(
            (stored['character_copies'] as Map).values.single['role'],
            'user',
          );
          final library = await local.get(
            'characters',
            stored['user_character_id'],
          );
          expect(library!['role'], 'npc');
        } else {
          expect(stored.containsKey('character_copies'), isFalse);
        }

        final opening = await play(
          direct([reply('The tide turns for $name.')], on: local),
          '',
          campaign: id,
          turnId: 'opening',
          opening: true,
        );
        expect(requests, hasLength(1));
        final openingPrompt = contents().join('\n');
        expect(openingPrompt, contains('User character: $name'));
        expect(openingPrompt, isNot(contains('Primary NPC:')));
        expect(opening.narration.join(), 'The tide turns for $name.');
        expect(opening.trace.opening, OpeningSource.generated);
        final saved = (await local.get('turns', 'opening'))!;
        expect(saved['narration'], 'The tide turns for $name.');
        expect(saved['sequence'], 1);

        // A new provider and turn store over the same database: what a
        // restart does. The turn reads the campaign back from storage.
        final resumed = await play(
          direct([reply('The night is quiet.')], on: local),
          'I wait',
          campaign: id,
          turnId: 'resume',
        );
        expect(requests, hasLength(2));
        final resumedPrompt = contents().join('\n');
        expect(resumedPrompt, contains('User character: $name'));
        expect(resumedPrompt, isNot(contains('Primary NPC:')));
        expect(resumedPrompt, contains('The tide turns for $name.'));
        expect(
          contents().last,
          contains('Player action: I wait\n\nDo not echo the player action.'),
        );
        expect(resumed.narration.join(), 'The night is quiet.');
        expect((await local.get('turns', 'resume'))!['sequence'], 2);
      });

      test(
        'the chosen alternate greeting opens $kind campaign, macros filled',
        () async {
          final id = await start(
            npc: npc,
            greeting: 1,
            extensions: {
              'first_mes': 'First.',
              'alternate_greetings': ['{{char}} greets {{user}}.'],
            },
          );

          await play(
            direct([reply('Opening.')], on: local),
            '',
            campaign: id,
            turnId: 'opening',
            opening: true,
          );

          // The card is the player's, so `{{char}}` is its own name and
          // `{{user}}` is whoever the player meets; no NPC is named.
          final instruction = rewriteGreetingInstruction(
            userName: name,
            npcName: null,
            greeting: '$name greets you.',
            fromUser: true,
          );
          expect(
            contents().last,
            endsWith(
              '\n\n$instruction\n\n${stockNameNote(inUse: stockNamesIn(name))}',
            ),
          );
        },
      );

      test(
        '$kind campaign with no chosen greeting opens from the first',
        () async {
          final id = await start(
            npc: npc,
            extensions: {
              'first_mes': 'Hello {{user}}, I am {{char}}.',
              'alternate_greetings': ['Other.'],
            },
          );

          await play(
            direct([reply('Opening.')], on: local),
            '',
            campaign: id,
            turnId: 'opening',
            opening: true,
          );

          final instruction = rewriteGreetingInstruction(
            userName: name,
            npcName: null,
            greeting: 'Hello you, I am $name.',
            fromUser: true,
          );
          expect(
            contents().last,
            endsWith(
              '\n\n$instruction\n\n${stockNameNote(inUse: stockNamesIn(name))}',
            ),
          );
        },
      );

      test(
        '$kind campaign is an adventure even when asked for a relationship',
        () async {
          final id = await start(npc: npc, type: CampaignType.relationship);

          final stored = await row(id);
          expect(stored['campaign_type'], CampaignType.adventure);
          expect(stored.containsKey('relationship_start'), isFalse);
        },
      );

      test(
        '$kind campaign saved as a relationship plays as an adventure',
        () async {
          final id = await start(npc: npc);
          // A row from before the guard, or written by another build.
          await local.put('campaigns', id, {
            ...await row(id),
            'campaign_type': CampaignType.relationship,
          });

          await play(
            direct([reply('Opening.')], on: local),
            '',
            campaign: id,
            turnId: 'opening',
            opening: true,
          );

          expect(
            contents().join('\n'),
            isNot(contains(relationshipInstructions)),
          );
        },
      );
    }

    test(
      'a campaign with a primary NPC still plays as a relationship',
      () async {
        await saveCampaignRows(
          database,
          'pair',
          campaign: {'campaign_type': CampaignType.relationship},
        );

        await play(
          direct([reply('Opening.')]),
          '',
          campaign: 'pair',
          turnId: 'opening',
          opening: true,
        );

        expect(contents().join('\n'), contains(relationshipInstructions));
      },
    );

    test('the type is a relationship only with a primary NPC', () {
      const relationship = {'campaign_type': CampaignType.relationship};
      expect(campaignTypeOf(relationship), CampaignType.adventure);
      expect(
        campaignTypeOf({...relationship, 'primary_npc_id': ''}),
        CampaignType.adventure,
      );
      expect(
        campaignTypeOf({...relationship, 'primary_npc_id': 'npc'}),
        CampaignType.relationship,
      );
    });
  });

  group('offline turn', () {
    test('runs through the engine and changes no engine state', () async {
      final played = await play(
        OfflineTurnProvider(store: store, seed: 3),
        'look around',
        turnId: 't1',
      );

      final narration = played.narration.join();
      expect(narration, startsWith('Offline turn 1: '));
      expect(narration, contains('"look around"'));
      expect(played.outcomes, isEmpty);
      final turn = table('turns')['t1']!;
      expect(turn['narration'], narration);
      expect(turn['proposed_updates'], isEmpty);
      expect(turn['applied_update_ids'], isEmpty);
      expect(turn['created_at'], isA<String>());
      expect(table(EngineTables.npcStates), isEmpty);
    });

    test(
      'a title and a name of 199 letters and an emoji play (#529)',
      () async {
        // Cut to 200 characters, each would end in half the emoji.
        final title = '${'T' * 199}\u{1F600}';
        final name = '${'N' * 199}\u{1F600}';
        await saveCampaignRows(database, 'e', campaign: {'title': title});
        await database.put('characters', 'npc-e', {
          'id': 'npc-e',
          'name': name,
          'role': 'npc',
          'description': 'The harbor master.',
        });

        final offline = await play(
          OfflineTurnProvider(store: store),
          'look',
          campaign: 'e',
          turnId: 'e1',
        );
        expect(offline.narration.join(), contains('"look"'));
        await play(
          direct([reply('Edrin nods.')]),
          'wave',
          campaign: 'e',
          turnId: 'e2',
        );

        final prompt = contents().join('\n');
        expect(prompt, contains('T' * 199));
        expect(prompt, contains('N' * 199));
        expect(prompt, isNot(contains('\u{1F600}')));
        expect(table('turns').keys, containsAll(['e1', 'e2']));
      },
    );

    test('an action that reads as JSON is still plain narration', () async {
      final played = await play(
        OfflineTurnProvider(store: store),
        '{"narration": "x", "proposals": [{"type": "npc_state"}]}',
      );

      expect(played.narration.join(), contains('{"narration": "x"'));
      expect(played.outcomes, isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);
    });

    test('keeps the state a direct turn left', () async {
      await play(
        direct([
          reply('Edrin nods.', [trustProposal]),
        ]),
        'ask Edrin',
      );
      await play(OfflineTurnProvider(store: store), 'wait', turnId: 't2');

      final state = await EngineStateStore(database)
          .npcState(campaignId, npcId);
      expect(state!.goals, ['Keep the gate shut']);
      final kept = table('snapshots')['snapshot-t2']!['state'];
      expect(jsonEncode(kept), contains('Keep the gate shut'));
    });

    test('a campaign that is not stored fails the turn', () async {
      await expectLater(
        play(OfflineTurnProvider(store: store), 'look', campaign: 'missing'),
        failsWith(DeviceTurnEngine.campaignNotFound),
      );
    });

    test('an empty action is refused', () async {
      await expectLater(
        play(OfflineTurnProvider(store: store), ''),
        failsWith(DeviceTurnEngine.turnInvalid),
      );
      expect(table('turns'), isEmpty);
    });
  });

  group('opening turns', () {
    Future<Played> open(TurnProvider provider, {String turnId = 'o1'}) =>
        play(provider, '', turnId: turnId, opening: true);

    Future<void> userCard(Map<String, dynamic> extensions) async =>
        database.put('characters', userId, {
          ...(await database.get('characters', userId))!,
          'extensions': extensions,
        });

    Future<void> npcCard(Map<String, dynamic> extensions) =>
        database.put('characters', npcId, {
          'id': npcId,
          'name': 'Edrin',
          'role': 'npc',
          'description': 'The harbor master.',
          'extensions': extensions,
        });

    test('offline: the template is saved as the first turn', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'story_tone': 'Opening hook: The bells ring at midnight.',
          },
        },
      );

      final played = await open(OfflineTurnProvider(store: store));

      final narration = played.narration.join();
      expect(narration, startsWith('Offline opening: '));
      expect(narration, contains('A storm is coming.'));
      expect(narration, contains('The bells ring at midnight.'));
      expect(narration, contains('Ari meets Edrin.'));
      expect(played.trace.opening, OpeningSource.template);
      expect(played.trace.savedTurnId, 'o1');
      final turn = table('turns')['o1']!;
      expect(turn['player_input'], '');
      expect(turn['opening'], 'template');
      expect(turn['sequence'], 1);
      expect(turn['narration'], narration);
      expect(table('snapshots')['snapshot-o1'], isNotNull);
      expect(table('recaps')[campaignId], isNotNull);
    });

    test('offline: the card greeting is the opening, macros filled', () async {
      await npcCard({'first_mes': 'Hello {{user}}, I am <BOT>.'});

      final played = await open(OfflineTurnProvider(store: store));

      expect(played.narration.join(), 'Hello Ari, I am Edrin.');
      expect(played.trace.opening, OpeningSource.card);
      expect(table('turns')['o1']!['opening'], 'card');
      expect(table('turns')['o1']!['narration'], 'Hello Ari, I am Edrin.');
    });

    test(
      'offline: the player card greets when the NPC card has none (#477)',
      () async {
        await npcCard({});
        await userCard({'first_mes': '{{char}} looks for {{user}}.'});

        final played = await open(OfflineTurnProvider(store: store));

        expect(played.narration.join(), 'Ari looks for Edrin.');
        expect(played.trace.opening, OpeningSource.card);
      },
    );

    test(
      'offline: the chosen card wins; a blank choice falls back (#477)',
      () async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {'opening_user_greeting': 2},
        );
        await npcCard({'first_mes': 'Edrin waves.'});
        await userCard({
          'first_mes': '',
          'alternate_greetings': ['  ', 'Ari waits.'],
        });
        expect(
          (await open(OfflineTurnProvider(store: store))).narration.join(),
          'Ari waits.',
        );

        // A blank pick on the player's card opens with that card's first, as
        // a blank pick on the NPC's card does.
        final other = MemoryDatabase();
        await saveCampaignRows(
          other,
          campaignId,
          campaign: {'opening_user_greeting': 1},
        );
        for (final id in [npcId, userId]) {
          await other.put(
            'characters',
            id,
            database.tables['characters']![id]!,
          );
        }
        final blank = await open(
          OfflineTurnProvider(
            store: LocalTurnStore(other, recapLabel: 'Offline recap'),
          ),
        );
        expect(blank.narration.join(), 'Ari waits.');
      },
    );

    test('a greeting kept in unmapped_fields is read', () async {
      await npcCard({
        'unmapped_fields': {'first_mes': '{{char}} looks up.'},
      });

      final played = await open(OfflineTurnProvider(store: store));

      expect(played.narration.join(), 'Edrin looks up.');
    });

    test('the chosen alternate opens; a blank choice falls back', () async {
      const extensions = {
        'first_mes': 'First.',
        'alternate_greetings': ['Second.', 'Third.', '  '],
      };
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'opening_greeting': 2},
      );
      await npcCard(extensions);

      final chosen = await open(OfflineTurnProvider(store: store));
      expect(chosen.narration.join(), 'Third.');

      final other = MemoryDatabase();
      await saveCampaignRows(
        other,
        campaignId,
        campaign: {'opening_greeting': 3},
      );
      await other.put('characters', npcId, {
        ...database.tables['characters']![npcId]!,
        'extensions': extensions,
      });
      final blank = await open(
        OfflineTurnProvider(
          store: LocalTurnStore(other, recapLabel: 'Offline recap'),
        ),
      );
      expect(blank.narration.join(), 'First.');
    });

    test('direct: the model rewrites the card greeting, with no check (#477)', () async {
      await npcCard({'first_mes': '*{{char}} looks up.* "Hello, {{user}}."'});

      final played = await open(
        direct([reply('Edrin looks up. "Hello, Ari."')], checks: true),
      );

      expect(requests, hasLength(1));
      final sent = contents();
      expect(
        sent.last,
        endsWith(
          '\n\n${rewriteGreetingInstruction(userName: 'Ari', npcName: 'Edrin', greeting: '*Edrin looks up.* "Hello, Ari."', fromUser: false)}\n\n${stockNameNote()}',
        ),
      );
      expect(sent.where((text) => text.contains('Player action:')), isEmpty);
      expect(played.narration.join(), 'Edrin looks up. "Hello, Ari."');
      expect(played.trace.opening, OpeningSource.rewritten);
      expect(played.trace.checkRolled, isFalse);
      expect(table('turns')['o1']!['opening'], 'rewritten');
    });

    test("direct: the player card's chosen greeting is rewritten (#477)", () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'opening_user_greeting': 1},
      );
      await npcCard({'first_mes': 'Edrin waves.'});
      await userCard({
        'first_mes': 'First.',
        'alternate_greetings': ['{{char}} smiles at {{user}}.'],
      });

      await open(direct([reply('Ari smiles at Edrin.')]));

      expect(
        contents().last,
        endsWith(
          '\n\n${rewriteGreetingInstruction(userName: 'Ari', npcName: 'Edrin', greeting: 'Ari smiles at Edrin.', fromUser: true)}\n\n${stockNameNote()}',
        ),
      );
    });

    test('direct: with no greeting, the model writes the opening', () async {
      final played = await open(
        direct([reply('Rain lashes the quay. What do you do?')], checks: true),
      );

      expect(requests, hasLength(1));
      final sent = contents();
      expect(
        sent.last,
        endsWith(
          '\n\n${openingInstruction(userName: 'Ari', npcName: 'Edrin')}\n\n${stockNameNote()}',
        ),
      );
      expect(sent.where((text) => text.contains('Player action:')), isEmpty);
      expect(played.narration.join(), 'Rain lashes the quay. What do you do?');
      expect(played.trace.opening, OpeningSource.generated);
      expect(played.trace.checkRolled, isFalse);
      final turn = table('turns')['o1']!;
      expect(turn['opening'], 'generated');
      expect(turn['player_input'], '');
    });

    test('later turns see the opening in their history', () async {
      await npcCard({'first_mes': 'Edrin waves.'});
      final provider = direct([
        reply('Edrin waves.'),
        reply('The gate opens.'),
      ]);
      await open(provider);

      await play(provider, 'open the gate');

      expect(
        contents(),
        anyElement(
          contains('Player: The story begins.\nNarrator: Edrin waves.'),
        ),
      );
      expect(
        contents().last,
        contains(
          '\n\nPlayer action: open the gate\n\nDo not echo the player action.',
        ),
      );
    });

    test('a campaign that has turns gets no opening', () async {
      final provider = OfflineTurnProvider(store: store);
      await play(provider, 'look', turnId: 't1');

      final played = await open(provider, turnId: 'o2');

      expect(played.narration, isEmpty);
      expect(played.trace.savedTurnId, isNull);
      expect(table('turns').keys, ['t1']);
    });

    test('a saved opening tried again is replayed', () async {
      await npcCard({'first_mes': 'Edrin waves.'});
      final provider = OfflineTurnProvider(store: store);
      await open(provider);

      final again = await open(provider);

      expect(again.narration, ['Edrin waves.']);
      expect(again.trace.replayed, isTrue);
      expect(again.trace.opening, 'card');
      expect(table('turns'), hasLength(1));
    });

    test('a greeting that starts with "{" is saved as it is', () async {
      await npcCard({'first_mes': '{Edrin waves}'});

      final played = await open(OfflineTurnProvider(store: store));

      expect(played.narration.join(), '{Edrin waves}');
      expect(table('turns')['o1']!['narration'], '{Edrin waves}');
    });

    test('a missing NPC fails the opening', () async {
      database.tables['characters']!.remove(npcId);

      await expectLater(
        open(OfflineTurnProvider(store: store)),
        failsWith(TurnContextError.characterMissing),
      );
      await expectLater(
        open(direct([])),
        failsWith(TurnContextError.characterMissing),
      );
      expect(table('turns'), isEmpty);
      expect(requests, isEmpty);
    });
  });

  test('a row in the old shape plays with its primary NPC (#432)', () async {
    // Before #432: a primary NPC, and no other NPCs listed.
    final row = (await database.get('campaigns', campaignId))!;
    expect(row['primary_npc_id'], npcId);
    expect(row.containsKey('additional_npc_ids'), isFalse);

    final campaign = await store.engineCampaign(campaignId);
    expect(campaign!.primaryNpcId, npcId);

    await play(
      direct([
        reply('Edrin nods.', [trustProposal]),
      ]),
      'wave',
      turnId: 't1',
    );
    final sent = contents().join('\n');
    expect(sent, contains('Primary NPC: Edrin'));
    expect(table(EngineTables.npcStates), hasLength(1));
  });

  group('a campaign with no primary NPC (#432)', () {
    setUp(() async {
      final row = (await database.get('campaigns', campaignId))!;
      await database.put(
        'campaigns',
        campaignId,
        {...row}..remove('primary_npc_id'),
      );
    });

    Future<Played> open(TurnProvider provider) =>
        play(provider, '', turnId: 'o1', opening: true);

    test('offline: plays the template opening, then a turn', () async {
      final provider = OfflineTurnProvider(store: store);

      final opening = await open(provider);
      expect(
        opening.narration.join(),
        "Offline opening: A storm is coming. Ari's story begins. "
        'What do you do?',
      );
      expect(opening.trace.opening, OpeningSource.template);

      final turn = await play(provider, 'look around', turnId: 't1');
      expect(turn.narration.join(), startsWith('Offline turn 2: '));
      expect(table('turns').keys, unorderedEquals(['o1', 't1']));
    });

    test('direct: the opening prompt names no primary NPC', () async {
      await open(direct([reply('Rain lashes the quay.')]));

      final sent = contents();
      expect(
        sent.last,
        endsWith(
          '\n\n${openingInstruction(userName: 'Ari', npcName: null)}\n\n${stockNameNote()}',
        ),
      );
      expect(sent.join('\n'), isNot(contains('Primary NPC')));
      expect(sent.join('\n'), contains('User character: Ari'));
      expect(table('turns')['o1']!['opening'], OpeningSource.generated);
    });

    test(
      'direct: NPC proposals are skipped and no NPC state is saved',
      () async {
        final played = await play(
          direct([
            reply('Edrin is not here.', [trustProposal]),
          ]),
          'wave',
          turnId: 't1',
        );

        expect(played.narration.join(), 'Edrin is not here.');
        expect(played.outcomes, isEmpty);
        expect(table(EngineTables.npcStates), isEmpty);
        expect(table('turns')['t1']!['applied_update_ids'], isEmpty);
      },
    );

    test('a campaign naming an NPC that is gone still fails', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'primary_npc_id': 'gone'},
      );

      await expectLater(
        open(OfflineTurnProvider(store: store)),
        failsWith(TurnContextError.characterMissing),
      );
      await expectLater(
        play(direct([]), 'look'),
        failsWith(TurnContextError.characterMissing),
      );
      expect(requests, isEmpty);
    });
  });

  group('a campaign with several NPCs (#432)', () {
    setUp(() async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'additional_npc_ids': ['bram', 'cora'],
        },
      );
      await database.put('characters', npcId, {
        'id': npcId,
        'name': 'Edrin',
        'role': 'npc',
        'description': 'The harbor master.',
        'extensions': {
          'first_mes': 'Edrin greets {{user}}.',
          'alternate_greetings': ['Edrin frowns.'],
        },
      });
      for (final (id, name) in [('bram', 'Bram'), ('cora', 'Cora')]) {
        await database.put('characters', id, {
          'id': id,
          'name': name,
          'role': 'npc',
          'description': 'A fisher.',
          'extensions': {'first_mes': '$name speaks first.'},
        });
      }
    });

    test(
      "the main NPC's first greeting opens, and the prompt lists the others",
      () async {
        final opening = await play(
          OfflineTurnProvider(store: store),
          '',
          opening: true,
        );
        expect(opening.narration.join(), 'Edrin greets Ari.');

        await play(direct([reply('The tide turns.')]), 'look', turnId: 't1');
        final sent = contents().join('\n');
        expect(sent, contains('Primary NPC: Edrin'));
        expect(sent, contains('- Bram: A fisher.'));
        expect(sent, contains('- Cora: A fisher.'));
      },
    );
  });

  group('device database', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-device-turns');

    test('restoring a snapshot puts the NPC state back', () async {
      final local = await LocalDatabase.open();
      addTearDown(local.close);
      final id = await seedLocalCampaign(local);
      final campaign = (await local.get('campaigns', id))!;
      final npc = campaign['primary_npc_id'] as String;
      final provider = direct([
        reply('Edrin nods.', [trustProposal]),
        reply('Edrin frowns.', [
          {
            'type': 'npc_state',
            'updates': {
              'goals': ['Call the guard'],
            },
            'reason': 'Ari pushed.',
          },
        ]),
      ], on: local);
      await play(provider, 'ask Edrin', campaign: id);
      await play(provider, 'push past', campaign: id);
      final state = EngineStateStore(local);
      expect((await state.npcState(id, npc))!.goals, ['Call the guard']);

      final api = LocalCampaignStore.fromDatabase(local);
      final first = (await api.listSnapshots(id))
          .singleWhere((snapshot) => snapshot.sequence == 1);
      await api.restoreSnapshot(campaignId: id, snapshotId: first.id);

      expect((await state.npcState(id, npc))!.goals, ['Keep the gate shut']);
      expect(await local.listCampaignItems('turns', id), hasLength(1));
    });
  });
}
