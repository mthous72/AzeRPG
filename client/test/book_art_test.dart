// The open-book art (#333, #335): pubspec.yaml declares every piece the
// frame draws, each piece ships at every density, and the art stays inside
// the M7 budget.
import 'dart:io';

import 'package:azerpg_client/theme/closed_books.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:flutter_test/flutter_test.dart';

/// The most the files under assets/images/book may total (the M7 art
/// budget, which #363 and #367 must also respect).
const artBudgetBytes = 3000000;

const _bookDir = 'assets/images/book';

/// The densities Flutter picks from beside the 1x file.
const _densities = ['', '2.0x/', '3.0x/'];

/// The same asset at a density folder ('' is 1x).
String _atDensity(String asset, String density) {
  final slash = asset.lastIndexOf('/');
  return '${asset.substring(0, slash + 1)}$density${asset.substring(slash + 1)}';
}

void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  /// The plain assets pubspec.yaml lists (not fonts).
  final declared = [
    for (final match in RegExp(
      r'^\s*- (assets/\S+)\s*$',
      multiLine: true,
    ).allMatches(pubspec))
      match.group(1)!,
  ];

  test('every frame piece is declared and ships at every density', () {
    expect(BookArt.all, hasLength(22));
    for (final asset in BookArt.all) {
      expect(
        declared,
        contains(asset),
        reason: '$asset is not listed under assets: in pubspec.yaml',
      );
      for (final density in _densities) {
        final path = _atDensity(asset, density);
        expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      }
    }
  });

  test('every closed book the menu draws is declared at every density', () {
    for (final asset in ClosedBookArt.all) {
      expect(
        declared,
        contains(asset),
        reason: '$asset is not listed under assets: in pubspec.yaml',
      );
      for (final density in _densities) {
        final path = _atDensity(asset, density);
        expect(File(path).existsSync(), isTrue, reason: '$path is missing');
      }
    }
  });

  test('every book asset pubspec.yaml declares exists', () {
    final book = declared.where((asset) => asset.startsWith('$_bookDir/'));
    expect(book, isNotEmpty);
    for (final asset in book) {
      expect(File(asset).existsSync(), isTrue, reason: '$asset is missing');
    }
  });

  test('the book art stays inside the size budget', () {
    final files = {
      for (final file in Directory(
        _bookDir,
      ).listSync(recursive: true).whereType<File>())
        file.path.replaceAll(r'\', '/'): file.lengthSync(),
    };
    expect(files, isNotEmpty);
    final total = files.values.fold<int>(0, (sum, size) => sum + size);
    final largest =
        (files.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
            .take(10)
            .map((file) => '${file.key}: ${file.value} bytes')
            .join('\n');
    expect(
      total,
      lessThanOrEqualTo(artBudgetBytes),
      reason:
          'The book art totals $total bytes; the budget is '
          '$artBudgetBytes. Largest files:\n$largest',
    );
  });
}
