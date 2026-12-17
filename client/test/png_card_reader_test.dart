import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:azerpg_client/services/card_import/png_card_reader.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/png_fixtures.dart';

void main() {
  const reader = PngCardReader();

  Matcher failsWith(PngCardError error) =>
      throwsA(isA<PngCardException>().having((e) => e.error, 'error', error));

  Map<String, dynamic> decoded(PngCardPayload payload) =>
      jsonDecode(payload.json) as Map<String, dynamic>;

  group('valid payloads', () {
    test('reads Base64 chara from tEXt', () {
      final png =
          (PngBuilder()
                ..image()
                ..tEXt('chara', charaPayload(charaCardV2())))
              .build();
      final payload = reader.read(png);
      expect(payload.keyword, 'chara');
      expect(decoded(payload)['data']['name'], 'Mara');
    });

    test('reads compressed zTXt and iTXt chunks', () {
      for (final builder in [
        PngBuilder()..zTXt('chara', charaPayload(charaCardV2(name: 'Zed'))),
        PngBuilder()..iTXt(
          'chara',
          charaPayload(charaCardV2(name: 'Zed')),
          compressed: true,
        ),
        PngBuilder()..iTXt('chara', charaPayload(charaCardV2(name: 'Zed'))),
      ]) {
        builder.image();
        expect(decoded(reader.read(builder.build()))['data']['name'], 'Zed');
      }
    });

    test('prefers ccv3 over chara and matches keywords case-insensitively', () {
      final png =
          (PngBuilder()
                ..tEXt('Chara', charaPayload(charaCardV2(name: 'Old')))
                ..tEXt('CCV3', charaPayload(charaCardV2(name: 'New'))))
              .build();
      final payload = reader.read(png);
      expect(payload.keyword, 'ccv3');
      expect(decoded(payload)['data']['name'], 'New');
    });

    test('accepts raw JSON text for backend compatibility', () {
      final png = (PngBuilder()..tEXt('chara', '{"name":"Raw"}')).build();
      expect(decoded(reader.read(png))['name'], 'Raw');
    });

    test('ignores unrelated text chunks and trailing bytes after IEND', () {
      final png =
          (PngBuilder()
                ..tEXt('Software', 'Paint')
                ..tEXt('chara', charaPayload(charaCardV2())))
              .build();
      final withTrailer = Uint8List.fromList([...png, 1, 2, 3]);
      expect(decoded(reader.read(withTrailer))['data']['name'], 'Mara');
    });
  });

  group('rejects', () {
    test('files that are not PNGs', () {
      expect(
        () => reader.read(Uint8List.fromList(utf8.encode('{"a":1}'))),
        failsWith(PngCardError.notPng),
      );
      expect(() => reader.read(Uint8List(0)), failsWith(PngCardError.notPng));
    });

    test('PNGs without card metadata', () {
      final png =
          (PngBuilder()
                ..image()
                ..tEXt('Comment', 'hello'))
              .build();
      expect(() => reader.read(png), failsWith(PngCardError.missingMetadata));
    });

    test('truncated files and chunks', () {
      final png = (PngBuilder()..tEXt('chara', charaPayload(charaCardV2())))
          .build();
      expect(
        () => reader.read(png.sublist(0, png.length - 20)),
        failsWith(PngCardError.malformed),
      );
      final noEnd = (PngBuilder()..tEXt('chara', charaPayload(charaCardV2())))
          .build(end: false);
      expect(() => reader.read(noEnd), failsWith(PngCardError.malformed));
    });

    test('a declared chunk length larger than the file', () {
      final png = (PngBuilder()..tEXt('chara', 'x')).build();
      final view = ByteData.sublistView(png);
      view.setUint32(8, 0xFFFFFFF0);
      expect(() => reader.read(png), failsWith(PngCardError.malformed));
    });

    test('text chunks with a bad CRC', () {
      final png = (PngBuilder()..tEXt('chara', charaPayload(charaCardV2())))
          .build(corruptCrcOf: 'tEXt');
      expect(() => reader.read(png), failsWith(PngCardError.malformed));
    });

    test('malformed text chunk structure', () {
      for (final data in [
        utf8.encode('no-separator'), // tEXt keyword never terminated
        [0, ...utf8.encode('empty keyword')],
      ]) {
        final png = (PngBuilder()..chunk('tEXt', data)).build();
        expect(() => reader.read(png), failsWith(PngCardError.malformed));
      }
      final badZ =
          (PngBuilder()
                ..chunk('zTXt', [...latin1.encode('chara'), 0, 0, 1, 2, 3]))
              .build();
      expect(() => reader.read(badZ), failsWith(PngCardError.malformed));
      final badMethod =
          (PngBuilder()
                ..chunk('zTXt', [...latin1.encode('chara'), 0, 7, 1, 2, 3]))
              .build();
      expect(() => reader.read(badMethod), failsWith(PngCardError.malformed));
    });

    test('skips chunks that hold no JSON, as the backend does', () {
      for (final text in [
        'not base64 !!!',
        base64Encode(utf8.encode('not json')),
      ]) {
        final png = (PngBuilder()..tEXt('chara', text)).build();
        expect(() => reader.read(png), failsWith(PngCardError.missingMetadata));
      }
    });

    test('falls back to any text chunk that holds JSON', () {
      final png =
          (PngBuilder()
                ..tEXt('chara', 'not base64 !!!')
                ..tEXt('Comment', 'Made with a paint program')
                ..tEXt('Character', '{"name":"Ari"}'))
              .build();
      final payload = reader.read(png);
      expect(payload.keyword, 'character');
      expect(payload.json, '{"name":"Ari"}');
    });

    test('returns JSON that is not an object, for the parser to report', () {
      final png =
          (PngBuilder()..tEXt('chara', base64Encode(utf8.encode('[1, 2]'))))
              .build();
      expect(reader.read(png).json, '[1, 2]');
    });

    test('oversized files and text chunks', () {
      const small = PngCardReader(maxFileBytes: 64, maxTextBytes: 1024);
      final big = (PngBuilder()..tEXt('chara', 'x' * 200)).build();
      expect(() => small.read(big), failsWith(PngCardError.tooLarge));

      const tight = PngCardReader(maxTextBytes: 16);
      expect(() => tight.read(big), failsWith(PngCardError.tooLarge));
    });

    test('compressed text that expands past the limit', () {
      // ~1 MB of zeros compresses to about 1 KB.
      final bomb = (PngBuilder()..zTXt('chara', '\u0000' * (1024 * 1024)))
          .build();
      expect(bomb.length, lessThan(16 * 1024));
      const reader = PngCardReader(maxTextBytes: 64 * 1024);
      expect(() => reader.read(bomb), failsWith(PngCardError.tooLarge));
    });

    test('too many text chunks', () {
      final builder = PngBuilder();
      for (var i = 0; i < 5; i++) {
        builder.tEXt('note$i', 'x');
      }
      const reader = PngCardReader(maxTextChunks: 4);
      expect(
        () => reader.read(builder.build()),
        failsWith(PngCardError.tooLarge),
      );
    });

    test('error messages never echo payload content', () {
      final png = (PngBuilder()..tEXt('chara', 'SECRET-PAYLOAD-!!!')).build();
      expect(
        () => reader.read(png),
        throwsA(
          isA<PngCardException>().having(
            (e) => e.message,
            'message',
            isNot(contains('SECRET')),
          ),
        ),
      );
    });
  });

  // #559: a crafted file of many compressed chunks must not inflate them all.
  group('compressed junk chunks', () {
    /// A zTXt chunk body under [keyword] whose text is [size] zero bytes. It
    /// compresses to about a thousandth of that.
    List<int> junk(String keyword, int size) => [
      ...latin1.encode(keyword),
      0,
      0,
      ...const ZLibEncoder().encodeBytes(Uint8List(size)),
    ];

    test('reads a card behind 63 junk chunks without inflating them', () {
      // Each junk chunk inflates to the full 4 MB per-chunk limit; inflating
      // all of them, as before, would produce 252 MB.
      final body = junk('comment', 4 * 1024 * 1024);
      final builder = PngBuilder()..image();
      for (var i = 0; i < 63; i++) {
        builder.chunk('zTXt', body);
      }
      builder.zTXt('chara', charaPayload(charaCardV2()));
      final png = builder.build();
      expect(png.length, lessThan(512 * 1024));

      final inflated = <String>[];
      final counting = PngCardReader(onInflate: inflated.add);
      final payload = counting.read(png);
      expect(payload.keyword, 'chara');
      expect(decoded(payload)['data']['name'], 'Mara');
      expect(inflated, ['chara']);
    });

    test('rejects a file of only junk before decoding all of it', () {
      // Each chunk inflates to 48 KB, within the 64 KB per-chunk limit; the
      // third takes the total past 128 KB.
      final body = junk('comment', 48 * 1024);
      final builder = PngBuilder()..image();
      for (var i = 0; i < 10; i++) {
        builder.chunk('zTXt', body);
      }
      final inflated = <String>[];
      final reader = PngCardReader(
        maxTextBytes: 64 * 1024,
        maxTotalInflatedBytes: 128 * 1024,
        onInflate: inflated.add,
      );
      expect(
        () => reader.read(builder.build()),
        throwsA(
          isA<PngCardException>()
              .having((e) => e.error, 'error', PngCardError.tooLarge)
              .having((e) => e.message, 'message', contains('128 KB')),
        ),
      );
      expect(inflated, hasLength(3));
    });

    test('the default total limit stops 64 chunks of 4 MB each', () {
      final body = junk('comment', 4 * 1024 * 1024);
      final builder = PngBuilder();
      for (var i = 0; i < 64; i++) {
        builder.chunk('zTXt', body);
      }
      final inflated = <String>[];
      expect(
        () => PngCardReader(onInflate: inflated.add).read(builder.build()),
        failsWith(PngCardError.tooLarge),
      );
      // 4 MB + 4 MB reaches the 8 MB total exactly; the third goes over.
      expect(inflated, hasLength(3));
    });

    test('decodes ccv3 and chara before other chunks, in priority order', () {
      final png =
          (PngBuilder()
                ..chunk('zTXt', junk('comment', 1024))
                ..zTXt('chara', charaPayload(charaCardV2(name: 'Old')))
                ..zTXt('ccv3', 'not a card'))
              .build();
      final inflated = <String>[];
      final payload = PngCardReader(onInflate: inflated.add).read(png);
      expect(payload.keyword, 'chara');
      expect(decoded(payload)['data']['name'], 'Old');
      expect(inflated, ['ccv3', 'chara']);
    });

    test('still checks the structure of chunks it never decodes', () {
      final png =
          (PngBuilder()
                ..tEXt('chara', charaPayload(charaCardV2()))
                ..chunk('zTXt', [...latin1.encode('comment'), 0, 7, 1, 2, 3]))
              .build();
      expect(() => reader.read(png), failsWith(PngCardError.malformed));
      final badCrc =
          (PngBuilder()
                ..tEXt('chara', charaPayload(charaCardV2()))
                ..zTXt('comment', 'x'))
              .build(corruptCrcOf: 'zTXt');
      expect(() => reader.read(badCrc), failsWith(PngCardError.malformed));
    });
  });
}
