// The campaign settings form logic and the default-settings store, tested
// without widgets (#201).
import 'package:azerpg_client/engine/engine.dart' show estimateTokens;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaign_settings_randomizer.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/campaign_settings_form.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// Settings that cannot be read, as after a storage failure.
class _UnreadableSettings implements SettingsRepository {
  @override
  Future<T?> read<T>(String key) async => throw StateError('corrupt');

  @override
  Future<void> save(String key, Object value) async {}
}

void main() {
  group('CampaignSettingsForm', () {
    late CampaignSettingsForm form;
    setUp(() => form = CampaignSettingsForm());
    tearDown(() => form.dispose());

    test('fills the fields and reads them back', () {
      const settings = CampaignPromptSettings(
        storyTone: 'Grim',
        worldRules: 'Magic costs blood',
        modelSettings: CampaignModelSettings(
          model: 'x/model',
          temperature: 1.2,
          maxOutputTokens: 900,
        ),
      );
      form.fill(settings);
      expect(form.temperature.text, '1.2');
      expect(form.settings.toJson(), settings.toJson());
    });

    test('blank model fields mean the default', () {
      form.model.text = '   ';
      expect(form.validate(), isNull);
      expect(form.settings.modelSettings.model, isNull);
      expect(form.settings.modelSettings.temperature, isNull);
      expect(form.settings.modelSettings.maxOutputTokens, isNull);
    });

    test('validation messages use the limits', () {
      form.temperature.text = '${maxTemperature + 1}';
      expect(form.validate(), 'Temperature must be a number from 0 to 2');
      expect(CampaignSettingsForm.temperatureLabel, 'Temperature (0–2)');

      form.temperature.text = 'warm';
      expect(form.validate(), startsWith('Temperature must be'));

      form.temperature.text = '';
      form.maxOutputTokens.text = '${minOutputTokens - 1}';
      expect(
        form.validate(),
        'Maximum output tokens must be a whole number from '
        '$minOutputTokens to $maxOutputTokensLimit',
      );
    });

    test('randomize can be undone once', () {
      form.storyTone.text = 'Mine';
      form.worldRules.text = 'My rules';
      var notified = 0;
      form.addListener(() => notified++);

      form.applyRandomized(
        const RandomizedSettings(
          seed: 1,
          sections: {},
          storyTone: 'Random tone',
          worldRules: 'Random rules',
        ),
      );
      expect(form.storyTone.text, 'Random tone');
      expect(form.canUndoRandomize, isTrue);

      form.undoRandomize();
      expect(form.storyTone.text, 'Mine');
      expect(form.worldRules.text, 'My rules');
      expect(form.canUndoRandomize, isFalse);
      expect(notified, 2);
    });

    test('reset returns to the engine defaults', () {
      form.customInstructions.text = 'Be terse';
      form.reset();
      expect(form.settings.toJson(), const CampaignPromptSettings().toJson());
    });

    test('isDirty compares with what was loaded or saved (#537)', () {
      expect(form.isDirty, isFalse);
      form.fill(const CampaignPromptSettings(storyTone: 'Grim'));
      expect(form.isDirty, isTrue, reason: 'filled but not yet loaded');
      form.markSaved();
      expect(form.isDirty, isFalse);

      form.reasoning.value = true;
      expect(form.isDirty, isTrue);
      form.reasoning.value = false;
      expect(form.isDirty, isFalse);

      // Randomized values are unsaved; Undo returns to the saved text.
      form.applyRandomized(
        const RandomizedSettings(
          seed: 1,
          sections: {},
          storyTone: 'Random tone',
          worldRules: 'Random rules',
        ),
      );
      expect(form.isDirty, isTrue);
      form.undoRandomize();
      expect(form.isDirty, isFalse);
      expect(form.storyTone.text, 'Grim');
    });

    test('edits notifies on a change to any field (#537)', () {
      var notified = 0;
      form.edits.addListener(() => notified++);
      form.customInstructions.text = 'Be terse';
      form.backupProvider.value = 'other';
      expect(notified, 2);
    });

    test('the preview shows the campaign layer and its size', () {
      form.storyTone.text = 'Grim';
      expect(form.preview, contains('Story: Grim'));
      expect(form.preview, contains('Model: default'));
      expect(form.preview, contains('Estimated tokens for this layer'));
    });

    test('the preview counts tokens as the engine does (#589)', () {
      // Emoji and non-Latin text: one code point each, but an emoji is two
      // UTF-16 units, so a UTF-16 count would run high.
      form.storyTone.text = '\u{1F409}' * 200;
      form.worldRules.text = '龍の巣' * 20;
      final layer =
          'Story: ${form.storyTone.text}\n'
          'World: ${form.worldRules.text}\n'
          'Instructions: \n'
          'Boundaries: ';
      expect(estimateTokens(layer), 75);
      expect(layer.length ~/ 4, 125);
      expect(
        form.preview,
        endsWith('Estimated tokens for this layer: about 75'),
      );
    });
  });

  group('DefaultPromptSettingsStore', () {
    test('saves and loads typed settings', () async {
      final store = DefaultPromptSettingsStore(MemorySettingsRepository());
      expect(await store.load(), isNull);
      await store.save(const CampaignPromptSettings(storyTone: 'Grim'));
      expect((await store.load())!.storyTone, 'Grim');
      expect((await store.forNewCampaign())!['story_tone'], 'Grim');
    });

    test(
      'a read failure is thrown by load, but not for a new campaign',
      () async {
        final store = DefaultPromptSettingsStore(_UnreadableSettings());
        await expectLater(store.load(), throwsStateError);
        expect(await store.forNewCampaign(), isNull);
      },
    );
  });

  group('fill (#719)', () {
    late CampaignSettingsForm form;
    setUp(() => form = CampaignSettingsForm());
    tearDown(() => form.dispose());

    test(
      'applyFill writes the given values and undoFill restores all three',
      () {
        form.storyTone.text = 'Mine';
        form.worldRules.text = 'My rules';
        form.customInstructions.text = 'My style';
        form.markSaved();

        form.applyFill(storyTone: 'New tone', customInstructions: 'New style');
        expect(form.storyTone.text, 'New tone');
        expect(form.worldRules.text, 'My rules');
        expect(form.customInstructions.text, 'New style');
        expect(form.canUndoFill, isTrue);
        expect(form.isDirty, isTrue);

        form.undoFill();
        expect(form.storyTone.text, 'Mine');
        expect(form.worldRules.text, 'My rules');
        expect(form.customInstructions.text, 'My style');
        expect(form.canUndoFill, isFalse);
        expect(form.isDirty, isFalse);
      },
    );

    test(
      'applyFill drops the randomize undo and randomize drops the fill undo',
      () {
        form.applyRandomized(
          RandomizedSettings(
            seed: 1,
            sections: const {},
            storyTone: 'a',
            worldRules: 'b',
          ),
        );
        expect(form.canUndoRandomize, isTrue);
        form.applyFill(storyTone: 'x');
        expect(form.canUndoRandomize, isFalse);
        expect(form.canUndoFill, isTrue);
        form.applyRandomized(
          RandomizedSettings(
            seed: 2,
            sections: const {},
            storyTone: 'c',
            worldRules: 'd',
          ),
        );
        expect(form.canUndoFill, isFalse);
        form.undoFill();
        expect(form.storyTone.text, 'c');
      },
    );
  });
}
