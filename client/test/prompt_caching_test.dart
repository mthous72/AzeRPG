// Prompt caching (#532): the system message starts with the text that is
// the same on every turn of a campaign, marked for caching where the
// provider and model support the marker, then the per-turn text and the
// check result; cached tokens are read back and shown in the session cost.
import 'dart:convert';

import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/context_fit.dart';
import 'package:azerpg_client/services/conversation/session_cost.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/last_prompt.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _campaignId = 'c';

Campaign _campaign() => Campaign.validate({
  'id': _campaignId,
  'title': 'Ash Coast',
  'premise': 'A storm is coming.',
  'user_character_id': 'u',
  'primary_npc_id': 'n',
  'prompt_settings': {'content_boundaries': 'No gore.'},
});

Character _character(String id, String name, String role) => Character.validate(
  {'id': id, 'name': name, 'role': role, 'description': 'Someone.'},
);

/// A campaign's context with everything the device sends switched on, and
/// [turn]'s per-turn text: what changes as the story moves on.
LoadedCampaignContext _load(int turn) => loadCampaignContext(
  campaign: _campaign(),
  user: _character('u', 'Ari', CharacterRole.user),
  npc: _character('n', 'Edrin', CharacterRole.npc),
  sx5Instructions: 'SX-5 text',
  beat: Beat.validate({
    'id': '00000000-0000-4000-8000-000000000040',
    'title': 'The gate',
    'objective': 'Open it',
    'status': turn.isEven ? BeatStatus.active : BeatStatus.planned,
  }),
  beatProgress: true,
  narrationStyle: true,
  mechanics: 'Current state, kept by the engine:\n- Ari: ${10 - turn} HP',
  campaignFacts: true,
  hiddenPinnedFacts: 'Hidden pinned $turn.',
  hiddenFacts: turn > 1 ? 'Hidden lore $turn.' : '',
  locations: true,
  hiddenPlaces: 'Hidden places $turn.',
  scenePlace: 'Planned at place $turn.',
  knownFacts: 'Known world facts:\n- Turn $turn.',
  continuity: true,
  relationship: true,
  contentLimits: 'Content limits:\n- None.',
);

void main() {
  group('the system message', () {
    test('its fixed part is the same on every turn; the rest follows it', () {
      final prompts = [
        for (var turn = 1; turn <= 3; turn++)
          _load(turn).turnPrompt(
            'look',
            checkResult: turn == 3 ? '[rules result]\nA success.' : null,
          ),
      ];
      final systems = [for (final prompt in prompts) prompt.messages.first];
      final fixed = systems.first.cachedPrefix!;

      for (final system in systems) {
        expect(system.role, 'system');
        // Byte for byte the same.
        expect(system.cachedPrefix, fixed);
        expect(system.content, startsWith(fixed));
      }
      // The turns differ only after it.
      expect(systems.map((system) => system.content).toSet(), hasLength(3));

      // Engine instructions and contracts, SX-5, rules, then safety.
      expect(fixed, startsWith('[engine]\n$engineInstructions'));
      expect(fixed, contains(campaignFactsContract));
      expect(fixed, contains(locationContract));
      expect(fixed, contains(continuityContract));
      expect(fixed, contains('\n\n[sx5]\nSX-5 text\n\n[rules]\n'));
      expect(fixed, endsWith('Content limits:\n- None.'));
      for (final perTurn in [
        beatProgressContract,
        relationshipBeatContract,
        'HP',
        'Hidden',
        'Planned at place',
        '[rules result]',
      ]) {
        expect(fixed, isNot(contains(perTurn)), reason: perTurn);
      }

      // The per-turn text, then the check result, after the marker.
      final [rest2, rest3] = [
        for (final system in systems.skip(1))
          system.content.substring(fixed.length),
      ];
      expect(
        rest2,
        '\n\n[${ContextAssembly.turnHeading}]\n'
        '$beatProgressContract\n\n$relationshipBeatContract\n\n'
        '${relationshipNowInstructions('Edrin', 'Ari', null)}\n\n'
        'Current state, kept by the engine:\n- Ari: 8 HP\n\n'
        'Hidden pinned 2.\n\nHidden lore 2.\n\nHidden places 2.\n\n'
        'Planned at place 2.',
      );
      expect(rest3, startsWith('\n\n[${ContextAssembly.turnHeading}]\n'));
      expect(rest3, endsWith('\n\n[rules result]\nA success.'));
    });

    test('the protected text is unchanged apart from its order', () {
      final context = _load(2);
      final system = context.turnPrompt('look').messages.first;
      expect(system.content, context.assembly.protectedText);
      expect(context.assembly.contextText, isNot(contains('Hidden')));
      expect(context.assembly.contextText, isNot(contains('HP')));
    });

    test('a prompt with no per-turn text is all fixed', () {
      final context = loadCampaignContext(
        campaign: _campaign(),
        user: _character('u', 'Ari', CharacterRole.user),
        npc: _character('n', 'Edrin', CharacterRole.npc),
        sx5Instructions: 'SX-5 text',
      );
      final system = context.turnPrompt('look').messages.first;
      expect(context.assembly.turnText, isEmpty);
      expect(system.cachedPrefix, system.content);
      expect(system.content, context.assembly.protectedText);
    });

    test('the user message and other messages have no cached prefix', () {
      final prompt = _load(2).turnPrompt('look');
      expect(prompt.messages.last.cachedPrefix, isNull);
      expect(prompt.messages.last.toRequest(), prompt.messages.last.toJson());
      expect(const ChatMessage('system', 'Plain.').toRequest(), {
        'role': 'system',
        'content': 'Plain.',
      });
    });

    test('the Last prompt view names the per-turn layer', () {
      final prompt = _load(3)
          .turnPrompt('look', checkResult: '[rules result]\nA success.');
      final system = LastPrompt.of(prompt).messages.first;
      expect(
        [for (final layer in system.layers) layer.name],
        [
          'engine',
          'sx5',
          'rules',
          'safety',
          ContextAssembly.turnHeading,
          'rules result',
        ],
      );
    });

    test('the context fit estimate counts the whole text (#531)', () {
      final system = _load(2).turnPrompt('look').messages.first;
      expect(system.cachedPrefix, isNotNull);
      expect(
        estimatePromptTokens([system]),
        estimatePromptTokens([ChatMessage('system', system.content)]),
      );
    });
  });

  group('the request body', () {
    final cached = ChatMessage.joined('system', [
      '[engine]\nFixed.',
      '[this turn]\nHidden.',
    ], cachedParts: 1);
    final messages = [
      cached.toRequest(),
      {'role': 'user', 'content': 'Player action: look'},
    ];

    test('OpenRouter marks the fixed part for anthropic/ models only', () {
      expect(
        InferenceClient.wireMessages(
          InferenceProvider.openRouter,
          'anthropic/claude-haiku-5.5',
          messages,
        ),
        [
          {
            'role': 'system',
            'content': [
              {
                'type': 'text',
                'text': '[engine]\nFixed.',
                'cache_control': {'type': 'ephemeral'},
              },
              {'type': 'text', 'text': '\n\n[this turn]\nHidden.'},
            ],
          },
          {'role': 'user', 'content': 'Player action: look'},
        ],
      );
    });

    test('no other model or provider gets a marker or the app\'s key', () {
      final plain = [
        {'role': 'system', 'content': cached.content},
        {'role': 'user', 'content': 'Player action: look'},
      ];
      for (final (provider, model) in [
        (InferenceProvider.openRouter, 'openai/gpt-5-mini'),
        (InferenceProvider.openRouter, 'google/gemini-3-flash'),
        (InferenceProvider.openAi, 'gpt-5-mini'),
        (InferenceProvider.xai, 'grok-5'),
        // A custom or catalog provider, whatever the model is called.
        (
          const InferenceProvider(
            id: 'custom-local',
            name: 'Local',
            baseUrl: 'http://x/v1',
          ),
          'anthropic/claude-haiku-5.5',
        ),
      ]) {
        expect(
          InferenceClient.wireMessages(provider, model, messages),
          plain,
          reason: '${provider.id} $model',
        );
      }
    });

    test(
      'a story turn on OpenRouter sends the marker on the system part',
      () async {
        final requests = <Map<String, dynamic>>[];
        final database = MemoryDatabase();
        await saveCampaignRows(database, _campaignId);
        final provider = DirectTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Recap'),
          sx5: Sx5Loader(sourceUrl: ''),
          openRouter: OpenRouterClient(
            // Only anthropic/ models get the marker, and the default is not
            // one since #1164.
            model: previousDefaultModel,
            keyStore: FakeKeyStore(key: 'sk-test'),
            httpClient: MockClient.streaming((request, body) async {
              requests.add(
                jsonDecode(await utf8.decoder.bind(body).join())
                    as Map<String, dynamic>,
              );
              return sseResponse([
                openRouterDelta(
                  jsonEncode({
                    'narration': 'A vault lies under the wall.',
                    'proposals': requests.length == 1
                        ? [
                            {
                              'type': 'location',
                              'updates': {
                                'name': 'The Sunken Vault',
                                'description': 'A flooded treasury.',
                                'visibility': 'director',
                              },
                              'reason': 'Named in passing.',
                            },
                          ]
                        : [],
                  }),
                ),
                openRouterDone,
              ]);
            }),
          ),
        );
        for (final (turnId, input) in [('t1', 'look'), ('t2', 'wait')]) {
          await provider
              .stream(
                TurnTrace('r'),
                campaignId: _campaignId,
                playerInput: input,
                turnId: turnId,
              )
              .drain<void>();
        }

        expect(requests, hasLength(2));
        final systems = [
          for (final body in requests) (body['messages'] as List).first,
        ];
        for (final body in requests) {
          expect(body['model'], previousDefaultModel);
          expect(
            jsonEncode(body),
            isNot(contains(ChatMessage.cachedPrefixKey)),
          );
          expect(
            jsonEncode(body).split('cache_control'),
            hasLength(2),
            reason: 'one marker a request',
          );
          // The user message stays plain text.
          expect((body['messages'] as List).last['content'], isA<String>());
        }
        // The same fixed text on both turns; only the second names the
        // hidden place, after it.
        expect(cachedText(systems[1]), cachedText(systems[0]));
        expect(
          cachedText(systems[0]),
          endsWith(contentLimitsText(campaignContentLimits(null))),
        );
        expect(messageText(systems[0]), isNot(contains('Sunken Vault')));
        expect(messageText(systems[1]), contains('Sunken Vault'));
        expect(cachedText(systems[1]), isNot(contains('Sunken Vault')));
      },
    );
  });

  group('cached pieces of text', () {
    test('are read from an OpenAI-format usage', () {
      final usage = InferenceUsage.fromJson({
        'prompt_tokens': 3100,
        'completion_tokens': 90,
        'cost': 0.001,
        'prompt_tokens_details': {
          'cached_tokens': 2983,
          'cache_write_tokens': 0,
        },
      })!;
      expect(usage.promptTokens, 3100);
      expect(usage.cachedTokens, 2983);
      expect(usage.cacheWriteTokens, 0);

      final written = InferenceUsage.fromJson({
        'prompt_tokens': 3100,
        'completion_tokens': 90,
        'prompt_tokens_details': {'cache_write_tokens': 2983},
      })!;
      expect(written.cachedTokens, 0);
      expect(written.cacheWriteTokens, 2983);

      final none = InferenceUsage.fromJson({
        'prompt_tokens': 5,
        'completion_tokens': 1,
      })!;
      expect(none.cachedTokens, 0);
      expect(none.cacheWriteTokens, 0);
      // Odd values are ignored.
      final odd = InferenceUsage.fromJson({
        'prompt_tokens': 5,
        'prompt_tokens_details': {'cached_tokens': 'many'},
      })!;
      expect(odd.cachedTokens, 0);
    });

    test('a turn reports them', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, _campaignId);
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          model: previousDefaultModel,
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            await utf8.decoder.bind(body).join();
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': 'Rain.', 'proposals': []}),
              ),
              'data: ${jsonEncode({
                'choices': [],
                'usage': {
                  'prompt_tokens': 3100,
                  'completion_tokens': 90,
                  'cost': 0.001,
                  'prompt_tokens_details': {'cached_tokens': 2983, 'cache_write_tokens': 0},
                },
              })}',
              openRouterDone,
            ]);
          }),
        ),
      );
      final events = await provider
          .stream(TurnTrace('r'), campaignId: _campaignId, playerInput: 'look')
          .toList();
      final usage = events.whereType<TurnUsage>().single;
      expect(usage.promptTokens, 3100);
      expect(usage.cachedTokens, 2983);
      expect(usage.cacheWriteTokens, 0);
    });

    test('the session cost shows them', () {
      final cost = const SessionCost()
          .add(
            const TurnUsage(
              model: 'm',
              promptTokens: 3100,
              completionTokens: 100,
              cost: 0.0112,
              cacheWriteTokens: 2983,
            ),
          )
          .add(
            const TurnUsage(
              model: 'm',
              promptTokens: 3200,
              completionTokens: 100,
              cost: 0.001,
              cachedTokens: 2983,
            ),
          );
      expect(cost.cachedTokens, 2983);
      expect(
        cost.summary,
        'Session cost ≈ \$0.012 · 2 requests · '
        '6.5k pieces of text, 6.3k in (3.0k cached)',
      );

      // With none cached, as before.
      expect(
        const SessionCost()
            .add(
              const TurnUsage(
                model: 'm',
                promptTokens: 900,
                completionTokens: 100,
              ),
            )
            .summary,
        'Session usage · 1 request · 1.0k pieces of text',
      );
      // A provider with no cost (Anthropic's own API) shows them too.
      expect(
        const SessionCost()
            .add(
              const TurnUsage(
                model: 'm',
                promptTokens: 3200,
                completionTokens: 100,
                cachedTokens: 2983,
              ),
            )
            .summary,
        'Session usage · 1 request · 3.3k pieces of text, 3.2k in (3.0k cached)',
      );
    });
  });
}
