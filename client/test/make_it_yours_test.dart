// Make it yours on Get started (#1168): each setting applies and is kept.
import 'package:azerpg_client/screens/widgets/make_it_yours.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/settings/theme_choice_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';

void main() {
  testWidgets('text size, theme and mode apply at once and are kept, at large '
      'text on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(320, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final database = MemoryDatabase();
    final theme = ThemeChoiceStore(database);
    final advanced = AdvancedFeaturesStore(database);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: MakeItYours(
              textSize: StoryTextSizeStore(database),
              theme: theme,
              onThemeChanged: theme.set,
              advanced: advanced,
              onAdvancedChanged: (on) => advanced.set(on: on),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(advanced.isOn, isFalse);
    double height() =>
        tester.getSize(find.byKey(const Key('make-it-yours-sample'))).height;
    final before = height();

    await tester.tap(find.byKey(const Key('story-text-size-larger')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('yours-theme-dark')));
    await tester.tap(find.byKey(const Key('yours-advanced')));
    await tester.pumpAndSettle();

    expect(height(), greaterThanOrEqualTo(before));
    expect(await StoryTextSizeStore(database).load(), 110);
    expect(theme.mode, ThemeMode.dark);
    expect(advanced.isOn, isTrue);
  });
}
