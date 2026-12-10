// The open-book geometry (#335): the spread breakpoint, the page and text
// rects, and that text never runs into the spine or the frame.
import 'dart:ui';

import 'package:azerpg_client/theme/open_book.dart';
import 'package:flutter_test/flutter_test.dart';

BookGeometry _of(double width, double height, {bool hasChrome = true}) =>
    BookGeometry.of(Rect.fromLTWH(0, 0, width, height), hasChrome: hasChrome);

void main() {
  test('the book becomes a spread at 720 logical pixels', () {
    expect(_of(719, 600).layout, BookLayout.single);
    expect(_of(720, 600).layout, BookLayout.spread);
    expect(_of(412, 915).layout, BookLayout.single);
    expect(_of(915, 412).layout, BookLayout.spread);
  });

  for (final hasChrome in [true, false]) {
    test(
        'a 1280x720 spread keeps text clear of the spine '
        '(chrome: $hasChrome)', () {
      final geometry = _of(1280, 720, hasChrome: hasChrome);
      final book = geometry.book;
      final spine = geometry.spine;

      expect(geometry.pages, hasLength(2));
      expect(geometry.text, hasLength(2));
      expect(geometry.pages[0].right, spine.left);
      expect(geometry.pages[1].left, spine.right);
      expect(spine.width, BookArt.spineWidth);
      expect(spine.center.dx, closeTo(book.center.dx, 1));

      final [left, right] = geometry.text;
      expect(spine.left - left.right, greaterThanOrEqualTo(16));
      expect(right.left - spine.right, greaterThanOrEqualTo(16));
      expect(left.left - book.left, greaterThanOrEqualTo(56));
      expect(book.right - right.right, greaterThanOrEqualTo(56));
      expect(left.top - book.top, greaterThanOrEqualTo(34 + 16));
      expect(book.bottom - left.bottom, greaterThanOrEqualTo(34 + 16));
      expect(geometry.pages[0].width, closeTo(geometry.pages[1].width, 1));
      expect(left.width, closeTo(right.width, 1));
    });
  }

  test('a 412x915 phone shows one page with the spine at the left', () {
    final geometry = _of(412, 915);
    final book = geometry.book;

    expect(geometry.pages, hasLength(1));
    expect(geometry.spine.left, book.left);
    expect(geometry.pages.single.left, book.left + 26);
    expect(geometry.pages.single.right, book.right - 40);
    expect(geometry.text.single.left, book.left + 42);
    expect(geometry.text.single.right, book.right - 56);
    expect(geometry.text.single.top, geometry.pages.single.top + 48);
  });

  test('the page fill sits 8 pixels inside the book', () {
    final geometry = _of(1280, 720);
    expect(geometry.pageFill, geometry.book.deflate(8));
  });

  test('a very wide window caps the book and centres it', () {
    final geometry = _of(2560, 900);
    expect(geometry.book.width, BookGeometry.maxBookWidth);
    expect(geometry.book.center.dx, closeTo(1280, 1));
  });

  test('the book sits on whole logical pixels', () {
    final geometry = _of(1001, 777);
    expect(geometry.book.left, geometry.book.left.roundToDouble());
    expect(geometry.book.top, geometry.book.top.roundToDouble());
    expect(geometry.spine.left, geometry.spine.left.roundToDouble());
  });

  test('a tiny window never makes a negative rect', () {
    for (final geometry in [_of(100, 80), _of(0, 0), _of(10, 400)]) {
      final rects = [
        geometry.book,
        geometry.pageFill,
        geometry.spine,
        ...geometry.pages,
        ...geometry.text,
      ];
      for (final rect in rects) {
        expect(rect.width, greaterThanOrEqualTo(0), reason: '$rect');
        expect(rect.height, greaterThanOrEqualTo(0), reason: '$rect');
      }
    }
  });
}
