import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;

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
/// allocation, text chunks must pass their CRC, and decompression stops at
/// [maxTextBytes] for one chunk and at [maxTotalInflatedBytes] for the file.
///
/// Reading takes two passes (#559). The first checks every chunk and notes
/// each text chunk's keyword without decompressing anything. The second
/// decodes text chunks in priority order and stops at the first card, so
/// junk chunks beside the card are never inflated.
class PngCardReader {
  const PngCardReader({
    this.maxFileBytes = 20 * 1024 * 1024,
    this.maxTextBytes = 4 * 1024 * 1024,
    this.maxTextChunks = 64,
    this.maxTotalInflatedBytes = 8 * 1024 * 1024,
    this.onInflate,
  });

  final int maxFileBytes;

  /// Limit for a single text chunk, both as stored and once decompressed.
  final int maxTextBytes;
  final int maxTextChunks;

  /// Limit for the decompressed bytes of all the text chunks decoded from
  /// one file, so many compressed chunks cannot add up to hundreds of MB.
  final int maxTotalInflatedBytes;

  /// Called with a chunk's lower-cased keyword each time its text is
  /// decompressed, so tests can count the work done.
  @visibleForTesting
  final void Function(String keyword)? onInflate;

  static const _signature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  static const _cardKeywords = ['ccv3', 'chara'];

  PngCardPayload read(Uint8List bytes) {
    if (bytes.length > maxFileBytes) {
      throw PngCardException(
        PngCardError.tooLarge,
        'PNG is larger than ${maxFileBytes ~/ (1024 * 1024)} MB.',
      );
    }
    if (bytes.length < _signature.length || !_matchesSignature(bytes)) {
      throw const PngCardException(
        PngCardError.notPng,
        'File is not a PNG image.',
      );
    }
    final chunks = _scanTextChunks(bytes);
    final candidates = [
      for (final keyword in _cardKeywords)
        ...chunks.where((chunk) => chunk.keyword == keyword),
      ...chunks.where((chunk) => !_cardKeywords.contains(chunk.keyword)),
    ];
    final budget = _InflateBudget(maxTotalInflatedBytes);
    for (final chunk in candidates) {
      if (_cardJson(_decode(chunk, budget)) case final json?) {
        return PngCardPayload(json: json, keyword: chunk.keyword);
      }
    }
    throw const PngCardException(
      PngCardError.missingMetadata,
      'PNG has no embedded JSON character metadata',
    );
  }

  bool _matchesSignature(Uint8List bytes) {
    for (var i = 0; i < _signature.length; i++) {
      if (bytes[i] != _signature[i]) return false;
    }
    return true;
  }

  /// Every text chunk, in file order, checked but not yet decoded.
  List<_TextChunk> _scanTextChunks(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    final text = <_TextChunk>[];
    var offset = _signature.length;
    while (true) {
      if (offset + 12 > bytes.length) {
        throw const PngCardException(
          PngCardError.malformed,
          'PNG is truncated (no IEND chunk).',
        );
      }
      final length = view.getUint32(offset);
      final typeStart = offset + 4;
      final dataStart = offset + 8;
      // Compare against the remaining bytes so a huge declared length can
      // never overflow or trigger an allocation.
      if (length > bytes.length - dataStart - 4) {
        throw const PngCardException(
          PngCardError.malformed,
          'PNG chunk length exceeds the file.',
        );
      }
      final type = _chunkType(bytes, typeStart);
      final dataEnd = dataStart + length;
      if (type == 'IEND') return text;
      if (type == 'tEXt' || type == 'zTXt' || type == 'iTXt') {
        if (text.length >= maxTextChunks) {
          throw const PngCardException(
            PngCardError.tooLarge,
            'PNG has too many text chunks.',
          );
        }
        if (length > maxTextBytes) {
          throw const PngCardException(
            PngCardError.tooLarge,
            'PNG text chunk is too large.',
          );
        }
        final expectedCrc = view.getUint32(dataEnd);
        if (getCrc32(Uint8List.sublistView(bytes, typeStart, dataEnd)) !=
            expectedCrc) {
          throw const PngCardException(
            PngCardError.malformed,
            'PNG text chunk failed its CRC check.',
          );
        }
        final data = Uint8List.sublistView(bytes, dataStart, dataEnd);
        text.add(switch (type) {
          'tEXt' => _scanTEXt(data),
          'zTXt' => _scanZTXt(data),
          _ => _scanITXt(data),
        });
      }
      offset = dataEnd + 4;
    }
  }

  String _chunkType(Uint8List bytes, int start) {
    final codes = bytes.sublist(start, start + 4);
    final valid = codes.every(
      (c) => (c >= 0x41 && c <= 0x5A) || (c >= 0x61 && c <= 0x7A),
    );
    if (!valid) {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG chunk type is invalid.',
      );
    }
    return String.fromCharCodes(codes);
  }

  _TextChunk _scanTEXt(Uint8List data) {
    final split = _keywordEnd(data);
    return _TextChunk(
      keyword: _keyword(data, split),
      body: Uint8List.sublistView(data, split + 1),
      compressed: false,
      isUtf8: false,
    );
  }

  _TextChunk _scanZTXt(Uint8List data) {
    final split = _keywordEnd(data);
    if (split + 1 >= data.length || data[split + 1] != 0) {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG compressed text uses an unsupported method.',
      );
    }
    return _TextChunk(
      keyword: _keyword(data, split),
      body: Uint8List.sublistView(data, split + 2),
      compressed: true,
      isUtf8: false,
    );
  }

  _TextChunk _scanITXt(Uint8List data) {
    final split = _keywordEnd(data);
    // keyword \0 compressionFlag compressionMethod language \0 translated \0
    if (split + 3 > data.length) {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG international text is truncated.',
      );
    }
    final compressed = data[split + 1];
    final method = data[split + 2];
    final languageEnd = data.indexOf(0, split + 3);
    final translatedEnd = languageEnd < 0
        ? -1
        : data.indexOf(0, languageEnd + 1);
    if (translatedEnd < 0 ||
        compressed > 1 ||
        (compressed == 1 && method != 0)) {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG international text is malformed.',
      );
    }
    return _TextChunk(
      keyword: _keyword(data, split),
      body: Uint8List.sublistView(data, translatedEnd + 1),
      compressed: compressed == 1,
      isUtf8: true,
    );
  }

  int _keywordEnd(Uint8List data) {
    final end = data.indexOf(0);
    if (end < 1 || end > 79) {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG text chunk keyword is invalid.',
      );
    }
    return end;
  }

  String _keyword(Uint8List data, int end) =>
      latin1.decode(Uint8List.sublistView(data, 0, end)).toLowerCase();

  /// The text of [chunk], decompressed within [budget] when it is compressed.
  String _decode(_TextChunk chunk, _InflateBudget budget) {
    final body = chunk.compressed
        ? _inflate(chunk.keyword, chunk.body, budget)
        : chunk.body;
    if (!chunk.isUtf8) return latin1.decode(body);
    try {
      return utf8.decode(body);
    } on FormatException {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG international text is not UTF-8.',
      );
    }
  }

  Uint8List _inflate(
    String keyword,
    Uint8List compressed,
    _InflateBudget budget,
  ) {
    onInflate?.call(keyword);
    final limitedByTotal = budget.remaining < maxTextBytes;
    final Uint8List inflated;
    try {
      inflated = const ZLibDecoder().decodeBytes(
        compressed,
        verify: true,
        maxOutputSize: limitedByTotal ? budget.remaining : maxTextBytes,
      );
    } on ArchiveLimitException {
      throw PngCardException(
        PngCardError.tooLarge,
        limitedByTotal
            ? 'PNG compressed text adds up to more than the '
                  '${_size(maxTotalInflatedBytes)} limit for one card.'
            : 'PNG compressed text expands beyond the size limit.',
      );
    } on ArchiveException {
      throw const PngCardException(
        PngCardError.malformed,
        'PNG compressed text is corrupt.',
      );
    }
    budget.remaining -= inflated.length;
    return inflated;
  }

  static String _size(int bytes) => bytes >= 1024 * 1024
      ? '${bytes ~/ (1024 * 1024)} MB'
      : '${(bytes / 1024).ceil()} KB';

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
        decoded = utf8.decode(
          base64.decode(
            base64.normalize(trimmed.replaceAll(RegExp(r'\s'), '')),
          ),
        );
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

/// A text chunk found by the first pass: its keyword and its text, still
/// encoded.
class _TextChunk {
  const _TextChunk({
    required this.keyword,
    required this.body,
    required this.compressed,
    required this.isUtf8,
  });

  /// The lower-cased keyword.
  final String keyword;

  /// The text as stored: zlib data when [compressed] is true.
  final Uint8List body;
  final bool compressed;

  /// Whether the text is UTF-8 (`iTXt`) rather than Latin-1.
  final bool isUtf8;
}

/// How many decompressed bytes one file may still produce.
class _InflateBudget {
  _InflateBudget(this.remaining);

  int remaining;
}
