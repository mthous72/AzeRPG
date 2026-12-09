import 'package:azerpg_client/screens/openrouter_settings_page.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_connection_controller.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'openrouter_connection_controller_test.dart'
    show FailingKeyStore, FakeOpenRouterClient;

void main() {
  testWidgets('Save key enables as a key is typed and saves it',
      (tester) async {
    final store = InMemorySecureKeyStore();
    final controller = OpenRouterConnectionController(
      keyStore: store,
      client: OpenRouterClient(keyStore: store),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: OpenRouterSettingsPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    FilledButton saveButton() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save key'));

    expect(saveButton().onPressed, isNull);

    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(saveButton().onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'sk-or-v1-test');
    await tester.pump();
    expect(saveButton().onPressed, isNotNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Save key'));
    await tester.pumpAndSettle();

    expect(await store.readOpenRouterKey(), 'sk-or-v1-test');
    expect(controller.hasKey, isTrue);
    expect(saveButton().onPressed, isNull);
  });
  testWidgets('Test and Delete stay enabled after OpenRouter is unreachable',
      (tester) async {
    final store = InMemorySecureKeyStore()..writeOpenRouterKey('sk-or-v1-test');
    final controller = OpenRouterConnectionController(
      keyStore: store,
      client: FakeOpenRouterClient(unreachable: true),
    );
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(home: OpenRouterSettingsPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(OutlinedButton, 'Test connection'));
    await tester.pumpAndSettle();

    expect(find.text('Unable to reach OpenRouter'), findsWidgets);
    expect(
      tester
          .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Test connection'))
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.widgetWithText(TextButton, 'Delete key'));
    await tester.pumpAndSettle();

    expect(await store.readOpenRouterKey(), isNull);
    expect(
        find.text('OpenRouter key deleted from this device'), findsOneWidget);
  });

  testWidgets('privacy text matches the provider mode', (tester) async {
    final controller = OpenRouterConnectionController(
      keyStore: InMemorySecureKeyStore(),
      client: FakeOpenRouterClient(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: OpenRouterSettingsPage(controller: controller)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('is sent only to OpenRouter'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(
      home: OpenRouterSettingsPage(
        controller: controller,
        sendsKeyToBackend: true,
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('sent with each turn to the AzeRPG backend'),
        findsOneWidget);
  });

  testWidgets('a secure storage failure shows an error, not a spinner',
      (tester) async {
    final controller = OpenRouterConnectionController(
      keyStore: FailingKeyStore(),
      client: FakeOpenRouterClient(),
    );
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(home: OpenRouterSettingsPage(controller: controller)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Secure key storage is not available on this device'),
        findsOneWidget);
  });
}
