// The open-book page frame (#335): the walnut desk, the book art (#333) and
// the page layout screens are laid on. See docs/design/storybook-theme.md.
import 'dart:math' as math;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'storybook_theme.dart';

/// The open-book art pieces (#333) and their logical sizes. See
/// docs/art/README.md.
abstract final class BookArt {
  static const _dir = 'assets/images/book';
  static const desk = '$_dir/desk-walnut.webp';
  static const page = '$_dir/page-fill.webp';
  static const cornerNW = '$_dir/frame-nw.webp';
  static const cornerNE = '$_dir/frame-ne.webp';
  static const cornerSW = '$_dir/frame-sw.webp';
  static const cornerSE = '$_dir/frame-se.webp';
  static const north = '$_dir/frame-north.webp';
  static const south = '$_dir/frame-south.webp';
  static const west = '$_dir/frame-west.webp';
  static const east = '$_dir/frame-east.webp';
  static const spine = '$_dir/spine.webp';
  static const spineTop = '$_dir/spine-top.webp';
  static const spineBottom = '$_dir/spine-bottom.webp';

  /// The front cover that swings open over the book (#338). A nine-patch
  /// that keeps its outer 50 pixels.
  static const cover = '$_dir/cover-oxblood.webp';

  /// The single-page frame (#363), cut from its own source: the spine is the
  /// book's left edge, so there is no west edge and no west corners. Same
  /// logical sizes as the spread pieces, except the spine tile, which is one
  /// stitch (26 × 16).
  static const singleNE = '$_dir/single-ne.webp';
  static const singleSE = '$_dir/single-se.webp';
  static const singleNorth = '$_dir/single-north.webp';
  static const singleSouth = '$_dir/single-south.webp';
  static const singleEast = '$_dir/single-east.webp';
  static const singleSpine = '$_dir/single-spine.webp';
  static const singleSpineTop = '$_dir/single-spine-top.webp';
  static const singleSpineBottom = '$_dir/single-spine-bottom.webp';

  /// Every piece the frame draws (test/book_art_test.dart checks each is
  /// declared in pubspec.yaml).
  static const all = [
    desk,
    page,
    cornerNW,
    cornerNE,
    cornerSW,
    cornerSE,
    north,
    south,
    west,
    east,
    spine,
    spineTop,
    spineBottom,
    singleNE,
    singleSE,
    singleNorth,
    singleSouth,
    singleEast,
    singleSpine,
    singleSpineTop,
    singleSpineBottom,
    cover,
  ];

  /// The height of the top and bottom frame strips.
  static const double border = 34;

  /// The width of the outer frame strips.
  static const double side = 40;

  /// The width of the spine and its caps.
  static const double spineWidth = 26;

  /// How far `page-fill` sits inside the frame's outer edge.
  static const double pageInset = 8;
}

/// One page or a two-page spread.
enum BookLayout { single, spread }

/// The rects of the book, its pages and their text areas for a given size.
/// Pure arithmetic, so tests can check that text never meets the spine.
@immutable
class BookGeometry {
  const BookGeometry._({
    required this.layout,
    required this.book,
    required this.pageFill,
    required this.spine,
    required this.pages,
    required this.text,
  });

  /// The book laid in [available]. With [hasChrome], each page reserves a
  /// [chromeHeight] strip at its top for the ribbon and the actions.
  factory BookGeometry.of(Rect available, {bool hasChrome = true}) {
    final layout = available.width >= spreadWidth
        ? BookLayout.spread
        : BookLayout.single;
    final spread = layout == BookLayout.spread;
    final margin = spread ? StorybookSpacing.page : StorybookSpacing.small;
    final width = math.max(
      0.0,
      math.min(available.width - 2 * margin, maxBookWidth),
    );
    final height = math.max(0.0, available.height - 2 * margin);
    final left = (available.left + (available.width - width) / 2)
        .roundToDouble();
    final top = (available.top + margin).roundToDouble();
    final book = Rect.fromLTWH(left, top, width, height);

    final pageFill = _ltrb(
      book.left + BookArt.pageInset,
      book.top + BookArt.pageInset,
      book.right - BookArt.pageInset,
      book.bottom - BookArt.pageInset,
    );
    final spineLeft = spread
        ? (book.center.dx - BookArt.spineWidth / 2).roundToDouble()
        : book.left;
    final spine = _ltrb(
      spineLeft,
      book.top,
      spineLeft + BookArt.spineWidth,
      book.bottom,
    );

    final pageTop = book.top + BookArt.border;
    final pageBottom = book.bottom - BookArt.border;
    final pages = spread
        ? [
            _ltrb(book.left + BookArt.side, pageTop, spine.left, pageBottom),
            _ltrb(spine.right, pageTop, book.right - BookArt.side, pageBottom),
          ]
        : [
            _ltrb(
              book.left + BookArt.spineWidth,
              pageTop,
              book.right - BookArt.side,
              pageBottom,
            ),
          ];
    const inset = StorybookSpacing.page;
    final text = [
      for (final page in pages)
        _ltrb(
          page.left + inset,
          page.top + (hasChrome ? chromeHeight : inset),
          page.right - inset,
          page.bottom - inset,
        ),
    ];
    return BookGeometry._(
      layout: layout,
      book: book,
      pageFill: pageFill,
      spine: spine,
      pages: List.unmodifiable(pages),
      text: List.unmodifiable(text),
    );
  }

  /// The available width at which the book becomes a spread.
  static const double spreadWidth = 720;

  /// The widest book; wider windows show more desk.
  static const double maxBookWidth = 1440;

  /// The height of the strip holding the ribbon and the actions.
  static const double chromeHeight = 48;

  final BookLayout layout;

  /// The whole book, frame included, centred with a desk margin around it.
  final Rect book;

  /// The parchment under the frame: [book] less [BookArt.pageInset].
  final Rect pageFill;

  /// The spine and its caps: centred in a spread, at the left on one page.
  final Rect spine;

  /// One or two page areas inside the frame and the spine.
  final List<Rect> pages;

  /// Where each page's content may go: the page area less the content
  /// margin, and less the chrome strip at the top when there is one.
  final List<Rect> text;

  /// A rect that is never negative in size.
  static Rect _ltrb(double left, double top, double right, double bottom) =>
      Rect.fromLTRB(left, top, math.max(left, right), math.max(top, bottom));
}

/// A screen laid on an open book on the desk (#335). Use it in place of a
/// Scaffold with an AppBar. See docs/design/storybook-theme.md.
///
/// The book owns the page scrolling: pass the page contents as widgets, not
/// as a scroll view.
class OpenBook extends StatefulWidget {
  /// Separate pages: [left] and [right] face each other in a spread; on a
  /// single page [right] follows [left].
  const OpenBook.pages({
    required this.title,
    required this.left,
    this.right = const [],
    this.actions = const [],
    this.footer,
    super.key,
  }) : canvas = null,
       actionsBuilder = null,
       leftCanvas = null;

  /// A page that holds [canvas], a widget that fills it and handles its own
  /// gestures or scrolling, outside any scroll view: a map, or a list with
  /// its own [ScrollController] that follows the newest item (#746).
  ///
  /// In a spread, the left page scrolls as usual with the heading and
  /// [left], and [canvas] fills the right page. On one page, the heading
  /// and [left] sit above [canvas]; [left] scrolls on its own when it is
  /// taller than [maxLeftShare] of the page. With a [footer], [canvas]
  /// takes the page's height less the footer, which is pinned under it.
  /// See [actionsBuilder] and [leftCanvas] for a screen with many actions
  /// or a second fill-page widget (the play screen, #747).
  const OpenBook.canvas({
    required this.title,
    required Widget this.canvas,
    this.left = const [],
    this.actions = const [],
    this.actionsBuilder,
    this.leftCanvas,
    this.footer,
    super.key,
  }) : right = const [];

  /// One column that continues from the left page onto the right page,
  /// starting the right page at [splitAt] (default: half the children,
  /// rounded up). On a single page all children follow each other.
  OpenBook.flow({
    required String title,
    required List<Widget> children,
    int? splitAt,
    List<Widget> actions = const [],
    Widget? footer,
    Key? key,
  }) : this.pages(
         title: title,
         left: children.sublist(0, _split(children.length, splitAt)),
         right: children.sublist(_split(children.length, splitAt)),
         actions: actions,
         footer: footer,
         key: key,
       );

  final String title;

  /// The first page's content (after the heading).
  final List<Widget> left;

  /// The second page's content in a spread; after [left] on one page.
  final List<Widget> right;

  /// Small controls (usually IconButtons with tooltips) at the top of the
  /// last page.
  final List<Widget> actions;

  /// A strip pinned at the bottom of the last page, under its scrolling
  /// content or its [canvas]: a status message, a progress bar, or an input
  /// line under a canvas list (#746). It does not scroll with the page; it
  /// is at most a third of the page tall and scrolls on its own past that.
  /// Null for none.
  final Widget? footer;

  /// A widget that fills a page and is never put in a scroll view, or
  /// null. See [OpenBook.canvas].
  final Widget? canvas;

  /// Builds the actions, in place of [actions], for icons [width] wide in
  /// all, so a screen with many actions can put the ones that do not fit
  /// under a menu (#747). In a spread its strip spans both pages' chrome,
  /// after the ribbon; the actions stay right-aligned.
  final List<Widget> Function(BuildContext context, double width)?
  actionsBuilder;

  /// In a spread, a widget that fills the first page under the heading and
  /// [left], as [canvas] does on one page: [left] scrolls on its own past
  /// [maxLeftShare] of the page. Null: the first page scrolls as usual. On
  /// one page it is not shown. See [OpenBook.canvas].
  final Widget? leftCanvas;

  /// On one page, the most of the page the heading and [left] take above
  /// [canvas] before they scroll.
  static const double maxLeftShare = 0.4;

  /// The layout of the nearest OpenBook, so page content can adapt.
  /// [BookLayout.single] outside a book.
  static BookLayout layoutOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_OpenBookScope>()?.layout ??
      BookLayout.single;

  static int _split(int length, int? splitAt) =>
      (splitAt ?? (length + 1) ~/ 2).clamp(0, length);

  @override
  State<OpenBook> createState() => _OpenBookState();
}

/// The walnut desk's average color, shown until the desk image decodes.
const _deskFallback = Color(0xFF422414);

class _OpenBookState extends State<OpenBook> {
  // One controller per page: two scroll views in one route would otherwise
  // share the PrimaryScrollController on phones and throw.
  final _controllers = [ScrollController(), ScrollController()];

  @override
  void initState() {
    super.initState();
    // A handler on the keyboard, not a Shortcuts widget: on push the focus is
    // the route's scope, above the page, so a widget here would not see Esc.
    HardwareKeyboard.instance.addHandler(_handleKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_handleKey);
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Esc goes back while this page is the current route. A dialog above the
  /// page makes the route not current, so Esc closes only the dialog. With a
  /// text field focused, the first Esc only leaves the field.
  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.escape ||
        !mounted) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent || !route.impliesAppBarDismissal) {
      return false;
    }
    final focus = FocusManager.instance.primaryFocus;
    final focused = focus?.context;
    if (focus != null && focused != null && _isEditing(focused)) {
      focus.unfocus();
      return true;
    }
    Navigator.maybePop(context);
    return true;
  }

  static bool _isEditing(BuildContext context) =>
      context.widget is EditableText ||
      context.findAncestorWidgetOfExactType<EditableText>() != null;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final art = theme.extension<StorybookArt>();
    const clear = Color(0x00000000);
    final deskTint = art?.deskTint ?? clear;
    final pageTint = art?.pageTint ?? clear;
    final route = ModalRoute.of(context);
    final canGoBack = route?.impliesAppBarDismissal ?? false;
    final closes = route is PageRoute && route.fullscreenDialog;
    final actionsBuilder = widget.actionsBuilder;
    final hasActions = actionsBuilder != null || widget.actions.isNotEmpty;
    final hasChrome = canGoBack || hasActions;

    return Scaffold(
      backgroundColor: _deskFallback,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final size = Size(constraints.maxWidth, constraints.maxHeight);
          final available = MediaQuery.paddingOf(context)
              .deflateRect(Offset.zero & size);
          final geometry = BookGeometry.of(
            Rect.fromLTWH(
              available.left,
              available.top,
              math.max(0, available.width),
              math.max(0, available.height),
            ),
            hasChrome: hasChrome,
          );
          final spread = geometry.layout == BookLayout.spread;
          final heading = _PageHeading(title: widget.title);
          final canvas = widget.canvas;
          final contents = spread
              ? [
                  [heading, ...widget.left],
                  widget.right,
                ]
              : [
                  [heading, ...widget.left, ...widget.right],
                ];
          final first = geometry.pages.first, last = geometry.pages.last;
          final ribbonWidth = canGoBack ? BookGeometry.chromeHeight : 0.0;
          final actionsStrip = _strip(last);
          final actionsRect = actionsBuilder != null && spread
              ? Rect.fromLTRB(
                  math.min(last.right, first.left + ribbonWidth),
                  actionsStrip.top,
                  last.right,
                  actionsStrip.bottom,
                )
              : Rect.fromLTRB(
                  math.min(
                    actionsStrip.right,
                    actionsStrip.left + (spread ? 0 : ribbonWidth),
                  ),
                  actionsStrip.top,
                  actionsStrip.right,
                  actionsStrip.bottom,
                );
          final leftCanvas = spread ? widget.leftCanvas : null;

          return _OpenBookScope(
            layout: geometry.layout,
            child: Semantics(
              explicitChildNodes: true,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: ExcludeSemantics(
                        child: _BookArt(
                          geometry: geometry,
                          deskTint: deskTint,
                          pageTint: pageTint,
                          pageColor: theme.colorScheme.surface,
                        ),
                      ),
                    ),
                  ),
                  for (final (index, page) in geometry.pages.indexed)
                    Positioned.fromRect(
                      rect: _belowChrome(page, hasChrome),
                      child: Semantics(
                        container: true,
                        sortKey: OrdinalSortKey(index + 1.0),
                        child: Column(
                          children: [
                            Expanded(
                              child:
                                  canvas != null &&
                                      index == geometry.pages.length - 1
                                  ? _CanvasPage(
                                      key: Key('open-book-page-$index'),
                                      controller: _controllers[index],
                                      hasChrome: hasChrome,
                                      above: spread
                                          ? const []
                                          : contents[index],
                                      canvas: canvas,
                                    )
                                  : leftCanvas != null && index == 0
                                  ? _CanvasPage(
                                      key: Key('open-book-page-$index'),
                                      controller: _controllers[index],
                                      hasChrome: hasChrome,
                                      above: contents[index],
                                      canvas: leftCanvas,
                                    )
                                  : _Page(
                                      key: Key('open-book-page-$index'),
                                      controller: _controllers[index],
                                      hasChrome: hasChrome,
                                      children: contents[index],
                                    ),
                            ),
                            if (index == geometry.pages.length - 1 &&
                                widget.footer != null)
                              _Footer(
                                key: const Key('open-book-footer'),
                                maxHeight:
                                    _belowChrome(page, hasChrome).height / 3,
                                child: widget.footer!,
                              ),
                          ],
                        ),
                      ),
                    ),
                  if (hasActions)
                    Positioned.fromRect(
                      rect: actionsRect,
                      child: Semantics(
                        container: true,
                        // After the first page's heading, before the next page.
                        sortKey: const OrdinalSortKey(1.5),
                        child: _Actions(
                          actions: actionsBuilder == null
                              ? widget.actions
                              : actionsBuilder(
                                  context,
                                  math.max(
                                    0.0,
                                    actionsRect.width - 2 * _Actions.padding,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  // Painted last, over the frame, but read first.
                  if (canGoBack)
                    Positioned(
                      left: first.left,
                      top: geometry.book.top - _Ribbon.overhang,
                      width: BookGeometry.chromeHeight,
                      height:
                          first.top +
                          BookGeometry.chromeHeight -
                          geometry.book.top +
                          _Ribbon.overhang,
                      child: Semantics(
                        container: true,
                        sortKey: const OrdinalSortKey(0),
                        child: _Ribbon(closes: closes),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// The chrome strip at the top of a page.
  static Rect _strip(Rect page) => Rect.fromLTWH(
    page.left,
    page.top,
    page.width,
    math.min(BookGeometry.chromeHeight, page.height),
  );

  /// The part of a page below its chrome strip, where the page scrolls.
  static Rect _belowChrome(Rect page, bool hasChrome) => hasChrome
      ? Rect.fromLTRB(page.left, _strip(page).bottom, page.right, page.bottom)
      : page;
}

/// The screen's title, written as the first page's heading. It scrolls with
/// the page, so at large text it never takes the page's room.
class _PageHeading extends StatelessWidget {
  const _PageHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.page),
      child: Semantics(
        header: true,
        namesRoute: true,
        child: Text(
          title,
          style: theme.textTheme.headlineMedium?.copyWith(
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

/// The back control: a ribbon bookmark hanging over the top of the first
/// page, with a 48-pixel button in the chrome strip. It calls
/// [Navigator.maybePop], so PopScope guards apply.
class _Ribbon extends StatelessWidget {
  const _Ribbon({required this.closes});

  /// Whether the route is a full-screen dialog, which closes rather than
  /// goes back.
  final bool closes;

  /// How far the ribbon rises above the book's top edge.
  static const double overhang = 4;

  static const double width = 32;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localizations = MaterialLocalizations.of(context);
    return Stack(
      children: [
        Positioned(
          top: 0,
          bottom: 0,
          left: (BookGeometry.chromeHeight - width) / 2,
          width: width,
          child: ExcludeSemantics(
            child: CustomPaint(painter: _RibbonPainter(colors.primary)),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: BookGeometry.chromeHeight,
          child: IconButton(
            tooltip: closes
                ? localizations.closeButtonTooltip
                : localizations.backButtonTooltip,
            color: colors.onPrimary,
            onPressed: () => Navigator.maybePop(context),
            icon: Icon(closes ? Icons.close : Icons.arrow_back),
          ),
        ),
      ],
    );
  }
}

/// A bookmark ribbon with a V-notched tail.
class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final notch = math.min(10.0, size.height / 4);
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height)
      ..lineTo(size.width / 2, size.height - notch)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawShadow(path, const Color(0xFF000000), 2, false);
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) => color != oldDelegate.color;

  // The ribbon is decoration; only the button takes taps.
  @override
  bool? hitTest(Offset position) => false;
}

/// Carries the book's layout to [OpenBook.layoutOf].
class _OpenBookScope extends InheritedWidget {
  const _OpenBookScope({required this.layout, required super.child});

  final BookLayout layout;

  @override
  bool updateShouldNotify(_OpenBookScope oldWidget) =>
      layout != oldWidget.layout;
}

/// One page's content: its own scroll view inside the fixed frame, and its
/// own focus traversal group so Tab finishes one page before the next.
class _Page extends StatelessWidget {
  const _Page({
    required this.controller,
    required this.hasChrome,
    required this.children,
    super.key,
  });

  final ScrollController controller;
  final bool hasChrome;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const margin = StorybookSpacing.page;
    return FocusTraversalGroup(
      // Ink from tiles and buttons draws on the page, above the art.
      child: Material(
        type: MaterialType.transparency,
        child: Scrollbar(
          controller: controller,
          child: ListView(
            controller: controller,
            primary: false,
            padding: EdgeInsets.fromLTRB(
              margin,
              hasChrome ? 0 : margin,
              margin,
              margin,
            ),
            children: children,
          ),
        ),
      ),
    );
  }
}

/// The footer strip: page margins at the sides and bottom, at most a third
/// of the page tall, scrolling on its own if its content is taller (large
/// text).
class _Footer extends StatelessWidget {
  const _Footer({required this.maxHeight, required this.child, super.key});

  final double maxHeight;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      StorybookSpacing.page,
      StorybookSpacing.small,
      StorybookSpacing.page,
      StorybookSpacing.page,
    ),
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(primary: false, child: child),
    ),
  );
}

/// A page that [OpenBook.canvas] fills with its canvas, under [above] (the
/// heading and notes, on one page only). The canvas is clipped to the page
/// and is never inside a scroll view, so it can take drags itself.
class _CanvasPage extends StatelessWidget {
  const _CanvasPage({
    required this.controller,
    required this.hasChrome,
    required this.above,
    required this.canvas,
    super.key,
  });

  final ScrollController controller;
  final bool hasChrome;
  final List<Widget> above;
  final Widget canvas;

  @override
  Widget build(BuildContext context) {
    const margin = StorybookSpacing.page;
    return FocusTraversalGroup(
      child: Material(
        type: MaterialType.transparency,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            margin,
            hasChrome ? 0 : margin,
            margin,
            margin,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final clipped = ClipRect(child: canvas);
              if (above.isEmpty) return SizedBox.expand(child: clipped);
              final maxAbove = math.max(
                0.0,
                constraints.maxHeight * OpenBook.maxLeftShare,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: maxAbove),
                    child: Scrollbar(
                      controller: controller,
                      child: ListView(
                        controller: controller,
                        primary: false,
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        children: above,
                      ),
                    ),
                  ),
                  const SizedBox(height: StorybookSpacing.small),
                  Expanded(child: clipped),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The screen's actions, right-aligned in the last page's chrome strip.
class _Actions extends StatelessWidget {
  const _Actions({required this.actions});

  /// The space at each end of the strip.
  static const double padding = StorybookSpacing.small;

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: padding),
    child: Align(
      alignment: Alignment.centerRight,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        reverse: true,
        primary: false,
        child: Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    ),
  );
}

/// The desk, the page fill, the frame and the spine, laid out as in
/// docs/art/README.md and tools/art/preview_storybook.py.
class _BookArt extends StatelessWidget {
  const _BookArt({
    required this.geometry,
    required this.deskTint,
    required this.pageTint,
    required this.pageColor,
  });

  final BookGeometry geometry;
  final Color deskTint;
  final Color pageTint;
  final Color pageColor;

  @override
  Widget build(BuildContext context) {
    final book = geometry.book;
    final spread = geometry.layout == BookLayout.spread;
    const border = BookArt.border, side = BookArt.side;
    // On one page the top and bottom strips start half a spine in, under
    // the spine, as tools/art/preview_storybook.py draws them.
    final inner = book.left + (spread ? side : BookArt.spineWidth / 2);
    final middleTop = book.top + border, middleBottom = book.bottom - border;
    final spine = geometry.spine;

    // One page draws its own set, cut from the single-page source.
    final north = spread ? BookArt.north : BookArt.singleNorth;
    final south = spread ? BookArt.south : BookArt.singleSouth;
    final east = spread ? BookArt.east : BookArt.singleEast;
    final cornerNE = spread ? BookArt.cornerNE : BookArt.singleNE;
    final cornerSE = spread ? BookArt.cornerSE : BookArt.singleSE;
    final spineTile = spread ? BookArt.spine : BookArt.singleSpine;
    final spineTop = spread ? BookArt.spineTop : BookArt.singleSpineTop;
    final spineBottom = spread
        ? BookArt.spineBottom
        : BookArt.singleSpineBottom;

    Widget frame = Stack(
      children: [
        _tile(
          north,
          _rect(inner, book.top, book.right - side, middleTop),
          ImageRepeat.repeatX,
        ),
        _tile(
          south,
          _rect(inner, middleBottom, book.right - side, book.bottom),
          ImageRepeat.repeatX,
        ),
        _tile(
          east,
          _rect(book.right - side, middleTop, book.right, middleBottom),
          ImageRepeat.repeatY,
        ),
        _corner(cornerNE, book.right - side, book.top),
        _corner(cornerSE, book.right - side, middleBottom),
        if (spread) ...[
          _tile(
            BookArt.west,
            _rect(book.left, middleTop, book.left + side, middleBottom),
            ImageRepeat.repeatY,
          ),
          _corner(BookArt.cornerNW, book.left, book.top),
          _corner(BookArt.cornerSW, book.left, middleBottom),
        ],
        Positioned.fromRect(
          key: const Key('open-book-spine'),
          rect: _rect(spine.left, middleTop, spine.right, middleBottom),
          child: _tiled(spineTile, ImageRepeat.repeatY),
        ),
        _tile(
          spineTop,
          _rect(spine.left, book.top, spine.right, middleTop),
          ImageRepeat.noRepeat,
        ),
        _tile(
          spineBottom,
          _rect(spine.left, middleBottom, spine.right, book.bottom),
          ImageRepeat.noRepeat,
        ),
      ],
    );
    if (deskTint.a > 0) {
      // Tints only the opaque pixels of the frame, not its clear margins.
      frame = ColorFiltered(
        colorFilter: ColorFilter.mode(deskTint, BlendMode.srcATop),
        child: frame,
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: _tiled(BookArt.desk, ImageRepeat.repeat)),
        if (deskTint.a > 0) Positioned.fill(child: ColoredBox(color: deskTint)),
        Positioned.fromRect(
          rect: geometry.pageFill,
          child: ColoredBox(
            color: pageColor,
            child: _tiled(BookArt.page, ImageRepeat.repeat),
          ),
        ),
        if (pageTint.a > 0)
          Positioned.fromRect(
            rect: geometry.pageFill,
            child: ColoredBox(color: pageTint),
          ),
        Positioned.fill(child: frame),
      ],
    );
  }

  static Rect _rect(double left, double top, double right, double bottom) =>
      Rect.fromLTRB(left, top, math.max(left, right), math.max(top, bottom));

  static Widget _tile(String asset, Rect rect, ImageRepeat repeat) =>
      Positioned.fromRect(rect: rect, child: _tiled(asset, repeat));

  /// An asset repeated at its own size from the top-left, never scaled.
  static Widget _tiled(String asset, ImageRepeat repeat) => DecoratedBox(
    decoration: BoxDecoration(
      image: DecorationImage(
        image: AssetImage(asset),
        repeat: repeat,
        fit: BoxFit.none,
        alignment: Alignment.topLeft,
      ),
    ),
  );

  static Widget _corner(String asset, double left, double top) => Positioned(
    left: left,
    top: top,
    width: BookArt.side,
    height: BookArt.border,
    child: Image.asset(
      asset,
      width: BookArt.side,
      height: BookArt.border,
      fit: BoxFit.fill,
    ),
  );
}
