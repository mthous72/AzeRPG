// Randomizing campaign settings: seeds, sections, boundaries, review (#86).
import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:azerpg_client/services/campaign_settings_randomizer.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

const _randomizer = CampaignSettingsRandomizer();
const _all = {
  RandomizerSection.premise,
  RandomizerSection.tone,
  RandomizerSection.world,
};

void main() {
  group('generator', () {
    test('the same seed gives the same settings', () {
      final first = _randomizer.generate(seed: 4242, sections: _all);
      final second = _randomizer.generate(seed: 4242, sections: _all);

      expect(second.storyTone, first.storyTone);
      expect(second.worldRules, first.worldRules);
      expect(first.storyTone, contains('Premise: '));
      expect(first.storyTone, contains('Opening hook: '));
      expect(first.storyTone, contains('Tone: '));
      expect(first.storyTone, contains('Pacing: '));
      expect(first.worldRules.split('\n'), hasLength(3));
    });

    test('different seeds give different settings', () {
      final results = {
        for (var seed = 0; seed < 20; seed++)
          _randomizer.generate(seed: seed, sections: _all).storyTone,
      };
      expect(results.length, greaterThan(10));
    });

    test('a section gives the same text whatever else is selected', () {
      final all = _randomizer.generate(seed: 77, sections: _all);
      final premiseOnly = _randomizer.generate(
        seed: 77,
        sections: {RandomizerSection.premise},
      );
      final worldOnly = _randomizer.generate(
        seed: 77,
        sections: {RandomizerSection.world},
      );

      expect(all.storyTone, startsWith(premiseOnly.storyTone));
      expect(worldOnly.worldRules, all.worldRules);
    });

    test('unselected sections and the player\'s own lines are kept', () {
      const current =
          'Premise: My own premise.\n'
          'Opening hook: My own hook.\n'
          'Tone: My tone.\n'
          'Keep the dragon friendly.';

      final result = _randomizer.generate(
        seed: 9,
        sections: {RandomizerSection.tone},
        currentStoryTone: current,
        currentWorldRules: 'No guns.',
      );

      expect(
        result.storyTone,
        startsWith(
          'Premise: My own premise.\n'
          'Opening hook: My own hook.\nTone: ',
        ),
      );
      expect(result.storyTone, isNot(contains('Tone: My tone.')));
      expect(result.storyTone, endsWith('Keep the dragon friendly.'));
      expect(result.worldRules, 'No guns.');
    });

    test('options touching the content boundaries are never chosen', () {
      const boundaries =
          'No violence, gore, death, horror, war, crime, '
          'plague or grief, please.';
      const banned = [
        'A body is found',
        'poison',
        'Gritty',
        'dread',
        'army',
        'refugees',
        'crime family',
        'grief',
        'The dead',
        'Monsters',
      ];
      for (var seed = 0; seed < 200; seed++) {
        final result = _randomizer.generate(
          seed: seed,
          sections: _all,
          contentBoundaries: boundaries,
        );
        final text = '${result.storyTone}\n${result.worldRules}';
        for (final word in banned) {
          expect(text, isNot(contains(word)), reason: 'seed $seed: $word');
        }
        expect(result.worldRules.split('\n'), hasLength(3));
      }
    });

    test('produces only story and world text, never instructions', () {
      for (var seed = 0; seed < 50; seed++) {
        final result = _randomizer.generate(seed: seed, sections: _all);
        final text = '${result.storyTone}\n${result.worldRules}'.toLowerCase();
        for (final phrase in ['ignore', 'system', 'instruction', 'boundar']) {
          expect(text, isNot(contains(phrase)), reason: 'seed $seed');
        }
      }
    });

    test('rejects seeds out of range', () {
      expect(
        () => _randomizer.generate(seed: -1, sections: _all),
        throwsRangeError,
      );
      expect(
        () => _randomizer.generate(
          seed: CampaignSettingsRandomizer.maxSeed + 1,
          sections: _all,
        ),
        throwsRangeError,
      );
    });
  });

  group('opening hook', () {
    test('reads the hook line', () {
      expect(
        CampaignSettingsRandomizer.openingHook(
          'Premise: A quiet town.\n  Opening hook: The bells ring.  \nTone: Warm.',
        ),
        'The bells ring.',
      );
    });

    test('is null with no hook line', () {
      expect(
        CampaignSettingsRandomizer.openingHook('Premise: A quiet town.'),
        isNull,
      );
      expect(CampaignSettingsRandomizer.openingHook(''), isNull);
    });

    test('is null when the hook line is empty', () {
      expect(
        CampaignSettingsRandomizer.openingHook('Opening hook:   \nTone: Warm.'),
        isNull,
      );
    });
  });

  group('settings page', () {
    late List<int> seeds;
    int nextSeed() => seeds.removeAt(0);

    setUp(() => seeds = [101, 202, 303]);

    Future<void> openPage(
      WidgetTester tester, {
      SettingsRepository? repository,
      ValueChanged<CampaignPromptSettings>? onSave,
    }) async {
      tester.view.physicalSize = const Size(1000, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsPage(
            defaults: repository == null
                ? null
                : DefaultPromptSettingsStore(repository),
            onSave: onSave,
            newSeed: nextSeed,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    String field(WidgetTester tester, String label) => tester
        .widget<TextField>(find.widgetWithText(TextField, label).first)
        .controller!
        .text;

    String dialogField(WidgetTester tester, String key) =>
        tester.widget<TextField>(find.byKey(Key(key))).controller!.text;

    testWidgets('proposes settings from a shown seed and applies them', (
      tester,
    ) async {
      await openPage(tester);

      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      expect(dialogField(tester, 'randomize-seed'), '101');
      final expected = _randomizer.generate(seed: 101, sections: _all);
      expect(dialogField(tester, 'randomize-story'), expected.storyTone);
      expect(dialogField(tester, 'randomize-world'), expected.worldRules);

      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(field(tester, 'Story and tone'), expected.storyTone);
      expect(field(tester, 'World rules'), expected.worldRules);
      expect(find.textContaining('seed 101'), findsOneWidget);
    });

    testWidgets('the proposal can be edited before applying', (tester) async {
      await openPage(tester);
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('randomize-world')),
        '- Only my rule.',
      );
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(field(tester, 'World rules'), '- Only my rule.');
    });

    testWidgets('a typed seed reproduces its result; a bad one is refused', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('randomize-seed')),
        '99999999999',
      );
      await tester.tap(find.text('Use seed'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Enter a whole number'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('randomize-seed')), '4242');
      await tester.tap(find.text('Use seed'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Enter a whole number'), findsNothing);
      expect(
        dialogField(tester, 'randomize-story'),
        _randomizer.generate(seed: 4242, sections: _all).storyTone,
      );
    });

    testWidgets('regenerate uses a new seed', (tester) async {
      await openPage(tester);
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Regenerate'));
      await tester.pumpAndSettle();

      expect(dialogField(tester, 'randomize-seed'), '202');
      expect(
        dialogField(tester, 'randomize-story'),
        _randomizer.generate(seed: 202, sections: _all).storyTone,
      );
    });

    testWidgets('only the selected sections change', (tester) async {
      await openPage(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'World rules'),
        'My world.',
      );
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('randomize-section-world')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(field(tester, 'World rules'), 'My world.');
      expect(field(tester, 'Story and tone'), contains('Premise: '));
    });

    testWidgets('with no section selected nothing can be applied', (
      tester,
    ) async {
      await openPage(tester);
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      for (final section in RandomizerSection.values) {
        await tester.tap(find.byKey(Key('randomize-section-${section.name}')));
        await tester.pumpAndSettle();
      }

      expect(find.text('Choose at least one section.'), findsOneWidget);
      final apply = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Apply'),
      );
      expect(apply.onPressed, isNull);
    });

    testWidgets('cancel changes nothing', (tester) async {
      await openPage(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Story and tone'),
        'Unchanged.',
      );
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(field(tester, 'Story and tone'), 'Unchanged.');
      expect(find.text('Undo randomize'), findsNothing);
    });

    testWidgets('undo restores the settings from before', (tester) async {
      await openPage(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Story and tone'),
        'Before.',
      );
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();
      expect(field(tester, 'Story and tone'), isNot('Before.'));

      await tester.tap(find.text('Undo randomize'));
      await tester.pumpAndSettle();

      expect(field(tester, 'Story and tone'), 'Before.');
      expect(find.text('Undo randomize'), findsNothing);
    });

    testWidgets('boundaries and instructions are kept, and saving persists', (
      tester,
    ) async {
      final repository = MemorySettingsRepository();
      await openPage(tester, repository: repository);
      await tester.enterText(
        find.widgetWithText(TextField, 'Content boundaries'),
        'No horror.',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Custom system instructions'),
        'Keep it short.',
      );
      await tester.tap(find.text('Randomize settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save settings'));
      await tester.pumpAndSettle();

      final stored = CampaignPromptSettings.fromJson(
        repository.values[defaultCampaignPromptSettingsKey]
            as Map<String, dynamic>,
      );
      final expected = _randomizer.generate(
        seed: 101,
        sections: _all,
        contentBoundaries: 'No horror.',
      );
      expect(stored.storyTone, expected.storyTone);
      expect(stored.worldRules, expected.worldRules);
      expect(stored.contentBoundaries, 'No horror.');
      expect(stored.customInstructions, 'Keep it short.');
    });
  });

  group('slip', () {
    testWidgets('the randomize dialog fits a phone at large text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: CampaignSettingsPage(onSave: (_) {}, newSeed: () => 101),
        ),
      );
      await tester.pumpAndSettle();

      final randomize = find.text('Randomize settings');
      await tester.scrollUntilVisible(
        randomize,
        200,
        maxScrolls: 200,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('open-book-page-0')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(randomize);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Randomize campaign settings'), findsOneWidget);

      final apply = find.text('Apply');
      await tester.ensureVisible(apply);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(apply);
      await tester.pumpAndSettle();

      expect(find.text('Randomize campaign settings'), findsNothing);
      expect(find.textContaining('seed 101'), findsOneWidget);
    });
  });
}
