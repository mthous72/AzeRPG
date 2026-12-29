import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart'
    show ItemUse, UseGroup, UseMenu, UseOption, classPowers, isMagicUse;

const _sections = {
  UseGroup.potion: 'Potions',
  UseGroup.spell: 'Spells',
  UseGroup.feature: 'Features',
  UseGroup.magic: 'Slots',
};

/// The button beside the action field that lists what the player can use
/// (#1317). What they have run out of is listed, and cannot be picked.
class UseButton extends StatelessWidget {
  const UseButton({
    super.key,
    required this.menu,
    required this.enabled,
    required this.onPick,
  });

  final UseMenu menu;
  final bool enabled;
  final ValueChanged<ItemUse> onPick;

  Widget _item(BuildContext context, UseOption option) => MenuItemButton(
    key: Key('use-${option.name}'),
    onPressed: option.enabled ? () => onPick(ItemUse(option.name)) : null,
    trailingIcon: option.detail.isEmpty ? null : Text(option.detail),
    child: Text(option.name),
  );

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.labelMedium;
    return MenuAnchor(
      menuChildren: [
        for (final MapEntry(key: group, value: heading) in _sections.entries)
          if (menu.options.any((one) => one.group == group)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Text(heading, style: title),
            ),
            for (final option in menu.options)
              if (option.group == group) _item(context, option),
          ],
      ],
      builder: (context, controller, _) => IconButton(
        key: const Key('use-button'),
        tooltip: 'Use an item, spell or feature',
        icon: const Icon(Icons.backpack_outlined),
        onPressed: !enabled
            ? null
            : () => controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// What was picked, above the action field: who it is for, when there is
/// anyone else, and a way to take it back.
class UseTag extends StatelessWidget {
  const UseTag({
    super.key,
    required this.menu,
    required this.use,
    required this.onChanged,
  });

  final UseMenu menu;
  final ItemUse use;

  /// Called with the pick for another target, or null to take it back.
  final ValueChanged<ItemUse?> onChanged;

  @override
  Widget build(BuildContext context) {
    final target = use.target == ItemUse.self ? menu.self : use.target;
    // A class power is the player's own, with nobody to choose (#1132), and
    // so is a slot turned into points (#1376).
    final own =
        classPowers.contains(use.source.toLowerCase()) ||
        isMagicUse(use.source);
    final label = own ? use.source : '${use.source} → $target';
    return MenuAnchor(
      menuChildren: [
        for (final (value, name) in [
          (ItemUse.self, menu.self),
          for (final other in menu.others) (other, other),
        ])
          MenuItemButton(
            key: Key('use-on-$name'),
            onPressed: () => onChanged(use.on(value)),
            child: Text(name),
          ),
      ],
      builder: (context, controller, _) => InputChip(
        key: const Key('use-tag'),
        label: Text(label),
        tooltip: own || menu.others.isEmpty ? null : 'Choose who it is for',
        onPressed: own || menu.others.isEmpty
            ? null
            : () => controller.isOpen ? controller.close() : controller.open(),
        onDeleted: () => onChanged(null),
        deleteButtonTooltipMessage: 'Do not use it',
      ),
    );
  }
}
