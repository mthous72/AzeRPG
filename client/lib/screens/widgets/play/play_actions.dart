import 'package:material_ui/material_ui.dart';

/// A play-screen action, shown as an icon or as an item in the More menu
/// (#424). The label is the icon's tooltip and the item's text, so it
/// reads the same either way.
class PlayAction {
  const PlayAction(
    this.label,
    this.icon,
    this.onPressed, {
    this.key,
    this.waiting = 0,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Key? key;

  /// How many things wait for the player here, such as suggested places
  /// (#806); a count is shown on the icon and in the label while above 0.
  final int waiting;

  String get _label => waiting > 0 ? '$label ($waiting waiting)' : label;

  Widget asIcon() => IconButton(
    key: key,
    onPressed: onPressed,
    tooltip: _label,
    icon: waiting > 0
        ? Badge(label: Text('$waiting'), child: Icon(icon))
        : Icon(icon),
  );

  Widget asMenuItem() => MenuItemButton(
    key: key,
    onPressed: onPressed,
    leadingIcon: Icon(icon),
    child: Text(_label),
  );
}

/// The play actions that do not fit a narrow app bar, behind one "More
/// actions" button (#424). [groups] are separated by dividers; empty ones
/// are left out. The button stays enabled while a turn plays, so the
/// player can see what exists; the items follow their own busy rule.
class MoreActions extends StatelessWidget {
  const MoreActions({super.key, required this.groups});

  final List<List<PlayAction>> groups;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final group in groups)
        if (group.isNotEmpty) group,
    ];
    return MenuAnchor(
      menuChildren: [
        for (final (index, group) in shown.indexed) ...[
          if (index > 0) const Divider(),
          for (final action in group) action.asMenuItem(),
        ],
      ],
      builder: (context, controller, _) => IconButton(
        key: const Key('play-more'),
        tooltip: 'More actions',
        icon: const Icon(Icons.more_vert),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Rows above or below the story, at most [maxHeight] tall, scrolling on
/// their own when they are taller (#424): phone sizes and large text. As
/// the open book's footer.
class CappedRows extends StatelessWidget {
  const CappedRows({
    super.key,
    required this.maxHeight,
    required this.children,
  });

  final double maxHeight;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        primary: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: children),
      ),
    );
  }
}
