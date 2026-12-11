import 'dart:async';

import 'package:azerpg_client/screens/openrouter_settings_page.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_connection_controller.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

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

  testWidgets('privacy text says the key goes only to OpenRouter',
      (tester) async {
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
    expect(find.textContaining('backend'), findsNothing);
  });

  testWidgets('a secure storage failure shows an error, not a spinner',
      (tester) async {
    final controller = OpenRouterConnectionController(
      keyStore: FakeKeyStore.failing(),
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

  group('key step (#434)', () {
    /// Pumps the page in a window wide enough to show the whole form.
    Future<void> pumpPage(WidgetTester tester, {VoidCallback? onSaved}) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final controller = OpenRouterConnectionController(
        keyStore: InMemorySecureKeyStore(),
        client: FakeOpenRouterClient(),
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(MaterialApp(
          home: OpenRouterSettingsPage(
              controller: controller, onSaved: onSaved)));
      await tester.pumpAndSettle();
    }

    testWidgets('the plain page keeps its title and buttons, plus the link',
        (tester) async {
      await pumpPage(tester);

      expect(find.text('OpenRouter settings'), findsOneWidget);
      expect(find.text('Connect OpenRouter'), findsNothing);
      expect(find.text('Save key'), findsOneWidget);
      expect(find.text('Test connection'), findsOneWidget);
      expect(find.text('Delete key'), findsOneWidget);
      expect(find.text('No key yet? Create one at openrouter.ai/keys.'),
          findsOneWidget);
      expect(
          find.byKey(const Key('openrouter-copy-keys-link')), findsOneWidget);
    });

    testWidgets('with onSaved, saving continues once and shows no message',
        (tester) async {
      var saved = 0;
      await pumpPage(tester, onSaved: () => saved++);

      expect(find.text('Connect OpenRouter'), findsOneWidget);
      expect(find.textContaining('AzeRPG tells your story'), findsOneWidget);
      expect(find.text('Save and continue'), findsOneWidget);
      expect(find.text('Save key'), findsNothing);
      expect(find.text('Test connection'), findsNothing);
      expect(find.text('Delete key'), findsNothing);

      await tester.enterText(find.byType(TextField), 'sk-or-v1-test');
      await tester.pump();
      await tester.tap(find.byKey(const Key('openrouter-key-step-save')));
      await tester.pumpAndSettle();

      expect(saved, 1);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text('OpenRouter key saved securely on this device'),
          findsNothing);
    });

    testWidgets('Copy link puts the keys address on the clipboard',
        (tester) async {
      final copied = <Object?>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied.add(call.arguments);
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null));

      await pumpPage(tester);

      await tester.tap(find.byKey(const Key('openrouter-copy-keys-link')));
      await tester.pumpAndSettle();

      expect(openRouterKeysUrl, 'https://openrouter.ai/keys');
      expect(copied, [
        {'text': openRouterKeysUrl}
      ]);
      expect(
          find.text('Link copied. Open it in your browser.'), findsOneWidget);
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');
    const storageNote = 'Browser storage provides weaker protection than '
        'Android Keystore or native credential vaults.';

    OpenRouterConnectionController newController([SecureKeyStore? keyStore]) {
      final store = keyStore ?? InMemorySecureKeyStore();
      final controller = OpenRouterConnectionController(
        keyStore: store,
        client: FakeOpenRouterClient(),
      );
      addTearDown(controller.dispose);
      return controller;
    }

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('a wide window shows the key form left, the note right',
        (tester) async {
      useSize(tester, const Size(1280, 800));
      await tester.pumpWidget(MaterialApp(
          home: OpenRouterSettingsPage(controller: newController())));
      await tester.pumpAndSettle();

      expect(
          find.descendant(
              of: find.byKey(page0), matching: find.byType(TextField)),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(page0), matching: find.text('Save key')),
          findsOneWidget);
      expect(
          find.descendant(
              of: find.byKey(page1), matching: find.text(storageNote)),
          findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('OpenRouter settings'), findsOneWidget);
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(MaterialApp(
        theme: storybookTheme(),
        home: OpenRouterSettingsPage(controller: newController()),
      ));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final page = find
          .descendant(of: find.byKey(page0), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(find.byTooltip('Reveal key'), 200,
          maxScrolls: 200, scrollable: page);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Reveal key'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hide key'), findsOneWidget);

      await tester.scrollUntilVisible(find.text(storageNote), 200,
          maxScrolls: 200, scrollable: page);
      await tester.pumpAndSettle();
      expect(find.text(storageNote), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final keyStore = _GatedKeyStore();
      await tester.pumpWidget(MaterialApp(
          home: OpenRouterSettingsPage(controller: newController(keyStore))));
      await tester.pump();

      final book = find.byType(OpenBook);
      expect(book, findsOneWidget);
      expect(
          find.descendant(of: book, matching: find.text('OpenRouter settings')),
          findsOneWidget);
      expect(
          find.descendant(
              of: book, matching: find.byType(CircularProgressIndicator)),
          findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      keyStore.open();
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('the ribbon goes back', (tester) async {
      final controller = newController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) =>
                      OpenRouterSettingsPage(controller: controller))),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(OpenRouterSettingsPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });
  });
}

/// A key store whose reads wait until [open] is called.
class _GatedKeyStore extends InMemorySecureKeyStore {
  final _gate = Completer<void>();

  void open() => _gate.complete();

  @override
  Future<String?> readOpenRouterKey() async {
    await _gate.future;
    return super.readOpenRouterKey();
  }
}
