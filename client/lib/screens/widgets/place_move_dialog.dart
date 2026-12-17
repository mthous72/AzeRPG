// Moves a place on the map without dragging it (#353): four arrows, each a
// step across the map, and a way back to the automatic layout.
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show Location;

/// How far an arrow moves a place, in map units: two places apart.
const placeMoveStep = 2.0;

/// What the move dialog gives back: how far to move the place east and
/// south in map units, or [unpin] to return it to the automatic layout.
class PlaceMoveResult {
  const PlaceMoveResult.by(this.dx, this.dy) : unpin = false;
  const PlaceMoveResult.unpin() : dx = 0, dy = 0, unpin = true;

  final double dx;
  final double dy;
  final bool unpin;
}

/// Moves [place] one step north, east, south or west, or, when it is
/// pinned, gives it back to the automatic layout. Pops a
/// [PlaceMoveResult], or null on Cancel.
class PlaceMoveDialog extends StatelessWidget {
  const PlaceMoveDialog({required this.place, super.key});

  final Location place;

  @override
  Widget build(BuildContext context) {
    void move(double dx, double dy) =>
        Navigator.of(context).pop(PlaceMoveResult.by(dx, dy));
    Widget arrow(String name, IconData icon, double dx, double dy) =>
        IconButton.filledTonal(
          key: Key('place-move-$name'),
          tooltip: 'Move $name',
          onPressed: () => move(dx * placeMoveStep, dy * placeMoveStep),
          icon: Icon(icon),
        );
    return AlertDialog(
      title: Text('Move ${place.name}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Each press moves the place one step on the map. '
            'The map keeps it there.',
          ),
          const SizedBox(height: 16),
          arrow('north', Icons.arrow_upward, 0, -1),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              arrow('west', Icons.arrow_back, -1, 0),
              const SizedBox(width: 48),
              arrow('east', Icons.arrow_forward, 1, 0),
            ],
          ),
          arrow('south', Icons.arrow_downward, 0, 1),
          if (place.pinned) ...[
            const SizedBox(height: 16),
            TextButton(
              key: const Key('place-unpin'),
              onPressed: () =>
                  Navigator.of(context).pop(const PlaceMoveResult.unpin()),
              child: const Text('Return to the automatic layout'),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
