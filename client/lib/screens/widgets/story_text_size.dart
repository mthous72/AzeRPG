import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/settings/story_text_size_store.dart';

/// The ambient text scaler, often the system's and possibly non-linear,
/// times the story text size (#418). Each size is scaled by the system
/// first and then multiplied, so a non-linear system scaler keeps its
/// shape.
@immutable
class StoryTextScaler extends TextScaler {
  const StoryTextScaler(this.base, this.factor);

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  // Required by TextScaler. Derived from scale() so that base's deprecated
  // getter is not read (flutter analyze fails on deprecated_member_use).
  @override
  double get textScaleFactor => scale(_reference) / _reference;
  static const _reference = 14.0;

  @override
  bool operator ==(Object other) =>
      other is StoryTextScaler && other.base == base && other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}

/// Shows [child] at the story text size [percent] on top of the ambient
/// text scale. Always builds the same tree, so a child's state (the input
/// line's focus and text, the list's scroll position) is kept when the
/// size changes.
class StoryTextScale extends StatelessWidget {
  const StoryTextScale({required this.percent, required this.child, super.key});

  final int percent;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    return MediaQuery(
        data: data.copyWith(
            textScaler: StoryTextScaler(data.textScaler, percent / 100)),
        child: child);
  }
}

/// The Text size button and its panel on the play screen (#418). The panel
/// stays open while the size changes, so the player sees the story text
/// change behind it. It closes on a tap outside or Esc.
class StoryTextSizeButton extends StatelessWidget {
  const StoryTextSizeButton(
      {required this.percent, required this.onChanged, super.key});

  final int percent;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => MenuAnchor(
        menuChildren: [
          StoryTextSizePanel(percent: percent, onChanged: onChanged)
        ],
        builder: (context, controller, _) => IconButton(
          key: const Key('story-text-size'),
          tooltip: 'Text size',
          icon: const Icon(Icons.format_size),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
        ),
      );
}

/// Smaller, the size now, Larger and Reset. Plain buttons, not menu items,
/// so a tap does not close the panel.
class StoryTextSizePanel extends StatelessWidget {
  const StoryTextSizePanel(
      {required this.percent, required this.onChanged, super.key});

  final int percent;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
              key: const Key('story-text-size-smaller'),
              tooltip: 'Smaller text',
              icon: const Icon(Icons.remove),
              onPressed: percent > StoryTextSize.steps.first
                  ? () => onChanged(StoryTextSize.smaller(percent))
                  : null),
          // On Android the size is spoken from here: announcements are
          // deprecated there, so the readout is a live region.
          Semantics(
            container: true,
            liveRegion: defaultTargetPlatform == TargetPlatform.android,
            label: 'Text size $percent%',
            excludeSemantics: true,
            child: SizedBox(
                width: 56,
                child: Text('$percent%',
                    key: const Key('story-text-size-value'),
                    textAlign: TextAlign.center)),
          ),
          IconButton(
              key: const Key('story-text-size-larger'),
              tooltip: 'Larger text',
              icon: const Icon(Icons.add),
              onPressed: percent < StoryTextSize.steps.last
                  ? () => onChanged(StoryTextSize.larger(percent))
                  : null),
          TextButton(
              key: const Key('story-text-size-reset'),
              onPressed: percent != StoryTextSize.standard
                  ? () => onChanged(StoryTextSize.standard)
                  : null,
              child: const Text('Reset', semanticsLabel: 'Reset text size')),
        ]),
      );
}
