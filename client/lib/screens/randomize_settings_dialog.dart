import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaign_settings_randomizer.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

/// Proposes randomized campaign settings for review.
///
/// The player picks sections, sees the seed (and can type one to reproduce a
/// result), edits the proposal, and then applies, regenerates or cancels.
/// Returns the reviewed settings, or null when cancelled. Nothing is saved
/// here: the settings page applies the result to its fields.
class RandomizeSettingsDialog extends StatefulWidget {
  const RandomizeSettingsDialog({
    super.key,
    required this.initialSeed,
    required this.newSeed,
    this.contentBoundaries = '',
    this.currentStoryTone = '',
    this.currentWorldRules = '',
    this.randomizer = const CampaignSettingsRandomizer(),
  });

  final int initialSeed;
  final int Function() newSeed;
  final String contentBoundaries;
  final String currentStoryTone;
  final String currentWorldRules;
  final CampaignSettingsRandomizer randomizer;

  @override
  State<RandomizeSettingsDialog> createState() =>
      _RandomizeSettingsDialogState();
}

class _RandomizeSettingsDialogState extends State<RandomizeSettingsDialog> {
  final _sections = RandomizerSection.values.toSet();
  late final _seedController = TextEditingController(
    text: widget.initialSeed.toString(),
  );
  final _storyController = TextEditingController();
  final _worldController = TextEditingController();
  late int _seed = widget.initialSeed;
  String? _seedError;

  @override
  void initState() {
    super.initState();
    _generate();
  }

  @override
  void dispose() {
    _seedController.dispose();
    _storyController.dispose();
    _worldController.dispose();
    super.dispose();
  }

  void _generate() {
    if (_sections.isEmpty) return;
    final result = widget.randomizer.generate(
      seed: _seed,
      sections: _sections,
      contentBoundaries: widget.contentBoundaries,
      currentStoryTone: widget.currentStoryTone,
      currentWorldRules: widget.currentWorldRules,
    );
    _storyController.text = result.storyTone;
    _worldController.text = result.worldRules;
  }

  void _toggle(RandomizerSection section, bool selected) {
    setState(() {
      selected ? _sections.add(section) : _sections.remove(section);
      _generate();
    });
  }

  void _useSeed() {
    final seed = int.tryParse(_seedController.text.trim());
    if (seed == null || seed < 0 || seed > CampaignSettingsRandomizer.maxSeed) {
      setState(
        () => _seedError =
            'Enter a whole number from 0 to ${CampaignSettingsRandomizer.maxSeed}',
      );
      return;
    }
    setState(() {
      _seedError = null;
      _seed = seed;
      _generate();
    });
  }

  void _regenerate() {
    setState(() {
      _seedError = null;
      _seed = widget.newSeed();
      _seedController.text = _seed.toString();
      _generate();
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      RandomizedSettings(
        seed: _seed,
        sections: Set.of(_sections),
        storyTone: _storyController.text.trim(),
        worldRules: _worldController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nothingSelected = _sections.isEmpty;
    return AlertDialog(
      title: const Text('Randomize campaign settings'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Generates a proposal you can review and edit. Content '
                'boundaries and custom instructions are never changed, and '
                'options that touch your boundaries are skipped.',
              ),
              const SizedBox(height: StorybookSpacing.small),
              for (final section in RandomizerSection.values)
                CheckboxListTile(
                  key: Key('randomize-section-${section.name}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(section.label),
                  value: _sections.contains(section),
                  onChanged: (value) => _toggle(section, value ?? false),
                ),
              if (nothingSelected)
                const ErrorText('Choose at least one section.'),
              const SizedBox(height: StorybookSpacing.small),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const Key('randomize-seed'),
                      controller: _seedController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: 'Seed',
                        helperText: 'The same seed gives the same result.',
                        errorText: _seedError,
                      ),
                      onSubmitted: (_) => _useSeed(),
                    ),
                  ),
                  const SizedBox(width: StorybookSpacing.small),
                  TextButton(
                    onPressed: nothingSelected ? null : _useSeed,
                    child: const Text('Use seed'),
                  ),
                ],
              ),
              const SizedBox(height: StorybookSpacing.page),
              TextField(
                key: const Key('randomize-story'),
                controller: _storyController,
                enabled: !nothingSelected,
                decoration: const InputDecoration(labelText: 'Story and tone'),
                maxLines: 6,
              ),
              const SizedBox(height: StorybookSpacing.medium),
              TextField(
                key: const Key('randomize-world'),
                controller: _worldController,
                enabled: !nothingSelected,
                decoration: const InputDecoration(labelText: 'World rules'),
                maxLines: 5,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: nothingSelected ? null : _regenerate,
          child: const Text('Regenerate'),
        ),
        FilledButton(
          onPressed: nothingSelected ? null : _apply,
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
