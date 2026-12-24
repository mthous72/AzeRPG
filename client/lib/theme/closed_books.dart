// The main menu's table (#337): closed old books on the walnut desk, the
// app's title on the top cover, and the menu on a parchment card laid on
// them. See docs/design/storybook-theme.md.
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'open_book.dart';
import 'storybook_theme.dart';

/// The closed-book art pieces (#333) the main menu draws. See
/// docs/art/README.md.
abstract final class ClosedBookArt {
  static const _dir = 'assets/images/book';
  static const oxblood = '$_dir/cover-oxblood-closed.webp';
  static const green = '$_dir/campaign-green.webp';
  static const brown = '$_dir/campaign-brown.webp';

  /// Every piece the menu draws (test/book_art_test.dart checks each is
  /// declared in pubspec.yaml).
  static const all = [oxblood, green, brown];

  /// Width over height of the closed books (360 × 527 at 1x).
  static const double aspect = 360 / 527;
}

/// Where the books, the title and the menu card go for a given size. Pure
/// arithmetic, so tests can check the card stays on screen.
@immutable
class ClosedBooksGeometry {
  const ClosedBooksGeometry._({
    required this.wide,
    required this.oxblood,
    required this.title,
    required this.card,
    required this.green,
    required this.brown,
  });

  /// The books laid in [available].
  ///
  /// Wide (a window, or a phone in landscape): the oxblood book at the left,
  /// the two campaign books behind at the top right, and the card laid over
  /// the oxblood book's right edge. Narrow (a phone in portrait): one book
  /// filling the screen, the card on the lower part of its cover.
  factory ClosedBooksGeometry.of(Rect available) {
    final wide =
        available.width >= BookGeometry.spreadWidth &&
        available.width >= available.height;
    const margin = StorybookSpacing.large;
    final area = available.deflate(wide ? margin : StorybookSpacing.small);
    final w = math.max(0.0, area.width), h = math.max(0.0, area.height);

    if (!wide) {
      final height = math.min(h, w / ClosedBookArt.aspect);
      final width = height * ClosedBookArt.aspect;
      final book = Rect.fromLTWH(
        area.left + (w - width) / 2,
        area.top + (h - height) / 2,
        width,
        height,
      );
      // On a tall phone the campaign books lie under the top one, showing
      // above and below it, so the books fill the screen.
      final spare = (h - height) / 2;
      final stacked = spare > height * 0.08;
      final shift = math.min(spare, height * 0.3);
      return ClosedBooksGeometry._(
        wide: false,
        oxblood: book,
        title: _part(book, 0.2, 0.08, 0.88, 0.26),
        card: _part(book, 0.12, 0.29, 0.88, 0.87),
        green: stacked ? book.translate(width * 0.03, -shift) : null,
        brown: stacked ? book.translate(-width * 0.02, shift) : null,
      );
    }

    final height = math.min(h * 0.94, w * 0.45 / ClosedBookArt.aspect);
    final book = Rect.fromLTWH(
      area.left + w * 0.04,
      area.top + (h - height) / 2,
      height * ClosedBookArt.aspect,
      height,
    );
    final cardLeft = book.left + book.width * 0.82;
    final card = Rect.fromLTRB(
      cardLeft,
      area.top + h * 0.38,
      math.max(
        cardLeft,
        math.min(area.right - w * 0.03, cardLeft + maxCardWidth),
      ),
      area.bottom - h * 0.02,
    );
    Rect behind(double left, double top, double scale) =>
        Rect.fromLTWH(left, top, h * scale * ClosedBookArt.aspect, h * scale);
    return ClosedBooksGeometry._(
      wide: true,
      oxblood: book,
      title: _part(book, 0.2, 0.12, 0.8, 0.34),
      card: card,
      green: behind(card.left + card.width * 0.04, area.top, 0.5),
      brown: behind(card.left + card.width * 0.46, area.top + h * 0.04, 0.46),
    );
  }

  /// The widest the card gets; wider windows show more desk.
  static const double maxCardWidth = 600;

  final bool wide;

  /// The top book, whose cover carries the title.
  final Rect oxblood;

  /// The title plate on the top cover.
  final Rect title;

  /// The room for the parchment card holding the menu. The card takes the
  /// height its content needs, centred here, and scrolls past it.
  final Rect card;

  /// The campaign books behind, in the wide layout only.
  final Rect? green;
  final Rect? brown;

  /// A part of [rect] given as fractions of its width and height.
  static Rect _part(
    Rect rect,
    double left,
    double top,
    double right,
    double bottom,
  ) => Rect.fromLTRB(
    rect.left + rect.width * left,
    rect.top + rect.height * top,
    rect.left + rect.width * right,
    rect.top + rect.height * bottom,
  );
}

/// The main menu's scene (#337): closed books on the desk with [title] on
/// the top cover and [menu] on a parchment card. The art is decoration only;
/// the title and the menu are live text and real controls. Use it in place
/// of a Scaffold with an AppBar.
class ClosedBooks extends StatelessWidget {
  const ClosedBooks({
    required this.title,
    required this.menu,
    this.footer,
    super.key,
  });

  /// The app's name, written on the top cover and read as the page title.
  final String title;

  /// The card's content. It scrolls when it does not fit, as at large text.
  final Widget menu;

  /// A strip of desk below the books, such as a banner (#1092). The books are
  /// laid in the room above it, so it covers nothing.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final art = theme.extension<StorybookArt>();
    const clear = Color(0x00000000);
    final deskTint = art?.deskTint ?? clear;
    final pageTint = art?.pageTint ?? clear;

    return Scaffold(
      backgroundColor: _deskFallback,
      body: _withFooter(
        context,
        deskTint,
        LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            final available = MediaQuery.paddingOf(context)
                .deflateRect(Offset.zero & size);
            final geometry = ClosedBooksGeometry.of(
              Rect.fromLTWH(
                available.left,
                available.top,
                math.max(0, available.width),
                math.max(0, available.height),
              ),
            );

            Widget scene = Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage(BookArt.desk),
                        repeat: ImageRepeat.repeat,
                        fit: BoxFit.none,
                        alignment: Alignment.topLeft,
                      ),
                    ),
                  ),
                ),
                if (geometry.green case final rect?)
                  _book(
                    ClosedBookArt.green,
                    rect,
                    geometry.wide ? -0.035 : 0.04,
                  ),
                if (geometry.brown case final rect?)
                  _book(
                    ClosedBookArt.brown,
                    rect,
                    geometry.wide ? 0.05 : -0.03,
                  ),
                _book(ClosedBookArt.oxblood, geometry.oxblood, 0),
              ],
            );
            if (deskTint.a > 0) {
              scene = ColorFiltered(
                colorFilter: ColorFilter.mode(deskTint, BlendMode.srcATop),
                child: scene,
              );
            }

            return Stack(
              children: [
                Positioned.fill(
                  child: RepaintBoundary(child: ExcludeSemantics(child: scene)),
                ),
                Positioned.fromRect(
                  rect: geometry.title,
                  child: _CoverTitle(title: title),
                ),
                Positioned.fromRect(
                  rect: geometry.card,
                  child: Center(
                    child: _Card(pageTint: pageTint, child: menu),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _withFooter(BuildContext context, Color deskTint, Widget books) {
    final below = footer;
    if (below == null) return books;
    return Column(
      children: [
        Expanded(
          // The footer is at the bottom edge, not the books.
          child: MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: books,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            image: DecorationImage(
              image: AssetImage(BookArt.desk),
              repeat: ImageRepeat.repeat,
              fit: BoxFit.none,
              alignment: Alignment.bottomLeft,
              colorFilter: deskTint.a > 0
                  ? ColorFilter.mode(deskTint, BlendMode.srcATop)
                  : null,
            ),
          ),
          child: SafeArea(top: false, child: below),
        ),
      ],
    );
  }

  /// A closed book, kept to its aspect, turned by [angle] radians.
  static Widget _book(String asset, Rect rect, double angle) =>
      Positioned.fromRect(
        rect: rect,
        child: Transform.rotate(
          angle: angle,
          child: Image.asset(asset, fit: BoxFit.contain),
        ),
      );
}

/// The walnut desk's average color, shown until the desk image decodes.
const _deskFallback = Color(0xFF422414);

/// Gold tooling on the oxblood leather.
const _gilt = Color(0xFFE7C67C);

/// The title tooled into the top cover. It names the route for screen
/// readers, as a page heading does in the open book.
class _CoverTitle extends StatelessWidget {
  const _CoverTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      namesRoute: true,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: StorybookFonts.heading,
            fontSize: 72,
            color: _gilt,
            shadows: [
              Shadow(color: Color(0xCC2A0A0C), offset: Offset(0, 2)),
              Shadow(color: Color(0x66FFF2C8), offset: Offset(0, -1)),
            ],
          ),
        ),
      ),
    );
  }
}

/// A parchment card laid on the books, holding the menu.
class _Card extends StatelessWidget {
  const _Card({required this.pageTint, required this.child});

  final Color pageTint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        image: DecorationImage(
          image: AssetImage(BookArt.page),
          repeat: ImageRepeat.repeat,
          fit: BoxFit.none,
          alignment: Alignment.topLeft,
          colorFilter: pageTint.a > 0
              ? ColorFilter.mode(pageTint, BlendMode.srcATop)
              : null,
        ),
        borderRadius: const BorderRadius.all(StorybookRadii.small),
        border: Border.all(color: colors.outlineVariant),
        boxShadow: const [
          BoxShadow(
            color: Color(0x80000000),
            blurRadius: 12,
            offset: Offset(2, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.all(StorybookRadii.small),
        // Ink from the buttons draws on the card.
        child: Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
            primary: false,
            padding: StorybookSpacing.pageMargin,
            child: child,
          ),
        ),
      ),
    );
  }
}
