// The Providers page (#445, epic #449, #1057): My providers, adding and
// removing them, sign-up links, and saving, testing and removing a key for
// each provider. Keys go to an in-memory store and links to a fake opener: no
// test touches real secure storage, %APPDATA% or a browser.
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/providers_controller.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:azerpg_client/services/settings/my_providers_store.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

CatalogProvider _provider(
  String id,
  String name,
  ProviderTier tier, {
  bool card = false,
  bool phone = false,
  String baseUrl = '',
  String rateLimit = '',
  String quota = '',
  String freeOffer = '',
  List<String> flags = const [],
  String extraSetup = '',
}) => CatalogProvider(
  id: id,
  name: name,
  tier: tier,
  baseUrl: baseUrl.isEmpty ? 'https://api.$id.test/v1' : baseUrl,
  verified: DateTime(2026, 12, 10),
  models: const [CatalogModel(id: 'free-model', name: 'Free model')],
  website: 'https://$id.test/',
  keyUrl: 'https://$id.test/keys',
  needsCard: card,
  needsPhone: phone,
  rateLimit: rateLimit,
  quota: quota,
  freeOffer: freeOffer,
  flags: flags,
  extraSetup: extraSetup,
  signup: card ? 'Credit card required' : 'Free account, no card',
  notes: 'Notes about $name.',
);

final _catalog = ProviderCatalog(
  providers: [
    _provider(
      'groq',
      'Groq',
      ProviderTier.permanent,
      rateLimit: '30 RPM; 8K TPM',
      quota: '1,000 requests/day',
    ),
    _provider(
      'cloudflare-workers-ai',
      'Cloudflare Workers AI',
      ProviderTier.permanent,
      baseUrl:
          'https://api.cloudflare.com/client/v4/accounts/{account_id}/ai/v1',
      extraSetup: 'Cloudflare account ID (put in the base URL)',
    ),
    _provider(
      'openrouter',
      'OpenRouter',
      ProviderTier.renewable,
      rateLimit: '20 requests/minute',
    ),
    _provider(
      'phoney',
      'Phoney',
      ProviderTier.renewable,
      phone: true,
      flags: ['logs-prompts'],
    ),
    _provider(
      'trialco',
      'TrialCo',
      ProviderTier.trial,
      card: true,
      freeOffer: r'$5 credit',
      flags: ['limited-time'],
    ),
  ],
  verified: DateTime(2026, 12, 10),
  attribution: 'Awesome Free AI APIs by @RitOnchain, CC BY 4.0',
  sourceUrl: 'https://github.com/RitOnchain/awesome-free-ai-apis',
  licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
  changes: 'Modified by AzeRPG.',
  sourceCommit: 'abc',
);

/// The page with an in-memory store, a fake link opener and fake clients.
class _Harness {
  _Harness({
    ProviderCatalog? catalog,
    this.linkOpens = true,
    SecureKeyStore? keyStore,
    this.defaults,
    this.onContinue,
    this.paid = false,
    this.withRouter = false,
    this.advanced = false,
    this.listed,
  }) : catalog = catalog ?? _catalog,
       keys = keyStore ?? InMemorySecureKeyStore();

  final ProviderCatalog catalog;
  final SecureKeyStore keys;

  /// The in-memory key store, when no other was given.
  InMemorySecureKeyStore get store => keys as InMemorySecureKeyStore;

  /// The default campaign settings, for "Use for stories" (#449).
  final DefaultPromptSettingsStore? defaults;

  /// Makes the page the step before the first campaign.
  final VoidCallback? onContinue;
  final opened = <Uri>[];

  /// The base URL of each client the page asked for, in order.
  final clientUrls = <String>[];

  /// Each key tested before it was saved (#1164).
  final typedKeys = <String?>[];
  bool accepts = true;
  bool unreachable = false;
  bool linkOpens;

  /// Whether the page offers the built-in paid providers (#508).
  final bool paid;

  /// Whether the page gets a model router, which shows Default models
  /// (#510), over the test catalog and [keys].
  final bool withRouter;

  /// Whether the advanced features are on.
  final bool advanced;

  /// What the player added to My providers; null adds every provider of
  /// [catalog] and the paid and voice ones, and empty adds nothing.
  final Set<String>? listed;

  /// Where the added providers are kept.
  final settings = MemoryDatabase();

  /// What a paid provider's key test is answered with.
  int paidStatus = 200;

  /// The key test requests sent to paid providers.
  final paidRequests = <http.Request>[];

  late final controller = ProvidersController(
    keyStore: keys,
    loadCatalog: () async => catalog,
    clientFor: (provider, {readKey}) async {
      // As AppServices.clientForCatalog: setup values from the store.
      final described = provider.toInferenceProvider(
        setup: await keys.readProviderSetup(provider.id),
      );
      clientUrls.add(described.baseUrl);
      if (readKey != null) typedKeys.add(await readKey());
      return FakeOpenRouterClient(accepts: accepts, unreachable: unreachable);
    },
    defaults: defaults,
    myProviders: MyProvidersStore(settings),
    // As AppServices.clientForPaid, over a fake network.
    paidClientFor: paid
        ? (provider, {readKey}) => buildInferenceClient(
            provider.provider,
            readKey: readKey ?? keys.keyReaderFor(provider.id),
            httpClient: MockClient((request) async {
              paidRequests.add(request);
              return http.Response('{"data": []}', paidStatus);
            }),
          )
        : null,
  );

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(1280, 1600),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(controller.dispose);
    await MyProvidersStore(settings).save(
      listed ??
          {
            for (final provider in catalog.providers) provider.id,
            'anthropic',
            'openai',
            'xai',
            'elevenlabs',
          },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ProvidersPage(
          controller: controller,
          openLink: (uri) async {
            opened.add(uri);
            return linkOpens;
          },
          onContinue: onContinue,
          advanced: advanced,
          router: withRouter ? testRouter(store) : null,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Back to the Providers page from any page opened over it.
Future<void> _home(WidgetTester tester) async {
  final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
  while (navigator.canPop()) {
    navigator.pop();
    await tester.pumpAndSettle();
  }
}

/// Opens [name]'s page from My providers.
Future<void> _expand(WidgetTester tester, String name) async {
  await _home(tester);
  await _tap(tester, find.text(name));
}

Future<void> _manage(WidgetTester tester) async {
  await _home(tester);
  await _tap(tester, find.byKey(const Key('providers-manage')));
}

Finder _check(String id) => find.byKey(Key('provider-check-$id'));

bool? _checked(WidgetTester tester, String id) =>
    tester.widget<CheckboxListTile>(_check(id)).value;

Finder _status(String id, String label) => find.descendant(
  of: find.byKey(Key('provider-status-$id')),
  matching: find.text(label),
);

Finder _tile(String id) => find.byKey(ValueKey('provider-$id'));

void main() {
  testWidgets('lists only the suggested providers at first, a line each', (
    tester,
  ) async {
    await _Harness(listed: const {'groq', 'openrouter'}).pump(tester);

    double top(String id) => tester.getTopLeft(_tile(id)).dy;
    // The suggested ones come first.
    expect(top('openrouter'), lessThan(top('groq')));
    expect(_tile('trialco'), findsNothing);
    expect(_status('groq', 'No key'), findsOneWidget);
    // The facts are on the provider's own page.
    expect(find.text('No card'), findsNothing);
    expect(find.byKey(const Key('provider-key-groq')), findsNothing);
  });

  testWidgets('Groq is not suggested, but a player with its key keeps it '
      '(#1164)', (tester) async {
    expect(recommendedProviderIds, ['google-ai-studio', 'openrouter']);
    final fresh = _Harness(listed: recommendedProviderIds.toSet());
    await fresh.pump(tester);
    expect(_tile('groq'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    final holder = _Harness(listed: recommendedProviderIds.toSet());
    await holder.store.writeProviderKey('groq', 'gsk-old');
    await holder.pump(tester);
    expect(_tile('groq'), findsOneWidget);
    expect(holder.controller.canPlay('groq'), isTrue);
  });

  testWidgets('a provider with a key is listed though never added', (
    tester,
  ) async {
    final harness = _Harness(listed: const {});
    await harness.store.writeProviderKey('trialco', 't-1');
    await harness.pump(tester);

    expect(_tile('trialco'), findsOneWidget);
    expect(_tile('groq'), findsNothing);
  });

  testWidgets('ticking adds a provider and unticking takes it out, kept', (
    tester,
  ) async {
    final harness = _Harness(listed: const {'groq'});
    await harness.pump(tester);
    await _manage(tester);

    expect(_checked(tester, 'groq'), isTrue);
    expect(_checked(tester, 'phoney'), isFalse);
    expect(
      find.descendant(
        of: _check('phoney'),
        matching: find.text('Logs your prompts'),
      ),
      findsOneWidget,
    );
    await _tap(tester, _check('phoney'));
    await _tap(tester, _check('groq'));
    await _home(tester);

    expect(_tile('phoney'), findsOneWidget);
    expect(_tile('groq'), findsNothing);
    expect(await MyProvidersStore(harness.settings).load(), {'phoney'});
  });

  testWidgets('unticking one with a key asks, then deletes the key', (
    tester,
  ) async {
    final harness = _Harness(listed: const {'groq'});
    await harness.store.writeProviderKey('groq', 'gsk-1');
    await harness.pump(tester);
    await _manage(tester);

    await _tap(tester, _check('groq'));
    await _tap(tester, find.text('Keep'));
    expect(await harness.store.readProviderKey('groq'), 'gsk-1');
    expect(_checked(tester, 'groq'), isTrue);

    await _tap(tester, _check('groq'));
    await _tap(tester, find.byKey(const Key('providers-unlist-confirm')));
    expect(await harness.store.readProviderKey('groq'), isNull);
    expect(_checked(tester, 'groq'), isFalse);
  });

  testWidgets('the provider used for stories cannot be unticked', (
    tester,
  ) async {
    final harness = _Harness(
      defaults: DefaultPromptSettingsStore(
        LocalSettingsRepository(MemoryDatabase()),
      ),
      listed: const {},
    );
    await harness.pump(tester);
    await _manage(tester);

    final box = tester.widget<CheckboxListTile>(_check('openrouter'));
    expect(box.value, isTrue);
    expect(box.onChanged, isNull);
  });

  testWidgets('a provider not added can be read about before adding', (
    tester,
  ) async {
    await _Harness(listed: const {}).pump(tester);
    await _manage(tester);

    await _tap(tester, find.byKey(const Key('provider-info-trialco')));

    expect(find.byKey(const Key('provider-key-trialco')), findsOneWidget);
  });

  testWidgets('shows limits in plain words, notes and flag warnings', (
    tester,
  ) async {
    await _Harness().pump(tester);

    await _expand(tester, 'Groq');
    expect(
      find.textContaining('30 requests a minute; 8K tokens a minute'),
      findsOneWidget,
    );
    expect(find.textContaining('1,000 requests a day'), findsWidgets);
    expect(find.textContaining('RPM'), findsNothing);
    expect(find.text('Notes about Groq.'), findsOneWidget);

    await _expand(tester, 'TrialCo');
    expect(
      find.byKey(const Key('provider-flag-trialco-limited-time')),
      findsOneWidget,
    );
    expect(find.text('Limited time offer'), findsWidgets);
  });

  testWidgets('the credits are under the list, the notes behind help', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);

    await _tap(tester, find.byKey(const Key('providers-help')));
    expect(find.byKey(const Key('providers-change-note')), findsOneWidget);
    expect(find.textContaining('train their models'), findsOneWidget);
    await _tap(tester, find.text('Close'));

    await _manage(tester);
    expect(
      find.text('Provider list last checked 10 December 2026.'),
      findsOneWidget,
    );
    expect(
      find.text('From Awesome Free AI APIs by @RitOnchain, CC BY 4.0.'),
      findsOneWidget,
    );
    await _tap(tester, find.byKey(const Key('providers-license')));
    expect(
      harness.opened.single.toString(),
      'https://creativecommons.org/licenses/by/4.0/',
    );
  });

  testWidgets('the Add list groups, searches and filters', (tester) async {
    await _Harness(paid: true).pump(tester);
    await _manage(tester);

    double top(String group) =>
        tester.getTopLeft(find.byKey(Key('providers-group-$group'))).dy;
    final tops = [top('suggested'), top('free'), top('paid'), top('trial')];
    expect(tops, orderedEquals([...tops]..sort()));

    await _tap(tester, find.byKey(const Key('providers-filter-no-card')));
    expect(_check('trialco'), findsNothing);
    expect(_check('anthropic'), findsNothing);
    expect(_check('groq'), findsOneWidget);
    await _tap(tester, find.byKey(const Key('providers-filter-no-card')));

    await _tap(tester, find.byKey(const Key('providers-filter-always-free')));
    expect(_check('cloudflare-workers-ai'), findsOneWidget);
    expect(_check('openrouter'), findsNothing);
    await _tap(tester, find.byKey(const Key('providers-filter-always-free')));

    await _tap(tester, find.byKey(const Key('providers-filter-paid')));
    expect(_check('xai'), findsOneWidget);
    expect(_check('elevenlabs'), findsOneWidget);
    expect(_check('groq'), findsNothing);
    await _tap(tester, find.byKey(const Key('providers-filter-paid')));

    await tester.enterText(find.byKey(const Key('providers-search')), 'cloud');
    await tester.pumpAndSettle();
    expect(_check('cloudflare-workers-ai'), findsOneWidget);
    expect(_check('groq'), findsNothing);
    await tester.enterText(find.byKey(const Key('providers-search')), 'zzz');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('providers-none')), findsOneWidget);
  });

  testWidgets('Get a key opens the sign-up page outside the app', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);

    await _expand(tester, 'Groq');
    await _tap(tester, find.byKey(const Key('provider-get-key-groq')));

    expect(harness.opened.single, Uri.parse('https://groq.test/keys'));
  });

  testWidgets('a link that cannot open is copied instead', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final harness = _Harness(linkOpens: false);
    await harness.pump(tester);

    await _expand(tester, 'Groq');
    await _tap(tester, find.byKey(const Key('provider-get-key-groq')));

    expect(copied, 'https://groq.test/keys');
    expect(find.textContaining('It was copied'), findsOneWidget);
  });

  testWidgets('save, test, replace and remove a key', (tester) async {
    final harness = _Harness();
    await harness.store.writeProviderKey('phoney', 'other-key');
    await harness.pump(tester);
    await _expand(tester, 'Groq');

    FilledButton save() =>
        tester.widget(find.byKey(const Key('provider-save-groq')));
    OutlinedButton test() =>
        tester.widget(find.byKey(const Key('provider-test-groq')));
    expect(save().onPressed, isNull);
    expect(test().onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('provider-key-groq')),
      ' gsk-1 ',
    );
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-save-groq')));

    // Tested as it was saved (#1164).
    expect(harness.typedKeys, ['gsk-1']);
    expect(await harness.store.readProviderKey('groq'), 'gsk-1');
    expect(_status('groq', 'Key tested OK'), findsOneWidget);
    expect(find.text('Replace Groq key'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('provider-test-groq')));
    expect(_status('groq', 'Key tested OK'), findsOneWidget);
    expect(harness.clientUrls, [
      'https://api.groq.test/v1',
      'https://api.groq.test/v1',
    ]);

    harness.accepts = false;
    await _tap(tester, find.byKey(const Key('provider-test-groq')));
    expect(_status('groq', 'Key rejected'), findsOneWidget);
    expect(find.text('Groq rejected the key'), findsOneWidget);

    harness
      ..accepts = true
      ..unreachable = true;
    await _tap(tester, find.byKey(const Key('provider-test-groq')));
    expect(_status('groq', 'Key not tested'), findsOneWidget);
    expect(find.text('Unable to reach OpenRouter'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('provider-key-groq')), 'gsk-2');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-save-groq')));
    // Kept though it could not be tested (#1164).
    expect(await harness.store.readProviderKey('groq'), 'gsk-2');
    expect(_status('groq', 'Key not tested'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('provider-remove-groq')));
    await tester.tap(find.byKey(const Key('provider-remove-confirm')));
    await tester.pumpAndSettle();

    expect(await harness.store.readProviderKey('groq'), isNull);
    expect(_status('groq', 'No key'), findsOneWidget);
    // Other providers' keys are left alone.
    expect(await harness.store.readProviderKey('phoney'), 'other-key');
  });

  testWidgets('a rejected key is not saved, and the saved one is kept '
      '(#1164)', (tester) async {
    final harness = _Harness()..accepts = false;
    await harness.pump(tester);
    await _expand(tester, 'Groq');
    Future<void> save(String key) async {
      await tester.enterText(find.byKey(const Key('provider-key-groq')), key);
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-groq')));
    }

    await save('gsk-typo');
    expect(await harness.store.readProviderKey('groq'), isNull);
    expect(_status('groq', 'Key rejected'), findsOneWidget);
    expect(
      find.text(
        'Groq rejected this key, so it was not saved. Copy the whole key and '
        'paste it again, or get a new one.',
      ),
      findsOneWidget,
    );
    expect(harness.controller.canPlay('groq'), isFalse);

    harness.accepts = true;
    await save('gsk-good');
    expect(_status('groq', 'Key tested OK'), findsOneWidget);
    expect(find.textContaining('rejected this key'), findsNothing);

    harness.accepts = false;
    await save('gsk-typo');
    expect(await harness.store.readProviderKey('groq'), 'gsk-good');
    expect(find.textContaining('Your saved key was kept.'), findsOneWidget);
    expect(_status('groq', 'Key tested OK'), findsOneWidget);
    expect(harness.controller.canPlay('groq'), isTrue);
  });

  testWidgets('Keep in the remove dialog keeps the key', (tester) async {
    final harness = _Harness();
    await harness.store.writeProviderKey('groq', 'gsk-1');
    await harness.pump(tester);
    await _expand(tester, 'Groq');

    await _tap(tester, find.byKey(const Key('provider-remove-groq')));
    await tester.tap(find.text('Keep'));
    await tester.pumpAndSettle();

    expect(await harness.store.readProviderKey('groq'), 'gsk-1');
  });

  testWidgets('Cloudflare asks for its account ID before a test', (
    tester,
  ) async {
    final harness = _Harness();
    await harness.pump(tester);
    const id = 'cloudflare-workers-ai';
    await _expand(tester, 'Cloudflare Workers AI');

    final accountField = find.byKey(const Key('provider-setup-$id-account_id'));
    expect(accountField, findsOneWidget);
    expect(
      find.text('Cloudflare account ID (put in the base URL)'),
      findsOneWidget,
    );

    await tester.enterText(find.byKey(const Key('provider-key-$id')), 'cf-key');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-save-$id')));
    await _tap(tester, find.byKey(const Key('provider-test-$id')));
    expect(find.text('Save the account ID first'), findsOneWidget);
    expect(harness.clientUrls, isEmpty);

    await tester.enterText(accountField, 'bad/../id');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-setup-save-$id')));
    expect(find.textContaining('Use only letters'), findsOneWidget);
    expect(await harness.store.readProviderSetup(id), isEmpty);

    await tester.enterText(accountField, ' acct_123 ');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-setup-save-$id')));
    expect(await harness.store.readProviderSetup(id), {
      'account_id': 'acct_123',
    });

    await _tap(tester, find.byKey(const Key('provider-test-$id')));
    expect(_status(id, 'Key tested OK'), findsOneWidget);
    expect(harness.clientUrls, [
      'https://api.cloudflare.com/client/v4/accounts/acct_123/ai/v1',
    ]);
  });

  testWidgets('a saved account ID shows when the page opens', (tester) async {
    final harness = _Harness();
    await harness.store.writeProviderKey('cloudflare-workers-ai', 'cf-key');
    await harness.store.writeProviderSetup('cloudflare-workers-ai', {
      'account_id': 'acct_9',
    });
    await harness.pump(tester);
    await _expand(tester, 'Cloudflare Workers AI');

    expect(
      tester
          .widget<TextField>(
            find.byKey(
              const Key('provider-setup-cloudflare-workers-ai-account_id'),
            ),
          )
          .controller!
          .text,
      'acct_9',
    );
  });

  testWidgets(
    'with the bundled catalog, a player finds Google AI Studio, opens its '
    'sign-up page, pastes a key and sees it ready',
    (tester) async {
      // The asset is read with real I/O, outside the test's fake clock.
      final catalog = await tester.runAsync(
        () => ProviderCatalogLoader().load(),
      );
      final harness = _Harness(
        catalog: catalog,
        listed: recommendedProviderIds.toSet(),
      );
      // An OpenRouter key saved by an older version shows as saved.
      await harness.store.writeOpenRouterKey('sk-or-v1-old');
      // A phone: the two suggested providers, without scrolling far.
      await harness.pump(tester, size: const Size(400, 800));
      expect(_status('openrouter', 'Key saved'), findsOneWidget);
      await _expand(tester, 'Google AI Studio');
      await _tap(
        tester,
        find.byKey(const Key('provider-get-key-google-ai-studio')),
      );
      expect(harness.opened.single.host, 'aistudio.google.com');

      await tester.enterText(
        find.byKey(const Key('provider-key-google-ai-studio')),
        'g-x',
      );
      await tester.pump();
      await _tap(
        tester,
        find.byKey(const Key('provider-save-google-ai-studio')),
      );

      expect(_status('google-ai-studio', 'Key tested OK'), findsOneWidget);
      expect(harness.clientUrls, [
        'https://generativelanguage.googleapis.com/v1beta/openai',
      ]);
      expect(find.textContaining('RPM'), findsNothing);
    },
  );

  // What the OpenRouter settings page did, on OpenRouter's card (#449).
  group("OpenRouter's card", () {
    testWidgets('an OpenRouter key saved before shows as saved, and Get a key '
        'opens openrouter.ai/keys', (tester) async {
      final harness = _Harness();
      await harness.store.writeOpenRouterKey('sk-or-v1-old');
      await harness.pump(tester);

      expect(_status('openrouter', 'Key saved'), findsOneWidget);
      await _expand(tester, 'OpenRouter');
      expect(find.text('Replace OpenRouter key'), findsOneWidget);
      // Free players are sent to Google (#1164).
      expect(
        find.textContaining(
          'DeepSeek V4.1 Flash 1214, which is paid. Google AI Studio has a free '
          'tier.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const Key('provider-get-key-openrouter')));
      expect(harness.opened.single, Uri.parse(openRouterKeysUrl));
    });

    testWidgets('Save stays off for a blank key and saves the OpenRouter key', (
      tester,
    ) async {
      final harness = _Harness();
      await harness.pump(tester);
      await _expand(tester, 'OpenRouter');
      FilledButton save() => tester.widget<FilledButton>(
        find.byKey(const Key('provider-save-openrouter')),
      );

      expect(save().onPressed, isNull);
      await tester.enterText(
        find.byKey(const Key('provider-key-openrouter')),
        '   ',
      );
      await tester.pump();
      expect(save().onPressed, isNull);

      await tester.enterText(
        find.byKey(const Key('provider-key-openrouter')),
        'sk-or-v1-new',
      );
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-openrouter')));

      // Kept under the name older versions use (#444).
      expect(await harness.store.readOpenRouterKey(), 'sk-or-v1-new');
      expect(
        find.text('OpenRouter key saved securely on this device'),
        findsOneWidget,
      );
      expect(_status('openrouter', 'Key tested OK'), findsOneWidget);
    });

    testWidgets(
      'unreachable keeps Test and Remove usable; a rejected key says so; '
      'Remove deletes it',
      (tester) async {
        final harness = _Harness()..unreachable = true;
        await harness.store.writeOpenRouterKey('sk-or-v1-test');
        await harness.pump(tester);
        await _expand(tester, 'OpenRouter');

        await _tap(tester, find.byKey(const Key('provider-test-openrouter')));
        expect(find.text('Unable to reach OpenRouter'), findsOneWidget);
        expect(_status('openrouter', 'Key not tested'), findsOneWidget);
        expect(
          tester
              .widget<OutlinedButton>(
                find.byKey(const Key('provider-test-openrouter')),
              )
              .onPressed,
          isNotNull,
        );

        harness
          ..unreachable = false
          ..accepts = false;
        await _tap(tester, find.byKey(const Key('provider-test-openrouter')));
        expect(find.text('OpenRouter rejected the key'), findsOneWidget);
        expect(_status('openrouter', 'Key rejected'), findsOneWidget);

        await _tap(tester, find.byKey(const Key('provider-remove-openrouter')));
        await _tap(tester, find.byKey(const Key('provider-remove-confirm')));
        expect(await harness.store.readOpenRouterKey(), isNull);
        expect(
          find.text('OpenRouter key removed from this device'),
          findsOneWidget,
        );
        expect(_status('openrouter', 'No key'), findsOneWidget);
      },
    );

    testWidgets('unavailable secure storage shows an error, not a spinner', (
      tester,
    ) async {
      final harness = _Harness(keyStore: FakeKeyStore.failing());
      await harness.pump(tester);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(
        find.text('Secure key storage is not available on this device'),
        findsOneWidget,
      );
    });
  });

  group('Use for stories (#449)', () {
    DefaultPromptSettingsStore defaultsIn(MemoryDatabase database) =>
        DefaultPromptSettingsStore(LocalSettingsRepository(database));

    testWidgets('says where keys go; OpenRouter tells stories until another '
        "provider's key is saved while OpenRouter has none", (tester) async {
      final defaults = defaultsIn(MemoryDatabase());
      final harness = _Harness(defaults: defaults);
      await harness.pump(tester);

      expect(find.text('Tap a provider to add its key.'), findsOneWidget);
      expect(
        find.byKey(const Key('provider-story-openrouter')),
        findsOneWidget,
      );
      await _expand(tester, 'Groq');
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('provider-use-groq')))
            .onPressed,
        isNull,
      );

      await tester.enterText(find.byKey(const Key('provider-key-groq')), 'g');
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-groq')));

      expect(find.byKey(const Key('provider-story-groq')), findsOneWidget);
      expect(find.byKey(const Key('provider-story-openrouter')), findsNothing);
      expect(
        find.text(
          'Groq key saved. New campaigns tell their story with '
          'Groq.',
        ),
        findsOneWidget,
      );
      final saved = (await defaults.load())!.modelSettings;
      expect(saved.provider, 'groq');
      // Groq's default: the catalog's first free model.
      expect(saved.model, isNull);
    });

    testWidgets(
      'with an OpenRouter key, a new key changes nothing until Use for '
      'stories, which keeps the rest of the defaults',
      (tester) async {
        final defaults = defaultsIn(MemoryDatabase());
        await defaults.save(
          const CampaignPromptSettings(
            storyTone: 'Grim',
            modelSettings: CampaignModelSettings(
              model: 'anthropic/claude-x',
              temperature: 0.9,
              reasoning: true,
            ),
          ),
        );
        final harness = _Harness(defaults: defaults);
        await harness.store.writeOpenRouterKey('sk-or-v1-old');
        await harness.pump(tester);

        await _expand(tester, 'Groq');
        await tester.enterText(find.byKey(const Key('provider-key-groq')), 'g');
        await tester.pump();
        await _tap(tester, find.byKey(const Key('provider-save-groq')));
        await _home(tester);
        expect(
          find.byKey(const Key('provider-story-openrouter')),
          findsOneWidget,
        );
        await _expand(tester, 'Groq');
        expect((await defaults.load())!.modelSettings.provider, 'openrouter');

        await _tap(tester, find.byKey(const Key('provider-use-groq')));

        expect(find.byKey(const Key('provider-story-groq')), findsOneWidget);
        expect(
          find.byKey(const Key('provider-story-note-groq')),
          findsOneWidget,
        );
        final saved = (await defaults.load())!;
        expect(saved.storyTone, 'Grim');
        expect(saved.modelSettings.provider, 'groq');
        expect(saved.modelSettings.model, isNull);
        expect(saved.modelSettings.temperature, 0.9);
        // The reasoning switch survives (#510).
        expect(saved.modelSettings.reasoning, isTrue);

        await _expand(tester, 'OpenRouter');
        await _tap(tester, find.byKey(const Key('provider-use-openrouter')));
        final back = (await defaults.load())!.modelSettings;
        expect(back.provider, 'openrouter');
        // OpenRouter's default model, stored as before #446.
        expect(back.model, isNull);
        expect(back.toJson().containsKey('provider'), isFalse);
      },
    );

    testWidgets('as the step before the first campaign, Continue waits for a '
        'provider that can play', (tester) async {
      var continued = 0;
      final harness = _Harness(
        defaults: defaultsIn(MemoryDatabase()),
        onContinue: () => continued++,
      );
      await harness.pump(tester);

      expect(find.text('Connect a provider'), findsOneWidget);
      expect(
        find.textContaining(
          'Google AI Studio has a free tier. If your Google project has '
          'billing on, turns are charged.',
        ),
        findsOneWidget,
      );
      FilledButton next() => tester.widget<FilledButton>(
        find.ancestor(
          of: find.text('Continue'),
          matching: find.bySubtype<FilledButton>(),
        ),
      );
      expect(next().onPressed, isNull);
      expect(
        find.text('Save a key for a provider to continue.'),
        findsOneWidget,
      );

      await _expand(tester, 'Groq');
      await tester.enterText(find.byKey(const Key('provider-key-groq')), 'g');
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-groq')));

      await _home(tester);
      expect(find.text('Your story will use Groq.'), findsOneWidget);
      // Groq is not known to be paid.
      expect(find.byKey(const Key('providers-continue-cost')), findsNothing);
      await _tap(tester, find.byKey(const Key('providers-continue')));
      expect(continued, 1);
    });

    testWidgets('Continue stays off for a rejected key, is on when the '
        'provider cannot be reached, and names a paid model (#1164)', (
      tester,
    ) async {
      final harness = _Harness(
        defaults: defaultsIn(MemoryDatabase()),
        onContinue: () {},
      )..accepts = false;
      await harness.pump(tester);
      final next = find.byKey(const Key('providers-continue'));
      bool enabled() => tester.widget<ButtonStyleButton>(next).enabled;
      final cost = find.byKey(const Key('providers-continue-cost'));
      Future<void> save(String key) async {
        await _expand(tester, 'OpenRouter');
        await tester.enterText(
          find.byKey(const Key('provider-key-openrouter')),
          key,
        );
        await tester.pump();
        await _tap(tester, find.byKey(const Key('provider-save-openrouter')));
      }

      await save('sk-or-typo');
      await _home(tester);
      expect(enabled(), isFalse);
      expect(cost, findsNothing);

      harness.unreachable = true;
      await save('sk-or-1');
      expect(
        find.text(
          'The key is saved, but it could not be tested. Unable to reach '
          'OpenRouter',
        ),
        findsOneWidget,
      );
      expect(await harness.store.readOpenRouterKey(), 'sk-or-1');
      await _home(tester);
      expect(enabled(), isTrue);
      expect(
        tester.widget<Text>(cost).data,
        'DeepSeek V4.1 Flash 1214 is paid: every turn uses your OpenRouter '
        'credit, and with no credit it fails.',
      );

      // Trying again finds the saved key is wrong.
      harness.unreachable = false;
      await _expand(tester, 'OpenRouter');
      await _tap(tester, find.byKey(const Key('provider-test-openrouter')));
      await _home(tester);
      expect(enabled(), isFalse);
    });

    testWidgets('a free OpenRouter model has no cost note (#1164)', (
      tester,
    ) async {
      final defaults = defaultsIn(MemoryDatabase());
      await defaults.save(
        const CampaignPromptSettings(
          modelSettings: CampaignModelSettings(model: 'some/model:free'),
        ),
      );
      final harness = _Harness(defaults: defaults, onContinue: () {});
      await harness.store.writeOpenRouterKey('sk-or-1');
      await harness.pump(tester);
      expect(find.text('Your story will use OpenRouter.'), findsOneWidget);
      expect(find.byKey(const Key('providers-continue-cost')), findsNothing);
      // The saved default is untouched.
      expect((await defaults.load())!.modelSettings.model, 'some/model:free');
    });
  });

  group('Default models (#510)', () {
    DefaultPromptSettingsStore defaultsIn(MemoryDatabase database) =>
        DefaultPromptSettingsStore(LocalSettingsRepository(database));

    String text(WidgetTester tester, String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;

    Future<void> pick(WidgetTester tester, String field, String name) async {
      await _tap(tester, find.byKey(Key('$field-provider')));
      await tester.tap(find.text(name).last);
      await tester.pumpAndSettle();
    }

    Future<void> storyModel(WidgetTester tester) async {
      await _home(tester);
      await _tap(tester, find.byKey(const Key('providers-story-model')));
    }

    testWidgets('simple mode shows story turns only', (tester) async {
      await _Harness(
        defaults: defaultsIn(MemoryDatabase()),
        withRouter: true,
      ).pump(tester);
      await storyModel(tester);

      expect(find.byKey(const Key('default-models')), findsOneWidget);
      expect(find.byKey(const Key('turns-provider')), findsOneWidget);
      expect(find.byKey(const Key('outline-provider')), findsNothing);
      expect(find.byKey(const Key('characters-provider')), findsNothing);
    });

    testWidgets('advanced shows the outline and character cards too', (
      tester,
    ) async {
      await _Harness(
        defaults: defaultsIn(MemoryDatabase()),
        withRouter: true,
        advanced: true,
      ).pump(tester);
      await storyModel(tester);

      expect(find.byKey(const Key('turns-provider')), findsOneWidget);
      expect(find.byKey(const Key('checks-provider')), findsOneWidget);
      expect(find.byKey(const Key('outline-provider')), findsOneWidget);
      expect(find.byKey(const Key('characters-provider')), findsOneWidget);
      expect(find.text('Same as story turns'), findsNWidgets(2));
    });

    testWidgets('hidden without a router', (tester) async {
      await _Harness(defaults: defaultsIn(MemoryDatabase())).pump(tester);
      expect(find.byKey(const Key('providers-story-model')), findsNothing);
    });

    testWidgets('hidden in the key step', (tester) async {
      await _Harness(
        defaults: defaultsIn(MemoryDatabase()),
        withRouter: true,
        onContinue: () {},
      ).pump(tester);
      expect(find.byKey(const Key('providers-story-model')), findsNothing);
    });

    testWidgets(
      'save writes the choices, keeps the other defaults, and moves the '
      'stories badge',
      (tester) async {
        final defaults = defaultsIn(MemoryDatabase());
        await defaults.save(
          const CampaignPromptSettings(
            storyTone: 'Grim',
            modelSettings: CampaignModelSettings(
              temperature: 0.9,
              backup: ModelChoice(provider: 'groq'),
              reasoning: true,
            ),
          ),
        );
        final harness = _Harness(
          defaults: defaults,
          withRouter: true,
          advanced: true,
        );
        await harness.store.writeOpenRouterKey('sk-or-v1-defaults');
        await harness.store.writeProviderKey('groq', 'g');
        await harness.pump(tester);
        expect(
          find.byKey(const Key('provider-story-openrouter')),
          findsOneWidget,
        );

        await storyModel(tester);
        await pick(tester, 'turns', 'Groq');
        await _tap(tester, find.byKey(const Key('turns-choose-model')));
        await _tap(tester, find.byKey(const Key('provider-model-vision-1')));
        await pick(tester, 'outline', 'OpenRouter');
        await _tap(tester, find.byKey(const Key('default-models-save')));

        expect(
          find.text('Default models saved. New campaigns start with them.'),
          findsOneWidget,
        );
        final saved = (await defaults.load())!;
        expect(saved.storyTone, 'Grim');
        expect(saved.modelSettings.provider, 'groq');
        expect(saved.modelSettings.model, 'vision-1');
        expect(saved.modelSettings.tasks, {
          ModelTask.outline: const ModelChoice(),
        });
        expect(saved.modelSettings.backup, const ModelChoice(provider: 'groq'));
        expect(saved.modelSettings.temperature, 0.9);
        expect(saved.modelSettings.reasoning, isTrue);
        await _home(tester);
        expect(find.byKey(const Key('provider-story-groq')), findsOneWidget);
        expect(
          find.byKey(const Key('provider-story-openrouter')),
          findsNothing,
        );
      },
    );

    testWidgets('Use for stories moves the story turns picker', (tester) async {
      final harness = _Harness(
        defaults: defaultsIn(MemoryDatabase()),
        withRouter: true,
      );
      await harness.store.writeOpenRouterKey('sk-or-v1-defaults');
      await harness.store.writeProviderKey('groq', 'g');
      await harness.pump(tester);
      await storyModel(tester);
      expect(find.byKey(const Key('turns-model-chosen')), findsNothing);

      await _expand(tester, 'Groq');
      await _tap(tester, find.byKey(const Key('provider-use-groq')));
      await storyModel(tester);

      expect(text(tester, 'turns-model-chosen'), 'Default: Llama 3.3 70B');
    });
  });

  group('Paid providers (#508)', () {
    DefaultPromptSettingsStore defaultsIn(MemoryDatabase database) =>
        DefaultPromptSettingsStore(LocalSettingsRepository(database));

    testWidgets('a line each, marked paid in the Add list', (tester) async {
      await _Harness(paid: true).pump(tester);
      for (final id in ['anthropic', 'openai', 'xai']) {
        expect(_tile(id), findsOneWidget);
      }
      expect(find.text('xAI (Grok)'), findsOneWidget);
      expect(_status('openai', 'No key'), findsOneWidget);

      await _manage(tester);
      expect(find.text('Paid · needs a card'), findsNWidgets(3));
    });

    testWidgets('not offered where the app gives no paid clients', (
      tester,
    ) async {
      await _Harness().pump(tester);
      expect(_tile('anthropic'), findsNothing);
      await _manage(tester);
      expect(find.byKey(const Key('providers-group-paid')), findsNothing);
    });

    testWidgets('save makes the first playable key the one for stories; test, '
        'reject and remove', (tester) async {
      final defaults = defaultsIn(MemoryDatabase());
      final harness = _Harness(paid: true, defaults: defaults);
      await harness.pump(tester);
      await _expand(tester, 'OpenAI');
      expect(
        find.textContaining('not sent; the model uses its own'),
        findsOneWidget,
      );
      expect(find.textContaining('gpt-5.4-mini'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('provider-key-openai')),
        'sk-proj-1',
      );
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-openai')));

      expect(await harness.store.readProviderKey('openai'), 'sk-proj-1');
      expect(_status('openai', 'Key tested OK'), findsOneWidget);
      expect(
        harness.paidRequests.single.headers['Authorization'],
        'Bearer sk-proj-1',
      );
      harness.paidRequests.clear();
      expect(find.byKey(const Key('provider-story-openai')), findsOneWidget);
      expect(
        find.text(
          'OpenAI key saved. New campaigns tell their story with '
          'OpenAI.',
        ),
        findsOneWidget,
      );
      expect((await defaults.load())!.modelSettings.provider, 'openai');

      await _tap(tester, find.byKey(const Key('provider-test-openai')));
      expect(_status('openai', 'Key tested OK'), findsOneWidget);
      expect(
        harness.paidRequests.single.url.toString(),
        'https://api.openai.com/v1/models',
      );
      expect(
        harness.paidRequests.single.headers['Authorization'],
        'Bearer sk-proj-1',
      );

      harness.paidStatus = 401;
      await _tap(tester, find.byKey(const Key('provider-test-openai')));
      expect(_status('openai', 'Key rejected'), findsOneWidget);
      expect(find.text('OpenAI rejected the key'), findsOneWidget);

      await _tap(tester, find.byKey(const Key('provider-remove-openai')));
      await _tap(tester, find.byKey(const Key('provider-remove-confirm')));
      expect(await harness.store.readProviderKey('openai'), isNull);
      expect(_status('openai', 'No key'), findsOneWidget);
      expect(find.text('OpenAI key removed from this device'), findsOneWidget);
    });

    testWidgets("Anthropic's key test uses its own header", (tester) async {
      final harness = _Harness(paid: true);
      await harness.store.writeProviderKey('anthropic', 'sk-ant-1');
      await harness.pump(tester);
      await _expand(tester, 'Anthropic');

      await _tap(tester, find.byKey(const Key('provider-test-anthropic')));

      expect(_status('anthropic', 'Key tested OK'), findsOneWidget);
      final request = harness.paidRequests.single;
      expect(request.url.host, 'api.anthropic.com');
      expect(request.headers['x-api-key'], 'sk-ant-1');
      expect(request.headers.containsKey('Authorization'), isFalse);
    });

    testWidgets('Get a key and Website open the provider pages', (
      tester,
    ) async {
      final harness = _Harness(paid: true);
      await harness.pump(tester);

      await _expand(tester, 'Anthropic');
      await _tap(tester, find.byKey(const Key('provider-get-key-anthropic')));
      await _expand(tester, 'xAI (Grok)');
      await _tap(tester, find.byKey(const Key('provider-get-key-xai')));
      await _tap(tester, find.byKey(const Key('provider-website-xai')));

      expect(harness.opened, [
        Uri.parse('https://platform.claude.com/settings/keys'),
        Uri.parse('https://console.x.ai'),
        Uri.parse('https://x.ai'),
      ]);
    });

    testWidgets('Continue is enabled after an xAI key', (tester) async {
      var continued = 0;
      final harness = _Harness(
        paid: true,
        defaults: defaultsIn(MemoryDatabase()),
        onContinue: () => continued++,
      );
      await harness.pump(tester);

      await _expand(tester, 'xAI (Grok)');
      await tester.enterText(find.byKey(const Key('provider-key-xai')), 'x1');
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-xai')));

      await _home(tester);
      expect(find.text('Your story will use xAI (Grok).'), findsOneWidget);
      expect(
        find.text(
          'xAI (Grok) is paid: every turn is charged to your xAI (Grok) '
          'account.',
        ),
        findsOneWidget,
      );
      await _tap(tester, find.byKey(const Key('providers-continue')));
      expect(continued, 1);
    });
  });

  group('Voice providers (#770)', () {
    DefaultPromptSettingsStore defaultsIn(MemoryDatabase database) =>
        DefaultPromptSettingsStore(LocalSettingsRepository(database));

    testWidgets('ElevenLabs is a line like the others', (tester) async {
      await _Harness(paid: true).pump(tester);
      expect(_status('elevenlabs', 'No key'), findsOneWidget);
    });

    testWidgets('not offered where the app gives no paid clients', (
      tester,
    ) async {
      await _Harness().pump(tester);
      expect(_tile('elevenlabs'), findsNothing);
    });

    testWidgets('saving the key stores it securely under elevenlabs only', (
      tester,
    ) async {
      final database = MemoryDatabase();
      final harness = _Harness(paid: true, defaults: defaultsIn(database));
      await harness.pump(tester);
      await _expand(tester, 'ElevenLabs');
      // No Test key and no Use for stories: neither is a story provider.
      expect(find.byKey(const Key('provider-test-elevenlabs')), findsNothing);
      expect(find.byKey(const Key('provider-use-elevenlabs')), findsNothing);

      const secret = 'sk_fakekeyfortests7a1b2c3d4e5f6';
      await tester.enterText(
        find.byKey(const Key('provider-key-elevenlabs')),
        secret,
      );
      await tester.pump();
      await _tap(tester, find.byKey(const Key('provider-save-elevenlabs')));

      expect(await harness.store.readProviderKey('elevenlabs'), secret);
      expect(_status('elevenlabs', 'Key saved'), findsOneWidget);
      expect(
        find.text('ElevenLabs key saved securely on this device'),
        findsOneWidget,
      );
      expect('${database.settings}', isNot(contains(secret)));
      // The story provider is unchanged: OpenRouter, still the default.
      expect(find.byKey(const Key('provider-story-elevenlabs')), findsNothing);
      expect(harness.controller.isStoryProvider('elevenlabs'), isFalse);
      expect(harness.controller.isStoryProvider('openrouter'), isTrue);

      await _tap(tester, find.byKey(const Key('provider-remove-elevenlabs')));
      await _tap(tester, find.byKey(const Key('provider-remove-confirm')));
      expect(await harness.store.readProviderKey('elevenlabs'), isNull);
    });

    testWidgets('Get a key and Website open the ElevenLabs pages', (
      tester,
    ) async {
      final harness = _Harness(paid: true);
      await harness.pump(tester);
      await _expand(tester, 'ElevenLabs');
      await _tap(tester, find.byKey(const Key('provider-get-key-elevenlabs')));
      await _tap(tester, find.byKey(const Key('provider-website-elevenlabs')));
      expect(harness.opened, [
        Uri.parse('https://elevenlabs.io/app/settings/api-keys'),
        Uri.parse('https://elevenlabs.io'),
      ]);
    });
  });

  group('plainWording', () {
    test('spells out rate-limit shorthand', () {
      expect(
        plainWording('30 RPM; 8K TPM'),
        '30 requests a minute; 8K tokens a minute',
      );
      expect(
        plainWording('1,000 RPD, 200K TPD'),
        '1,000 requests a day, 200K tokens a day',
      );
      expect(
        plainWording('20 requests/minute, 50 requests/day'),
        '20 requests a minute, 50 requests a day',
      );
      expect(
        plainWording('10 req/min, 100/hour, 2/sec, 5 per month'),
        '10 req a minute, 100 an hour, 2 a second, 5 per month',
      );
      expect(plainWording('1M tokens/month'), '1M tokens a month');
    });

    test('leaves other text alone', () {
      expect(
        plainWording('See https://example.com/models and RPMs'),
        'See https://example.com/models and RPMs',
      );
    });
  });

  test('a setup field is named in words', () {
    expect(setupLabel('account_id'), 'account ID');
  });
}
