// Free limits and a backup provider (#448, epic #449): a provider's "too
// many requests" or "quota used up" reply becomes a clear message that names
// the provider, when to retry and its free limits; a campaign's backup plays
// the turn once, only before any narration arrived; turn events record it.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/rate_limits.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/user_messages.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';
import 'support/sse.dart';

const _openRouterKey = 'sk-or-v1-limits0123456789abcdef';
const _groqKey = 'gsk_limits0123456789abcdef';
const _campaignId = 'c';

const _groq = InferenceProvider(
  id: 'groq',
  name: 'Groq',
  baseUrl: 'https://api.groq.com/openai/v1',
);

http.StreamedResponse _sse(String text) =>
    sseResponse([openRouterDelta(text), openRouterDone]);

http.StreamedResponse _status(
  int status,
  String body, {
  Map<String, String> headers = const {},
}) => http.StreamedResponse(
  Stream.value(utf8.encode(body)),
  status,
  headers: headers,
);

const _groqRateBody =
    '{"error":{"message":"Rate limit reached for model llama in organization '
    'org_secret on requests per minute (RPM)","type":"requests",'
    '"code":"rate_limit_exceeded"}}';

const _openRouterDailyBody =
    '{"error":{"message":"Rate limit exceeded: free-models-per-day","code":429}}';

/// One request a fake provider received.
class _Sent {
  _Sent(this.url, this.authorization, this.body);

  final Uri url;
  final String? authorization;
  final Map<String, dynamic> body;

  String get host => url.host;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('recognising a free limit', () {
    test('every 429 is a limit; a quota when its body says so', () {
      expect(limitKindOf(429, ''), LimitKind.rate);
      expect(limitKindOf(429, _groqRateBody), LimitKind.rate);
      expect(limitKindOf(429, _openRouterDailyBody), LimitKind.quota);
      expect(
        limitKindOf(429, '{"error":{"status":"RESOURCE_EXHAUSTED"}}'),
        LimitKind.quota,
      );
    });

    test('402 and 403 only when the body names a quota or rate limit', () {
      expect(limitKindOf(403, '{"error":"invalid api key"}'), isNull);
      expect(limitKindOf(403, '{"error":"Insufficient permissions"}'), isNull);
      expect(limitKindOf(402, 'Insufficient credits'), isNull);
      expect(
        limitKindOf(402, '{"error":{"code":"insufficient_quota"}}'),
        LimitKind.quota,
      );
      expect(
        limitKindOf(403, 'You exceeded your current quota'),
        LimitKind.quota,
      );
      expect(limitKindOf(403, 'Rate limit exceeded'), LimitKind.rate);
      expect(limitKindOf(500, 'quota'), isNull);
      expect(limitKindOf(400, 'rate limit'), isNull);
    });

    test('an error inside a stream is a limit only when it says so', () {
      expect(
        streamErrorLimitKind({'code': 429, 'message': 'slow down'}),
        LimitKind.rate,
      );
      expect(streamErrorLimitKind({'code': '429'}), LimitKind.rate);
      expect(
        streamErrorLimitKind({'code': 'rate_limit_exceeded'}),
        LimitKind.rate,
      );
      expect(
        streamErrorLimitKind({'code': 429, 'message': 'free-models-per-day'}),
        LimitKind.quota,
      );
      expect(
        streamErrorLimitKind({'code': 'insufficient_quota'}),
        LimitKind.quota,
      );
      expect(
        streamErrorLimitKind({'code': 500, 'message': 'rate limit'}),
        isNull,
      );
      expect(streamErrorLimitKind('boom'), isNull);
    });

    test('Retry-After in seconds or as an HTTP date', () {
      final now = DateTime.utc(2026, 12, 11, 12);
      expect(parseRetryAfter('30'), const Duration(seconds: 30));
      expect(parseRetryAfter(' 0 '), Duration.zero);
      expect(
        parseRetryAfter('Fri, 11 Dec 2026 12:02:00 GMT', now: now),
        const Duration(minutes: 2),
      );
      expect(
        parseRetryAfter('Fri, 11 Dec 2026 11:00:00 GMT', now: now),
        Duration.zero,
        reason: 'a date in the past is no wait',
      );
      expect(parseRetryAfter(null), isNull);
      expect(parseRetryAfter('soon'), isNull);
      expect(parseRetryAfter('-5'), isNull);
      expect(parseRetryAfter('99999999'), isNull, reason: 'over a week');
    });

    test('waits are rounded up into words', () {
      expect(waitWording(const Duration(milliseconds: 200)), 'a second');
      expect(waitWording(const Duration(seconds: 30)), '30 seconds');
      expect(waitWording(const Duration(seconds: 61)), '2 minutes');
      expect(waitWording(const Duration(seconds: 60)), 'a minute');
      expect(waitWording(const Duration(hours: 5)), 'about 5 hours');
    });

    test('the message names the provider, the wait and its limits', () {
      expect(
        rateLimitMessage(
          provider: 'Groq',
          kind: LimitKind.rate,
          retryAfter: const Duration(seconds: 30),
          limits: const ProviderLimits(
            rate: '30 RPM; 8K TPM',
            quota: '1,000 requests/day',
          ),
        ),
        "Groq's free limit was reached: too many requests for now. "
        'Try again in 30 seconds. '
        "Groq's free limits: 30 requests a minute; 8K tokens a minute; "
        '1,000 requests a day.',
      );
      expect(
        rateLimitMessage(provider: 'Groq', kind: LimitKind.rate),
        "Groq's free limit was reached: too many requests for now. "
        'Wait a minute, then try again.',
      );
      expect(
        rateLimitMessage(provider: 'OpenRouter', kind: LimitKind.quota),
        "OpenRouter's free quota is used up for now. Try again after it "
        'resets, or choose another provider.',
      );
    });
  });

  group('the client', () {
    InferenceClient client(http.StreamedResponse Function() reply) =>
        InferenceClient(
          provider: _groq,
          readKey: () async => _groqKey,
          httpClient: MockClient.streaming((_, __) async => reply()),
        );

    Future<InferenceException> streamError(InferenceClient client) => client
        .streamGenerate(systemPrompt: 's', userMessage: 'u')
        .drain<void>()
        .then<InferenceException>(
          (_) => fail('no error'),
          onError: (Object error) => error as InferenceException,
        );

    test('a 429 with Retry-After says when to retry', () async {
      final error = await streamError(
        client(
          () => _status(429, _groqRateBody, headers: {'retry-after': '30'}),
        ),
      );

      expect(error.code, 'provider_rate_limited');
      expect(error.isLimit, isTrue);
      expect(error.httpStatus, 429);
      expect(error.retryAfter, const Duration(seconds: 30));
      expect(error.message, contains("Groq's free limit was reached"));
      expect(error.message, contains('Try again in 30 seconds'));
      expect(
        error.message,
        isNot(contains('org_secret')),
        reason: "the provider's body is never shown",
      );
    });

    test('a 429 without Retry-After asks the player to wait', () async {
      final error = await streamError(client(() => _status(429, '')));

      expect(error.retryAfter, isNull);
      expect(error.message, contains('Wait a minute, then try again.'));
    });

    test('a quota body, not streamed, is a quota', () async {
      final quota = InferenceClient(
        provider: _groq,
        readKey: () async => _groqKey,
        httpClient: MockClient(
          (_) async => http.Response(
            '{"error":{"code":"insufficient_quota","message":"You exceeded '
            'your current quota"}}',
            403,
          ),
        ),
      );
      final error = await quota
          .generate(systemPrompt: 's', userMessage: 'u')
          .then<InferenceException>(
            (_) => fail('no error'),
            onError: (Object error) => error as InferenceException,
          );

      expect(error.code, 'provider_quota_exhausted');
      expect(error.limit, LimitKind.quota);
      expect(error.message, contains("Groq's free quota is used up"));
    });

    test('a 403 that is not a quota is still a rejected key', () async {
      final error = await streamError(
        client(() => _status(403, '{"error":"invalid api key"}')),
      );

      expect(error.code, 'provider_auth');
      expect(error.isLimit, isFalse);
    });

    test('a limit reported inside the stream is a limit', () async {
      final error = await streamError(
        client(
          () => sseResponse(
            [
              'data: ${jsonEncode({
                'error': {'code': 429, 'message': 'Rate limit exceeded'},
              })}',
            ],
            headers: {'retry-after': '12'},
          ),
        ),
      );

      expect(error.code, 'provider_rate_limited');
      expect(error.retryAfter, const Duration(seconds: 12));
    });

    test('withLimits quotes the catalog in plain words', () {
      final error = InferenceException.limitReached(
        'Groq',
        LimitKind.rate,
      ).withLimits(const ProviderLimits(rate: '30 RPM'));

      expect(
        error.message,
        endsWith("Groq's free limits: 30 requests a minute."),
      );
      expect(error.code, 'provider_rate_limited');
      const other = InferenceException('x');
      expect(
        other.withLimits(const ProviderLimits(rate: '1 RPM')),
        same(other),
      );
    });
  });

  group('stored backup', () {
    test('a campaign without one reads and writes as before', () {
      final settings = CampaignModelSettings.fromJson(const {
        'model': 'openai/gpt-4o',
        'temperature': null,
        'max_output_tokens': null,
      });

      expect(settings.backup, isNull);
      expect(settings.toJson(), {
        'model': 'openai/gpt-4o',
        'temperature': null,
        'max_output_tokens': null,
      });
    });

    test('a backup round-trips; a damaged one reads as none', () {
      const settings = CampaignModelSettings(
        provider: 'groq',
        backup: ModelChoice(provider: 'cerebras', model: 'llama3.1-8b'),
      );
      final json = jsonDecode(jsonEncode(settings.toJson()));

      expect(json['backup'], {'provider': 'cerebras', 'model': 'llama3.1-8b'});
      expect(CampaignModelSettings.fromJson(json).backup, settings.backup);
      expect(
        CampaignModelSettings.fromJson(const {'backup': 'groq'}).backup,
        isNull,
      );
      expect(
        CampaignModelSettings.fromJson(const {
          'backup': {'provider': 'Not An ID'},
        }).backup,
        const ModelChoice(),
        reason: 'a bad provider ID reads as OpenRouter, as for tasks',
      );
      expect(settings.copyWith(backup: null).backup, isNull);
      expect(settings.copyWith(provider: 'mistral').backup, settings.backup);
    });

    test('the engine never reads the backup', () {
      final engine = enginePromptSettings({
        'model_settings': const CampaignModelSettings(
          backup: ModelChoice(provider: 'groq'),
        ).toJson(),
      });

      expect((engine['model_settings'] as Map).keys, isNot(contains('backup')));
    });

    test('the settings service keeps it; export and import carry it', () async {
      final from = MemoryDatabase();
      await saveCampaignRows(from, _campaignId);
      const chosen = CampaignModelSettings(
        provider: 'groq',
        backup: ModelChoice(model: 'openai/gpt-4o-mini'),
      );
      await CampaignModelSettingsService(from).set(_campaignId, chosen);
      expect(
        (await CampaignModelSettingsService(from).load(_campaignId)).backup,
        chosen.backup,
      );

      final bundle = CampaignBundle.decode(
        await CampaignPorter(from).export([_campaignId]),
      );
      final to = MemoryDatabase();
      final porter = CampaignPorter(to);
      await porter.apply(await porter.plan(bundle));

      final campaigns = await to.list('campaigns');
      final loaded = await CampaignModelSettingsService(to)
          .load(campaigns.single['id'] as String);
      expect(loaded.backup, chosen.backup);
    });
  });

  group('ModelRouter.backupOf', () {
    late InMemorySecureKeyStore keys;

    setUp(() async {
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey(_openRouterKey);
      await keys.writeProviderKey('groq', _groqKey);
    });

    test('none, the same choice, not ready, or ready', () async {
      final router = testRouter(keys);

      expect(
        (await router.backupOf(const CampaignModelSettings())).state,
        BackupState.none,
      );
      expect(
        (await router.backupOf(
          const CampaignModelSettings(
            provider: 'groq',
            model: 'llama-3.3-70b',
            backup: ModelChoice(provider: 'groq'),
          ),
        )).state,
        BackupState.same,
        reason: "the backup's default model is the turns' model",
      );
      final noKey = await router.backupOf(
        const CampaignModelSettings(backup: ModelChoice(provider: 'mistral')),
      );
      expect(noKey.state, BackupState.notReady);
      expect(noKey.providerName, 'Mistral');
      expect(
        (await router.backupOf(
          const CampaignModelSettings(
            backup: ModelChoice(provider: 'gone-provider'),
          ),
        )).state,
        BackupState.notReady,
      );
      await keys.writeProviderKey('cloudflare-workers-ai', 'cf-key');
      expect(
        (await router.backupOf(
          const CampaignModelSettings(
            backup: ModelChoice(provider: 'cloudflare-workers-ai'),
          ),
        )).state,
        BackupState.notReady,
        reason: 'its account ID is missing',
      );

      final ready = await router.backupOf(
        const CampaignModelSettings(
          provider: 'groq',
          backup: ModelChoice(model: 'openai/gpt-4o'),
        ),
      );
      expect(ready.state, BackupState.ready);
      expect(ready.providerId, openRouterProviderId);
      expect(ready.task!.client.provider.id, openRouterProviderId);
      expect(ready.task!.modelOrDefault, 'openai/gpt-4o');
    });

    test('the same provider with another model is a backup', () async {
      final ready = await testRouter(keys).backupOf(
        const CampaignModelSettings(
          provider: 'groq',
          model: 'llama-3.3-70b',
          backup: ModelChoice(provider: 'groq', model: 'vision-1'),
        ),
      );

      expect(ready.state, BackupState.ready);
      expect(ready.task!.modelOrDefault, 'vision-1');
    });

    test('a single client has no backup', () async {
      final single = SingleClientModels(
        InferenceClient(provider: _groq, readKey: () async => _groqKey),
      );

      expect((await single.backupFor(_campaignId)).state, BackupState.none);
    });
  });

  group('a turn that reaches a free limit', () {
    late MemoryDatabase database;
    late InMemorySecureKeyStore keys;
    late List<_Sent> sent;
    late AppServices services;
    late Map<String, http.StreamedResponse Function()> replies;

    setUp(() async {
      database = MemoryDatabase();
      keys = InMemorySecureKeyStore();
      await keys.writeOpenRouterKey(_openRouterKey);
      await keys.writeProviderKey('groq', _groqKey);
      sent = [];
      replies = {
        'api.groq.com': () => _sse(storyReply('The tide turns.')),
        'openrouter.ai': () => _sse(storyReply('The backup speaks.')),
      };
      services = AppServices(
        mode: ProviderMode.direct,
        database: database,
        keyStore: keys,
        httpClient: MockClient.streaming((request, body) async {
          final text = await utf8.decoder.bind(body).join();
          sent.add(
            _Sent(
              request.url,
              request.headers['Authorization'],
              jsonDecode(text) as Map<String, dynamic>,
            ),
          );
          return replies[request.url.host]?.call() ??
              http.StreamedResponse(const Stream.empty(), 404);
        }),
      );
      // Narrative play asks for no check first.
      await saveCampaignRows(
        database,
        _campaignId,
        campaign: {'play_style': 'narrative'},
      );
    });

    tearDown(() => services.close());

    Future<void> choose(CampaignModelSettings settings) =>
        services.campaignModelSettingsService!.set(_campaignId, settings);

    /// Plays one turn: its events, and the error it failed with.
    Future<(List<TurnEvent>, TurnStreamException?)> play() async {
      final events = <TurnEvent>[];
      TurnStreamException? error;
      try {
        await services.turnStream
            .streamTurnEvents(campaignId: _campaignId, playerInput: 'I wait.')
            .forEach(events.add);
      } on TurnStreamException catch (caught) {
        error = caught;
      }
      return (events, error);
    }

    Future<Map<String, Object?>> lastTurnEvent() async {
      await services.turnEvents.flush();
      return (await services.turnEvents.load()).firstWhere(
        (event) => event['event'] == 'turn_stream',
      );
    }

    String narration(List<TurnEvent> events) => [
      for (final event in events)
        if (event is TurnNarration) event.text,
    ].join();

    test('a 429 with Retry-After and no backup: a clear message', () async {
      replies['api.groq.com'] = () =>
          _status(429, _groqRateBody, headers: {'retry-after': '30'});
      await choose(const CampaignModelSettings(provider: 'groq'));

      final (events, error) = await play();

      expect(narration(events), isEmpty);
      expect(error!.code, 'provider_rate_limited');
      expect(error.httpStatus, 429);
      expect(error.message, startsWith("Groq's free limit was reached"));
      expect(error.message, contains('Try again in 30 seconds.'));
      expect(
        error.message,
        contains('30 requests a minute'),
        reason: "the bundled catalog's limits, in plain words",
      );
      expect(playerMessage(error), error.message);
      expect(sent, hasLength(1));
      expect(await services.turnStream.loadTurns(_campaignId), isEmpty);
      final event = await lastTurnEvent();
      expect(event['category'], 'provider_rate_limited');
      expect(event['provider'], 'groq');
      expect(event['limit'], 'rate');
      expect(event['limit_provider'], 'groq');
      expect(event['retry_after_s'], 30);
      expect(event['backup'], 'none');
      expect(event['backup_provider'], isNull);
    });

    test(
      "OpenRouter's daily quota, without Retry-After: a clear message",
      () async {
        replies['openrouter.ai'] = () => _status(429, _openRouterDailyBody);

        final (_, error) = await play();

        expect(error!.code, 'provider_quota_exhausted');
        expect(error.message, startsWith("OpenRouter's free quota is used up"));
        expect(error.message, contains('Try again after it resets'));
        expect(error.message, contains('50 requests a day'));
        final event = await lastTurnEvent();
        expect(event['limit'], 'quota');
        expect(event['retry_after_s'], isNull);
      },
    );

    test('the backup plays the turn, once', () async {
      replies['api.groq.com'] = () => _status(429, _groqRateBody);
      await choose(
        const CampaignModelSettings(
          provider: 'groq',
          model: 'llama-3.3-70b-versatile',
          backup: ModelChoice(model: 'openai/gpt-4o'),
        ),
      );

      final (events, error) = await play();

      expect(error, isNull);
      expect(narration(events), 'The backup speaks.');
      expect(
        events.whereType<TurnStateOutcome>().map((e) => e.summary),
        contains(
          "Groq's free limit was reached, so this turn is played "
          'with OpenRouter.',
        ),
      );
      expect([for (final s in sent) s.host], ['api.groq.com', 'openrouter.ai']);
      expect(sent[0].authorization, 'Bearer $_groqKey');
      expect(sent[1].authorization, 'Bearer $_openRouterKey');
      expect(sent[1].body['model'], 'openai/gpt-4o');
      expect(
        sent[1].body['messages'],
        sent[0].body['messages'],
        reason: 'the same prompt, sent again',
      );
      // Reported once (#471): the resend is the same prompt.
      final prompts = events.whereType<TurnPromptSent>().toList();
      expect(prompts, hasLength(1));
      expect(
        jsonDecode(
          jsonEncode([
            for (final message in prompts.single.prompt.messages)
              message.toJson(),
          ]),
        ),
        sent[1].body['messages'],
      );
      final turns = await services.turnStream.loadTurns(_campaignId);
      expect(turns, hasLength(1));
      expect(turns.single.narration, 'The backup speaks.');
      final event = await lastTurnEvent();
      expect(event['outcome'], 'ok');
      expect(event['provider'], openRouterProviderId);
      expect(event['model'], 'openai/gpt-4o');
      expect(event['limit'], 'rate');
      expect(event['limit_provider'], 'groq');
      expect(event['backup'], 'used');
      expect(event['backup_provider'], openRouterProviderId);
      final text = jsonEncode(event);
      expect(text, isNot(contains(_groqKey)));
      expect(text, isNot(contains(_openRouterKey)));
      expect(text, isNot(contains('I wait.')));
    });

    test('a backup that reaches its limit too: no second switch', () async {
      replies['api.groq.com'] = () => _status(429, _groqRateBody);
      replies['openrouter.ai'] = () => _status(429, _openRouterDailyBody);
      await choose(
        const CampaignModelSettings(provider: 'groq', backup: ModelChoice()),
      );

      final (events, error) = await play();

      expect(narration(events), isEmpty);
      expect([for (final s in sent) s.host], ['api.groq.com', 'openrouter.ai']);
      expect(error!.message, startsWith("OpenRouter's free quota is used up"));
      expect(error.message, contains('after Groq reached its free limit'));
      final event = await lastTurnEvent();
      expect(event['backup'], 'limited');
      expect(event['limit_provider'], 'groq');
    });

    test('a backup that is not ready is not tried', () async {
      replies['api.groq.com'] = () => _status(429, _groqRateBody);
      await choose(
        const CampaignModelSettings(
          provider: 'groq',
          backup: ModelChoice(provider: 'cerebras'),
        ),
      );

      final (_, error) = await play();

      expect(sent, hasLength(1));
      expect(error!.message, startsWith("Groq's free limit was reached"));
      expect(error.message, contains('The backup, Cerebras, cannot play now'));
      final event = await lastTurnEvent();
      expect(event['backup'], 'not_ready');
      expect(event['backup_provider'], 'cerebras');
    });

    test('a backup that is the same choice is not tried', () async {
      replies['api.groq.com'] = () => _status(429, _groqRateBody);
      await choose(
        const CampaignModelSettings(
          provider: 'groq',
          model: 'llama',
          backup: ModelChoice(provider: 'groq', model: 'llama'),
        ),
      );

      final (_, error) = await play();

      expect(sent, hasLength(1));
      expect(error!.code, 'provider_rate_limited');
      expect((await lastTurnEvent())['backup'], 'same_as_turns');
    });

    test(
      'a limit after narration began: no retry, no narration twice',
      () async {
        replies['api.groq.com'] = () => sseResponse([
          openRouterDelta('{"narration": "The tide turns, and '),
          'data: ${jsonEncode({
            'error': {'code': 429, 'message': 'Rate limit exceeded'},
          })}',
        ]);
        await choose(
          const CampaignModelSettings(provider: 'groq', backup: ModelChoice()),
        );

        final (events, error) = await play();

        expect(narration(events), 'The tide turns, and ');
        expect(narration(events), isNot(contains('The backup speaks.')));
        expect([for (final s in sent) s.host], ['api.groq.com']);
        expect(error!.code, 'provider_rate_limited');
        expect(error.message, contains('the backup was not used'));
        expect(await services.turnStream.loadTurns(_campaignId), isEmpty);
        expect((await lastTurnEvent())['backup'], 'narration_started');
      },
    );

    // A 5xx is sent again, then switches (#530; see transient_retry_test).
    test('other failures never switch', () async {
      replies['api.groq.com'] = () => _status(401, 'bad key');
      await choose(
        const CampaignModelSettings(provider: 'groq', backup: ModelChoice()),
      );

      final (_, error) = await play();

      expect(sent, hasLength(1));
      expect(error!.code, 'provider_auth');
      final event = await lastTurnEvent();
      expect(event.containsKey('backup'), isFalse);
      expect(event['provider'], 'groq');
    });

    test('a turn with a check switches before the check, once', () async {
      // An adventure campaign asks whether a check is needed first.
      await saveCampaignRows(database, _campaignId);
      var groqCalls = 0;
      replies['api.groq.com'] = () {
        groqCalls++;
        return _status(429, _groqRateBody);
      };
      var openRouterCalls = 0;
      replies['openrouter.ai'] = () => openRouterCalls++ == 0
          ? _sse('{"check": null}')
          : _sse(storyReply('The backup speaks.'));
      await choose(
        const CampaignModelSettings(provider: 'groq', backup: ModelChoice()),
      );

      final (events, error) = await play();

      expect(error, isNull);
      expect(narration(events), 'The backup speaks.');
      expect(groqCalls, 1);
      expect(openRouterCalls, 2, reason: 'the check, then the narration');
      expect(
        events.whereType<TurnStateOutcome>().where(
          (e) => e.summary.contains('played with OpenRouter'),
        ),
        hasLength(1),
      );
    });
  });
}
