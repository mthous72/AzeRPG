import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show
        AbilityMethod,
        CharacterSheet,
        fightingStyleAllowance,
        weaponMasteryAllowance,
        EngineRules,
        MechanicalState,
        SheetStats,
        moneyText,
        SrdEquipmentOption,
        SrdRules,
        SrdSpecies,
        abilityKeys,
        abilityModifier,
        finalScores,
        keepHighestThree,
        maxSheetLevel,
        standardArray;
import '../services/characters/card_sheet_hints.dart';
import '../services/characters/character_sheet_builder.dart';
import '../services/characters/whole_sheet.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_sheet_classes.dart';
import 'character_sheet_feats.dart';
import 'character_sheet_level_up.dart';
import 'widgets/discard_changes_dialog.dart';
import 'widgets/messages.dart';

/// Builds a fifth edition character sheet from the SRD 5.2.1 rules (#406):
/// the choices on the left page, the sheet they give on the right. Returns
/// the [CharacterSheet] with **Use this sheet**, or null on Cancel.
///
/// Only names and numbers are shown: the bundled data has no spell or
/// feature text.
class CharacterSheetBuilderPage extends StatefulWidget {
  const CharacterSheetBuilderPage({
    required this.rules,
    this.initial,
    this.existing,
    this.seed,
    this.raiseLevel = false,
    this.engineRules = EngineRules.standard,
    this.cardHints,
    this.card,
    this.sheetSuggester,
    super.key,
  });

  final SrdRules rules;

  /// The sheet to change, or null for a new one.
  final CharacterSheet? initial;

  /// The card's mechanics, which seed a new sheet.
  final MechanicalState? existing;

  /// The 4d6 seed; time-based when null. Tests pass their own.
  final int Function()? seed;

  /// Opens with [initial]'s level raised by one, for a level-up (#572). The
  /// sheet counts as changed, so leaving asks before it is dropped.
  final bool raiseLevel;

  /// The campaign's rule switches: whether multiclass prerequisites apply
  /// (#873).
  final EngineRules engineRules;

  /// What the card's fields say about the sheet: its classes (more than one
  /// for a multiclass character), species and background. Put on a
  /// new sheet as it opens; ignored with an [initial] sheet.
  final CardSheetHints? cardHints;

  /// The card's JSON, and a model to suggest a class split, species and
  /// background from its prose. Both null hides **Suggest from the
  /// card**.
  final Map<String, dynamic>? card;
  final CardSheetSuggester? sheetSuggester;

  @override
  State<CharacterSheetBuilderPage> createState() =>
      _CharacterSheetBuilderPageState();
}

String _signed(int value) => value >= 0 ? '+$value' : '$value';

String _title(String key) =>
    key.isEmpty ? key : '${key[0].toUpperCase()}${key.substring(1)}';

const _abilityShort = {
  'strength': 'STR',
  'dexterity': 'DEX',
  'constitution': 'CON',
  'intelligence': 'INT',
  'wisdom': 'WIS',
  'charisma': 'CHA',
};

class _Heading extends StatelessWidget {
  const _Heading(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: StorybookSpacing.page,
      bottom: StorybookSpacing.small,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _CharacterSheetBuilderPageState extends State<CharacterSheetBuilderPage> {
  late final CharacterSheetBuilder _builder = _open();

  CharacterSheetBuilder _open() {
    final builder = CharacterSheetBuilder(
      rules: widget.rules,
      initial: widget.initial,
      existing: widget.existing,
      seed: widget.seed,
      engineRules: widget.engineRules,
    );
    if (widget.raiseLevel && widget.initial != null) builder.startLevelUp();
    final hints = widget.cardHints;
    if (widget.initial == null && hints != null && !hints.isEmpty) {
      _import = builder.importCardHints(hints);
    }
    return builder;
  }

  /// What was put on the sheet from the card, and what could not be.
  CardSheetImport? _import;
  bool _suggesting = false;
  String? _suggestError;

  /// Whether the whole sheet can be filled in: a new sheet only, so choices
  /// already made are not replaced.
  bool get _canFill => widget.initial == null;

  /// Fills every choice on the sheet: from what a model reads in the card,
  /// when there is one to ask, else from the card's labels and words.
  Future<void> _fill() async {
    if (_suggesting) return;
    final suggester = widget.sheetSuggester;
    final card = widget.card;
    setState(() {
      _suggesting = true;
      _suggestError = null;
    });
    var hints = const CardSheetHints();
    String? failure;
    if (suggester != null && card != null) {
      try {
        hints = await suggester.suggest(card, _rules);
      } catch (error) {
        failure = describeFailure(
          'The model could not be asked, so the sheet was filled without it',
          error,
        );
      }
    }
    if (!mounted) return;
    setState(() {
      _suggesting = false;
      _suggestError = failure;
      _import = fillWholeSheet(
        _builder,
        card: widget.card,
        cardHints: widget.cardHints,
        model: hints,
      );
    });
  }

  /// What the card gave the sheet, the notes on what it did not, and the
  /// button that fills in every choice.
  List<Widget> _cardSection() {
    final result = _import;
    if (result == null && !_canFill) return const [];
    return [
      const _Heading('From the card'),
      if (result != null && result.applied.isNotEmpty)
        Text(
          key: const Key('card-import-applied'),
          'Set from the card: ${result.applied.join(', ')}.',
        ),
      if (result != null)
        for (final note in result.notes)
          Text(key: const Key('card-import-note'), note),
      if (_canFill) ...[
        const SizedBox(height: StorybookSpacing.small),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton(
            key: const Key('suggest-from-card'),
            onPressed: _suggesting ? null : _fill,
            child: Text(
              _suggesting ? 'Reading the card…' : 'Fill in the whole sheet',
            ),
          ),
        ),
        if (_suggestError != null) ErrorText(_suggestError!),
      ],
    ];
  }

  final _spellFilter = TextEditingController();
  final _newItem = TextEditingController();

  SrdRules get _rules => widget.rules;

  @override
  void dispose() {
    _builder.dispose();
    _spellFilter.dispose();
    _newItem.dispose();
    super.dispose();
  }

  Widget _labelled(String label, Widget control) => Padding(
    padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        control,
      ],
    ),
  );

  Widget _dropdown<T>({
    required String key,
    required T value,
    required List<(T, String)> items,
    required ValueChanged<T> onChanged,
  }) => DropdownButton<T>(
    key: Key(key),
    value: value,
    items: [
      for (final (v, label) in items)
        DropdownMenuItem(value: v, child: Text(label)),
    ],
    onChanged: (chosen) {
      if (chosen != null) onChanged(chosen);
    },
  );

  // --- Choices ---------------------------------------------------------------

  List<Widget> _classSection(CharacterSheet sheet) {
    final cls = _rules.classNamed(sheet.classKey)!;
    final first = _builder.classEntries.first;
    final others = sheet.level - first.level;
    final held = {for (final e in _builder.classEntries.skip(1)) e.classKey};
    return [
      const _Heading('Class and level'),
      if (_builder.levelUpTarget != null)
        LevelUpClassChooser(builder: _builder, rules: _rules),
      if (_builder.levelUpTarget != null) LevelUpPanel(builder: _builder),
      _labelled(
        _builder.isMulticlass ? 'Starting class' : 'Class',
        _dropdown(
          key: 'sheet-class',
          value: sheet.classKey,
          items: [
            for (final c in _rules.classes)
              if (!held.contains(c.key)) (c.key, c.name),
          ],
          onChanged: _builder.setClass,
        ),
      ),
      _labelled(
        'Level',
        _dropdown(
          key: 'sheet-level',
          value: first.level,
          items: [for (var n = 1; n <= maxSheetLevel - others; n++) (n, '$n')],
          onChanged: _builder.setLevel,
        ),
      ),
      Text(
        first.level >= 3
            ? 'Subclass: ${cls.subclass.name}'
            : 'Subclass at level 3: ${cls.subclass.name}',
      ),
      Text(
        'Hit die: d${cls.hitDie}. Saving throws: '
        '${cls.savingThrows.map(_title).join(', ')}.',
      ),
      if (_builder.isMulticlass) ...[
        LaterClassRows(builder: _builder, rules: _rules),
        const SizedBox(height: StorybookSpacing.small),
        TotalLevelText(_builder),
      ],
      AddClassButton(builder: _builder, rules: _rules),
    ];
  }

  List<Widget> _speciesSection(CharacterSheet sheet) {
    final species = _rules.speciesNamed(sheet.species)!;
    return [
      const _Heading('Species'),
      _labelled(
        'Species',
        _dropdown(
          key: 'sheet-species',
          value: sheet.species,
          items: [for (final s in _rules.species) (s.key, s.name)],
          onChanged: _builder.setSpecies,
        ),
      ),
      TextFormField(
        key: const Key('sheet-species-detail'),
        initialValue: sheet.speciesDetail,
        maxLength: 100,
        decoration: const InputDecoration(
          labelText: 'Lineage or ancestry',
          helperText: 'Recorded as text; it does not change the numbers.',
        ),
        onChanged: _builder.setSpeciesDetail,
      ),
      Text('Size: ${species.size}. Speed: ${species.speed} feet.'),
      Text('Traits: ${species.traits.join(', ')}.'),
      ..._speciesBonusSection(species),
    ];
  }

  /// The species' ability score increases (an SRD 5.1 species), and the
  /// picks its choice asks for, as chips.
  List<Widget> _speciesBonusSection(SrdSpecies species) {
    final fixed = species.abilityBonuses;
    final choice = species.abilityChoice;
    if (fixed.isEmpty && choice == null) return const [];
    final picked = _builder.speciesChoices;
    final applied = _builder.speciesBonuses;
    return [
      const SizedBox(height: StorybookSpacing.small),
      Text(
        key: const Key('species-bonuses'),
        'Ability bonuses: ${[for (final e in applied.entries) '+${e.value} ${_title(e.key)}'].join(', ')}'
        '${applied.isEmpty ? 'none yet' : ''}.',
      ),
      if (choice != null) ...[
        Text(
          'Choose ${choice.count} more for +${choice.amount} each '
          '(${picked.length} of ${choice.count}).',
        ),
        Wrap(
          spacing: StorybookSpacing.small,
          children: [
            for (final a in abilityKeys)
              if (!choice.exclude.contains(a) && !fixed.containsKey(a))
                FilterChip(
                  key: Key('species-choice-$a'),
                  label: Text(_abilityShort[a]!),
                  selected: picked.contains(a),
                  onSelected: (on) => _builder.setSpeciesChoices([
                    for (final p in picked)
                      if (p != a) p,
                    if (on) a,
                  ]),
                ),
          ],
        ),
      ],
    ];
  }

  List<Widget> _backgroundSection(CharacterSheet sheet) {
    final background = _rules.backgroundNamed(sheet.background)!;
    final options = background.abilityOptions;
    final bonuses = sheet.backgroundBonuses;
    final threeOnes = bonuses.values.where((v) => v == 1).length == 3;
    final plus2 = bonuses.entries.where((e) => e.value == 2).firstOrNull?.key;
    final plus1 = bonuses.entries.where((e) => e.value == 1).firstOrNull?.key;
    void setPair(String two, String one) =>
        _builder.setBackgroundBonuses(two == one ? {two: 2} : {two: 2, one: 1});
    return [
      const _Heading('Background'),
      _labelled(
        'Background',
        _dropdown(
          key: 'sheet-background',
          value: sheet.background,
          items: [for (final b in _rules.backgrounds) (b.key, b.name)],
          onChanged: _builder.setBackground,
        ),
      ),
      Text('Ability bonuses go to ${options.map(_title).join(', ')}.'),
      const SizedBox(height: StorybookSpacing.small),
      SegmentedButton<String>(
        key: const Key('bonus-pattern'),
        segments: const [
          ButtonSegment(value: 'pair', label: Text('+2 and +1')),
          ButtonSegment(value: 'three', label: Text('+1 to all three')),
        ],
        selected: {threeOnes ? 'three' : 'pair'},
        emptySelectionAllowed: false,
        onSelectionChanged: (chosen) {
          if (chosen.single == 'three') {
            _builder.setBackgroundBonuses({for (final a in options) a: 1});
          } else {
            setPair(options[0], options[1]);
          }
        },
      ),
      if (!threeOnes) ...[
        _labelled(
          '+2 to',
          _dropdown<String?>(
            key: 'bonus-plus2',
            value: plus2,
            items: [(null, 'Choose'), for (final a in options) (a, _title(a))],
            onChanged: (a) {
              if (a == null) return;
              setPair(
                a,
                plus1 == a || plus1 == null
                    ? options.firstWhere((o) => o != a)
                    : plus1,
              );
            },
          ),
        ),
        _labelled(
          '+1 to',
          _dropdown<String?>(
            key: 'bonus-plus1',
            value: plus1,
            items: [(null, 'Choose'), for (final a in options) (a, _title(a))],
            onChanged: (a) {
              if (a == null) return;
              setPair(
                plus2 == a || plus2 == null
                    ? options.firstWhere((o) => o != a)
                    : plus2,
                a,
              );
            },
          ),
        ),
      ],
      Text(
        'Origin feat: ${background.feat}. Skills: '
        '${background.skills.map((k) => _rules.skill(k)?.name ?? k).join(', ')}. '
        'Tool: ${background.tool}.',
      ),
    ];
  }

  Widget _scoreControl(CharacterSheet sheet, String ability) {
    final base = sheet.baseScores[ability]!;
    switch (sheet.abilityMethod) {
      case AbilityMethod.standardArray:
      case AbilityMethod.rolled:
        final pool = sheet.abilityMethod == AbilityMethod.rolled
            ? [for (final a in abilityKeys) sheet.baseScores[a]!]
            : standardArray;
        return _dropdown<int>(
          key: 'score-$ability',
          value: base,
          items: [
            for (final v in {...pool}.toList()..sort((a, b) => b - a))
              (v, '$v'),
          ],
          onChanged: (v) => _builder.assignScore(ability, v),
        );
      case AbilityMethod.pointBuy:
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: Key('minus-$ability'),
              tooltip: 'Lower ${_title(ability)}',
              icon: const Icon(Icons.remove),
              onPressed: base > 8
                  ? () => _builder.setPointBuyScore(ability, base - 1)
                  : null,
            ),
            Text('$base'),
            IconButton(
              key: Key('plus-$ability'),
              tooltip: 'Raise ${_title(ability)}',
              icon: const Icon(Icons.add),
              onPressed: base < 15
                  ? () => _builder.setPointBuyScore(ability, base + 1)
                  : null,
            ),
          ],
        );
      default:
        return SizedBox(
          width: 72,
          child: TextFormField(
            key: Key('manual-$ability'),
            initialValue: '$base',
            keyboardType: TextInputType.number,
            onChanged: (text) {
              final value = int.tryParse(text.trim());
              if (value != null) _builder.setManualScore(ability, value);
            },
          ),
        );
    }
  }

  List<Widget> _abilitySection(CharacterSheet sheet) {
    final scores = finalScores(sheet);
    final asiPoints =
        _builder.improvementPointsLeft +
        sheet.improvements.values.fold(0, (a, b) => a + b);
    return [
      const _Heading('Ability scores'),
      SegmentedButton<String>(
        key: const Key('ability-method'),
        segments: const [
          ButtonSegment(
            value: AbilityMethod.standardArray,
            label: Text('Standard array'),
          ),
          ButtonSegment(
            value: AbilityMethod.pointBuy,
            label: Text('Point buy'),
          ),
          ButtonSegment(value: AbilityMethod.rolled, label: Text('Roll 4d6')),
          ButtonSegment(value: AbilityMethod.manual, label: Text('Type in')),
        ],
        selected: {sheet.abilityMethod},
        onSelectionChanged: (chosen) => _builder.setMethod(chosen.single),
      ),
      const SizedBox(height: StorybookSpacing.small),
      if (sheet.abilityMethod == AbilityMethod.pointBuy)
        Text(
          '${_builder.pointsLeft} points left.',
          key: const Key('points-left'),
        ),
      if (sheet.abilityMethod == AbilityMethod.rolled)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('reroll'),
            onPressed: _builder.reroll,
            child: const Text('Roll again'),
          ),
        ),
      for (final (i, ability) in abilityKeys.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_title(ability)),
                    if (sheet.abilityMethod == AbilityMethod.rolled &&
                        i < sheet.rolledSets.length)
                      Text(
                        _rolled(sheet.rolledSets[i]),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ],
                ),
              ),
              _scoreControl(sheet, ability),
              SizedBox(
                width: 96,
                child: Text(
                  '${scores[ability]} (${_signed(abilityModifier(scores[ability]!))})',
                  key: Key('final-$ability'),
                  textAlign: TextAlign.end,
                ),
              ),
            ],
          ),
        ),
      if (fightingStyleAllowance(sheet) > 0)
        StylePicker(builder: _builder, rules: _builder.rules),
      if (weaponMasteryAllowance(sheet) > 0) MasteryPicker(builder: _builder),
      if (_builder.initiate != null) InitiatePicker(builder: _builder),
      if (asiPoints > 0 || _builder.feats.isNotEmpty) ...[
        Text(
          'Ability Score Improvements: '
          '${_builder.improvementPointsLeft} of $asiPoints points left.',
        ),
        for (final ability in abilityKeys)
          _labelled(
            '${_title(ability)} improvement',
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  key: Key('asi-minus-$ability'),
                  tooltip: 'Remove a point',
                  icon: const Icon(Icons.remove),
                  onPressed: (sheet.improvements[ability] ?? 0) > 0
                      ? () => _builder.setImprovement(
                          ability,
                          sheet.improvements[ability]! - 1,
                        )
                      : null,
                ),
                Text('${sheet.improvements[ability] ?? 0}'),
                IconButton(
                  key: Key('asi-plus-$ability'),
                  tooltip: 'Add a point',
                  icon: const Icon(Icons.add),
                  onPressed: _builder.improvementPointsLeft > 0
                      ? () => _builder.setImprovement(
                          ability,
                          (sheet.improvements[ability] ?? 0) + 1,
                        )
                      : null,
                ),
              ],
            ),
          ),
        FeatPicker(builder: _builder, rules: _rules),
      ],
    ];
  }

  static String _rolled(List<int> dice) {
    final sorted = [...dice]..sort();
    return 'Rolled ${dice.join(', ')}: dropped ${sorted.first}, '
        'kept ${keepHighestThree(dice)}';
  }

  List<Widget> _skillSection(CharacterSheet sheet) {
    final background = _rules.backgroundNamed(sheet.background)!;
    final chosen = _builder.classSkills;
    return [
      const _Heading('Skills'),
      for (final later in _builder.laterClasses) Text(addsText(later, _rules)),
      Text(
        'Choose ${_builder.skillChoiceTotal} '
        '(${_builder.skillChoicesLeft} left). '
        '${background.name} gives '
        '${background.skills.map((k) => _rules.skill(k)?.name ?? k).join(' and ')}.',
      ),
      for (final skill in _rules.skills)
        if (background.skills.contains(skill.key) ||
            _builder.isClassSkill(skill.key))
          CheckboxListTile(
            key: Key('skill-${skill.key}'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text('${skill.name} (${_abilityShort[skill.ability]})'),
            value:
                background.skills.contains(skill.key) ||
                chosen.contains(skill.key),
            onChanged:
                background.skills.contains(skill.key) ||
                    skill.key == _builder.speciesSkill ||
                    (!chosen.contains(skill.key) &&
                        _builder.skillChoicesLeft <= 0)
                ? null
                : (_) => _builder.toggleSkill(skill.key),
          ),
      if (_builder.hasSpeciesSkill)
        _labelled(
          sheet.species == 'elf' ? 'Keen Senses skill' : 'Skillful (any skill)',
          _dropdown<String?>(
            key: 'species-skill',
            value: _builder.speciesSkill,
            items: [
              (null, 'Choose'),
              for (final k in _builder.speciesSkillOptions)
                if (!chosen.contains(k) && !background.skills.contains(k))
                  (k, _rules.skill(k)?.name ?? k),
              if (_builder.speciesSkill case final s?
                  when chosen.contains(s) || background.skills.contains(s))
                (s, _rules.skill(s)?.name ?? s),
            ],
            onChanged: (k) => sheet.species == 'elf'
                ? _builder.setKeenSenses(k)
                : _builder.setSkillfulSkill(k),
          ),
        ),
    ];
  }

  String _optionText(SrdEquipmentOption option) => [
    for (final i in option.items)
      i.quantity > 1 ? '${i.name} (x${i.quantity})' : i.name,
    if (option.gold > 0) '${option.gold} GP',
  ].join(', ');

  Widget _options(
    String prefix,
    List<SrdEquipmentOption> options,
    String? chosen,
    ValueChanged<String> onChosen,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final option in options)
        Padding(
          padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ChoiceChip(
                key: Key('$prefix-${option.label}'),
                label: Text(option.label),
                selected: chosen == option.label,
                onSelected: (_) => onChosen(option.label),
              ),
              const SizedBox(width: StorybookSpacing.small),
              Expanded(child: Text(_optionText(option))),
            ],
          ),
        ),
    ],
  );

  List<Widget> _equipmentSection(CharacterSheet sheet) {
    final cls = _rules.classNamed(sheet.classKey)!;
    final background = _rules.backgroundNamed(sheet.background)!;
    final items = sheet.equipment;
    return [
      const _Heading('Equipment'),
      Text('${cls.name} starting equipment'),
      _options(
        'class-equipment',
        cls.startingEquipment,
        sheet.classEquipment,
        _builder.chooseClassEquipment,
      ),
      Text('${background.name} equipment'),
      _options(
        'background-equipment',
        background.equipment,
        sheet.backgroundEquipment,
        _builder.chooseBackgroundEquipment,
      ),
      Row(
        children: [
          Text('Money: ${sheet.purse == 0 ? 'none' : moneyText(sheet.purse)}'),
          IconButton(
            key: const Key('edit-money'),
            tooltip: 'Edit money',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _editMoney(sheet),
          ),
        ],
      ),
      for (final (i, item) in items.indexed)
        ListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(
            item.quantity > 1 ? '${item.name} (x${item.quantity})' : item.name,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.equipped ? 'Equipped' : 'Carried'),
              Switch(
                key: Key('equip-$i'),
                value: item.equipped,
                onChanged: (_) => _builder.toggleEquipped(i),
              ),
              IconButton(
                key: Key('remove-item-$i'),
                tooltip: 'Remove ${item.name}',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _builder.removeItem(i),
              ),
            ],
          ),
        ),
      Row(
        children: [
          Expanded(
            child: Autocomplete<String>(
              optionsBuilder: (value) {
                final text = value.text.trim().toLowerCase();
                if (text.isEmpty) return const [];
                return [
                  for (final item in _rules.items)
                    if (item.name.toLowerCase().contains(text)) item.name,
                ].take(20);
              },
              fieldViewBuilder: (context, controller, focus, onSubmit) =>
                  TextField(
                    key: const Key('add-item-field'),
                    controller: controller,
                    focusNode: focus,
                    decoration: const InputDecoration(
                      labelText: 'Add item',
                      helperText: 'An SRD item, or any name.',
                    ),
                    onChanged: (text) => _newItem.text = text,
                    onSubmitted: (text) {
                      _builder.addItem(text);
                      controller.clear();
                      _newItem.clear();
                    },
                  ),
              onSelected: (name) => _newItem.text = name,
            ),
          ),
          TextButton(
            key: const Key('add-item'),
            onPressed: () {
              _builder.addItem(_newItem.text);
              _newItem.clear();
            },
            child: const Text('Add'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _spellSection(CharacterSheet sheet) {
    if (_builder.casters.isEmpty) return const [];
    final filter = _spellFilter.text.trim().toLowerCase();
    return [
      const _Heading('Spells', key: Key('spells-section')),
      Text(
        'Cantrips: ${_builder.cantripsLeft} of ${_builder.cantripLimit} left. '
        'Prepared spells: ${_builder.preparedLeft} of '
        '${_builder.preparedLimit} left. '
        'Highest spell level: ${_builder.highestSpellLevel}.',
      ),
      TextField(
        key: const Key('spell-filter'),
        controller: _spellFilter,
        decoration: const InputDecoration(labelText: 'Filter spells by name'),
        onChanged: (_) => setState(() {}),
      ),
      for (var level = 0; level <= 9; level++)
        if (_builder.availableSpells(level) case final spells
            when spells.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: Text(
              level == 0 ? 'Cantrips' : 'Level $level',
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final spell in spells)
            if (filter.isEmpty || spell.name.toLowerCase().contains(filter))
              CheckboxListTile(
                key: Key('spell-${spell.key}'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(spell.name),
                subtitle: Text(
                  '${level == 0 ? 'Cantrip' : 'Level $level'}, ${_title(spell.school)}',
                ),
                value: _builder.hasSpell(spell.key),
                onChanged: (_) => _builder.toggleSpell(spell.key),
              ),
        ],
    ];
  }

  Future<void> _editMoney(CharacterSheet sheet) async {
    final result = await showDialog<(int, int, int)>(
      context: context,
      builder: (context) => _MoneyDialog(purse: sheet.purse),
    );
    if (result == null || !mounted) return;
    _builder.setMoney(gold: result.$1, silver: result.$2, copper: result.$3);
  }

  // --- Review ----------------------------------------------------------------

  Future<void> _override(String stat, String label, int value) async {
    final derived = _builder.stats?.derived[stat];
    if (derived == null) return;
    final result = await showDialog<(int?, String)>(
      context: context,
      builder: (context) =>
          _OverrideDialog(label: label, value: value, derived: derived),
    );
    if (result == null || !mounted) return;
    _builder.override(stat, result.$1, reason: result.$2);
  }

  Widget _stat(
    CharacterSheet sheet,
    String stat,
    String label,
    int value, {
    bool signed = false,
  }) {
    final overridden = sheet.overrides.containsKey(stat);
    final derived = _builder.stats?.derived[stat];
    final shown = signed ? _signed(value) : '$value';
    return Row(
      children: [
        Expanded(
          child: Text(
            overridden
                ? '$label: $shown (overridden; derived '
                      '${signed && derived != null ? _signed(derived) : derived})'
                : '$label: $shown',
            key: Key('review-$stat'),
          ),
        ),
        IconButton(
          key: Key('override-$stat'),
          tooltip: 'Override',
          icon: const Icon(Icons.edit_outlined, size: 18),
          onPressed: () => _override(stat, label, value),
        ),
      ],
    );
  }

  List<Widget> _review(CharacterSheet sheet, SheetStats? stats) {
    final problems = _builder.problems;
    if (stats == null) {
      return [
        const _Heading('Character sheet review'),
        const Text('The sheet cannot be worked out yet.'),
      ];
    }
    final slots = [
      for (var i = 0; i < stats.spellSlots.length; i++)
        if (stats.spellSlots[i] > 0) 'level ${i + 1}: ${stats.spellSlots[i]}',
    ];
    final multi = sheet.isMulticlass;
    return [
      const _Heading('Character sheet review'),
      if (multi) ...multiclassReview(stats, _rules, _builder),
      Text(
        'Proficiency bonus ${_signed(stats.proficiencyBonus)}. '
        'Initiative ${_signed(stats.initiative)}. '
        'Hit dice ${stats.hitDice}.',
      ),
      if (stats.bardicInspiration case final bard?)
        Text(
          'Bardic Inspiration: d${bard.die}, ${bard.uses} '
          '${bard.uses == 1 ? 'use' : 'uses'}.',
          key: const Key('review-bardic-inspiration'),
        ),
      _stat(sheet, 'armor_class', 'Armor class', stats.armorClass),
      _stat(
        sheet,
        'hit_points_maximum',
        'Maximum hit points',
        stats.hitPointsMaximum,
      ),
      _stat(sheet, 'speed', 'Speed', stats.speed),
      if (stats.spellSaveDc case final dc? when !sheet.isMulticlass)
        _stat(sheet, 'spell_save_dc', 'Spell save DC', dc),
      if (stats.spellAttackBonus case final attack? when !sheet.isMulticlass)
        _stat(
          sheet,
          'spell_attack_bonus',
          'Spell attack bonus',
          attack,
          signed: true,
        ),
      const _Heading('Saving throws'),
      for (final a in abilityKeys)
        _stat(
          sheet,
          'saving_throws.$a',
          '${_title(a)}${sheet.savingThrowProficiencies.contains(a) ? ' (proficient)' : ''}',
          stats.savingThrows[a]!,
          signed: true,
        ),
      const _Heading('Skills'),
      for (final skill in _rules.skills)
        _stat(
          sheet,
          'skills.${skill.key}',
          '${skill.name}${sheet.allSkills.contains(skill.key) ? ' (proficient)' : ''}',
          stats.skills[skill.key]!,
          signed: true,
        ),
      if (slots.isNotEmpty && !multi) ...[
        const _Heading('Spell slots'),
        Text(slots.join(', ')),
      ],
      const _Heading('Features'),
      for (final f in stats.levelFeatures)
        Text(
          multi
              ? '${_rules.classNamed(f.classKey)?.name ?? f.classKey} '
                    'level ${f.level}: ${f.name}'
              : 'Level ${f.level}: ${f.name}',
        ),
      for (final f in stats.features) Text(f),
      const _Heading('Proficiencies'),
      Text(
        stats.proficiencies.isEmpty ? 'None.' : stats.proficiencies.join('; '),
      ),
      const _Heading('Inventory'),
      Text(stats.inventory.isEmpty ? 'Nothing.' : stats.inventory.join(', ')),
      if (problems.isNotEmpty || _builder.unspent.isNotEmpty) ...[
        const _Heading('Still to do'),
        for (final choice in _builder.unspent)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(choice),
          ),
        for (final problem in problems)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: ErrorText(problem),
          ),
      ],
    ];
  }

  /// Asks before leaving a changed sheet (#537); Discard leaves.
  /// `Navigator.pop` is not stopped by the PopScope, so Discard and Use
  /// this sheet leave at once.
  Future<void> _confirmLeave() async {
    if (await confirmDiscardChanges(context, 'this character sheet') &&
        mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _builder,
    builder: (context, _) {
      final sheet = _builder.sheet;
      return PopScope(
        canPop: !_builder.isDirty,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) unawaited(_confirmLeave());
        },
        child: OpenBook.pages(
          title: 'Character sheet',
          left: [
            const Text(
              'Build a fifth edition character from the SRD 5.2.1 '
              'rules. The sheet on the facing page follows your choices.',
            ),
            ..._cardSection(),
            ..._classSection(sheet),
            ..._speciesSection(sheet),
            ..._backgroundSection(sheet),
            ..._abilitySection(sheet),
            ..._skillSection(sheet),
            ..._equipmentSection(sheet),
            ..._spellSection(sheet),
            const SizedBox(height: StorybookSpacing.large),
          ],
          right: _review(sheet, _builder.stats),
          footer: Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            children: [
              FilledButton(
                key: const Key('use-sheet'),
                // A level-up is not done with choices left (#1136).
                onPressed:
                    _builder.isComplete &&
                        (!widget.raiseLevel || _builder.unspent.isEmpty)
                    ? () =>
                          Navigator.of(context)
                              .pop(CharacterSheet.validate(sheet.json))
                    : null,
                child: const Text('Use this sheet'),
              ),
              // Through the PopScope, so a changed sheet asks (#537).
              TextButton(
                key: const Key('cancel-sheet'),
                onPressed: () => Navigator.of(context).maybePop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// Asks for an override's value and reason. Returns (null, reason) to use
/// the derived value, (value, reason) to override, or null on Cancel.
/// Gold, silver and copper, typed by the player.
class _MoneyDialog extends StatefulWidget {
  const _MoneyDialog({required this.purse});

  /// The money now, in copper pieces.
  final int purse;

  @override
  State<_MoneyDialog> createState() => _MoneyDialogState();
}

class _MoneyDialogState extends State<_MoneyDialog> {
  late final _gold = TextEditingController(text: '${widget.purse ~/ 100}');
  late final _silver = TextEditingController(
    text: '${widget.purse % 100 ~/ 10}',
  );
  late final _copper = TextEditingController(text: '${widget.purse % 10}');

  @override
  void dispose() {
    _gold.dispose();
    _silver.dispose();
    _copper.dispose();
    super.dispose();
  }

  Widget _field(String key, String label, TextEditingController controller) =>
      TextField(
        key: Key(key),
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(9),
        ],
        decoration: InputDecoration(labelText: label),
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Money'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _field('money-gold', 'Gold (GP)', _gold),
        _field('money-silver', 'Silver (SP)', _silver),
        _field('money-copper', 'Copper (CP)', _copper),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('money-save'),
        onPressed: () => Navigator.of(context).pop((
          int.tryParse(_gold.text) ?? 0,
          int.tryParse(_silver.text) ?? 0,
          int.tryParse(_copper.text) ?? 0,
        )),
        child: const Text('Save'),
      ),
    ],
  );
}

class _OverrideDialog extends StatefulWidget {
  const _OverrideDialog({
    required this.label,
    required this.value,
    required this.derived,
  });
  final String label;
  final int value;
  final int derived;

  @override
  State<_OverrideDialog> createState() => _OverrideDialogState();
}

class _OverrideDialogState extends State<_OverrideDialog> {
  late final _value = TextEditingController(text: '${widget.value}');
  final _reason = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _value.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Override ${widget.label.toLowerCase()}'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('The sheet gives ${widget.derived}.'),
        TextField(
          key: const Key('override-value'),
          controller: _value,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Value', errorText: _error),
        ),
        TextField(
          key: const Key('override-reason'),
          controller: _reason,
          maxLength: 2000,
          decoration: const InputDecoration(labelText: 'Reason (optional)'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      TextButton(
        key: const Key('override-derived'),
        onPressed: () => Navigator.of(context).pop((null, _reason.text.trim())),
        child: const Text('Use derived value'),
      ),
      FilledButton(
        key: const Key('override-save'),
        onPressed: () {
          final value = int.tryParse(_value.text.trim());
          if (value == null) {
            setState(() => _error = 'Enter a whole number.');
            return;
          }
          Navigator.of(context).pop((value, _reason.text.trim()));
        },
        child: const Text('Save override'),
      ),
    ],
  );
}
