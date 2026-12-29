import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart';
import '../services/characters/character_sheet_builder.dart';
import '../theme/storybook_theme.dart';

String _title(String key) =>
    key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}';

/// The feats taken in place of an Ability Score Improvement, and the button
/// that takes one (#1136).
class FeatPicker extends StatelessWidget {
  const FeatPicker({super.key, required this.builder, required this.rules});

  final CharacterSheetBuilder builder;
  final SrdRules rules;

  @override
  Widget build(BuildContext context) {
    final choices = builder.featChoices;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, one) in builder.feats.indexed) ..._feat(i, one),
        if (choices.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
            child: PopupMenuButton<String>(
              key: const Key('add-feat'),
              tooltip: 'Take a feat in place of two points',
              onSelected: builder.addFeat,
              itemBuilder: (context) => [
                for (final key in choices)
                  PopupMenuItem(value: key, child: Text(featName(key, rules))),
              ],
              child: const Padding(
                padding: EdgeInsets.all(StorybookSpacing.small),
                child: Text('Take a feat instead'),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _feat(int index, SheetFeat one) => [
    Row(
      children: [
        Expanded(child: Text('Feat: ${featName(one.feat, rules)}')),
        IconButton(
          key: Key('remove-feat-$index'),
          tooltip: 'Remove this feat',
          icon: const Icon(Icons.close),
          onPressed: () => builder.removeFeat(index),
        ),
      ],
    ),
    if (featAbilities(one.feat).isNotEmpty)
      Wrap(
        spacing: StorybookSpacing.small,
        children: [
          for (final ability in featAbilities(one.feat))
            ChoiceChip(
              key: Key('feat-$index-$ability'),
              label: Text('${_title(ability)} +1'),
              selected: one.ability == ability,
              onSelected: (_) => builder.setFeatAbility(index, ability),
            ),
        ],
      ),
    if (one.feat == skilledFeat)
      Wrap(
        spacing: StorybookSpacing.small,
        children: [
          for (final skill in rules.skills)
            FilterChip(
              key: Key('feat-$index-${skill.key}'),
              label: Text(skill.name),
              selected: one.skills.contains(skill.key),
              onSelected:
                  one.skills.contains(skill.key) ||
                      (one.skills.length + one.tools.length <
                              skilledSkillCount &&
                          !builder.sheet.allSkills.contains(skill.key))
                  ? (_) => builder.toggleFeatSkill(index, skill.key)
                  : null,
            ),
          for (final tool in builder.rules.items)
            if (tool.category == 'tools')
              FilterChip(
                key: Key('feat-$index-${tool.key}'),
                label: Text(tool.name),
                selected: one.tools.contains(tool.key),
                onSelected:
                    one.tools.contains(tool.key) ||
                        one.skills.length + one.tools.length < skilledSkillCount
                    ? (_) => builder.toggleFeatTool(index, tool.key)
                    : null,
              ),
        ],
      ),
  ];
}

/// The Fighting Styles the classes give (#1348).
class StylePicker extends StatelessWidget {
  const StylePicker({super.key, required this.builder, required this.rules});

  final CharacterSheetBuilder builder;
  final SrdRules rules;

  @override
  Widget build(BuildContext context) {
    final chosen = builder.fightingStyles;
    final most = fightingStyleAllowance(builder.sheet);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Fighting Style: ${chosen.length} of $most chosen.'),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            for (final key in pickableStyles)
              FilterChip(
                key: Key('style-$key'),
                label: Text(featName(key, rules)),
                selected: chosen.contains(key),
                onSelected: chosen.contains(key) || chosen.length < most
                    ? (_) => builder.toggleStyle(key)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// The weapons whose mastery property is used (#1348). Only the properties
/// the engine rolls are offered.
class MasteryPicker extends StatelessWidget {
  const MasteryPicker({super.key, required this.builder});

  final CharacterSheetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final chosen = builder.masteries;
    final most = weaponMasteryAllowance(builder.sheet);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Weapon Mastery: ${chosen.length} of $most chosen.'),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            for (final MapEntry(:key, :value) in weaponMasteries.entries)
              FilterChip(
                key: Key('mastery-$key'),
                label: Text(
                  '${_title(key.replaceAll('-', ' '))} (${_title(value)})',
                ),
                selected: chosen.contains(key),
                onSelected: chosen.contains(key) || chosen.length < most
                    ? (_) => builder.toggleMastery(key)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

/// Magic Initiate's list, ability and spells (#1364).
class InitiatePicker extends StatelessWidget {
  const InitiatePicker({super.key, required this.builder});

  final CharacterSheetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final now = builder.initiate!;
    final fixed = backgroundInitiateList(builder.sheet, builder.rules) != null;
    final spells = builder.rules.spellsFor(now.list, maxLevel: 1);
    Widget chips(List<Widget> children) =>
        Wrap(spacing: StorybookSpacing.small, children: children);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Magic Initiate: ${_title(now.list)} spells.'),
        if (!fixed)
          chips([
            for (final list in initiateLists)
              ChoiceChip(
                key: Key('initiate-list-$list'),
                label: Text(_title(list)),
                selected: now.list == list,
                onSelected: (_) => builder.setInitiate(list: list),
              ),
          ]),
        chips([
          for (final ability in initiateAbilities)
            ChoiceChip(
              key: Key('initiate-ability-$ability'),
              label: Text('Cast with ${_title(ability)}'),
              selected: now.ability == ability,
              onSelected: (_) => builder.setInitiate(ability: ability),
            ),
        ]),
        Text('Cantrips: ${now.cantrips.length} of 2 chosen.'),
        chips([
          for (final spell in spells)
            if (spell.level == 0)
              FilterChip(
                key: Key('initiate-cantrip-${spell.key}'),
                label: Text(spell.name),
                selected: now.cantrips.contains(spell.key),
                onSelected:
                    now.cantrips.contains(spell.key) || now.cantrips.length < 2
                    ? (_) => builder.setInitiate(cantrip: spell.key)
                    : null,
              ),
        ]),
        const Text('Level 1 spell, cast free once a day:'),
        chips([
          for (final spell in spells)
            if (spell.level == 1)
              ChoiceChip(
                key: Key('initiate-spell-${spell.key}'),
                label: Text(spell.name),
                selected: now.spell == spell.key,
                onSelected: (_) => builder.setInitiate(spell: spell.key),
              ),
        ]),
      ],
    );
  }
}
