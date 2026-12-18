import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../services/settings/first_use_store.dart';
import '../new_dot.dart';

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
    this.firstUse,
    this.newDotId,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Key? key;

  /// How many things wait for the player here, such as suggested places
  /// (#806); a count is shown on the icon and in the label while above 0.
  final int waiting;

  /// Where this action's New dot is kept, and its id (#937). The dot shows
  /// until the action is opened once. Both null: no dot.
  final FirstUseStore? firstUse;
  final String? newDotId;

  bool get _hasDot => firstUse != null && newDotId != null;

  /// Whether the New dot is showing now.
  bool get isNew => _hasDot && firstUse!.isNew(newDotId!);

  VoidCallback? get _press {
    final press = onPressed;
    if (press == null || !_hasDot) return press;
    return () {
      unawaited(firstUse!.markOpened(newDotId!));
      press();
    };
  }

  String get _label => waiting > 0 ? '$label ($waiting waiting)' : label;

  Widget asIcon() {
    Widget glyph = Icon(icon);
    if (waiting > 0) glyph = Badge(label: Text('$waiting'), child: glyph);
    if (_hasDot) {
      final plain = glyph;
      glyph = ListenableBuilder(
        listenable: firstUse!,
        builder: (context, _) => isNew
            ? Semantics(
                label: 'New',
                child: Badge(
                  key: Key('new-dot-$newDotId'),
                  smallSize: 8,
                  child: plain,
                ),
              )
            : plain,
      );
    }
    return IconButton(
      key: key,
      onPressed: _press,
      tooltip: _label,
      icon: glyph,
    );
  }

  Widget asMenuItem() {
    final text = Text(_label);
    return MenuItemButton(
      key: key,
      onPressed: _press,
      leadingIcon: Icon(icon),
      child: _hasDot
          ? NewDot(store: firstUse!, id: newDotId!, child: text)
          : text,
    );
  }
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
        icon: _moreIcon(shown),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// The More button's icon, with a New dot while an action under it has one,
/// so the player knows to look (#937).
Widget _moreIcon(List<List<PlayAction>> groups) {
  const glyph = Icon(Icons.more_vert);
  final dotted = [
    for (final group in groups)
      for (final action in group)
        if (action.firstUse != null && action.newDotId != null) action,
  ];
  if (dotted.isEmpty) return glyph;
  return ListenableBuilder(
    listenable: Listenable.merge({for (final a in dotted) a.firstUse!}),
    builder: (context, _) => dotted.any((a) => a.isNew)
        ? Semantics(
            label: 'New',
            child: const Badge(
              key: Key('new-dot-more'),
              smallSize: 8,
              child: glyph,
            ),
          )
        : glyph,
  );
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
