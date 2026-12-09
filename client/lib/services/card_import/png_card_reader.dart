import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

/// Why a PNG could not yield a character-card payload.
enum PngCardError {
  /// The bytes do not start with the PNG signature.
  notPng,

  /// The chunk structure is truncated, inconsistent, or fails its CRC.
  malformed,

  /// The file, a text chunk, or its decompressed text exceeds a safety limit.
  tooLarge,

  /// No text chunk holds JSON.
  missingMetadata,
}

class PngCardException implements Exception {
  const PngCardException(this.error, this.message);

  final PngCardError error;

  /// A user-safe description. It never includes payload content.
  final String message;

  @override
  String toString() => 'PngCardException(${error.name}): $message';
}

/// The character-card JSON found in a PNG and the chunk keyword it came from.
class PngCardPayload {
  const PngCardPayload({required this.json, required this.keyword});

  /// The decoded JSON object, as text.
  final String json;

  /// The keyword of the text chunk it came from, such as `ccv3` or `chara`.
  final String keyword;
}

/// Reads character-card metadata from PNG text chunks entirely offline.
///
/// Supports `tEXt`, `zTXt`, and `iTXt` (compressed or not). As in the backend
/// importer, the card is the first text chunk that holds JSON, either raw or
/// Base64-encoded: `ccv3` first, then `chara`, then any other keyword in file
/// order. Every input is treated as untrusted: sizes are bounded before
/// allocation, decompression stops at [maxTextBytes], and text chunks must
/// pass their CRC.
class PngCardReader {
  const PngCardReader({
    this.maxFileBytes = 20 * 1024 * 1024,
    this.maxTextBytes = 4 * 1024 * 1024,
    this.maxTextChunks = 64,
  });

  final int maxFileBytes;

  /// Limit for a single text chunk, both as stored and once decompressed.
  final int maxTextBytes;
  final int maxTextChunks;

  static const _signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  static const _cardKeywords = ['ccv3', 'chara'];

  PngCardPayload read(Uint8List bytes) {
    if (bytes.length > maxFileBytes) {
      throw PngCardException(PngCardError.tooLarge,
          'PNG is larger than ${maxFileBytes ~/ (1024 * 1024)} MB.');
    }
    if (bytes.length < _signature.length || !_matchesSignature(bytes)) {
      throw const PngCardException(
          PngCardError.notPng, 'File is not a PNG image.');
    }
    final chunks = _readTextChunks(bytes);
    final candidates = [
      for (final keyword in _cardKeywords)
        ...chunks.where((chunk) => chunk.key == keyword),
      ...chunks.where((chunk) => !_cardKeywords.contains(chunk.key)),
    ];
    for (final MapEntry(key: keyword, value: text) in candidates) {
      if (_cardJson(text) case final json?) {
        return PngCardPayload(json: json, keyword: keyword);
      }
    }
    throw const PngCardException(PngCardError.missingMetadata,
        'PNG has no embedded JSON character metadata');
  }

  bool _matchesSignature(Uint8List bytes) {
    for (var i = 0; i < _signature.length; i++) {
      if (bytes[i] != _signature[i]) return false;
    }
    return true;
  }

  /// (lower-cased keyword, text) for every text chunk, in file order.
  List<MapEntry<String, String>> _readTextChunks(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    final text = <MapEntry<String, String>>[];
    var textChunks = 0;
    var offset = _signature.length;
    while (true) {
      if (offset + 12 > bytes.length) {
        throw const PngCardException(
            PngCardError.malformed, 'PNG is truncated (no IEND chunk).');
      }
      final length = view.getUint32(offset);
      final typeStart = offset + 4;
      final dataStart = offset + 8;
      // Compare against the remaining bytes so a huge declared length can
      // never overflow or trigger an allocation.
      if (length > bytes.length - dataStart - 4) {
        throw const PngCardException(
            PngCardError.malformed, 'PNG chunk length exceeds the file.');
      }
      final type = _chunkType(bytes, typeStart);
      final dataEnd = dataStart + length;
      if (type == 'IEND') return text;
      if (type == 'tEXt' || type == 'zTXt' || type == 'iTXt') {
        if (++textChunks > maxTextChunks) {
          throw const PngCardException(
              PngCardError.tooLarge, 'PNG has too many text chunks.');
        }
        if (length > maxTextBytes) {
          throw const PngCardException(
              PngCardError.tooLarge, 'PNG text chunk is too large.');
        }
        final expectedCrc = view.getUint32(dataEnd);
        if (getCrc32(Uint8List.sublistView(bytes, typeStart, dataEnd)) !=
            expectedCrc) {
          throw const PngCardException(
              PngCardError.malformed, 'PNG text chunk failed its CRC check.');
        }
        final data = Uint8List.sublistView(bytes, dataStart, dataEnd);
        final entry = switch (type) {
          'tEXt' => _readTEXt(data),
          'zTXt' => _readZTXt(data),
          _ => _readITXt(data),
        };
        text.add(MapEntry(entry.key.toLowerCase(), entry.value));
      }
      offset = dataEnd + 4;
    }
  }

  String _chunkType(Uint8List bytes, int start) {
    final codes = bytes.sublist(start, start + 4);
    final valid = codes
        .every((c) => (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A));
    if (!valid) {
      throw const PngCardException(
          PngCardError.malformed, 'PNG chunk type is invalid.');
    }
    return String.fromCharCodes(codes);
  }

  MapEntry<String, String> _readTEXt(Uint8List data) {
    final split = _keywordEnd(data);
    return MapEntry(latin1.decode(data.sublist(0, split)),
        latin1.decode(data.sublist(split + 1)));
  }

  MapEntry<String, String> _readZTXt(Uint8List data) {
    final split = _keywordEnd(data);
    if (split + 1 >= data.length || data[split + 1] != 0) {
      throw const PngCardException(PngCardError.malformed,
          'PNG compressed text uses an unsupported method.');
    }
    return MapEntry(latin1.decode(data.sublist(0, split)),
        latin1.decode(_inflate(data.sublist(split + 2))));
  }

  MapEntry<String, String> _readITXt(Uint8List data) {
    final split = _keywordEnd(data);
    // keyword \0 compressionFlag compressionMethod language \0 translated \0
    if (split + 3 > data.length) {
      throw const PngCardException(
          PngCardError.malformed, 'PNG international text is truncated.');
    }
    final compressed = data[split + 1];
    final method = data[split + 2];
    final languageEnd = data.indexOf(0, split + 3);
    final translatedEnd =
        languageEnd < 0 ? -1 : data.indexOf(0, languageEnd + 1);
    if (translatedEnd < 0 ||
        compressed > 1 ||
        (compressed == 1 && method != 0)) {
      throw const PngCardException(
          PngCardError.malformed, 'PNG international text is malformed.');
    }
    final body = data.sublist(translatedEnd + 1);
    try {
      return MapEntry(latin1.decode(data.sublist(0, split)),
          utf8.decode(compressed == 1 ? _inflate(body) : body));
    } on FormatException {
      throw const PngCardException(
          PngCardError.malformed, 'PNG international text is not UTF-8.');
    }
  }

  int _keywordEnd(Uint8List data) {
    final end = data.indexOf(0);
    if (end < 1 || end > 79) {
      throw const PngCardException(
          PngCardError.malformed, 'PNG text chunk keyword is invalid.');
    }
    return end;
  }

  Uint8List _inflate(Uint8List compressed) {
    try {
      return const ZLibDecoder()
          .decodeBytes(compressed, verify: true, maxOutputSize: maxTextBytes);
    } on ArchiveLimitException {
      throw const PngCardException(PngCardError.tooLarge,
          'PNG compressed text expands beyond the size limit.');
    } on ArchiveException {
      throw const PngCardException(
          PngCardError.malformed, 'PNG compressed text is corrupt.');
    }
  }

  /// The JSON in a chunk's [text], raw or Base64-encoded, or null when it
  /// holds none. JSON that is not an object is returned, for the parser to
  /// report.
  static String? _cardJson(String text) {
    final trimmed = text.trim();
    String decoded;
    if (trimmed.startsWith('{')) {
      decoded = trimmed;
    } else {
      try {
        decoded = utf8.decode(base64
            .decode(base64.normalize(trimmed.replaceAll(RegExp(r'\s'), ''))));
      } on FormatException {
        return null;
      }
    }
    try {
      jsonDecode(decoded);
    } on FormatException {
      return null;
    }
    return decoded;
  }
}
