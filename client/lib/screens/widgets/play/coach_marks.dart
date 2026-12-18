// First-use coach marks on the play screen (#937, step 3 of #934): four
// short steps that point at the composer, Recap, Characters and More, shown
// once, with Skip. Every control is a button, so it works on touch, where
// there are no hover tooltips.
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/storybook_theme.dart';

/// One step: the control it points at, found by its [target] key, and what
/// to say.
class CoachStep {
  const CoachStep(this.target, this.text);

  final Key target;
  final String text;
}

/// The four steps. A step whose control is not on screen (Characters under
/// More on a narrow Advanced window, or hidden) is left out.
const playCoachSteps = [
  CoachStep(
    Key('composer-input'),
    'Type what you do or say here, then send it. The story answers.',
  ),
  CoachStep(
    Key('open-recap'),
    'Recap tells you the story so far, in a few lines.',
  ),
  CoachStep(
    Key('open-characters'),
    'Characters shows who is in the story: their sheets, the NPC roster and the main NPC.',
  ),
  CoachStep(
    Key('play-more'),
    'More has the rest: export the story, read aloud and other actions.',
  ),
];

/// The first element under [root] whose widget has [key], or null.
Element? findByKey(Element root, Key key) {
  Element? found;
  void visit(Element element) {
    if (found != null) return;
    if (element.widget.key == key) {
      found = element;
      return;
    }
    element.visitChildren(visit);
  }

  root.visitChildren(visit);
  return found;
}

/// A scrim over the play screen with one control lit and a card beside it:
/// **Next** (**Done** on the last step) and **Skip**. Calls [onDone] when
/// the last step is passed, when Skip is pressed, and at once when none of
/// the steps' controls can be found.
class CoachMarks extends StatefulWidget {
  const CoachMarks({
    required this.page,
    required this.onDone,
    this.steps = playCoachSteps,
    super.key,
  });

  /// The play screen's context, searched for each step's control.
  final BuildContext page;
  final VoidCallback onDone;
  final List<CoachStep> steps;

  @override
  State<CoachMarks> createState() => _CoachMarksState();
}

class _CoachMarksState extends State<CoachMarks> {
  List<CoachStep>? _steps;
  int _index = 0;

  /// The control [step] points at, in this overlay's coordinates, or null
  /// when it is not on screen.
  Rect? _rectOf(CoachStep step) {
    if (!widget.page.mounted) return null;
    final element = findByKey(widget.page as Element, step.target);
    final box = element?.renderObject;
    final mine = context.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        mine is! RenderBox ||
        !mine.hasSize) {
      return null;
    }
    final rect = mine.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
    return (Offset.zero & mine.size).overlaps(rect) ? rect : null;
  }

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final steps = [
        for (final step in widget.steps)
          if (_rectOf(step) != null) step,
      ];
      if (steps.isEmpty) {
        widget.onDone();
        return;
      }
      setState(() => _steps = steps);
    });
  }

  void _next() {
    if (_index + 1 >= _steps!.length) {
      widget.onDone();
    } else {
      setState(() => _index++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final steps = _steps;
    if (steps == null) return const SizedBox.shrink();
    final step = steps[_index];
    final rect = _rectOf(step);
    if (rect == null) {
      // The control went away, as when the window was resized: move on.
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _next();
      });
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final last = _index + 1 == steps.length;
    final lit = rect.inflate(6);
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final width = 320.0.clamp(0.0, size.width - 16);
        final left = (lit.center.dx - width / 2).clamp(
          8.0,
          (size.width - width - 8).clamp(8.0, size.width),
        );
        final below = lit.center.dy < size.height / 2;
        // The overlay sits beside the play screen's Scaffold, so it brings
        // its own Material for the card and its buttons.
        return Material(
          type: MaterialType.transparency,
          child: Stack(
            children: [
              // Takes every tap, so nothing under the scrim is pressed by
              // accident.
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: CustomPaint(
                    painter: _ScrimPainter(
                      lit,
                      scrim: Colors.black.withValues(alpha: 0.6),
                      ring: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: left,
                width: width,
                top: below ? lit.bottom + 8 : null,
                bottom: below ? null : size.height - lit.top + 8,
                child: Semantics(
                  container: true,
                  liveRegion: true,
                  label: 'Step ${_index + 1} of ${steps.length}. ${step.text}',
                  child: Card(
                    key: const Key('coach-card'),
                    child: Padding(
                      padding: const EdgeInsets.all(StorybookSpacing.small),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Text(
                              'Step ${_index + 1} of ${steps.length}',
                              style: theme.textTheme.labelSmall,
                            ),
                          ),
                          ExcludeSemantics(
                            child: Text(
                              step.text,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TextButton(
                                key: const Key('coach-skip'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: widget.onDone,
                                child: const Text('Skip'),
                              ),
                              FilledButton(
                                key: const Key('coach-next'),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: _next,
                                child: Text(last ? 'Done' : 'Next'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Dims everything but [lit] and rings it.
class _ScrimPainter extends CustomPainter {
  const _ScrimPainter(this.lit, {required this.scrim, required this.ring});

  final Rect lit;
  final Color scrim, ring;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = RRect.fromRectAndRadius(lit, const Radius.circular(12));
    canvas
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(Offset.zero & size)
          ..addRRect(hole),
        Paint()..color = scrim,
      )
      ..drawRRect(
        hole,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = ring,
      );
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.lit != lit || old.scrim != scrim || old.ring != ring;
}
