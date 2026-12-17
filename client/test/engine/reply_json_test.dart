// Finding the JSON object in a model's whole reply (#408).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const object = '{"acts": [{"title": "One"}], "n": 2}';

  Map<String, dynamic> read(String raw, [Set<String>? repairs]) =>
      readReplyObject(raw, repairs: repairs);

  test('a plain object, or one in a fence around the whole reply, is read', () {
    for (final raw in [
      object,
      '  $object\n',
      '```json\n$object\n```',
      '```\n$object\n```\n',
    ]) {
      final repairs = <String>{};
      expect(read(raw, repairs)['n'], 2, reason: raw);
      expect(repairs, isEmpty, reason: raw);
    }
  });

  test('prose before or after the object is ignored', () {
    for (final raw in [
      'Here is the campaign outline you requested:\n\n$object',
      '$object\n\nI hope this helps!',
      'Sure! $object Enjoy.',
    ]) {
      final repairs = <String>{};
      expect(read(raw, repairs)['n'], 2, reason: raw);
      expect(repairs, {surroundingTextRemoved}, reason: raw);
    }
  });

  test('a fence followed by prose is read', () {
    final repairs = <String>{};
    final reply = read(
      '```json\n$object\n```\nLet me know if you would like any changes!',
      repairs,
    );

    expect(reply['acts'], [
      {'title': 'One'},
    ]);
    expect(repairs, {surroundingTextRemoved});
  });

  test('braces and quotes inside strings do not end the object', () {
    const tricky = r'{"title": "A } brace { and \"quotes\" \\", "n": 1}';

    final reply = read('Outline: $tricky Done.');

    expect(reply['title'], r'A } brace { and "quotes" \');
    expect(reply['n'], 1);
  });

  test('an early brace in prose that is not JSON is skipped', () {
    final repairs = <String>{};

    final reply = read('Here {is} the outline: $object', repairs);

    expect(reply['n'], 2);
    expect(repairs, {surroundingTextRemoved});
  });

  test('the search gives up after the first opening braces', () {
    final noise = List.filled(3, '{x}').join(' ');

    expect(
      () => readReplyObject('$noise $object', maxStarts: 3),
      throwsFormatException,
    );
    expect(readReplyObject('$noise $object', maxStarts: 4)['n'], 2);
  });

  test('balancedObjectEnd finds the closing brace, or null when cut off', () {
    const nested = '{"a": {"b": [1, {"c": 2}]}}';
    expect(balancedObjectEnd('x $nested y', 2), 2 + nested.length);

    const braceInString = r'{"t": "a } b \" {"} tail';
    expect(balancedObjectEnd(braceInString, 0), braceInString.indexOf(' tail'));

    expect(balancedObjectEnd('{"a": {"b": 1}', 0), isNull);
  });

  group('refused', () {
    for (final (name, raw) in [
      ('no object', 'Here is your outline!'),
      ('a top-level array', '[$object]'),
      ('a bare value', '"text"'),
      ('truncated JSON', '{"acts": [{"title": "One"}, {"ti'),
      ('a trailing comma', '{"acts": [], }'),
      ('a trailing comma after prose', 'Outline: {"a": 1,}'),
      ('single quotes', "{'acts': []}"),
    ]) {
      test(name, () {
        expect(() => read(raw), throwsFormatException);
      });
    }
  });
}
