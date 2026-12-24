import 'package:material_ui/material_ui.dart';

/// The setting that turns a campaign's narration variety on or off, as a
/// section of the play settings sheet. [onSave] gets the choice.
class NarrationVarietyPanel extends StatefulWidget {
  const NarrationVarietyPanel({
    required this.current,
    required this.onSave,
    super.key,
  });

  final bool current;
  final ValueChanged<bool> onSave;

  @override
  State<NarrationVarietyPanel> createState() => _NarrationVarietyPanelState();
}

class _NarrationVarietyPanelState extends State<NarrationVarietyPanel> {
  late bool _on = widget.current;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Helps the story sound less like itself. When a story opens, the '
        'model suggests a few different openings and the engine draws one, '
        'which makes one extra model call. After that the engine watches for '
        'phrases, gestures and endings the last replies repeated, and asks '
        'the model to do without them, with no extra call.',
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        key: const Key('narration-variety-switch'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Vary the narration'),
        value: _on,
        onChanged: (value) => setState(() => _on = value),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          key: const Key('narration-variety-save'),
          onPressed: () => widget.onSave(_on),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
