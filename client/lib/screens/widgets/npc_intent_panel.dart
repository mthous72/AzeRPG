import 'package:material_ui/material_ui.dart';

/// The setting that turns a campaign's NPC action draw on or off (#835), as
/// a section of the play settings sheet (#953). [onSave] gets the choice.
class NpcIntentPanel extends StatefulWidget {
  const NpcIntentPanel({
    required this.current,
    required this.onSave,
    super.key,
  });

  final bool current;
  final ValueChanged<bool> onSave;

  @override
  State<NpcIntentPanel> createState() => _NpcIntentPanelState();
}

class _NpcIntentPanelState extends State<NpcIntentPanel> {
  late bool _on = widget.current;

  @override
  Widget build(BuildContext context) => Column(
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
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          key: const Key('npc-actions-save'),
          onPressed: () => widget.onSave(_on),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
