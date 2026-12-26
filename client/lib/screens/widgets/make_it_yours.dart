// **Make it yours** (#1168), the optional reading comfort item on Get started.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/settings/advanced_features_store.dart';
import '../../services/settings/story_text_size_store.dart';
import '../../services/settings/theme_choice_store.dart';
import '../../theme/storybook_theme.dart';
import 'messages.dart';
import 'story_text_size.dart';

/// Story text size with a sample line, theme, and Simple or Advanced. Each
/// applies at once and is the setting used everywhere else.
class MakeItYours extends StatefulWidget {
  const MakeItYours({
    required this.textSize,
    required this.theme,
    required this.onThemeChanged,
    required this.advanced,
    required this.onAdvancedChanged,
    super.key,
  });

  final StoryTextSizeStore textSize;
  final ThemeChoiceStore theme;
  final ValueChanged<ThemeMode> onThemeChanged;
  final AdvancedFeaturesStore advanced;
  final ValueChanged<bool> onAdvancedChanged;

  static const sample =
      'The lantern swung on its hook as the cart rolled into the village.';

  @override
  State<MakeItYours> createState() => _MakeItYoursState();
}

class _MakeItYoursState extends State<MakeItYours>
    with AutomaticKeepAliveClientMixin {
  int _size = StoryTextSize.standard;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final size = await widget.textSize.load();
      if (mounted) setState(() => _size = size);
    } on Object catch (error) {
      debugPrint('story text size unreadable: ${error.runtimeType}');
    }
  }

  Future<void> _setSize(int size) async {
    setState(() => _size = size);
    try {
      await widget.textSize.save(size);
    } on Object catch (error) {
      debugPrint('story text size not saved: ${error.runtimeType}');
      if (mounted) {
        context.showMessage('The text size could not be saved.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: Listenable.merge([widget.theme, widget.advanced]),
      builder: (context, _) => Column(
        key: const Key('make-it-yours'),
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: StorybookSpacing.small,
        children: [
          Semantics(
            header: true,
            child: Text('Make it yours', style: text.titleMedium),
          ),
          const Text('Optional. Each can be changed later.'),
          Text('Story text size', style: text.titleSmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: StoryTextSizePanel(
              percent: _size,
              onChanged: (size) => unawaited(_setSize(size)),
            ),
          ),
          StoryTextScale(
            percent: _size,
            child: const Text(
              MakeItYours.sample,
              key: Key('make-it-yours-sample'),
            ),
          ),
          Text('Theme', style: text.titleSmall),
          RadioGroup<ThemeMode>(
            groupValue: widget.theme.mode,
            onChanged: (mode) {
              if (mode != null) widget.onThemeChanged(mode);
            },
            child: Column(
              children: [
                for (final (mode, label) in const [
                  (ThemeMode.system, 'Follow system'),
                  (ThemeMode.light, 'Storybook'),
                  (ThemeMode.dark, 'Candlelight'),
                ])
                  RadioListTile<ThemeMode>(
                    key: Key('yours-theme-${mode.name}'),
                    contentPadding: EdgeInsets.zero,
                    value: mode,
                    title: Text(label),
                  ),
              ],
            ),
          ),
          Text('Mode', style: text.titleSmall),
          RadioGroup<bool>(
            groupValue: widget.advanced.isOn,
            onChanged: (on) {
              if (on != null) widget.onAdvancedChanged(on);
            },
            child: const Column(
              children: [
                RadioListTile<bool>(
                  key: Key('yours-simple'),
                  contentPadding: EdgeInsets.zero,
                  value: false,
                  title: Text('Simple'),
                  subtitle: Text('The story and the everyday controls.'),
                ),
                RadioListTile<bool>(
                  key: Key('yours-advanced'),
                  contentPadding: EdgeInsets.zero,
                  value: true,
                  title: Text('Advanced'),
                  subtitle: Text(
                    'Adds campaign settings, rules and diagnostics.',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
