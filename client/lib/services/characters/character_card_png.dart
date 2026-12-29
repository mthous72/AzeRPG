import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// A PNG card for [cardJson] (#561): a flat parchment-coloured image with
/// the card as Base64 JSON in a `chara` text chunk, where card tools and
/// `PngCardReader` look for it. With [picture], a PNG file made here from the
/// character's portrait (#1365), the card goes into that image instead.
Uint8List cardPng(Map<String, dynamic> cardJson, {Uint8List? picture}) {
  const width = 320;
  const height = 480;
  // Each row: filter byte 0, then RGB pixels.
  final row = <int>[
    0,
    for (var x = 0; x < width; x++) ...const [0xF3, 0xE9, 0xD2],
  ];
  final raw = Uint8List(row.length * height);
  for (var y = 0; y < height; y++) {
    raw.setRange(y * row.length, (y + 1) * row.length, row);
  }
  final header = ByteData(13)
    ..setUint32(0, width)
    ..setUint32(4, height)
    ..setUint8(8, 8)
    ..setUint8(9, 2);
  final text = base64Encode(utf8.encode(jsonEncode(cardJson)));
  final out = BytesBuilder()
    ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
  void chunk(String type, List<int> data) {
    final typeBytes = latin1.encode(type);
    final length = ByteData(4)..setUint32(0, data.length);
    final crc = ByteData(4)..setUint32(0, getCrc32([...typeBytes, ...data]));
    out
      ..add(length.buffer.asUint8List())
      ..add(typeBytes)
      ..add(data)
      ..add(crc.buffer.asUint8List());
  }

  final textChunk = [...latin1.encode('chara'), 0, ...latin1.encode(text)];
  if (picture != null) {
    // After the signature (8 bytes) and the header chunk (25).
    const headerEnd = 33;
    out
      ..clear()
      ..add(Uint8List.sublistView(picture, 0, headerEnd));
    chunk('tEXt', textChunk);
    out.add(Uint8List.sublistView(picture, headerEnd));
    return out.toBytes();
  }
  chunk('IHDR', header.buffer.asUint8List());
  chunk('tEXt', textChunk);
  chunk('IDAT', const ZLibEncoder().encodeBytes(raw));
  chunk('IEND', const []);
  return out.toBytes();
}
