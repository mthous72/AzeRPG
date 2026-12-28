// The age check on imported cards and lorebooks (#1333) and two ways the
// card age was misread (#1316). The unsafe samples are bare tag words.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:azerpg_client/services/card_import/lorebook_reader.dart';
import 'package:azerpg_client/services/places/lorebook_importer.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> card(String description, {String name = 'Mia Vale'}) => {
  'name': name,
  'description': description,
};

Map<String, dynamic> book(String content) => {
  'entries': [
    {
      'name': 'Entry',
      'keys': ['entry'],
      'content': content,
    },
  ],
};

void main() {
  test('a passage with a stated child and a sexual tag is unsafe', () {
    for (final text in [
      'Age: 12. Tags: nsfw.',
      'A 15-year-old. Tags: erotic.',
      'Age(16) Tags: kinks',
      'An elementary school pupil. Tags: lewd.',
    ]) {
      expect(unsafePassage(text), isTrue, reason: text);
    }
  });

  test('a passage without both is left alone', () {
    for (final text in [
      'A 12-year-old apprentice who keeps the stables.',
      'Age: 25. Tags: nsfw.',
      'They have known each other since they were children. Tags: nsfw.',
      'Military service starts at age 16.',
      'A 120 year old tower. Tags: nsfw.',
      'Age: 17.5 is a house number. Tags: nsfw.',
    ]) {
      expect(unsafePassage(text), isFalse, reason: text);
    }
  });

  test('a card is refused for an entry, a paragraph or a child', () {
    expect(
      unsafeCard(card('An innkeeper.'), entries: ['Age: 12. Tags: nsfw.']),
      isTrue,
    );
    expect(unsafeCard(card('Intro.\nAge: 12. Tags: nsfw.')), isTrue);
    expect(unsafeCard(card('Age: 15\nOther line.\nTags: nsfw')), isTrue);
    expect(unsafeCard(card('Age: 25\nTags: nsfw')), isFalse);
    expect(unsafeCard(card('Age: 15\nKeeps the stables.')), isFalse);
  });

  test('import refuses the whole card or lorebook', () {
    final json = jsonEncode({
      'data': {
        ...card('An innkeeper.'),
        'character_book': book('Age: 12. Tags: nsfw.'),
      },
    });
    expect(
      () => LocalCardParser().parseJson(json, sourceName: 'a.json'),
      throwsA(isA<UnsafeImportException>()),
    );
    expect(
      () => LorebookImporter.read(
        Uint8List.fromList(
          utf8.encode(jsonEncode(book('Age: 12. Tags: nsfw.'))),
        ),
        fileName: 'a.json',
      ),
      throwsA(isA<LorebookImportException>()),
    );
  });

  test('a place in a family is not a child', () {
    for (final text in [
      'Mia is an only child.',
      'She is the eldest child.',
      'Mia is their youngest child.',
    ]) {
      expect(isMinor(card(text)), isFalse, reason: text);
    }
    for (final text in [
      'Mia is a child.',
      'She is still a kid.',
      'Mia is a high school student.',
      'Mia is a shy little girl.',
      'She is a first grade student.',
    ]) {
      expect(isMinor(card(text)), isTrue, reason: text);
    }
  });

  test('an age after descriptive words is read', () {
    expect(
      characterAge(card('Mia is a perpetually tired 19-year-old student.')),
      19,
    );
    expect(characterAge(card('Mia is a shy, quiet 16-year-old.')), 16);
    for (final text in [
      'Mia is a mother of a 7-year-old.',
      'She is a nanny for a 5-year-old.',
      'Mia is a single parent raising her 9-year-old.',
      'She is a lot like most 30-year-old people.',
    ]) {
      expect(characterAge(card(text)), isNull, reason: text);
    }
  });
}
