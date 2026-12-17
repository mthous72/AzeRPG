// The character-card fixtures give the expected results on the device
// (#197). The retired backend's importers ran the same files until #304.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:flutter_test/flutter_test.dart';

const _characterKeys = [
  'name',
  'role',
  'description',
  'aliases',
  'goals',
  'personality',
  'mechanical',
  'extensions',
];
const _provenanceKeys = ['source_format', 'source_name', 'repair_status'];
const _diagnosticKeys = [
  'code',
  'severity',
  'message',
  'field_path',
  'source_section',
  'requires_review',
];

/// [value] without null or empty entries, as both test suites compare it.
Object? _prune(Object? value) {
  bool empty(Object? item) =>
      item == null ||
      item == '' ||
      (item is List && item.isEmpty) ||
      (item is Map && item.isEmpty);
  return switch (value) {
    final Map<dynamic, dynamic> map => {
      for (final MapEntry(:key, :value) in map.entries)
        if (_prune(value) case final item when !empty(item)) key: item,
    },
    final List<dynamic> list => [for (final item in list) _prune(item)],
    _ => value,
  };
}

/// The parts of a parsed card that the backend and the device must agree on.
Map<String, dynamic> normalize(Map<String, dynamic> card) {
  final character = card['character'] as Map<String, dynamic>;
  final provenance = character['provenance'] as Map<String, dynamic>;
  return jsonDecode(
    jsonEncode(
      _prune({
        'character': {
          for (final key in _characterKeys) key: character[key],
          'provenance': {
            for (final key in _provenanceKeys) key: provenance[key],
          },
        },
        'diagnostics': [
          for (final diagnostic in card['diagnostics'] as List)
            {for (final key in _diagnosticKeys) key: diagnostic[key]},
        ],
      }),
    ),
  ) as Map<String, dynamic>;
}

void main() {
  final fixtures = Directory('../fixtures/character_cards');
  final cards =
      fixtures
          .listSync()
          .whereType<File>()
          .where((file) => !file.path.endsWith('.expected.json'))
          .where((file) => file.uri.pathSegments.last != 'README.md')
          .where(
            (file) => const [
              '.json',
              '.md',
              '.png',
            ].any((suffix) => file.path.endsWith(suffix)),
          )
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  final parser = LocalCardParser();

  test('the fixtures are found', () {
    expect(cards.length, greaterThanOrEqualTo(20));
  });

  for (final card in cards) {
    final name = card.uri.pathSegments.last;
    test(name, () {
      final parsed = switch (name.split('.').last) {
        'png' => parser.parsePng(card.readAsBytesSync(), sourceName: name),
        'md' => parser.parseMarkdown(card.readAsStringSync(), sourceName: name),
        _ => parser.parseJson(card.readAsStringSync(), sourceName: name),
      };
      final expected = jsonDecode(
        File('${card.path}.expected.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final actual = normalize(parsed);
      // A message that differs by platform (such as a JSON syntax error) is
      // left out of the expected result and not compared.
      final want = expected['diagnostics'] as List? ?? const [];
      final got = actual['diagnostics'] as List? ?? const [];
      for (var i = 0; i < want.length && i < got.length; i++) {
        if (!(want[i] as Map).containsKey('message')) {
          (got[i] as Map).remove('message');
        }
      }
      expect(actual, expected);
    });
  }
}
