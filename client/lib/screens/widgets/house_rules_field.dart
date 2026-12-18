import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show EngineRules, cleanHouseRules, estimateTokens, maxHouseRulesLength;
import 'engine_rules_editor.dart';

/// The House rules box (#670): the player's own rules for a campaign,
/// which replace the play style's rules wherever they conflict. Shows
/// about how many tokens they add to every prompt, counted as the engine
/// counts (#589), and stops at [maxHouseRulesLength] characters.
class HouseRulesField extends StatelessWidget {
  const HouseRulesField({
    required this.controller,
    this.enabled = true,
    this.clearable = false,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;

  /// Shows a Clear button that empties the box (#719).
  final bool clearable;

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
          hintText:
              'One rule a line, such as: '
              'Never ask for a roll in social scenes.',
          helperText:
              'They replace the play style\'s rules where they '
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
      if (clearable)
        TextButton(
          key: const Key('house-rules-clear'),
          onPressed: enabled ? controller.clear : null,
          child: const Text('Clear'),
        ),
    ],
  );
}

/// What the House rules section saves: the house rules text, and the
/// engine rules, null for a campaign that has none to change.
typedef HouseRulesChoice = ({String text, EngineRules? engineRules});

/// A campaign's house rules during play, and with [engineRules], a D&D 5e
/// campaign's engine rules too (#670), as a section of the play settings
/// sheet (#953). [onSave] gets a [HouseRulesChoice].
class HouseRulesPanel extends StatefulWidget {
  const HouseRulesPanel({
    required this.current,
    required this.onSave,
    this.engineRules,
    super.key,
  });

  final String current;
  final ValueChanged<HouseRulesChoice> onSave;

  /// The campaign's engine rules, or null to show none, as for a Story (no
  /// dice) campaign.
  final EngineRules? engineRules;

  @override
  State<HouseRulesPanel> createState() => _HouseRulesPanelState();
}

class _HouseRulesPanelState extends State<HouseRulesPanel> {
  late final _rules = TextEditingController(text: widget.current);
  late EngineRules? _engineRules = widget.engineRules;

  @override
  void dispose() {
    _rules.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      HouseRulesField(controller: _rules),
      if (_engineRules case final rules?) ...[
        const SizedBox(height: 12),
        EngineRulesEditor(
          rules: rules,
          onChanged: (rules) => setState(() => _engineRules = rules),
        ),
      ],
      const SizedBox(height: 12),
      const Text(
        'Applies from the next turn. Undo puts back the '
        'rules a turn was played under.',
      ),
      Align(
        alignment: Alignment.centerRight,
        child: TextButton(
          key: const Key('house-rules-save'),
          onPressed: () => widget.onSave((
            text: cleanHouseRules(_rules.text),
            engineRules: _engineRules,
          )),
          child: const Text('Save'),
        ),
      ),
    ],
  );
}
