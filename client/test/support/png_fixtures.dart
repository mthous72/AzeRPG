import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Builds minimal PNG files with arbitrary chunks for importer tests.
class PngBuilder {
  final _chunks = <(String, List<int>)>[];

  static const signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

  /// A 1x1 grayscale image, so files look like real PNGs.
  PngBuilder image() {
    chunk('IHDR', [0, 0, 0, 1, 0, 0, 0, 1, 8, 0, 0, 0, 0]);
    chunk('IDAT', const ZLibEncoder().encodeBytes([0, 0]));
    return this;
  }

  PngBuilder chunk(String type, List<int> data) {
    _chunks.add((type, data));
    return this;
  }

  PngBuilder tEXt(String keyword, String text) =>
      chunk('tEXt', [...latin1.encode(keyword), 0, ...latin1.encode(text)]);

  PngBuilder zTXt(String keyword, String text) => chunk('zTXt', [
        ...latin1.encode(keyword),
        0,
        0,
        ...const ZLibEncoder().encodeBytes(latin1.encode(text)),
      ]);

  PngBuilder iTXt(String keyword, String text, {bool compressed = false}) {
    final body = utf8.encode(text);
    return chunk('iTXt', [
      ...latin1.encode(keyword),
      0,
      compressed ? 1 : 0,
      0,
      0, // empty language tag
      0, // empty translated keyword
      ...(compressed ? const ZLibEncoder().encodeBytes(body) : body),
    ]);
  }

  /// Serializes the chunks. [corruptCrcOf] writes a wrong CRC for that chunk
  /// type; [end] controls whether IEND is appended.
  Uint8List build({String? corruptCrcOf, bool end = true}) {
    final out = BytesBuilder()..add(signature);
    final chunks = [..._chunks, if (end) ('IEND', <int>[])];
    for (final (type, data) in chunks) {
      final typeBytes = latin1.encode(type);
      final length = ByteData(4)..setUint32(0, data.length);
      var crc = getCrc32([...typeBytes, ...data]);
      if (type == corruptCrcOf) crc ^= 0xFFFFFFFF;
      final crcBytes = ByteData(4)..setUint32(0, crc);
      out
        ..add(length.buffer.asUint8List())
        ..add(typeBytes)
        ..add(data)
        ..add(crcBytes.buffer.asUint8List());
    }
    return out.toBytes();
  }
}

/// Base64-encodes a card the way Chara Card v2 PNGs store it.
String charaPayload(Map<String, dynamic> card) =>
    base64Encode(utf8.encode(jsonEncode(card)));

Map<String, dynamic> charaCardV2({
  String name = 'Mara',
  Map<String, dynamic> data = const {},
}) =>
    {
      'spec': 'chara_card_v2',
      'spec_version': '2.0',
      'data': {
        'name': name,
        'description': 'A wandering cartographer.',
        'personality': 'Curious, guarded',
        'scenario': 'A storm traps travelers at an inn.',
        'first_mes': 'Mara looks up from her maps.',
        'tags': ['explorer'],
        'extensions': {
          'depth_prompt': {'prompt': 'Stay in character', 'depth': 4}
        },
        ...data,
      },
    };
