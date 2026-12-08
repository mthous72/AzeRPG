import 'package:azerpg_client/screens/openrouter_settings_page.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_connection_controller.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
}
