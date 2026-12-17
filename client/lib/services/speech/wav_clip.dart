/// Checks a returned audio clip before it is cached or played (#813).
library;

import 'dart:typed_data';

/// The audio formats a clip may come in. Each has its own validator and is
/// part of the cache key.
enum ClipFormat {
  wav('wav', 'audio/wav');

  const ClipFormat(this.extension, this.mimeType);

  /// The file extension, without the dot. Players pick the decoder by it.
  final String extension;
  final String mimeType;
}

/// A clip that passed [validateClip]: its [bytes], with true lengths in the
/// header, and its [duration] worked out from the byte count.
class ValidClip {
  const ValidClip({
    required this.bytes,
    required this.duration,
    required this.format,
  });

  final Uint8List bytes;
  final Duration duration;
  final ClipFormat format;
}

/// Why returned data is not a playable clip.
class ClipValidationException implements Exception {
  const ClipValidationException(this.message);

  final String message;

  @override
  String toString() => 'ClipValidationException: $message';
}

/// [bytes] as a [ValidClip] of [format], or a [ClipValidationException]
/// when they are empty, cut short, not audio, or in an encoding the app
/// does not play.
ValidClip validateClip(Uint8List bytes, ClipFormat format) => switch (format) {
  ClipFormat.wav => _validateWav(bytes),
};

/// [pcm] (headerless 16-bit little-endian mono samples at [sampleRate]) with
/// a WAV header, for providers that return raw audio (#770).
Uint8List wavFromPcm16(Uint8List pcm, {int sampleRate = 24000}) {
  final out = Uint8List(44 + pcm.length);
  final view = ByteData.sublistView(out);
  _setTag(out, 0, 'RIFF');
  view.setUint32(4, out.length - 8, Endian.little);
  _setTag(out, 8, 'WAVE');
  _setTag(out, 12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, _pcm, Endian.little);
  view.setUint16(22, 1, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  _setTag(out, 36, 'data');
  view.setUint32(40, pcm.length, Endian.little);
  out.setRange(44, out.length, pcm);
  return out;
}

/// A WAV length field that only says "unknown": streaming servers such as
/// Kokoro-FastAPI write it because they send the header first.
const _placeholder = 0xFFFFFFFF;

const _pcm = 1;
const _float = 3;
const _extensible = 0xFFFE;

ValidClip _validateWav(Uint8List bytes) {
  Never reject(String why) => throw ClipValidationException(why);

  if (bytes.isEmpty) reject('the clip is empty');
  if (bytes.length < 12 ||
      !_isTag(bytes, 0, 'RIFF') ||
      !_isTag(bytes, 8, 'WAVE')) {
    reject('the clip is not a WAV file');
  }
  final data = ByteData.sublistView(bytes);
  // The RIFF size is not read: it is often a placeholder, and the chunks
  // say where everything is.
  Uint8List? fmt;
  int? dataStart;
  int? dataLength;
  var offset = 12;
  while (offset + 8 <= bytes.length) {
    final size = data.getUint32(offset + 4, Endian.little);
    final body = offset + 8;
    final remaining = bytes.length - body;
    if (_isTag(bytes, offset, 'data')) {
      if (fmt == null) reject('the data comes before the format');
      if (size == _placeholder || size == 0) {
        dataLength = remaining;
      } else if (size > remaining) {
        reject('the clip is cut short: $remaining of $size audio bytes');
      } else {
        dataLength = size;
      }
      dataStart = body;
      break;
    }
    if (size > remaining) reject('a header chunk runs past the end');
    if (_isTag(bytes, offset, 'fmt ')) {
      if (size < 16) reject('the format chunk is too short');
      fmt = Uint8List.fromList(bytes.sublist(body, body + size));
    }
    // Chunks are padded to an even length.
    offset = body + size + (size.isOdd ? 1 : 0);
  }
  if (fmt == null) reject('the clip has no format chunk');
  if (dataStart == null || dataLength == null) {
    reject('the clip has no audio data');
  }

  final format = ByteData.sublistView(fmt);
  final encoding = format.getUint16(0, Endian.little);
  final channels = format.getUint16(2, Endian.little);
  final sampleRate = format.getUint32(4, Endian.little);
  final blockAlign = format.getUint16(12, Endian.little);
  final bits = format.getUint16(14, Endian.little);
  if (!const {_pcm, _float, _extensible}.contains(encoding)) {
    reject('the clip uses an encoding the app does not play ($encoding)');
  }
  if (channels < 1 || channels > 8) reject('the clip has $channels channels');
  if (sampleRate < 1000 || sampleRate > 384000) {
    reject('the clip has a sample rate of $sampleRate');
  }
  if (!const {8, 16, 24, 32, 64}.contains(bits)) {
    reject('the clip has $bits bits a sample');
  }
  if (blockAlign != channels * (bits ~/ 8)) {
    reject('the clip\'s block alignment does not match its format');
  }
  // Only whole sample frames are kept; a frame cut off at the end goes.
  final frames = dataLength ~/ blockAlign;
  if (frames == 0) reject('the clip has no audio');
  final audioBytes = frames * blockAlign;
  // The byte rate is a header field too, and is not trusted: it is set
  // again from the sample rate and block alignment.
  format.setUint32(8, sampleRate * blockAlign, Endian.little);

  final pad = audioBytes.isOdd ? 1 : 0;
  final out = Uint8List(12 + 8 + fmt.length + 8 + audioBytes + pad);
  final view = ByteData.sublistView(out);
  _setTag(out, 0, 'RIFF');
  view.setUint32(4, out.length - 8, Endian.little);
  _setTag(out, 8, 'WAVE');
  _setTag(out, 12, 'fmt ');
  view.setUint32(16, fmt.length, Endian.little);
  out.setRange(20, 20 + fmt.length, fmt);
  final dataHeader = 20 + fmt.length;
  _setTag(out, dataHeader, 'data');
  view.setUint32(dataHeader + 4, audioBytes, Endian.little);
  out.setRange(dataHeader + 8, dataHeader + 8 + audioBytes, bytes, dataStart);
  return ValidClip(
    bytes: out,
    duration: Duration(microseconds: frames * 1000000 ~/ sampleRate),
    format: ClipFormat.wav,
  );
}

bool _isTag(Uint8List bytes, int at, String tag) {
  for (var i = 0; i < 4; i++) {
    if (bytes[at + i] != tag.codeUnitAt(i)) return false;
  }
  return true;
}

void _setTag(Uint8List bytes, int at, String tag) {
  for (var i = 0; i < 4; i++) {
    bytes[at + i] = tag.codeUnitAt(i);
  }
}
