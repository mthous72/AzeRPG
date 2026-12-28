import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart' show Foe;
import '../../../services/campaigns/campaign_characters_service.dart';
import '../../../services/campaigns/play_sheet.dart';
import '../../../services/turns/device_turn_engine.dart' show DeviceTurnEngine;
import '../../../theme/storybook_theme.dart';

/// The status lines [battle]'s panel repeats, as the play screen gets them
/// (see `DeviceTurnEngine.status`), so they are not shown twice.
Set<String> battleStatusLines(Battle battle) => {
  for (final character in battle.characters.characters)
    if (character.story ?? character.cardState case final state?)
      DeviceTurnEngine.statusLine(character.name, state),
  for (final foe in battle.foes) '${foe.name}: ${foe.status}',
};

/// Opens the battle panel as a bottom sheet, where there is no room for it
/// beside the story. It follows [battle], and closes when the fight ends.
Future<void> showBattleSheet(
  BuildContext context,
  ValueListenable<Battle?> battle,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _BattleSheet(battle: battle),
);

class _BattleSheet extends StatefulWidget {
  const _BattleSheet({required this.battle});

  final ValueListenable<Battle?> battle;

  @override
  State<_BattleSheet> createState() => _BattleSheetState();
}

class _BattleSheetState extends State<_BattleSheet> {
  /// The last battle shown, kept on screen while the sheet closes.
  late Battle? _shown = widget.battle.value;

  @override
  void initState() {
    super.initState();
    widget.battle.addListener(_changed);
  }

  @override
  void dispose() {
    widget.battle.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    if (widget.battle.value case final battle?) {
      setState(() => _shown = battle);
      return;
    }
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    final navigator = Navigator.of(context);
    route.isCurrent ? navigator.pop() : navigator.removeRoute(route);
  }

  @override
  Widget build(BuildContext context) => switch (_shown) {
    final battle? => BattlePanel(
      battle: battle,
      onClose: () => Navigator.of(context).pop(),
    ),
    null => const SizedBox.shrink(),
  };
}

/// Opens the battle panel on a window with no room to dock it. Shown only
/// during a fight.
class BattleButton extends StatelessWidget {
  const BattleButton({
    required this.battle,
    required this.onPressed,
    super.key,
  });

  final Battle battle;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final up = battle.standing;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: StorybookSpacing.medium,
        vertical: 4,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton.icon(
          key: const Key('open-battle'),
          onPressed: onPressed,
          icon: const Icon(Icons.shield_outlined),
          label: Text('Battle: $up ${up == 1 ? 'foe' : 'foes'} standing'),
        ),
      ),
    );
  }
}

/// Everyone in the fight and what they have left (#1089): the characters'
/// hit points, spell slots, conditions and held bonuses, as the Characters
/// view gives them, and each foe's hit points and conditions. Read-only.
///
/// Of a foe it shows no more than that: its armor class, its attack and the
/// listed creature behind it stay with the engine.
class BattlePanel extends StatelessWidget {
  const BattlePanel({required this.battle, this.onClose, super.key});

  final Battle battle;

  /// Closes the panel; null leaves the button out, as when it is docked.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('battle-panel'),
      primary: false,
      padding: const EdgeInsets.fromLTRB(
        StorybookSpacing.page,
        0,
        StorybookSpacing.page,
        StorybookSpacing.page,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text('Battle', style: textTheme.titleLarge),
                ),
              ),
              if (onClose != null)
                IconButton(
                  key: const Key('close-battle'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
            ],
          ),
          if (battle.order case final order?)
            Text(order, key: const Key('battle-order')),
          const _Heading('Characters'),
          for (final character in battle.characters.characters)
            ?_characterRow(character),
          const _Heading('Foes'),
          for (final foe in battle.foes) _foeRow(foe),
        ],
      ),
    );
  }

  /// [character]'s row, or null for an NPC with nothing recorded to show.
  static Widget? _characterRow(PlayCharacter character) {
    final hitPoints = hitPointsOf(character);
    final slots = spellSlotsOf(character);
    final pact = pactSlotsOf(character);
    final conditions = conditionsOf(character);
    final lines = [
      ?deathSavesOf(character),
      if (slots.isNotEmpty) 'Spell slots: ${slots.join(', ')}',
      if (pact.isNotEmpty) 'Pact Magic slots: ${pact.join(', ')}',
      if (conditions.isNotEmpty) conditions.join(', '),
      ...heldBonusesOf(character),
      ...concentrationOf(character),
    ];
    if (character.role != PlayCharacterRole.player &&
        hitPoints == null &&
        lines.isEmpty) {
      return null;
    }
    return _Fighter(
      key: Key('battle-character-${character.id}'),
      name: character.name.isEmpty ? 'Unnamed' : character.name,
      state: hitPoints == null
          ? 'No hit points recorded'
          : '${hitPointsText(hitPoints, temporary: character.story?.temporaryHitPoints ?? 0)} hit points',
      share: switch (hitPoints) {
        (:final current, :final maximum?) when maximum > 0 => current / maximum,
        _ => null,
      },
      lines: lines,
    );
  }

  static Widget _foeRow(Foe foe) => _Fighter(
    key: Key('battle-foe-${foe.name}'),
    name: foe.name,
    state: foe.hitPoints == 0
        ? 'Dead'
        : foe.left
        ? switch (foe.broke) {
            Foe.fled => 'Fled',
            Foe.surrendered => 'Surrendered',
            _ => 'Left the fight',
          }
        : '${foe.hitPoints}/${foe.maximum} hit points',
    share: foe.standing ? foe.hitPoints / foe.maximum : null,
    out: !foe.standing,
    lines: [
      if (foe.standing && foe.conditions.isNotEmpty) foe.conditions.join(', '),
    ],
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: StorybookSpacing.medium),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

/// One creature's row: its name, its hit points in words and as a bar, and
/// [lines] under them. Everything wraps, for large text, and a screen
/// reader reads the row as one.
class _Fighter extends StatelessWidget {
  const _Fighter({
    required this.name,
    required this.state,
    required this.lines,
    this.share,
    this.out = false,
    super.key,
  });

  final String name;
  final String state;

  /// The share of its hit points left, or null for no bar.
  final double? share;

  /// Whether it is out of the fight.
  final bool out;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final small = theme.textTheme.bodySmall;
    final faded = out ? colors.onSurfaceVariant : null;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: StorybookSpacing.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: StorybookSpacing.medium,
              children: [
                Text(
                  name,
                  style: theme.textTheme.titleSmall?.copyWith(color: faded),
                ),
                Text(
                  state,
                  style: theme.textTheme.bodyMedium?.copyWith(color: faded),
                ),
              ],
            ),
            if (share case final share?)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: share.clamp(0, 1).toDouble(),
                    color: share <= 0.25 ? colors.error : colors.primary,
                    backgroundColor: colors.surfaceContainerHighest,
                  ),
                ),
              ),
            for (final line in lines) Text(line, style: small),
          ],
        ),
      ),
    );
  }
}
