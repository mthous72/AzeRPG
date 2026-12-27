import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show SceneMember;

/// Says Explicit mode is on and, while characters have no age, that it waits
/// for them (#1049), with a button to add each one.
class ExplicitModeOnNotice extends StatelessWidget {
  const ExplicitModeOnNotice({
    required this.missingAges,
    this.onAddAge,
    this.offersAddAge = false,
    super.key,
  });

  /// The characters with no age.
  final List<SceneMember> missingAges;

  /// Opens one of [missingAges] to add their age; null disables the buttons.
  final ValueChanged<SceneMember>? onAddAge;

  /// Whether the buttons are shown at all.
  final bool offersAddAge;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Explicit mode is on', key: Key('content-limits-explicit-on')),
      if (missingAges.isNotEmpty) ...[
        const SizedBox(height: 8),
        const Text(
          'Explicit mode starts once every character has an age. Add one '
          'for:',
          key: Key('content-limits-missing-ages'),
        ),
        for (final member in missingAges)
          Row(
            children: [
              Expanded(child: Text(member.name)),
              if (offersAddAge)
                TextButton(
                  key: Key('content-limits-add-age-${member.id}'),
                  onPressed: switch (onAddAge) {
                    final add? => () => add(member),
                    null => null,
                  },
                  child: const Text('Add age'),
                ),
            ],
          ),
      ],
    ],
  );
}
