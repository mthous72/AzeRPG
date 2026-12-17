// Returned clips are checked before they are cached or played (#813).
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/speech/wav_clip.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/wav_fixtures.dart';

void main() {
  int u32(Uint8List bytes, int at) =>
      ByteData.sublistView(bytes).getUint32(at, Endian.little);

  Matcher rejected(String part) => throwsA(
    isA<ClipValidationException>().having(
      (e) => e.message,
      'message',
      contains(part),
    ),
  );

  group('a valid WAV', () {
    test('gets its duration from the byte count', () {
      final clip = validateClip(
        toneWav(length: const Duration(milliseconds: 750)),
        ClipFormat.wav,
      );
      expect(clip.duration, const Duration(milliseconds: 750));
      expect(clip.format, ClipFormat.wav);
    });

    test('with placeholder lengths, as Kokoro-FastAPI sends it', () {
      final clip = validateClip(
        kokoroWav(length: const Duration(seconds: 2)),
        ClipFormat.wav,
      );
      expect(clip.duration, const Duration(seconds: 2));
      // The header is rewritten with the true lengths.
      expect(u32(clip.bytes, 4), clip.bytes.length - 8);
      expect(u32(clip.bytes, 40), 2 * 16000 * 2);
      expect(clip.bytes.length, 44 + 2 * 16000 * 2);
    });

    test('with a data length of zero, as some streams send it', () {
      final clip = validateClip(
        toneWav(dataSize: 0, riffSize: 0),
        ClipFormat.wav,
      );
      expect(clip.duration, const Duration(milliseconds: 500));
    });

    test('a wrong byte rate does not change the duration', () {
      final wav = toneWav(length: const Duration(seconds: 1));
      ByteData.sublistView(wav).setUint32(28, 1, Endian.little);
      final clip = validateClip(wav, ClipFormat.wav);
      expect(clip.duration, const Duration(seconds: 1));
      expect(u32(clip.bytes, 28), 32000);
    });

    test('other chunks are skipped and left out', () {
      final clip = validateClip(toneWav(extraChunk: true), ClipFormat.wav);
      expect(clip.duration, const Duration(milliseconds: 500));
      expect(ascii.decode(clip.bytes.sublist(36, 40)), 'data');
    });

    test('stereo', () {
      final clip = validateClip(
        toneWav(channels: 2, length: const Duration(seconds: 1)),
        ClipFormat.wav,
      );
      expect(clip.duration, const Duration(seconds: 1));
    });

    test('a frame cut off at the end is dropped', () {
      final wav = toneWav(
        riffSize: placeholderLength,
        dataSize: placeholderLength,
        cutAudio: 1,
      );
      final clip = validateClip(wav, ClipFormat.wav);
      expect((clip.bytes.length - 44).isEven, isTrue);
    });

    test('the audio is kept unchanged', () {
      final wav = toneWav();
      final clip = validateClip(wav, ClipFormat.wav);
      expect(clip.bytes.sublist(44), wav.sublist(44));
    });
  });

  group('rejected', () {
    test('empty', () {
      expect(
        () => validateClip(Uint8List(0), ClipFormat.wav),
        rejected('empty'),
      );
    });

    test('not audio: an error body', () {
      final json = utf8.encode('{"error":"model not loaded"}');
      expect(
        () => validateClip(Uint8List.fromList(json), ClipFormat.wav),
        rejected('not a WAV'),
      );
    });

    test('truncated: fewer audio bytes than the header says', () {
      expect(
        () => validateClip(toneWav(cutAudio: 100), ClipFormat.wav),
        rejected('cut short'),
      );
    });

    test('a header with no audio', () {
      final header = kokoroWav().sublist(0, 44);
      expect(() => validateClip(header, ClipFormat.wav), rejected('no audio'));
    });

    test('a header cut inside the format chunk', () {
      final header = toneWav().sublist(0, 30);
      expect(
        () => validateClip(header, ClipFormat.wav),
        throwsA(isA<ClipValidationException>()),
      );
    });

    test('an encoding the app does not play', () {
      expect(
        () => validateClip(toneWav(encoding: 2), ClipFormat.wav),
        rejected('encoding'),
      );
    });

    test('a block alignment that does not match', () {
      expect(
        () => validateClip(toneWav(blockAlign: 3), ClipFormat.wav),
        rejected('alignment'),
      );
    });
  });
}
