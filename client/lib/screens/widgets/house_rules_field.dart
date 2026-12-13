import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show cleanHouseRules, estimateTokens, maxHouseRulesLength;

/// The House rules box (#670): the player's own rules for a campaign,
/// which replace the play style's rules wherever they conflict. Shows
/// about how many tokens they add to every prompt, counted as the engine
/// counts (#589), and stops at [maxHouseRulesLength] characters.
class HouseRulesField extends StatelessWidget {
  const HouseRulesField(
      {required this.controller, this.enabled = true, super.key});

  final TextEditingController controller;
  final bool enabled;

  /// What the field says about [text]: empty, or about how many tokens.
  static String sizeText(String text) {
    final rules = cleanHouseRules(text);
    return rules.isEmpty
        ? 'None: the play style is played as written.'
        : 'About ${estimateTokens(rules)} tokens added to every turn.';
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('house-rules'),
            controller: controller,
            enabled: enabled,
            minLines: 2,
            maxLines: 6,
            maxLength: maxHouseRulesLength,
            decoration: const InputDecoration(
              labelText: 'House rules',
              hintText: 'One rule a line, such as: '
                  'Never ask for a roll in social scenes.',
              helperText: 'They replace the play style\'s rules where they '
                  'conflict. Content limits always apply.',
              helperMaxLines: 2,
            ),
          ),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Text(
              sizeText(controller.text),
              key: const Key('house-rules-size'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      );
}

/// Changes a campaign's house rules during play. Pops the rules typed, or
/// null when cancelled.
class HouseRulesDialog extends StatefulWidget {
  const HouseRulesDialog({required this.current, super.key});

  final String current;

  @override
  State<HouseRulesDialog> createState() => _HouseRulesDialogState();
}

class _HouseRulesDialogState extends State<HouseRulesDialog> {
  late final _rules = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _rules.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('House rules'),
        // Scrolls on a phone or at large text (#424), as Content limits does.
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                HouseRulesField(controller: _rules),
                const SizedBox(height: 12),
                const Text('Applies from the next turn. Undo puts back the '
                    'house rules a turn was played under.'),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('house-rules-save'),
              onPressed: () =>
                  Navigator.of(context).pop(cleanHouseRules(_rules.text)),
              child: const Text('Save')),
        ],
      );
}
