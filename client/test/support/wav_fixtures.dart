import 'dart:math' as math;
import 'dart:typed_data';

/// The length field Kokoro-FastAPI writes when it streams a WAV (#813).
const placeholderLength = 0xFFFFFFFF;

/// A WAV fixture (#813): a 440 Hz tone of [length], as PCM.
///
/// [riffSize] and [dataSize] replace the header's length fields, for
/// placeholder or wrong values; [extraChunk] adds a `LIST` chunk before the
/// data; [cutAudio] drops that many bytes from the end.
Uint8List toneWav({
  Duration length = const Duration(milliseconds: 500),
  int sampleRate = 16000,
  int channels = 1,
  int bits = 16,
  int encoding = 1,
  int? riffSize,
  int? dataSize,
  int? blockAlign,
  bool extraChunk = false,
  int cutAudio = 0,
}) {
  final frames = length.inMicroseconds * sampleRate ~/ 1000000;
  final align = channels * bits ~/ 8;
  final audio = Uint8List(frames * align);
  final samples = ByteData.sublistView(audio);
  if (bits == 16) {
    for (var i = 0; i < frames; i++) {
      final value = (math.sin(2 * math.pi * 440 * i / sampleRate) * 8000)
          .round();
      for (var c = 0; c < channels; c++) {
        samples.setInt16((i * channels + c) * 2, value, Endian.little);
      }
    }
  }
  final list = extraChunk
      ? (BytesBuilder()
              ..add('LIST'.codeUnits)
              ..add(_u32(5))
              ..add('INFOx'.codeUnits)
              ..addByte(0))
            .toBytes()
      : Uint8List(0);
  final builder = BytesBuilder()
    ..add('RIFF'.codeUnits)
    ..add(_u32(riffSize ?? 4 + 24 + list.length + 8 + audio.length))
    ..add('WAVE'.codeUnits)
    ..add('fmt '.codeUnits)
    ..add(_u32(16))
    ..add(_u16(encoding))
    ..add(_u16(channels))
    ..add(_u32(sampleRate))
    ..add(_u32(sampleRate * align))
    ..add(_u16(blockAlign ?? align))
    ..add(_u16(bits))
    ..add(list)
    ..add('data'.codeUnits)
    ..add(_u32(dataSize ?? audio.length))
    ..add(audio);
  final bytes = builder.toBytes();
  return Uint8List.sublistView(bytes, 0, bytes.length - cutAudio);
}

/// [toneWav] as Kokoro-FastAPI streams it: RIFF and data sizes are
/// placeholders.
Uint8List kokoroWav({Duration length = const Duration(milliseconds: 500)}) =>
    toneWav(
      length: length,
      riffSize: placeholderLength,
      dataSize: placeholderLength,
    );

Uint8List _u32(int value) =>
    (ByteData(4)..setUint32(0, value, Endian.little)).buffer.asUint8List();

Uint8List _u16(int value) =>
    (ByteData(2)..setUint16(0, value, Endian.little)).buffer.asUint8List();
