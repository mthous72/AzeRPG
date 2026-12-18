import '../../engine/engine.dart'
    show AttributedText, CharacterSpeaker, SpeakerCast, attributeSpeech;
import 'campaign_voices.dart' show narratorVoiceKey;
import 'speech_text.dart';

/// A piece of speech and who reads it: [speaker] is [narratorVoiceKey] or a
/// campaign character ID (#772).
typedef VoicedPiece = ({String text, String speaker});

/// [stored] narration (with its speaker tags) as the pieces to read aloud,
/// each in its speaker's voice (#772).
///
/// The tags are read on the tag-free text before any markup is removed
/// (ADR-022: removing markup changes offsets). Adjacent spans of one speaker
/// are merged into a run, and each run is cut with [speechChunks] (or
/// [speechSentences] with [sentences]) at [max] characters, so a piece never
/// crosses a speaker change. The narrator reads narration, the player's own
/// lines and every line that cannot be attributed.
///
/// An untagged passage, an empty [cast], or one in which a single voice
/// reads everything, gives exactly the pieces `speechChunks(speechText(
/// stored))` gives, so one voice reads as it did before. No piece holds a
/// tag token.
List<VoicedPiece> speechPieces(
  String stored,
  SpeakerCast cast, {
  int? max,
  bool sentences = false,
}) {
  List<String> cut(String text) => sentences
      ? speechSentences(text, max: max ?? 500)
      : speechChunks(text, max: max ?? 3500);
  List<VoicedPiece> single([String speaker = narratorVoiceKey]) => [
    for (final piece in cut(speechText(stored)))
      (text: piece, speaker: speaker),
  ];

  if (cast.isEmpty) return single();
  final AttributedText attributed = attributeSpeech(stored, cast);
  if (!attributed.tagged) return single();

  String keyOf(speaker) =>
      speaker is CharacterSpeaker ? speaker.characterId : narratorVoiceKey;
  final runs = <({int start, int end, String speaker})>[];
  for (final span in attributed.spans) {
    final key = keyOf(span.speaker);
    if (runs.isNotEmpty && runs.last.speaker == key) {
      final last = runs.removeLast();
      runs.add((start: last.start, end: span.end, speaker: key));
    } else {
      runs.add((start: span.start, end: span.end, speaker: key));
    }
  }
  if (runs.isEmpty) return single();
  if (runs.every((run) => run.speaker == runs.first.speaker)) {
    return single(runs.first.speaker);
  }

  return [
    for (final run in runs)
      for (final piece in cut(
        speechText(attributed.text.substring(run.start, run.end)),
      ))
        (text: piece, speaker: run.speaker),
  ];
}
