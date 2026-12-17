import 'dart:async';

import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/campaign_settings_form.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';

import 'support/fakes.dart';
import 'support/model_router.dart';

void main() {
  testWidgets('edits and saves campaign prompt settings', (tester) async {
    CampaignPromptSettings? saved;
    _useTallView(tester);

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(onSave: (settings) => saved = settings),
      ),
    );

    await tester.enterText(
      find.widgetWithText(TextField, 'Custom system instructions'),
      'Favor meaningful NPC reactions.',
    );

    final saveButton = find.text('Save settings');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();

    expect(saved?.customInstructions, 'Favor meaningful NPC reactions.');
    expect(
      find.text('Campaign settings saved. New campaigns will use them.'),
      findsOneWidget,
    );
  });
  testWidgets('saved settings persist and reload in a new page', (
    tester,
  ) async {
    _useTallView(tester);
    final repository = MemorySettingsRepository();

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(_storyTone, 'Grim and quiet');
    await tester.enterText(_temperature, '1.2');
    await _tapSave(tester);

    final stored =
        repository.values[defaultCampaignPromptSettingsKey]
            as Map<String, dynamic>;
    expect(stored['story_tone'], 'Grim and quiet');
    expect(
      (stored['model_settings'] as Map<String, dynamic>)['temperature'],
      1.2,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(_storyTone).controller!.text,
      'Grim and quiet',
    );
    expect(tester.widget<TextField>(_temperature).controller!.text, '1.2');
  });

  testWidgets('rejects out-of-range model settings without saving', (
    tester,
  ) async {
    _useTallView(tester);
    final repository = MemorySettingsRepository();
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(repository),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(_temperature, '3');
    await _tapSave(tester);
    expect(
      find.text('Temperature must be a number from 0 to 2'),
      findsOneWidget,
    );

    await tester.enterText(_temperature, '0.7');
    await tester.enterText(_maxOutputTokens, '10');
    await _tapSave(tester);
    expect(
      find.textContaining('Maximum output tokens must be'),
      findsOneWidget,
    );

    expect(repository.values, isEmpty);
  });

  testWidgets('a storage failure is reported, not shown as saved', (
    tester,
  ) async {
    _useTallView(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(
          defaults: DefaultPromptSettingsStore(
            MemorySettingsRepository(failWrites: true),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _tapSave(tester);

    expect(find.text('Could not save campaign settings'), findsOneWidget);
    expect(find.textContaining('Campaign settings saved'), findsNothing);
  });

  test('new local campaigns copy the saved default settings', () async {
    final campaigns = MemoryCampaignRepository();
    final settings = MemorySettingsRepository()
      ..values[defaultCampaignPromptSettingsKey] = const CampaignPromptSettings(
        storyTone: 'Grim',
      ).toJson();
    final client = LocalCampaignStore(campaigns: campaigns, settings: settings);

    await client.createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'user',
      primaryNpcId: 'npc',
    );

    final saved =
        campaigns.saved.single['prompt_settings'] as Map<String, dynamic>;
    expect(CampaignPromptSettings.fromJson(saved).storyTone, 'Grim');
  });

  test('settings saved before #159 keep meaning "use the default"', () async {
    // The old key held the defaults explicitly; equal values meant "unset".
    final repository = MemorySettingsRepository()
      ..values[legacyCampaignPromptSettingsKey] = {
        'world_rules': 'Magic costs blood',
        'model_settings': {
          'model': 'openai/gpt-4o-mini',
          'temperature': 0.9,
          'max_output_tokens': 2048,
        },
      };

    final loaded = await DefaultPromptSettingsStore(repository).load();

    expect(loaded!.worldRules, 'Magic costs blood');
    expect(loaded.modelSettings.model, isNull);
    expect(loaded.modelSettings.temperature, 0.9);
    expect(loaded.modelSettings.maxOutputTokens, isNull);
  });

  test(
    'a value equal to the default is kept as the player\'s choice',
    () async {
      final repository = MemorySettingsRepository()
        ..values[defaultCampaignPromptSettingsKey] =
            const CampaignPromptSettings(
              modelSettings: CampaignModelSettings(
                model: defaultModel,
                temperature: defaultTemperature,
                maxOutputTokens: defaultMaxOutputTokens,
              ),
            ).toJson();

      final loaded = await DefaultPromptSettingsStore(repository).load();

      expect(loaded!.modelSettings.model, defaultModel);
      expect(loaded.modelSettings.temperature, defaultTemperature);
      expect(loaded.modelSettings.maxOutputTokens, defaultMaxOutputTokens);
    },
  );

  test('campaigns are created without settings when none are saved', () async {
    final campaigns = MemoryCampaignRepository();
    await LocalCampaignStore(
      campaigns: campaigns,
      settings: MemorySettingsRepository(),
    ).createCampaign(
      title: 'Ash Coast',
      premise: '',
      userCharacterId: 'user',
      primaryNpcId: 'npc',
    );

    expect(campaigns.saved.single.containsKey('prompt_settings'), isFalse);
  });

  group('with providers, the default models are elsewhere (#510)', () {
    testWidgets('no story turns picker; the line points to Providers', (
      tester,
    ) async {
      _useTallView(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsPage(
            defaults: DefaultPromptSettingsStore(MemorySettingsRepository()),
            providers: testRouter(InMemorySecureKeyStore()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('turns-provider')), findsNothing);
      expect(find.byKey(const Key('outline-provider')), findsNothing);
      expect(find.byKey(const Key('characters-provider')), findsNothing);
      expect(find.byKey(const Key('backup-provider')), findsOneWidget);
      expect(
        find.byKey(const Key('campaign-settings-models-elsewhere')),
        findsOneWidget,
      );
    });

    testWidgets('save keeps default models changed while the page was open', (
      tester,
    ) async {
      _useTallView(tester);
      final defaults = DefaultPromptSettingsStore(MemorySettingsRepository());
      await defaults.save(
        const CampaignPromptSettings(
          modelSettings: CampaignModelSettings(provider: 'xai'),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsPage(
            defaults: defaults,
            providers: testRouter(InMemorySecureKeyStore()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.runAsync(
        () => defaults.saveModels(
          const CampaignModelSettings(provider: 'groq', model: 'vision-1'),
        ),
      );
      await tester.enterText(_storyTone, 'Grim');
      await tester.enterText(_temperature, '1.3');
      await _tapSave(tester);

      final saved = (await tester.runAsync(defaults.load))!;
      expect(saved.storyTone, 'Grim');
      expect(saved.modelSettings.provider, 'groq');
      expect(saved.modelSettings.model, 'vision-1');
      expect(saved.modelSettings.temperature, 1.3);
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');

    void useSize(WidgetTester tester, Size size) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('a wide window shows the prompts left, the model right', (
      tester,
    ) async {
      useSize(tester, const Size(1280, 800));
      await tester.pumpWidget(
        MaterialApp(home: CampaignSettingsPage(onSave: (_) {})),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OpenBook), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(page0), matching: _storyTone),
        findsOneWidget,
      );
      for (final label in [
        'Save settings',
        'Preview director context',
        'Reset campaign settings',
      ]) {
        expect(
          find.descendant(of: find.byKey(page1), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(find.text('Campaign settings'), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      useSize(tester, const Size(412, 915));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: CampaignSettingsPage(onSave: (_) {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Reset campaign settings'),
        200,
        maxScrolls: 200,
        scrollable: find
            .descendant(
              of: find.byKey(page0),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(find.text('Reset campaign settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final repository = _GatedSettingsRepository();
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignSettingsPage(
            defaults: DefaultPromptSettingsStore(repository),
          ),
        ),
      );
      await tester.pump();

      final book = find.byType(OpenBook);
      expect(book, findsOneWidget);
      expect(
        find.descendant(of: book, matching: find.text('Campaign settings')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: book,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      expect(_storyTone, findsNothing);

      repository.open();
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(_storyTone, findsOneWidget);
    });

    testWidgets('the ribbon goes back', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => CampaignSettingsPage(onSave: (_) {}),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(CampaignSettingsPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    group('leaving with unsaved changes (#537)', () {
      const discardTitle = 'Discard unsaved changes?';

      /// Opens the page over a first route, from settings stored as Grim.
      Future<void> openStored(WidgetTester tester) async {
        _useTallView(tester);
        final repository = MemorySettingsRepository();
        final defaults = DefaultPromptSettingsStore(repository);
        await defaults.save(const CampaignPromptSettings(storyTone: 'Grim'));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CampaignSettingsPage(defaults: defaults),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.widget<TextField>(_storyTone).controller!.text, 'Grim');
      }

      testWidgets('Back after an edit asks; Keep editing keeps it', (
        tester,
      ) async {
        await openStored(tester);
        await tester.enterText(_storyTone, 'Bright');
        await tester.pump();

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsOneWidget);
        await tester.tap(find.text('Keep editing'));
        await tester.pumpAndSettle();
        expect(find.byType(CampaignSettingsPage), findsOneWidget);
        expect(tester.widget<TextField>(_storyTone).controller!.text, 'Bright');

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsOneWidget);
        await tester.tap(find.text('Discard'));
        await tester.pumpAndSettle();
        expect(find.byType(CampaignSettingsPage), findsNothing);
        expect(find.text('Open'), findsOneWidget);
      });

      testWidgets('loaded settings left untouched leave without asking', (
        tester,
      ) async {
        await openStored(tester);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsNothing);
        expect(find.byType(CampaignSettingsPage), findsNothing);
      });

      testWidgets('after Save, Back leaves without asking', (tester) async {
        await openStored(tester);
        await tester.enterText(_storyTone, 'Bright');
        await _tapSave(tester);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text(discardTitle), findsNothing);
        expect(find.byType(CampaignSettingsPage), findsNothing);
      });
    });

    testWidgets('previews the director context', (tester) async {
      _useTallView(tester);
      await tester.pumpWidget(
        MaterialApp(home: CampaignSettingsPage(onSave: (_) {})),
      );
      await tester.pumpAndSettle();

      final preview = find.text('Preview director context');
      await tester.ensureVisible(preview);
      await tester.tap(preview);
      await tester.pumpAndSettle();
      expect(find.text('Director prompt preview'), findsOneWidget);

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.text('Director prompt preview'), findsNothing);
    });
  });
}

/// The book's pages build lazily; a tall view builds every field.
void _useTallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _tapSave(WidgetTester tester) async {
  final saveButton = find.text('Save settings');
  await tester.ensureVisible(saveButton);
  await tester.tap(saveButton);
  await tester.pumpAndSettle();
}

final _storyTone = find.widgetWithText(TextField, 'Story and tone');
final _temperature = find.widgetWithText(
  TextField,
  CampaignSettingsForm.temperatureLabel,
);
final _maxOutputTokens = find.widgetWithText(
  TextField,
  'Maximum output tokens',
);

/// Settings whose reads wait until [open] is called.
class _GatedSettingsRepository implements SettingsRepository {
  final _gate = Completer<void>();

  void open() => _gate.complete();

  @override
  Future<void> save(String key, Object value) async {}

  @override
  Future<T?> read<T>(String key) async {
    await _gate.future;
    return null;
  }
}
