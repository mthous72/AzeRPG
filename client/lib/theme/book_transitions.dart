// Moving between screens like handling a book (#338): the book opens when a
// screen is opened from the main menu, a page turns between book screens, and
// the book closes on the way back to the menu. One PageTransitionsBuilder in
// the theme, so every MaterialPageRoute and named route gets it. See
// docs/design/storybook-theme.md.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'open_book.dart';

/// What a route does as it comes in. Going back plays it in reverse: the
/// book closes, or the page turns back.
enum BookTransition {
  /// From the main menu: the closed cover swings open.
  open,

  /// From another book screen: the old page lifts at the spine and turns.
  turn,

  /// Reduced motion: a short cross-fade.
  fade,
}

/// Keeps the order of the routes, so the transition knows what a route
/// comes from (the main menu or another book screen). Add one to
/// [MaterialApp.navigatorObservers].
class BookRouteObserver extends NavigatorObserver {
  final _routes = <Route<dynamic>>[];

  /// What a route sat on when it left: the navigator reports a pop as it
  /// starts, while the route is still animating out.
  final _belowWhenLeft = Expando<Route<dynamic>>();

  /// The route a replacing route covers while it comes in, and the
  /// reverse: pushReplacement is reported before its animation runs.
  final _replacing = Expando<Route<dynamic>>();
  final _replacedBy = Expando<Route<dynamic>>();

  /// The nearest page route under [route], or null for the first.
  Route<dynamic>? below(Route<dynamic> route) {
    final replaced = _replacing[route];
    if (replaced != null &&
        route is TransitionRoute &&
        route.animation?.status == AnimationStatus.forward) {
      return replaced;
    }
    final index = _routes.indexOf(route);
    if (index < 0) return _belowWhenLeft[route];
    for (var i = index - 1; i >= 0; i--) {
      if (_routes[i] is PageRoute) return _routes[i];
    }
    return null;
  }

  /// The nearest page route over [route], or null for the top.
  Route<dynamic>? above(Route<dynamic> route) {
    final index = _routes.indexOf(route);
    if (index < 0) return _replacedBy[route];
    for (var i = index + 1; i < _routes.length; i++) {
      if (_routes[i] is PageRoute) return _routes[i];
    }
    return null;
  }

  void _leave(Route<dynamic> route) {
    _belowWhenLeft[route] = below(route);
    _routes.remove(route);
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _routes.add(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _leave(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _leave(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    if (newRoute == null) return;
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index < 0) {
      _routes.add(newRoute);
      return;
    }
    _replacing[newRoute] = oldRoute;
    _replacedBy[oldRoute!] = newRoute;
    _routes[index] = newRoute;
  }
}

/// The open, turn and close transitions for every page route. Set for every
/// platform in the storybook themes.
class BookPageTransitionsBuilder extends PageTransitionsBuilder {
  const BookPageTransitionsBuilder();

  /// Long enough to read as a page, short enough not to wait for (#338
  /// asks for 300 to 450 ms). A back press part way reverses from there.
  static const duration = Duration(milliseconds: 420);

  @override
  Duration get transitionDuration => duration;

  /// The share of an opening spent fading the closed book in over the
  /// menu, before the cover swings.
  static const double fadeShare = 0.3;

  /// What [route] does as it comes in, from what it sits on.
  static BookTransition transitionOf(
    PageRoute<dynamic> route,
    BuildContext context,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return BookTransition.fade;
    }
    final below = _observerOf(route)?.below(route);
    return below != null && below.isFirst
        ? BookTransition.open
        : BookTransition.turn;
  }

  static BookRouteObserver? _observerOf(Route<dynamic> route) {
    for (final observer
        in route.navigator?.widget.observers ?? const <NavigatorObserver>[]) {
      if (observer is BookRouteObserver) return observer;
    }
    return null;
  }

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final kind = transitionOf(route, context);
    var result = child;

    // Covered by a page that turns: this page is the leaf that lifts.
    final above = _observerOf(route)?.above(route);
    final coveredByTurn =
        above is PageRoute &&
        !route.isFirst &&
        transitionOf(above, context) == BookTransition.turn;
    if (coveredByTurn) {
      result = _LiftingLeaf(animation: secondaryAnimation, child: result);
    }

    if (route.isFirst) return result;
    return switch (kind) {
      BookTransition.fade => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: result,
      ),
      BookTransition.turn => _UnderTurningLeaf(
        animation: animation,
        child: result,
      ),
      BookTransition.open => _OpeningCover(animation: animation, child: result),
    };
  }
}

/// Where the screen's book lies, as [OpenBook] lays it out: the screen less
/// its padding and the keyboard.
BookGeometry _geometryOf(BuildContext context, Size size) {
  final padding = MediaQuery.paddingOf(context);
  final keyboard = MediaQuery.viewInsetsOf(context).bottom;
  final available = Rect.fromLTRB(
    padding.left,
    padding.top,
    size.width - padding.right,
    size.height - math.max(padding.bottom, keyboard),
  );
  return BookGeometry.of(
    Rect.fromLTWH(
      available.left,
      available.top,
      math.max(0, available.width),
      math.max(0, available.height),
    ),
  );
}

/// The page that turns: from the spine (or the left edge on one page) to
/// the right edge of the page, between the top and bottom borders.
Rect _leafOf(BookGeometry geometry) {
  final spread = geometry.layout == BookLayout.spread;
  final book = geometry.book;
  final hinge = spread ? geometry.spine.center.dx : geometry.spine.left;
  return Rect.fromLTRB(
    hinge,
    book.top + BookArt.border,
    math.max(hinge, book.right - BookArt.side),
    book.bottom - BookArt.border,
  );
}

/// The transform of a leaf hinged on the left edge of [leaf], lifted toward
/// the reader by [t] (0 flat, 1 on edge at the hinge).
Matrix4 _liftMatrix(Rect leaf, double t) {
  final angle = Curves.easeInOut.transform(t.clamp(0.0, 1.0)) * math.pi / 2;
  // Perspective scaled to the leaf, so a wide spread does not balloon.
  final perspective = 0.45 / math.max(1.0, leaf.width);
  final hinge = Offset(leaf.left, leaf.center.dy);
  return Matrix4.translationValues(hinge.dx, hinge.dy, 0)
    ..multiply(Matrix4.identity()..setEntry(3, 2, perspective))
    ..multiply(Matrix4.rotationY(angle))
    ..multiply(Matrix4.translationValues(-hinge.dx, -hinge.dy, 0));
}

/// The screen-space outline of [leaf] lifted by [t].
Path _liftedOutline(Rect leaf, double t) {
  final matrix = _liftMatrix(leaf, t);
  final corners = [
    leaf.topLeft,
    leaf.topRight,
    leaf.bottomRight,
    leaf.bottomLeft,
  ].map((corner) => MatrixUtils.transformPoint(matrix, corner)).toList();
  return Path()..addPolygon(corners, true);
}

/// The page being turned away. Only its leaf is drawn once it lifts: the
/// new page over it shows everywhere the leaf is not. The leaf darkens as it
/// turns from the light. The tree keeps one shape throughout, so the page
/// keeps its state.
class _LiftingLeaf extends StatelessWidget {
  const _LiftingLeaf({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final leaf = _leafOf(_geometryOf(context, constraints.biggest));
      return AnimatedBuilder(
        animation: animation,
        child: RepaintBoundary(child: child),
        builder: (context, page) {
          final t = animation.value;
          final lifting = t > 0;
          return IgnorePointer(
            ignoring: lifting,
            child: Transform(
              transform: lifting ? _liftMatrix(leaf, t) : Matrix4.identity(),
              child: ClipRect(
                clipper: _RectClipper(leaf),
                clipBehavior: lifting ? Clip.hardEdge : Clip.none,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    page!,
                    Positioned.fromRect(
                      rect: leaf,
                      child: ColoredBox(
                        color: Color.fromRGBO(
                          0,
                          0,
                          0,
                          0.28 * Curves.easeIn.transform(t),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

/// The new page under a turning leaf: shown everywhere the leaf no longer
/// covers, with a soft shadow where the leaf is still lifting.
class _UnderTurningLeaf extends StatelessWidget {
  const _UnderTurningLeaf({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final leaf = _leafOf(_geometryOf(context, constraints.biggest));
      return ClipPath(
        clipper: _OutsideLiftedLeaf(leaf, animation),
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: child),
            Positioned.fromRect(
              rect: leaf,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  animation: animation,
                  builder: (context, _) => ColoredBox(
                    color: Color.fromRGBO(
                      0,
                      0,
                      0,
                      0.22 * (1 - animation.value),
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

/// The book screen opening from the menu: the closed book fades in over the
/// menu, then its cover swings open on the left edge toward the reader.
class _OpeningCover extends StatelessWidget {
  const _OpeningCover({required this.animation, required this.child});

  final Animation<double> animation;
  final Widget child;

  static const _fadeShare = BookPageTransitionsBuilder.fadeShare;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final book = _geometryOf(context, constraints.biggest).book;
      final opacity = CurvedAnimation(
        parent: animation,
        curve: const Interval(0, _fadeShare, curve: Curves.easeOut),
      );
      return FadeTransition(
        opacity: opacity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(child: child),
            IgnorePointer(
              child: AnimatedBuilder(
                animation: animation,
                builder: (context, _) {
                  final swing =
                      ((animation.value - _fadeShare) / (1 - _fadeShare)).clamp(
                        0.0,
                        1.0,
                      );
                  if (swing >= 1) return const SizedBox.shrink();
                  return Transform(
                    transform: _liftMatrix(book, swing),
                    child: Stack(
                      children: [
                        Positioned.fromRect(
                          rect: book,
                          child: _Cover(
                            shade: 0.35 * Curves.easeIn.transform(swing),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// The oxblood front cover, stretched as a nine-patch that keeps its
/// 50-pixel border and brass corners (docs/art/README.md).
class _Cover extends StatelessWidget {
  const _Cover({required this.shade});

  final double shade;

  static const _slice = Rect.fromLTRB(50, 50, 310, 445);

  @override
  Widget build(BuildContext context) => DecoratedBox(
    key: const Key('book-cover'),
    decoration: const BoxDecoration(
      image: DecorationImage(
        image: AssetImage(BookArt.cover),
        centerSlice: _slice,
        fit: BoxFit.fill,
      ),
    ),
    child: ColoredBox(color: Color.fromRGBO(0, 0, 0, shade)),
  );
}

/// Exactly [rect].
class _RectClipper extends CustomClipper<Rect> {
  const _RectClipper(this.rect);

  final Rect rect;

  @override
  Rect getClip(Size size) => rect;

  @override
  bool shouldReclip(_RectClipper oldClipper) => rect != oldClipper.rect;
}

/// Everything on screen except where the old leaf still is, lifted by the
/// incoming route's [animation].
class _OutsideLiftedLeaf extends CustomClipper<Path> {
  _OutsideLiftedLeaf(this.leaf, this.animation) : super(reclip: animation);

  final Rect leaf;
  final Animation<double> animation;

  @override
  Path getClip(Size size) {
    final screen = Path()..addRect(Offset.zero & size);
    final t = animation.value;
    if (t >= 1) return screen;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(screen, Offset.zero)
      ..addPath(_liftedOutline(leaf, t), Offset.zero);
  }

  @override
  bool shouldReclip(_OutsideLiftedLeaf oldClipper) =>
      leaf != oldClipper.leaf || animation != oldClipper.animation;
}
