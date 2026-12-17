// The first screen: Simple or Advanced (#789, ADR-013), before the home
// screen and before Connect a provider.
import 'package:material_ui/material_ui.dart';

import '../theme/closed_books.dart';
import '../theme/storybook_theme.dart';

/// The two modes, each with its one-line description.
const startupModeChoices = [
  (
    advanced: false,
    title: 'Simple',
    description:
        'Import your cards and play. AzeRPG handles memory, places '
        'and settings for you.',
  ),
  (
    advanced: true,
    title: 'Advanced',
    description:
        'Every option: campaign types, outlines, the map, models and '
        'campaign settings.',
  ),
];

/// Asks which mode to open in. The last mode used is selected, so one tap
/// on Continue goes on. [onChosen] gets the mode and whether to make it the
/// default (then the screen is not shown again).
class StartupModePage extends StatefulWidget {
  const StartupModePage({
    required this.advanced,
    required this.onChosen,
    super.key,
  });

  /// The mode used last, selected at first.
  final bool advanced;

  final void Function({required bool advanced, required bool makeDefault})
  onChosen;

  @override
  State<StartupModePage> createState() => _StartupModePageState();
}

class _StartupModePageState extends State<StartupModePage> {
  late bool _advanced = widget.advanced;
  bool _makeDefault = false;

  void _continue() =>
      widget.onChosen(advanced: _advanced, makeDefault: _makeDefault);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ClosedBooks(
      title: 'AzeRPG',
      menu: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              'How do you want to play?',
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: StorybookSpacing.small),
          Semantics(
            container: true,
            label: 'Mode',
            child: Column(
              children: [
                for (final choice in startupModeChoices)
                  _ModeTile(
                    key: Key('startup-${choice.title.toLowerCase()}'),
                    title: choice.title,
                    description: choice.description,
                    selected: _advanced == choice.advanced,
                    onTap: () => setState(() => _advanced = choice.advanced),
                  ),
              ],
            ),
          ),
          CheckboxListTile(
            key: const Key('startup-default'),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: _makeDefault,
            onChanged: (on) => setState(() => _makeDefault = on ?? false),
            title: const Text('Use this mode by default'),
            subtitle: const Text(
              'Change it later under Tools › Start-up '
              'mode.',
            ),
          ),
          const SizedBox(height: StorybookSpacing.small),
          FilledButton(
            key: const Key('startup-continue'),
            autofocus: true,
            style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
            onPressed: _continue,
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}

/// One mode: a radio-like card the player taps, also by keyboard.
class _ModeTile extends StatelessWidget {
  const _ModeTile({
    required this.title,
    required this.description,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String title, description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        button: true,
        label: '$title. $description',
        onTap: onTap,
        excludeSemantics: true,
        child: Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: ListTile(
            minVerticalPadding: StorybookSpacing.small,
            leading: Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: selected ? scheme.primary : null,
            ),
            title: Text(title),
            subtitle: Text(description),
            onTap: onTap,
          ),
        ),
      ),
    );
  }
}
