// A small provider catalog and a model router over it, for tests of
// provider and model choice (#446).
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_models.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'fakes.dart';
import 'memory_database.dart';

/// A small catalog: Groq and Mistral list models, Cloudflare needs its
/// account ID.
ProviderCatalog testCatalog() => ProviderCatalog(
      providers: [
        CatalogProvider(
          id: 'groq',
          name: 'Groq',
          tier: ProviderTier.permanent,
          baseUrl: 'https://api.groq.com/openai/v1',
          verified: DateTime.utc(2026, 12, 10),
          models: const [
            CatalogModel(
                id: 'llama-3.3-70b',
                name: 'Llama 3.3 70B',
                contextLength: 131072),
            CatalogModel(
                id: 'vision-1',
                name: 'Vision One',
                contextLength: 8000,
                vision: true),
          ],
        ),
        CatalogProvider(
          id: 'mistral',
          name: 'Mistral',
          tier: ProviderTier.permanent,
          baseUrl: 'https://api.mistral.test/v1',
          verified: DateTime.utc(2026, 12, 10),
          models: const [
            CatalogModel(id: 'mistral-small', name: 'Mistral Small'),
          ],
        ),
        CatalogProvider(
          id: 'cloudflare-workers-ai',
          name: 'Cloudflare Workers AI',
          tier: ProviderTier.renewable,
          baseUrl:
              'https://api.cloudflare.com/client/v4/accounts/{account_id}/ai/v1',
          verified: DateTime.utc(2026, 12, 10),
          models: const [CatalogModel(id: '@cf/meta/llama', name: 'Llama')],
        ),
      ],
      verified: DateTime.utc(2026, 12, 10),
      attribution: 'test',
      sourceUrl: 'https://example.test',
      licenseUrl: 'https://example.test',
      changes: '',
      sourceCommit: 'test',
    );

/// A router over [testCatalog] whose clients send through [httpClient], as
/// `AppServices.clientFor` / `clientForCatalog` build them.
ModelRouter testRouter(
  InMemorySecureKeyStore keys, {
  http.Client? httpClient,
  Map<String, CampaignModelSettings> campaigns = const {},
  CampaignModelSettings? defaults,
  Future<CampaignModelSettings?> Function()? readDefaults,
  List<CustomProvider> Function()? customProviders,
  OpenRouterModelList? openRouterModels,
}) {
  final services = AppServices(
    mode: ProviderMode.direct,
    database: MemoryDatabase(),
    keyStore: keys,
    httpClient: httpClient ??
        MockClient((_) async => http.Response('{"data": []}', 200)),
  );
  addTearDown(services.close);
  return ModelRouter(
    keyStore: keys,
    loadCatalog: () async => testCatalog(),
    openRouter: services.clientFor(InferenceProvider.openRouter),
    clientForCatalog: services.clientForCatalog,
    campaignSettings: (id) async => campaigns[id],
    defaultSettings: readDefaults ?? (() async => defaults),
    customProviders: () async => customProviders?.call() ?? const [],
    clientForCustom: services.clientForCustom,
    clientForPaid: services.clientForPaid,
    openRouterModels: () async => openRouterModels,
  );
}
