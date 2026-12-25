import 'package:material_ui/material_ui.dart';

/// The setting that has a campaign's finished turns judged (#1185), as a
/// section of the play settings sheet. [onSave] gets the choice.
class OutlineJudgePanel extends StatefulWidget {
  const OutlineJudgePanel({
    required this.current,
    required this.onSave,
    super.key,
  });

  final bool current;
  final ValueChanged<bool> onSave;

  @override
  State<OutlineJudgePanel> createState() => _OutlineJudgePanelState();
}

class _OutlineJudgePanelState extends State<OutlineJudgePanel> {
  late bool _on = widget.current;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        'After each reply, asks the model whether the current beat is done '
        'and, in a relationship story, how the feelings changed, so the '
        'story keeps up even when a reply does not say. It makes one extra '
        'model call a turn.',
      ),
      const SizedBox(height: 12),
      SwitchListTile(
        key: const Key('outline-judge-switch'),
        contentPadding: EdgeInsets.zero,
        title: const Text('Follow the story'),
        value: _on,
        onChanged: (value) => setState(() => _on = value),
      ),
      Align(
        alignment: Alignment.centerRight,
        child: FilledButton(
          key: const Key('outline-judge-save'),
          onPressed: () => widget.onSave(_on),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
