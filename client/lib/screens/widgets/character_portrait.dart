import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/campaigns/campaign_characters_service.dart'
    show CastPortrait;
import '../../services/portraits/portrait_creator.dart';
import '../../services/portraits/portrait_ref.dart';
import '../../services/portraits/portrait_store.dart';
import '../../services/reports/reply_report_service.dart';
import '../../theme/storybook_theme.dart';

/// Gives every page the device's portraits (#1365). Without it, pages show
/// no portraits.
class PortraitScope extends InheritedWidget {
  const PortraitScope({
    required this.store,
    required super.child,
    this.creator,
    this.reports,
    super.key,
  });

  final PortraitStore store;

  /// Creates portraits with an image model (#1395). Null, as in offline
  /// mode, hides **Create portrait**.
  final PortraitCreator? creator;

  /// Where a created picture is reported; null hides the button.
  final ReplyReportService? reports;

  static PortraitScope? scopeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PortraitScope>();

  static PortraitStore? maybeOf(BuildContext context) =>
      scopeOf(context)?.store;

  @override
  bool updateShouldNotify(PortraitScope oldWidget) =>
      store != oldWidget.store ||
      creator != oldWidget.creator ||
      reports != oldWidget.reports;
}

/// The portrait [id] of [store]. An ID always means the same picture, so a
/// decoded one stays right.
@immutable
class StoredPortrait extends ImageProvider<StoredPortrait> {
  const StoredPortrait(this.store, this.id);

  final PortraitStore store;
  final String id;

  @override
  Future<StoredPortrait> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture(this);

  @override
  ImageStreamCompleter loadImage(
    StoredPortrait key,
    ImageDecoderCallback decode,
  ) => MultiFrameImageStreamCompleter(codec: _load(decode), scale: 1);

  Future<ui.Codec> _load(ImageDecoderCallback decode) async {
    try {
      final bytes = await store.read(id);
      if (bytes == null) throw StateError('The portrait is missing.');
      return await decode(await ui.ImmutableBuffer.fromUint8List(bytes));
    } catch (_) {
      // Not kept as a failure: a restored backup may bring it back.
      scheduleMicrotask(() => PaintingBinding.instance.imageCache.evict(this));
      rethrow;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is StoredPortrait && other.id == id && other.store == store;

  @override
  int get hashCode => Object.hash(store, id);
}

/// The first letters of up to two words of [name], or "?" for none.
String portraitInitials(String name) {
  final words = [
    for (final word in name.trim().split(RegExp(r'\s+')))
      if (word.isNotEmpty) word,
  ];
  if (words.isEmpty) return '?';
  return [
    words.first,
    if (words.length > 1) words.last,
  ].map((word) => word.characters.first.toUpperCase()).join();
}

/// A character's portrait (#1365), or the initials of their [name] when they
/// have none, or it is missing or cannot be read.
///
/// The portrait is read out as "Portrait of [name]"; the initials are not,
/// as the name stands beside them.
class CharacterPortrait extends StatelessWidget {
  const CharacterPortrait({
    required this.name,
    this.id,
    this.picture,
    this.size = 40,
    super.key,
  });

  /// The portrait [card] names.
  CharacterPortrait.of(
    Map<String, dynamic> card, {
    required this.name,
    this.size = 40,
    super.key,
  }) : id = portraitIdOf(card),
       picture = null;

  final String name;

  /// The kept portrait's ID, or null for none.
  final String? id;

  /// A picture not kept yet, shown in place of [id].
  final Uint8List? picture;

  /// The width and height.
  final double size;

  @override
  Widget build(BuildContext context) {
    final store = PortraitScope.maybeOf(context);
    final colors = Theme.of(context).colorScheme;
    final initials = ExcludeSemantics(
      child: ColoredBox(
        color: colors.secondaryContainer,
        child: Center(
          child: Text(
            portraitInitials(name),
            textScaler: TextScaler.noScaling,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: colors.onSecondaryContainer,
              fontSize: size * 0.4,
              height: 1,
            ),
          ),
        ),
      ),
    );
    final id = this.id;
    final ImageProvider? image = picture != null
        ? MemoryImage(picture!)
        : store != null && id != null
        ? StoredPortrait(store, id)
        : null;
    return SizedBox.square(
      dimension: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.15),
        child: image == null
            ? initials
            : Image(
                image: ResizeImage(
                  image,
                  // Covers the square, whatever the picture's shape.
                  width: (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                ),
                fit: BoxFit.cover,
                // A face is near the top of a tall picture.
                alignment: const Alignment(0, -0.7),
                filterQuality: FilterQuality.medium,
                semanticLabel: 'Portrait of $name',
                gaplessPlayback: true,
                frameBuilder: (context, child, frame, synchronous) =>
                    frame == null ? initials : child,
                errorBuilder: (context, error, stack) => initials,
              ),
      ),
    );
  }
}

/// The campaign's characters as a row of portraits (#1365), above the start
/// of the story.
class CastPortraits extends StatelessWidget {
  const CastPortraits(this.cast, {super.key = const Key('cast-portraits')});

  final List<CastPortrait> cast;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
    child: Wrap(
      alignment: WrapAlignment.center,
      spacing: StorybookSpacing.medium,
      runSpacing: StorybookSpacing.small,
      children: [
        for (final one in cast)
          SizedBox(
            key: Key('story-portrait-${one.id}'),
            width: 72,
            child: Column(
              children: [
                CharacterPortrait(name: one.name, id: one.portrait, size: 64),
                const SizedBox(height: StorybookSpacing.small),
                Text(
                  one.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
