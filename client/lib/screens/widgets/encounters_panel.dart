import 'package:material_ui/material_ui.dart';

/// The setting that turns a campaign's random encounters on or off, as a
/// section of the play settings sheet. [onSave] gets the choice.
class EncountersPanel extends StatefulWidget {
  const EncountersPanel({
    required this.current,
    required this.onSave,
    super.key,
  });

  final bool current;
  final ValueChanged<bool> onSave;

  @override
  State<EncountersPanel> createState() => _EncountersPanelState();
}

class _EncountersPanelState extends State<EncountersPanel> {
  late bool _on = widget.current;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'Before each reply a short extra request asks the model where the '
        'characters are and how near trouble is. The engine rolls on that for '
        'something unexpected: a creature, foes, a hazard, a stranger or a '
        'discovery. The more dangerous the scene, the likelier it is. '
        'Nothing is rolled in safe places and intimate moments. The score '
        'and the roll are shown in director mode.',
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        key: const Key('encounters-switch'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Random encounters'),
        value: _on,
        onChanged: (value) => setState(() => _on = value),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          key: const Key('encounters-save'),
          onPressed: () => widget.onSave(_on),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
