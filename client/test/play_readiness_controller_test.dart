// Whether a campaign can play (#574): the key check, the campaign's
// provider, the opening gate and the default models notice, without the
// play screen.
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/conversation/play_readiness_controller.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

const _campaignId = 'campaign';

/// A campaign whose model settings cannot be read.
class _UnreadableModelSettings extends CampaignModelSettingsService {
  _UnreadableModelSettings() : super(MemoryDatabase());

  @override
  Future<CampaignModelSettings> load(String campaignId) async =>
      throw StateError('unreadable');
}

/// Default models whose writes fail with [error].
class _FailingDefaults implements DefaultModelsService {
  _FailingDefaults(this.error);

  final Object error;

  @override
  Future<DefaultModelsCheck?> check(
    String campaignId, {
    required bool advanced,
  }) async => const DefaultModelsCheck(differences: [], fingerprint: 'f');

  @override
  Future<bool> useDefaults(String campaignId) async => throw error;

  @override
  Future<void> dontAsk(String campaignId, DefaultModelsCheck check) async =>
      throw error;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late MemoryDatabase database;
  late InMemorySecureKeyStore keys;
  late CampaignModelSettingsService modelSettings;

  setUp(() async {
    database = MemoryDatabase();
    keys = InMemorySecureKeyStore();
    modelSettings = CampaignModelSettingsService(database);
    await saveCampaignRows(
      database,
      _campaignId,
      campaign: {
        'prompt_settings': {
          'model_settings': const CampaignModelSettings().toJson(),
        },
      },
    );
  });

  /// Sets the campaign's provider.
  Future<void> useProvider(String provider) =>
      modelSettings.set(_campaignId, CampaignModelSettings(provider: provider));

  PlayReadinessController readiness({
    bool direct = true,
    SecureKeyStore? keyStore,
    bool noKeyStore = false,
    ModelRouter? providers,
    CampaignModelSettingsService? settings,
    DefaultModelsService? defaultModels,
  }) {
    final controller = PlayReadinessController(
      campaignId: _campaignId,
      direct: direct,
      keyStore: noKeyStore ? null : keyStore ?? keys,
      providers: providers,
      modelSettings: settings ?? modelSettings,
      defaultModels: defaultModels,
    );
    addTearDown(controller.dispose);
    return controller;
  }

  group('the key check', () {
    test('checks nothing offline', () async {
      await keys.writeOpenRouterKey('sk-or-v1-test');
      final controller = readiness(direct: false);

      await controller.checkConnection();

      expect(controller.connected, isNull);
      expect(controller.canPlay, isTrue);
    });

    test('checks nothing without a key store', () async {
      final controller = readiness(noKeyStore: true);

      await controller.checkConnection();

      expect(controller.connected, isNull);
      expect(controller.canPlay, isTrue);
    });

    test('an OpenRouter campaign plays with a key saved', () async {
      await keys.writeOpenRouterKey('sk-or-v1-test');
      final controller = readiness();
      var notified = 0;
      controller.addListener(() => notified++);

      await controller.checkConnection();

      expect(controller.connected, isTrue);
      expect(controller.providerName, isNull);
      expect(controller.canPlay, isTrue);
      expect(notified, 1);

      // The same answer again tells nobody.
      await controller.checkConnection();
      expect(notified, 1);
    });

    test('an OpenRouter campaign waits without a key (#323)', () async {
      final controller = readiness();

      await controller.checkConnection();

      expect(controller.connected, isFalse);
      expect(controller.canPlay, isFalse);
    });

    test('a key that cannot be read counts as missing', () async {
      final controller = readiness(
        keyStore: FakeKeyStore(readError: StateError('locked')),
      );

      await controller.checkConnection();

      expect(controller.connected, isFalse);
    });

    test("checks the campaign's own provider and names it (#446)", () async {
      await useProvider('groq');
      final controller = readiness(providers: testRouter(keys));

      await controller.checkConnection();
      expect(controller.connected, isFalse);
      expect(controller.providerName, 'Groq');
      expect(controller.providerUnknown, isFalse);

      await keys.writeProviderKey('groq', 'gsk-test');
      await controller.checkConnection();
      expect(controller.connected, isTrue);
    });

    test('a provider no longer on this device is unknown (#447)', () async {
      await useProvider('removed-custom');
      final controller = readiness(providers: testRouter(keys));

      await controller.checkConnection();

      expect(controller.connected, isFalse);
      expect(controller.providerUnknown, isTrue);
    });

    test(
      'the provider is OpenRouter without a router or when unreadable',
      () async {
        await useProvider('groq');
        expect(await readiness().campaignProvider(), openRouterProviderId);
        expect(
          await readiness(
            providers: testRouter(keys),
            settings: _UnreadableModelSettings(),
          ).campaignProvider(),
          openRouterProviderId,
        );
        expect(
          await readiness(providers: testRouter(keys)).campaignProvider(),
          'groq',
        );
      },
    );

    test('a recheck says when play just became possible', () async {
      final controller = readiness();
      // Unknown before the first check: nothing was held back.
      expect(await controller.recheckConnection(), isFalse);

      expect(await controller.recheckConnection(), isFalse);
      await keys.writeOpenRouterKey('sk-or-v1-test');
      expect(await controller.recheckConnection(), isTrue);
      expect(await controller.recheckConnection(), isFalse);
    });

    test('a new turn error checks the key again, once', () async {
      final store = FakeKeyStore(key: 'sk-or-v1-test');
      final controller = readiness(keyStore: store);
      await controller.checkConnection();
      final reads = store.reads;

      controller.turnErrorChanged(hasError: true);
      await pumpEventQueue();
      expect(store.reads, reads + 1);

      controller.turnErrorChanged(hasError: true);
      await pumpEventQueue();
      expect(store.reads, reads + 1);

      controller.turnErrorChanged(hasError: false);
      controller.turnErrorChanged(hasError: true);
      await pumpEventQueue();
      expect(store.reads, reads + 2);
    });

    test('a check that ends after dispose changes nothing', () async {
      await keys.writeOpenRouterKey('sk-or-v1-test');
      final controller = PlayReadinessController(
        campaignId: _campaignId,
        direct: true,
        keyStore: keys,
        modelSettings: modelSettings,
      );

      final check = controller.checkConnection();
      controller.dispose();

      await expectLater(check, completes);
    });
  });

  group('the default models notice (#510)', () {
    late DefaultModelsService defaultModels;

    setUp(() async {
      await keys.writeOpenRouterKey('sk-or-v1-test');
      await keys.writeProviderKey('groq', 'gsk-test');
      final defaults = DefaultPromptSettingsStore(
        LocalSettingsRepository(database),
      );
      await defaults.save(
        const CampaignPromptSettings(
          storyTone: '',
          modelSettings: CampaignModelSettings(provider: 'groq'),
        ),
      );
      defaultModels = DefaultModelsService(
        defaults: defaults,
        campaigns: modelSettings,
        router: testRouter(keys),
        database: database,
      );
    });

    test('shows when the campaign differs from the defaults', () async {
      final controller = readiness(defaultModels: defaultModels);

      await controller.checkDefaults();

      expect(controller.defaultsCheck, isNotNull);
    });

    test('is not checked offline', () async {
      final controller = readiness(direct: false, defaultModels: defaultModels);

      await controller.checkDefaults();

      expect(controller.defaultsCheck, isNull);
    });

    test('Keep hides it until the screen opens again', () async {
      final controller = readiness(defaultModels: defaultModels);
      await controller.checkDefaults();

      controller.keepModels();
      expect(controller.defaultsCheck, isNull);
      await controller.checkDefaults();
      expect(controller.defaultsCheck, isNull);

      final reopened = readiness(defaultModels: defaultModels);
      await reopened.checkDefaults();
      expect(reopened.defaultsCheck, isNotNull);
    });

    test("Don't ask hides it for this campaign", () async {
      final controller = readiness(defaultModels: defaultModels);
      await controller.checkDefaults();

      await controller.dontAskDefaults(controller.defaultsCheck!);

      expect(controller.defaultsCheck, isNull);
      final reopened = readiness(defaultModels: defaultModels);
      await reopened.checkDefaults();
      expect(reopened.defaultsCheck, isNull);
    });

    test("a failed Don't ask still hides it for this visit", () async {
      final controller = readiness(
        defaultModels: _FailingDefaults(StateError('disk full')),
      );
      await controller.checkDefaults();

      await controller.dontAskDefaults(controller.defaultsCheck!);

      expect(controller.defaultsCheck, isNull);
    });

    test('Use my defaults switches the campaign and hides it', () async {
      final controller = readiness(
        providers: testRouter(keys),
        defaultModels: defaultModels,
      );
      await controller.checkDefaults();

      expect(await controller.useDefaults(), isNull);

      expect(controller.defaultsCheck, isNull);
      expect(await controller.campaignProvider(), 'groq');
    });

    test('a failed Use my defaults says why and keeps the notice', () async {
      final missing = readiness(
        defaultModels: _FailingDefaults(
          const CampaignModelSettingsException('Campaign not found.'),
        ),
      );
      await missing.checkDefaults();
      expect(await missing.useDefaults(), 'Campaign not found.');
      expect(missing.defaultsCheck, isNotNull);

      final failing = readiness(
        defaultModels: _FailingDefaults(
          PlatformException(code: 'io', message: 'disk'),
        ),
      );
      await failing.checkDefaults();
      expect(
        await failing.useDefaults(),
        'The default models could not be used.',
      );
      expect(failing.defaultsCheck, isNotNull);
    });
  });
}
