import 'package:material_ui/material_ui.dart';

/// The setting that has the story compared with the dice (#1111), as a
/// section of the play settings sheet. [onSave] gets the choice.
class NarrationCheckPanel extends StatefulWidget {
  const NarrationCheckPanel({
    required this.current,
    required this.onSave,
    super.key,
  });

  final bool current;
  final ValueChanged<bool> onSave;

  @override
  State<NarrationCheckPanel> createState() => _NarrationCheckPanelState();
}

class _NarrationCheckPanelState extends State<NarrationCheckPanel> {
  late bool _on = widget.current;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'In a story with dice, asks the model after a reply whether it agrees '
        'with what was rolled, and warns you when it does not. The reply is '
        'not changed. It makes one extra model call on turns with a roll.',
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        key: const Key('narration-check-switch'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Check the story against the dice'),
        value: _on,
        onChanged: (value) => setState(() => _on = value),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          key: const Key('narration-check-save'),
          onPressed: () => widget.onSave(_on),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
