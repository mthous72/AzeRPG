import 'package:azerpg_client/screens/widgets/recap_flyout.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/recap.dart';

/// The recap fails to load, so only the notice is set.
class _RecapFailingProvider extends FakeTurnProvider {
  @override
  Future<String> loadRecap(String campaignId) async =>
      throw const TurnStreamException('Unable to load the recap');
}

void main() {
  const recapKey = Key('recap');
  final longRecap = List.filled(200, 'line').join('\n');

  /// Pumps an app bar holding the recap button, after loading [provider]'s
  /// recap into a real controller.
  Future<ConversationController> pump(
      WidgetTester tester, FakeTurnProvider provider) async {
    final controller = ConversationController(
      campaignId: 'c',
      streamClient: provider.client,
      cache: ConversationCache(SecureStorageCacheStore(MemoryStorage()), 'c'),
    );
    addTearDown(controller.dispose);
    await tester.runAsync(controller.reload);
    await tester.pumpWidget(MaterialApp(
      theme: storybookTheme(),
      home: Scaffold(
          appBar: AppBar(actions: [RecapButton(controller: controller)])),
    ));
    await tester.pumpAndSettle();
    return controller;
  }

  IconButton button(WidgetTester tester) =>
      tester.widget<IconButton>(find.byKey(const Key('open-recap')));

  testWidgets('is disabled with no recap and no notice', (tester) async {
    await pump(tester, FakeTurnProvider());

    expect(button(tester).onPressed, isNull);
    expect(button(tester).tooltip, 'Recap');
    await tester.tap(find.byKey(const Key('open-recap')));
    await tester.pumpAndSettle();
    expect(find.byKey(recapKey), findsNothing);
    expect(find.byType(BottomSheet), findsNothing);
  });

  testWidgets('opens and shows the recap', (tester) async {
    await pump(tester, FakeTurnProvider(recap: 'Recap: So far.'));

    expect(find.byKey(recapKey), findsNothing);
    await openRecap(tester);

    expect(tester.widget<Text>(find.byKey(recapKey)).data, 'Recap: So far.');
    expect(find.text('The story so far'), findsOneWidget);
    expect(find.byKey(const Key('recap-notice')), findsNothing);
    expect(
        tester
            .widget<Badge>(find.byKey(const Key('recap-notice-dot')))
            .isLabelVisible,
        isFalse);
  });

  testWidgets('closes with the close button', (tester) async {
    await pump(tester, FakeTurnProvider(recap: 'Recap: So far.'));
    await openRecap(tester);

    await tester.tap(find.byKey(const Key('close-recap')));
    await tester.pumpAndSettle();
    expect(find.byKey(recapKey), findsNothing);
  });

  testWidgets('closes on a tap outside the sheet', (tester) async {
    await pump(tester, FakeTurnProvider(recap: 'Recap: So far.'));
    await openRecap(tester);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.byKey(recapKey), findsNothing);
  });

  testWidgets('closes with Back', (tester) async {
    await pump(tester, FakeTurnProvider(recap: 'Recap: So far.'));
    await openRecap(tester);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(recapKey), findsNothing);
  });

  testWidgets('follows the controller while open', (tester) async {
    final provider = FakeTurnProvider(recap: 'Recap: So far.');
    final controller = await pump(tester, provider);
    await openRecap(tester);

    provider.recap = 'Recap: Later.';
    await tester.runAsync(controller.reload);
    await tester.pump();

    expect(tester.widget<Text>(find.byKey(recapKey)).data, 'Recap: Later.');
  });

  testWidgets('shows only the notice when the recap failed', (tester) async {
    await pump(tester, _RecapFailingProvider());

    expect(button(tester).onPressed, isNotNull);
    expect(
        tester
            .widget<Badge>(find.byKey(const Key('recap-notice-dot')))
            .isLabelVisible,
        isTrue);
    expect(find.byKey(const Key('recap-notice')), findsNothing);

    await openRecap(tester);
    expect(find.byKey(const Key('recap-notice')), findsOneWidget);
    expect(find.byKey(recapKey), findsNothing);
    expect(find.byKey(const Key('recap-empty')), findsNothing);
  });

  testWidgets('scrolls a long recap', (tester) async {
    await pump(tester, FakeTurnProvider(recap: longRecap));
    await openRecap(tester);

    await tester.drag(
        find.byKey(const Key('recap-scroll')), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('close-recap')).hitTestable(), findsOneWidget);
  });

  for (final (name, size) in [
    ('phone', const Size(412, 915)),
    ('desktop', const Size(1440, 900)),
  ]) {
    testWidgets('fits a $name-width screen', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pump(tester, FakeTurnProvider(recap: longRecap));
      await openRecap(tester);

      expect(tester.takeException(), isNull);
      expect(
          find.byKey(const Key('close-recap')).hitTestable(), findsOneWidget);
      // The BottomSheet fills the screen width and centres its Material,
      // capped at the Material 3 default of 640.
      final width = tester
          .getSize(find
              .descendant(
                  of: find.byType(BottomSheet), matching: find.byType(Material))
              .first)
          .width;
      expect(width, lessThanOrEqualTo(640));
      if (size.width < 640) expect(width, size.width);

      await tester.tap(find.byKey(const Key('close-recap')));
      await tester.pumpAndSettle();
      expect(find.byKey(recapKey), findsNothing);
    });
  }
}
