import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart' show ItemUse;
import 'play_banners.dart';

/// What the player can do when their character has died (#1126): undo the
/// last turn, have someone who can revive them, or carry on without them.
class DeathNote extends StatelessWidget {
  const DeathNote({
    super.key,
    required this.name,
    required this.revivals,
    required this.busy,
    required this.onUndo,
    required this.onRevive,
    required this.onCarryOn,
    this.onPlayAs,
  });

  final String name;
  final List<ItemUse> revivals;
  final bool busy;

  /// Null when there is no turn to undo.
  final VoidCallback? onUndo;

  /// Null while nothing can be sent.
  final ValueChanged<ItemUse>? onRevive;
  final VoidCallback onCarryOn;

  /// Null when nobody with them can take over, or nothing can be changed
  /// (#1330).
  final VoidCallback? onPlayAs;

  @override
  Widget build(BuildContext context) => PlayNote(
    icon: Icons.heart_broken_outlined,
    content: Text(
      '$name has died.'
      '${revivals.isEmpty ? ' Nobody with you can bring them back.' : ''}',
    ),
    actions: [
      if (onUndo != null)
        TextButton(
          key: const Key('death-undo'),
          onPressed: busy ? null : onUndo,
          child: const Text('Undo last turn'),
        ),
      for (final revival in revivals)
        TextButton(
          key: Key('death-revive-${revival.by}-${revival.source}'),
          onPressed: busy || onRevive == null ? null : () => onRevive!(revival),
          child: Text('${revival.by}: ${revival.source}'),
        ),
      if (onPlayAs != null)
        TextButton(
          key: const Key('death-play-as'),
          onPressed: busy ? null : onPlayAs,
          child: const Text('Play as someone else'),
        ),
      TextButton(
        key: const Key('death-carry-on'),
        onPressed: onCarryOn,
        child: const Text('Carry on without them'),
      ),
    ],
  );
}
