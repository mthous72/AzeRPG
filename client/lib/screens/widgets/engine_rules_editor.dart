import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show EngineRules, maxDcAdjustment, minDcAdjustment;

/// The Engine rules of a D&D 5e campaign (#670): the rules the engine
/// applies to a check itself, which house rules text cannot change. Each
/// starts as the 5e rules have it. A check made under a changed rule says
/// so. Shown only for the D&D 5e play style: Story (no dice) rolls nothing.
class EngineRulesEditor extends StatelessWidget {
  const EngineRulesEditor(
      {required this.rules,
      required this.onChanged,
      this.enabled = true,
      super.key});

  final EngineRules rules;
  final ValueChanged<EngineRules> onChanged;
  final bool enabled;

  /// How the difficulty choice shows [adjustment].
  static String dcLabel(int adjustment) => switch (adjustment) {
        0 => 'As written',
        < 0 => '$adjustment (easier)',
        _ => '+$adjustment (harder)',
      };

  Widget _switch(
          {required String key,
          required String title,
          required String subtitle,
          required bool value,
          required EngineRules Function(bool on) change}) =>
      SwitchListTile(
        key: Key(key),
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(subtitle),
        value: value,
        onChanged: enabled ? (on) => onChanged(change(on)) : null,
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: 'Engine rules',
      child: Column(
        key: const Key('engine-rules'),
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Engine rules', style: theme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'The D&D 5e rules the engine applies to checks. A check made '
            'under a changed rule says so.',
            style: theme.bodySmall,
          ),
          _switch(
            key: 'engine-rule-conditions',
            title: 'Conditions give disadvantage',
            subtitle: 'Poisoned or frightened: disadvantage on ability checks.',
            value: rules.conditionDisadvantage,
            change: (on) => rules.copyWith(conditionDisadvantage: on),
          ),
          _switch(
            key: 'engine-rule-armor',
            title: 'Armor hinders Stealth',
            subtitle: 'Armor such as chain mail or plate: disadvantage on '
                'Stealth checks.',
            value: rules.armorStealthDisadvantage,
            change: (on) => rules.copyWith(armorStealthDisadvantage: on),
          ),
          _switch(
            key: 'engine-rule-exhaustion',
            title: 'Exhaustion penalty',
            subtitle: '-2 to every check for each level of exhaustion.',
            value: rules.exhaustionPenalty,
            change: (on) => rules.copyWith(exhaustionPenalty: on),
          ),
          _switch(
            key: 'engine-rule-situation',
            title: 'Advantage from the situation',
            subtitle: 'The storyteller may give a check advantage or '
                'disadvantage.',
            value: rules.situationalAdvantage,
            change: (on) => rules.copyWith(situationalAdvantage: on),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Check difficulty'),
                    Text('Added to the target number of every check.',
                        style: theme.bodySmall),
                  ],
                ),
              ),
              DropdownButton<int>(
                key: const Key('engine-rule-dc'),
                value: rules.dcAdjustment,
                items: [
                  for (var value = minDcAdjustment;
                      value <= maxDcAdjustment;
                      value++)
                    DropdownMenuItem(value: value, child: Text(dcLabel(value))),
                ],
                onChanged: enabled
                    ? (value) =>
                        onChanged(rules.copyWith(dcAdjustment: value ?? 0))
                    : null,
              ),
            ],
          ),
          if (!rules.isStandard)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: const Key('engine-rules-reset'),
                onPressed:
                    enabled ? () => onChanged(EngineRules.standard) : null,
                child: const Text('Use the 5e rules'),
              ),
            ),
        ],
      ),
    );
  }
}
