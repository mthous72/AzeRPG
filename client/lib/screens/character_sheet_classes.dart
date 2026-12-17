import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show SheetStats, SrdClass, SrdRules, maxSheetLevel;
import '../services/characters/character_sheet_builder.dart';
import '../theme/storybook_theme.dart';

/// The multiclass parts of the fifth edition sheet builder (#873, ADR-021):
/// the rows of the classes after the first, **Add a class**, the level-up
/// class choice and the derived multiclass numbers. The page lays them out
/// in the same left and right pages as the rest of the builder.

String _title(String key) =>
    key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}';

String _signed(int value) => value >= 0 ? '+$value' : '$value';

String _plural(int n, String one) => n == 1 ? '$n $one' : '$n ${one}s';

/// What the class [cls] adds when it is taken after the first, in words:
/// its skill picks and proficiencies (ADR-021 point 4).
String addsText(SrdClass cls, SrdRules rules) {
  final gain = cls.multiclass.proficiencies;
  final skills = gain.skillChoices;
  String skillName(String key) => rules.skill(key)?.name ?? _title(key);
  final parts = [
    if (skills.count > 0)
      'Choose ${_plural(skills.count, 'skill')} from '
          '${skills.from.isEmpty ? 'any' : skills.from.map(skillName).join(', ')}',
    if (gain.armor.isNotEmpty) 'armor: ${gain.armor.join(', ')}',
    if (gain.weapons.isNotEmpty) 'weapons: ${gain.weapons.join(', ')}',
    if (gain.tools.isNotEmpty) 'tools: ${gain.tools.join(', ')}',
    for (final choice in gain.toolChoices)
      'your choice of ${_plural(choice.count, choice.kind)}',
  ];
  return parts.isEmpty
      ? '${cls.name} adds no proficiencies.'
      : '${cls.name} adds: ${parts.join('; ')}.';
}

Widget _levelDropdown({
  required String key,
  required String label,
  required int value,
  required int max,
  required ValueChanged<int> onChanged,
}) => DropdownButton<int>(
  key: Key(key),
  value: value,
  hint: Text(label),
  items: [
    for (var n = 1; n <= max; n++)
      DropdownMenuItem(value: n, child: Text('$n')),
  ],
  onChanged: (chosen) {
    if (chosen != null) onChanged(chosen);
  },
);

/// The total level against the most a character has.
class TotalLevelText extends StatelessWidget {
  const TotalLevelText(this.builder, {super.key});
  final CharacterSheetBuilder builder;

  @override
  Widget build(BuildContext context) => Text(
    'Total level: ${builder.level} of $maxSheetLevel',
    key: const Key('total-level'),
  );
}

/// The rows of the classes after the starting class: level, subclass, what
/// the class adds, and a button to take it off the sheet.
class LaterClassRows extends StatelessWidget {
  const LaterClassRows({required this.builder, required this.rules, super.key});

  final CharacterSheetBuilder builder;
  final SrdRules rules;

  @override
  Widget build(BuildContext context) {
    final entries = builder.classEntries.skip(1).toList();
    final total = builder.level;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in entries)
          if (rules.classNamed(entry.classKey) case final cls?)
            Padding(
              padding: const EdgeInsets.only(top: StorybookSpacing.small),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            cls.name,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                      ),
                      Semantics(
                        label: '${cls.name} level',
                        child: _levelDropdown(
                          key: 'class-level-${cls.key}',
                          label: '${cls.name} level',
                          value: entry.level,
                          max: maxSheetLevel - (total - entry.level),
                          onChanged: (n) => builder.setClassLevel(cls.key, n),
                        ),
                      ),
                      IconButton(
                        key: Key('remove-class-${cls.key}'),
                        tooltip: 'Remove ${cls.name}',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => builder.removeClass(cls.key),
                      ),
                    ],
                  ),
                  Text(
                    entry.level >= 3
                        ? 'Subclass: ${cls.subclass.name}'
                        : 'Subclass at level 3: ${cls.subclass.name}',
                  ),
                  Text(
                    'Hit die: d${cls.hitDie}.',
                    key: Key('class-hit-die-${cls.key}'),
                  ),
                  Text(addsText(cls, rules), key: Key('class-adds-${cls.key}')),
                ],
              ),
            ),
      ],
    );
  }
}

/// The **Add a class** button. In a level-up it reads as taking the level
/// in another class instead, and picks that class for the level.
class AddClassButton extends StatelessWidget {
  const AddClassButton({required this.builder, required this.rules, super.key});

  final CharacterSheetBuilder builder;
  final SrdRules rules;

  Future<void> _choose(BuildContext context) async {
    final levelUp = builder.levelUpTarget != null;
    final key = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          levelUp ? 'Take this level in another class' : 'Add a class',
        ),
        children: [
          for (final cls in rules.classes)
            Builder(
              builder: (context) {
                final availability = levelUp
                    ? builder.levelUpAvailability(cls.key)
                    : builder.classAvailability(cls.key);
                final held = builder.classEntries.any(
                  (e) => e.classKey == cls.key,
                );
                return ListTile(
                  key: Key('add-class-option-${cls.key}'),
                  enabled: availability.canTake && !(held && !levelUp),
                  title: Text(cls.name),
                  subtitle: availability.reason == null
                      ? null
                      : Text(
                          availability.canTake
                              ? '${_title(availability.reason!)} '
                                    '(this campaign ignores prerequisites)'
                              : _title(availability.reason!),
                        ),
                  onTap: availability.canTake && !(held && !levelUp)
                      ? () => Navigator.of(context).pop(cls.key)
                      : null,
                );
              },
            ),
        ],
      ),
    );
    if (key != null) builder.addClass(key);
  }

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: TextButton.icon(
      key: const Key('add-class'),
      icon: const Icon(Icons.add),
      onPressed: builder.level >= maxSheetLevel && builder.levelUpTarget == null
          ? null
          : () => _choose(context),
      label: Text(
        builder.levelUpTarget != null
            ? 'Take this level in another class'
            : 'Add a class',
      ),
    ),
  );
}

/// During a level-up: which class gets the new level.
class LevelUpClassChooser extends StatelessWidget {
  const LevelUpClassChooser({
    required this.builder,
    required this.rules,
    super.key,
  });

  final CharacterSheetBuilder builder;
  final SrdRules rules;

  @override
  Widget build(BuildContext context) {
    final target = builder.levelUpTarget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Level ${builder.level}: which class gets the new level?',
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          runSpacing: StorybookSpacing.small,
          children: [
            for (final entry in builder.classEntries)
              ChoiceChip(
                key: Key('level-up-${entry.classKey}'),
                label: Text(_chipLabel(entry, entry.classKey == target)),
                selected: entry.classKey == target,
                onSelected: (_) => builder.raiseLevelIn(entry.classKey),
              ),
          ],
        ),
      ],
    );
  }

  String _chipLabel(ClassEntry entry, bool isTarget) {
    final name = rules.classNamed(entry.classKey)?.name ?? entry.classKey;
    if (!isTarget) return '$name (level ${entry.level})';
    return entry.level == 1 && builder.levelUpAddsClass
        ? '$name (new, level 1)'
        : '$name (level ${entry.level - 1} to ${entry.level})';
  }
}

/// The derived multiclass numbers for the review page: the classes, the
/// pooled and Pact Magic slots and each casting class's spell numbers.
List<Widget> multiclassReview(
  SheetStats stats,
  SrdRules rules,
  CharacterSheetBuilder builder,
) {
  String name(String key) => rules.classNamed(key)?.name ?? _title(key);
  String slots(List<int> counts) => [
    for (var i = 0; i < counts.length; i++)
      if (counts[i] > 0) 'level ${i + 1}: ${counts[i]}',
  ].join(', ');
  final pooled = slots(stats.spellSlots);
  final pact = slots(stats.pactSlots);
  return [
    Semantics(
      header: true,
      child: const Padding(
        padding: EdgeInsets.only(top: StorybookSpacing.small),
        child: Text('Classes'),
      ),
    ),
    Text(
      [
        for (final e in builder.classEntries)
          '${name(e.classKey)} ${e.level}'
              '${e.subclass == null ? '' : ' (${_title(e.subclass!)})'}',
      ].join(', '),
      key: const Key('review-classes'),
    ),
    Text(
      'Total level ${builder.level} of $maxSheetLevel. '
      'Hit dice ${stats.hitDice}.',
    ),
    if (stats.casterLevel > 0)
      Text(
        'Multiclass Spellcaster level ${stats.casterLevel}.',
        key: const Key('review-caster-level'),
      ),
    if (pooled.isNotEmpty)
      Text('Spell slots (pooled): $pooled', key: const Key('review-pooled')),
    if (pact.isNotEmpty)
      Text('Pact Magic slots: $pact', key: const Key('review-pact')),
    for (final c in stats.casting)
      Text(
        '${name(c.classKey)}: spell save DC ${c.saveDc}, '
        'spell attack ${_signed(c.attackBonus)}.',
        key: Key('review-casting-${c.classKey}'),
      ),
  ];
}
