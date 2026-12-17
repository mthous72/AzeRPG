// The bundled fonts, their licenses and pubspec.yaml agree, and the fonts
// stay inside the size budget (#332).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The most the bundled font files may total: 1.5 MiB.
const fontBudgetBytes = 1536 * 1024;

/// The font files under assets/fonts, as pubspec.yaml names them.
Map<String, int> _bundledFonts() => {
  for (final file
      in Directory('assets/fonts')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.toLowerCase().endsWith('.ttf')))
    file.path.replaceAll(r'\', '/'): file.lengthSync(),
};

/// The folders under assets/fonts, one per font family.
List<Directory> _fontFolders() =>
    Directory('assets/fonts').listSync().whereType<Directory>().toList();

void main() {
  final pubspec = File('pubspec.yaml').readAsStringSync();

  /// The font files pubspec.yaml declares.
  final declared = [
    for (final match in RegExp(
      r'^\s*- asset:\s*(\S+)\s*$',
      multiLine: true,
    ).allMatches(pubspec))
      match.group(1)!,
  ];

  test('every bundled font file is declared in pubspec.yaml', () {
    final fonts = _bundledFonts();
    expect(fonts, isNotEmpty);
    expect(fonts.keys.toSet(), declared.toSet());
  });

  test('every font pubspec.yaml declares exists', () {
    expect(declared, isNotEmpty);
    for (final asset in declared) {
      expect(File(asset).existsSync(), isTrue, reason: '$asset is missing');
    }
  });

  test('the fonts stay inside the size budget', () {
    final fonts = _bundledFonts();
    final total = fonts.values.fold<int>(0, (sum, size) => sum + size);
    final sizes = [
      for (final font in fonts.entries) '${font.key}: ${font.value} bytes',
    ].join('\n');
    expect(
      total,
      lessThanOrEqualTo(fontBudgetBytes),
      reason:
          'The fonts total $total bytes; the budget is '
          '$fontBudgetBytes.\n$sizes',
    );
  });

  test('each font ships with its license', () {
    final folders = _fontFolders();
    expect(folders, isNotEmpty);
    for (final folder in folders) {
      final path = '${folder.path.replaceAll(r'\', '/')}/OFL.txt';
      final license = File(path);
      expect(license.existsSync(), isTrue, reason: '$path is missing');
      expect(
        license.readAsStringSync(),
        contains('SIL Open Font License, Version 1.1'),
        reason: path,
      );
      expect(
        pubspec,
        matches(RegExp('^\\s*- ${RegExp.escape(path)}\\s*\$', multiLine: true)),
        reason: '$path is not listed under assets: in pubspec.yaml',
      );
    }
  });

  test('the credits file names each font family', () {
    final credits = File('../CREDITS.md').readAsStringSync();
    for (final family in ['IM Fell English', 'Spectral']) {
      expect(credits, contains(family));
    }
  });
}
