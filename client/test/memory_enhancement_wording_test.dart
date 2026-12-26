// Memory enhancement is the one name players read (#1167).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const files = [
    'lib/screens/widgets/meaning_memory_settings.dart',
    'lib/screens/widgets/memory_model_banner.dart',
    'lib/screens/memory_model_page.dart',
    'lib/screens/get_started_page.dart',
    'lib/services/memory/meaning_search.dart',
  ];
  final literal = RegExp(r"'((?:[^'\\]|\\.)*)'");
  // Words for how it works, not what it does for the player.
  final jargon = RegExp(
    r'embedding|vector|meaning search|memory model|\bmodel\b(?! that write)',
    caseSensitive: false,
  );

  test('the screens use no technical words for it', () {
    final found = <String>[];
    for (final path in files) {
      final source = File(path)
          .readAsStringSync()
          .replaceAll(RegExp(r'^\s*(//|import ).*$', multiLine: true), '')
          .replaceAll(RegExp(r'debugPrint\([^;]*;'), '');
      for (final match in literal.allMatches(source)) {
        final text = match[1]!;
        // Keys, setting names and folders have no spaces.
        if (text.contains(' ') && jargon.hasMatch(text)) found.add(text);
      }
    }
    expect(found, isEmpty);
  });
}
