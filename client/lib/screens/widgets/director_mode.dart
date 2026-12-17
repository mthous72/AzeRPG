import 'package:material_ui/material_ui.dart';

/// The switch that turns a campaign's director mode on and off, with what
/// turning it on reveals on this screen.
class DirectorModeSwitch extends StatelessWidget {
  const DirectorModeSwitch({
    required this.value,
    required this.onChanged,
    required this.reveals,
    super.key,
  });

  final bool value;

  /// Null while the switch may not be used.
  final ValueChanged<bool>? onChanged;

  /// What this screen shows when director mode is on, such as "this
  /// outline's director notes".
  final String reveals;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    // Not a list tile: the screens' own rows are the only tiles.
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Director mode',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                'Shows $reveals. These are spoilers: they are written '
                "for the story's director, not for the player. "
                'Applies to this campaign on this device.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Switch(
          key: const Key('director-mode'),
          value: value,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

/// Text from a campaign's director-only layer, marked so it cannot be
/// taken for something the player's character knows.
class DirectorOnly extends StatelessWidget {
  const DirectorOnly(this.text, {super.key});

  /// Put before every director-only text.
  static const label = 'Director only';

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.visibility_off_outlined,
            size: 16,
            color: theme.colorScheme.tertiary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '$label: $text',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.tertiary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
