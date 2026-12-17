/// The on-device Kokoro voice as a [ClipSource] (#898).
library;

import 'dart:typed_data';

import '../clip_speech_engine.dart';
import '../speech_engine.dart';
import '../wav_clip.dart';
import 'kokoro_engine.dart';
import 'kokoro_errors.dart';
import 'kokoro_text.dart';
import 'kokoro_worker.dart';

/// The longest piece read in one wait, in characters. At the speeds measured
/// on a phone (1.1 to 1.5 seconds of work per second of audio) a piece this
/// long takes about 75 to 105 seconds to prepare. A longer reply is read
/// piece by piece.
const kokoroPieceChars = 1000;

/// The English voices of the installed model, by speaker number in its
/// `voices.bin`: American (`a`) then British (`b`), female then male.
const kokoroEnglishVoices = <({String name, int speaker, String locale})>[
  (name: 'af_alloy', speaker: 0, locale: 'en-US'),
  (name: 'af_aoede', speaker: 1, locale: 'en-US'),
  (name: 'af_bella', speaker: 2, locale: 'en-US'),
  (name: 'af_heart', speaker: 3, locale: 'en-US'),
  (name: 'af_jessica', speaker: 4, locale: 'en-US'),
  (name: 'af_kore', speaker: 5, locale: 'en-US'),
  (name: 'af_nicole', speaker: 6, locale: 'en-US'),
  (name: 'af_nova', speaker: 7, locale: 'en-US'),
  (name: 'af_river', speaker: 8, locale: 'en-US'),
  (name: 'af_sarah', speaker: 9, locale: 'en-US'),
  (name: 'af_sky', speaker: 10, locale: 'en-US'),
  (name: 'am_adam', speaker: 11, locale: 'en-US'),
  (name: 'am_echo', speaker: 12, locale: 'en-US'),
  (name: 'am_eric', speaker: 13, locale: 'en-US'),
  (name: 'am_fenrir', speaker: 14, locale: 'en-US'),
  (name: 'am_liam', speaker: 15, locale: 'en-US'),
  (name: 'am_michael', speaker: 16, locale: 'en-US'),
  (name: 'am_onyx', speaker: 17, locale: 'en-US'),
  (name: 'am_puck', speaker: 18, locale: 'en-US'),
  (name: 'am_santa', speaker: 19, locale: 'en-US'),
  (name: 'bf_alice', speaker: 20, locale: 'en-GB'),
  (name: 'bf_emma', speaker: 21, locale: 'en-GB'),
  (name: 'bf_isabella', speaker: 22, locale: 'en-GB'),
  (name: 'bf_lily', speaker: 23, locale: 'en-GB'),
  (name: 'bm_daniel', speaker: 24, locale: 'en-GB'),
  (name: 'bm_fable', speaker: 25, locale: 'en-GB'),
  (name: 'bm_george', speaker: 26, locale: 'en-GB'),
  (name: 'bm_lewis', speaker: 27, locale: 'en-GB'),
];

/// The voice used when the player has chosen none.
const kokoroDefaultVoice = 'af_heart';

class KokoroClipSource implements ProgressiveClipSource {
  KokoroClipSource(this._synth);

  final KokoroSynth _synth;

  /// Bump [ClipProfile.revision] when the text preparation or the
  /// pronunciation rules change what a passage sounds like, so older clips
  /// are made again. Speed is the player's (`playerSpeed`).
  @override
  final ClipProfile profile = const ClipProfile(
    id: 'kokoro-local',
    revision: 1,
    model: 'kokoro-v1_0-int8',
    voice: kokoroDefaultVoice,
    playerSpeed: true,
  );

  @override
  ClipFormat get format => ClipFormat.wav;

  @override
  Future<List<SpeechVoice>> voices() async => [
    for (final voice in kokoroEnglishVoices)
      (name: voice.name, locale: voice.locale),
  ];

  @override
  Future<Uint8List> synthesize(ClipRequest request) =>
      synthesizeWithProgress(request, cancel: ClipCancel());

  @override
  Future<Uint8List> synthesizeWithProgress(
    ClipRequest request, {
    required ClipCancel cancel,
    void Function(int done, int total)? onProgress,
  }) async {
    final sentences = prepareKokoroText(request.text);
    if (sentences.isEmpty) {
      throw const KokoroException(KokoroProblem.noAudio);
    }
    final audio = await _synth.synthesize(
      KokoroJob(sentences: sentences, speaker: _speakerOf(request.voice)),
      cancel: cancel,
      onProgress: onProgress,
    );
    return wavFromPcm16(audio.pcm, sampleRate: audio.sampleRate);
  }

  int _speakerOf(String voice) {
    for (final candidate in kokoroEnglishVoices) {
      if (candidate.name == voice) return candidate.speaker;
    }
    return kokoroEnglishVoices
        .firstWhere((candidate) => candidate.name == kokoroDefaultVoice)
        .speaker;
  }
}
