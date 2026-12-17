// A plugin upgrade that lost the saved keys is announced once at start-up and
// points to Providers (#842). Fake key stores only.
import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/services/app_services.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

class _LossyKeyStore extends InMemorySecureKeyStore {
  _LossyKeyStore({required this.lost});

  final bool lost;
  int checks = 0;

  @override
  Future<bool> checkLostData() async {
    checks++;
    return lost;
  }
}

void main() {
  Future<_LossyKeyStore> pumpHome(
    WidgetTester tester, {
    required bool lost,
  }) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = _LossyKeyStore(lost: lost);
    final services = AppServices(
      mode: ProviderMode.direct,
      database: MemoryDatabase(),
      keyStore: store,
      httpClient: MockClient((_) async => http.Response('', 503)),
    );
    addTearDown(services.close);
    await services.checkKeyStore();
    await tester.pumpWidget(AzeRpgApp(services: services));
    await tester.pumpAndSettle();
    return store;
  }

  testWidgets('lost keys show the re-entry message once', (tester) async {
    final store = await pumpHome(tester, lost: true);

    expect(find.text(keyLossMessage), findsOneWidget);
    expect(store.checks, 1);
  });

  testWidgets('no loss shows no message', (tester) async {
    final store = await pumpHome(tester, lost: false);

    expect(find.text(keyLossMessage), findsNothing);
    expect(store.checks, 1);
  });

  test('the notice is taken once', () async {
    final services = AppServices(
      mode: ProviderMode.direct,
      database: MemoryDatabase(),
      keyStore: _LossyKeyStore(lost: true),
    );
    addTearDown(services.close);
    expect(services.takeKeyLossNotice(), isFalse);
    await services.checkKeyStore();
    expect(services.takeKeyLossNotice(), isTrue);
    expect(services.takeKeyLossNotice(), isFalse);
  });
}
