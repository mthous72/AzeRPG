import 'package:material_ui/material_ui.dart';

/// The dialog that turns a campaign's NPC action draw on or off (#835).
/// Pops the new choice, or null when it is dismissed.
class NpcIntentDialog extends StatefulWidget {
  const NpcIntentDialog({required this.current, super.key});

  final bool current;

  @override
  State<NpcIntentDialog> createState() => _NpcIntentDialogState();
}

class _NpcIntentDialogState extends State<NpcIntentDialog> {
  late bool _on = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('NPC actions'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'An experiment. Before each turn the model suggests a few things '
          'each NPC might do, the engine draws one at random, and the '
          'narration writes it. Regenerate draws again. It makes one extra '
          'model call per turn, which adds a few seconds and a little cost. '
          'The draw is shown in director mode.',
        ),
        const SizedBox(height: 12),
        SwitchListTile(
          key: const Key('npc-actions-switch'),
          contentPadding: EdgeInsets.zero,
          title: const Text('Draw NPC actions'),
          value: _on,
          onChanged: (value) => setState(() => _on = value),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('npc-actions-save'),
        onPressed: () => Navigator.of(context).pop(_on),
        child: const Text('Save'),
      ),
    ],
  );
}
