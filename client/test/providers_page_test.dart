// The Providers page (#445, epic #449): the bundled catalog grouped by tier,
// filters, sign-up links, and saving, testing and removing a key for each
// provider. Keys go to an in-memory store and links to a fake opener: no
// test touches real secure storage, %APPDATA% or a browser.
import 'package:azerpg_client/screens/providers_page.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/providers_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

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
}) =>
    CatalogProvider(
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
    _provider('groq', 'Groq', ProviderTier.permanent,
        rateLimit: '30 RPM; 8K TPM', quota: '1,000 requests/day'),
    _provider('cloudflare-workers-ai', 'Cloudflare Workers AI',
        ProviderTier.permanent,
        baseUrl:
            'https://api.cloudflare.com/client/v4/accounts/{account_id}/ai/v1',
        extraSetup: 'Cloudflare account ID (put in the base URL)'),
    _provider('openrouter', 'OpenRouter', ProviderTier.renewable,
        rateLimit: '20 requests/minute'),
    _provider('phoney', 'Phoney', ProviderTier.renewable,
        phone: true, flags: ['logs-prompts']),
    _provider('trialco', 'TrialCo', ProviderTier.trial,
        card: true, freeOffer: r'$5 credit', flags: ['limited-time']),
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
  }) : catalog = catalog ?? _catalog;

  final ProviderCatalog catalog;
  final store = InMemorySecureKeyStore();
  final opened = <Uri>[];

  /// The base URL of each client the page asked for, in order.
  final clientUrls = <String>[];
  bool accepts = true;
  bool unreachable = false;
  bool linkOpens;
  late final controller = ProvidersController(
    keyStore: store,
    loadCatalog: () async => catalog,
    clientFor: (provider) async {
      // As AppServices.clientForCatalog: setup values from the store.
      final described = provider.toInferenceProvider(
          setup: await store.readProviderSetup(provider.id));
      clientUrls.add(described.baseUrl);
      return FakeOpenRouterClient(accepts: accepts, unreachable: unreachable);
    },
  );

  Future<void> pump(WidgetTester tester,
      {Size size = const Size(1280, 1600)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: ProvidersPage(
        controller: controller,
        openLink: (uri) async {
          opened.add(uri);
          return linkOpens;
        },
      ),
    ));
    await tester.pumpAndSettle();
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _expand(WidgetTester tester, String name) =>
    _tap(tester, find.text(name));

Finder _status(String id, String label) => find.descendant(
    of: find.byKey(Key('provider-status-$id')), matching: find.text(label));

Finder _tile(String id) => find.byKey(ValueKey('provider-$id'));

void main() {
  testWidgets('groups providers by tier, in order, with sign-up badges',
      (tester) async {
    await _Harness().pump(tester);

    final headings = [
      for (final tier in tierHeadings.keys)
        tester.getTopLeft(find.byKey(Key('providers-tier-${tier.name}'))).dy,
    ];
    expect(headings, orderedEquals([...headings]..sort()));
    double top(String id) => tester.getTopLeft(_tile(id)).dy;
    expect(top('groq'), lessThan(top('openrouter')));
    expect(tester.getTopLeft(find.text('Free allowance that refills')).dy,
        allOf(greaterThan(top('groq')), lessThan(top('openrouter'))));
    expect(
        top('trialco'),
        greaterThan(tester
            .getTopLeft(find.byKey(const Key('providers-tier-trial')))
            .dy));

    expect(
        find.descendant(
            of: _tile('trialco'), matching: find.text('Card needed')),
        findsOneWidget);
    expect(
        find.descendant(
            of: _tile('phoney'), matching: find.text('Phone needed')),
        findsOneWidget);
    expect(find.descendant(of: _tile('groq'), matching: find.text('No card')),
        findsOneWidget);
    expect(
        find.descendant(
            of: _tile('phoney'), matching: find.text('Logs your prompts')),
        findsOneWidget);
    expect(_status('groq', 'No key'), findsOneWidget);
  });

  testWidgets('shows limits in plain words, notes and flag warnings',
      (tester) async {
    await _Harness().pump(tester);

    await _expand(tester, 'Groq');
    expect(find.textContaining('30 requests a minute; 8K tokens a minute'),
        findsOneWidget);
    expect(find.textContaining('1,000 requests a day'), findsWidgets);
    expect(find.textContaining('RPM'), findsNothing);
    expect(find.text('Notes about Groq.'), findsOneWidget);

    await _expand(tester, 'TrialCo');
    expect(find.byKey(const Key('provider-flag-trialco-limited-time')),
        findsOneWidget);
    expect(find.text('Limited time offer'), findsWidgets);
  });

  testWidgets('shows the catalog date, attribution and the free tier note',
      (tester) async {
    final harness = _Harness();
    await harness.pump(tester);

    expect(find.text('Provider list last checked 10 December 2026.'),
        findsOneWidget);
    expect(find.text('From Awesome Free AI APIs by @RitOnchain, CC BY 4.0.'),
        findsOneWidget);
    expect(find.byKey(const Key('providers-change-note')), findsOneWidget);
    expect(find.textContaining('train their models'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('providers-license')));
    expect(harness.opened.single.toString(),
        'https://creativecommons.org/licenses/by/4.0/');
  });

  testWidgets('filters: has a key, no card needed, always free',
      (tester) async {
    final harness = _Harness();
    await harness.store.writeProviderKey('phoney', 'pk-1');
    await harness.pump(tester);

    await _tap(tester, find.byKey(const Key('providers-filter-key')));
    expect(_tile('phoney'), findsOneWidget);
    expect(_tile('groq'), findsNothing);
    expect(find.byKey(const Key('providers-tier-permanent')), findsNothing);
    await _tap(tester, find.byKey(const Key('providers-filter-key')));

    await _tap(tester, find.byKey(const Key('providers-filter-no-card')));
    expect(_tile('trialco'), findsNothing);
    expect(_tile('groq'), findsOneWidget);
    expect(find.byKey(const Key('providers-tier-trial')), findsNothing);

    await _tap(tester, find.byKey(const Key('providers-filter-always-free')));
    expect(_tile('groq'), findsOneWidget);
    expect(_tile('cloudflare-workers-ai'), findsOneWidget);
    expect(_tile('openrouter'), findsNothing);
    expect(_tile('phoney'), findsNothing);

    await _tap(tester, find.byKey(const Key('providers-filter-key')));
    expect(find.byKey(const Key('providers-none')), findsOneWidget);
  });

  testWidgets('Get a key opens the sign-up page outside the app',
      (tester) async {
    final harness = _Harness();
    await harness.pump(tester);

    await _expand(tester, 'Groq');
    await _tap(tester, find.byKey(const Key('provider-get-key-groq')));

    expect(harness.opened.single, Uri.parse('https://groq.test/keys'));
  });

  testWidgets('a link that cannot open is copied instead', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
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
        find.byKey(const Key('provider-key-groq')), ' gsk-1 ');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-save-groq')));

    expect(await harness.store.readProviderKey('groq'), 'gsk-1');
    expect(_status('groq', 'Key saved'), findsOneWidget);
    expect(find.text('Replace Groq key'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('provider-test-groq')));
    expect(_status('groq', 'Key tested OK'), findsOneWidget);
    expect(harness.clientUrls, ['https://api.groq.test/v1']);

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
    expect(await harness.store.readProviderKey('groq'), 'gsk-2');
    expect(_status('groq', 'Key saved'), findsOneWidget);

    await _tap(tester, find.byKey(const Key('provider-remove-groq')));
    await tester.tap(find.byKey(const Key('provider-remove-confirm')));
    await tester.pumpAndSettle();

    expect(await harness.store.readProviderKey('groq'), isNull);
    expect(_status('groq', 'No key'), findsOneWidget);
    // Other providers' keys are left alone.
    expect(await harness.store.readProviderKey('phoney'), 'other-key');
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

  testWidgets('Cloudflare asks for its account ID before a test',
      (tester) async {
    final harness = _Harness();
    await harness.pump(tester);
    const id = 'cloudflare-workers-ai';
    await _expand(tester, 'Cloudflare Workers AI');

    final accountField = find.byKey(const Key('provider-setup-$id-account_id'));
    expect(accountField, findsOneWidget);
    expect(find.text('Cloudflare account ID (put in the base URL)'),
        findsOneWidget);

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
    expect(
        await harness.store.readProviderSetup(id), {'account_id': 'acct_123'});

    await _tap(tester, find.byKey(const Key('provider-test-$id')));
    expect(_status(id, 'Key tested OK'), findsOneWidget);
    expect(harness.clientUrls, [
      'https://api.cloudflare.com/client/v4/accounts/acct_123/ai/v1',
    ]);
  });

  testWidgets('a saved account ID shows when the page opens', (tester) async {
    final harness = _Harness();
    await harness.store.writeProviderKey('cloudflare-workers-ai', 'cf-key');
    await harness.store
        .writeProviderSetup('cloudflare-workers-ai', {'account_id': 'acct_9'});
    await harness.pump(tester);
    await _expand(tester, 'Cloudflare Workers AI');

    expect(
        tester
            .widget<TextField>(find.byKey(
                const Key('provider-setup-cloudflare-workers-ai-account_id')))
            .controller!
            .text,
        'acct_9');
  });

  testWidgets(
      'with the bundled catalog, a player finds Groq, opens its sign-up '
      'page, pastes a key and sees it ready', (tester) async {
    // The asset is read with real I/O, outside the test's fake clock.
    final catalog = await tester.runAsync(() => ProviderCatalogLoader().load());
    final harness = _Harness(catalog: catalog);
    // An OpenRouter key saved by an older version shows as saved.
    await harness.store.writeOpenRouterKey('sk-or-v1-old');
    // One page, so the whole list is in one scroll view.
    await harness.pump(tester, size: const Size(600, 1000));

    // The list is built as it scrolls.
    final list = find
        .descendant(
            of: find.byKey(const Key('open-book-page-0')),
            matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(_tile('openrouter'), 300, scrollable: list);
    expect(_status('openrouter', 'Key saved'), findsOneWidget);
    await tester.scrollUntilVisible(_tile('groq'), -300, scrollable: list);
    await _expand(tester, 'Groq');
    await _tap(tester, find.byKey(const Key('provider-get-key-groq')));
    expect(harness.opened.single.host, 'console.groq.com');

    await tester.enterText(find.byKey(const Key('provider-key-groq')), 'gsk-x');
    await tester.pump();
    await _tap(tester, find.byKey(const Key('provider-save-groq')));
    await _tap(tester, find.byKey(const Key('provider-test-groq')));

    expect(_status('groq', 'Key tested OK'), findsOneWidget);
    expect(harness.clientUrls, ['https://api.groq.com/openai/v1']);
    expect(find.textContaining('RPM'), findsNothing);
  });

  group('plainWording', () {
    test('spells out rate-limit shorthand', () {
      expect(plainWording('30 RPM; 8K TPM'),
          '30 requests a minute; 8K tokens a minute');
      expect(plainWording('1,000 RPD, 200K TPD'),
          '1,000 requests a day, 200K tokens a day');
      expect(plainWording('20 requests/minute, 50 requests/day'),
          '20 requests a minute, 50 requests a day');
      expect(plainWording('10 req/min, 100/hour, 2/sec, 5 per month'),
          '10 req a minute, 100 an hour, 2 a second, 5 per month');
      expect(plainWording('1M tokens/month'), '1M tokens a month');
    });

    test('leaves other text alone', () {
      expect(plainWording('See https://example.com/models and RPMs'),
          'See https://example.com/models and RPMs');
    });
  });

  test('a setup field is named in words', () {
    expect(setupLabel('account_id'), 'account ID');
  });
}
