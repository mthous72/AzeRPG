// The numbered fixture and the buffering model of the read-aloud benchmark
// (#816). The fixture is long synthetic narration whose sentences are
// numbered, so a listener (or a test) can check that each one plays once, in
// order. The model turns measured synthesis times and clip lengths into what
// the player hears when one clip is made ahead.
import 'dart:math' as math;

/// A numbered passage of about [targetTokens] tokens.
///
/// It has dialogue, abbreviations (`Mr.`, `Dr.`, `e.g.`), exclamations,
/// questions, paragraph breaks, and ends with a fragment that has no ending
/// punctuation. [sentences] is what the splitter must give back, in order.
class NumberedFixture {
  NumberedFixture._(this.text, this.sentences);

  /// The characters one token is taken to be (a rough English average).
  /// The client has no tokenizer, so this is an estimate, and a report must
  /// say so.
  static const charactersPerToken = 4;

  factory NumberedFixture({int targetTokens = 9000}) {
    final sentences = <String>[];
    final text = StringBuffer();
    var i = 0;
    while (text.length < targetTokens * charactersPerToken) {
      i++;
      final tag = i.toString().padLeft(4, '0');
      final sentence = switch (i % 6) {
        0 =>
          'Sentence $tag: the lantern swung over the harbour and the gulls '
              'wheeled above the masts.',
        1 =>
          '"Sentence $tag: do you hear that," said Mr. Hale, lowering his '
              'voice.',
        2 =>
          'Sentence $tag: Dr. Okoro knelt by the old door, e.g. the oak '
              'one, and listened.',
        3 => 'Sentence $tag: what was that noise?',
        4 => 'Sentence $tag: run!',
        _ =>
          'Sentence $tag: the road ran on toward the sea, and nobody '
              'followed it.',
      };
      sentences.add(sentence);
      if (text.isNotEmpty) text.write(i % 7 == 0 ? '\n\n' : ' ');
      text.write(sentence);
    }
    final fragment =
        'Sentence ${(i + 1).toString().padLeft(4, '0')}: and '
        'then the lamp went out';
    sentences.add(fragment);
    text
      ..write(' ')
      ..write(fragment);
    return NumberedFixture._(text.toString(), sentences);
  }

  final String text;
  final List<String> sentences;

  /// The size in tokens, by [charactersPerToken].
  int get estimatedTokens => (text.length / charactersPerToken).round();

  int get words => text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
}

/// One clip as measured: how long it took to make, how long it plays, and
/// its size.
typedef MeasuredClip = ({Duration synthesis, Duration audio, int bytes});

/// What the player experiences with one clip made ahead.
class BufferingReport {
  const BufferingReport({
    required this.startupDelay,
    required this.longestGap,
    required this.totalGap,
    required this.gaps,
    required this.realTimeFactor,
    required this.peakBytesHeld,
    required this.cacheBytes,
  });

  /// From pressing play to the first audio.
  final Duration startupDelay;

  /// The longest silence between two clips, which is what the player
  /// notices.
  final Duration longestGap;
  final Duration totalGap;

  /// How many gaps were longer than 250 ms.
  final int gaps;

  /// Synthesis time over audio length. Above 1, one clip ahead is not
  /// enough: the buffer empties.
  final double realTimeFactor;

  /// The most clip bytes held in memory at once: the one playing and the
  /// one ahead.
  final int peakBytesHeld;

  /// Bytes the cache grows by for the whole passage.
  final int cacheBytes;
}

/// Plays [clips] the way the engine does: clip 0 is requested at once; the
/// request for clip i + 1 starts when clip i begins to play; a clip starts
/// when the one before has ended and it is ready.
BufferingReport simulateBuffering(List<MeasuredClip> clips) {
  if (clips.isEmpty) {
    return const BufferingReport(
      startupDelay: Duration.zero,
      longestGap: Duration.zero,
      totalGap: Duration.zero,
      gaps: 0,
      realTimeFactor: 0,
      peakBytesHeld: 0,
      cacheBytes: 0,
    );
  }
  var start = clips.first.synthesis;
  final startup = start;
  var longest = Duration.zero;
  var total = Duration.zero;
  var gaps = 0;
  for (var i = 0; i + 1 < clips.length; i++) {
    final ends = start + clips[i].audio;
    final ready = start + clips[i + 1].synthesis;
    final next = ready > ends ? ready : ends;
    final gap = next - ends;
    if (gap > Duration.zero) total += gap;
    if (gap > longest) longest = gap;
    if (gap > const Duration(milliseconds: 250)) gaps++;
    start = next;
  }
  var synthesis = Duration.zero;
  var audio = Duration.zero;
  var cache = 0;
  var peak = 0;
  for (var i = 0; i < clips.length; i++) {
    synthesis += clips[i].synthesis;
    audio += clips[i].audio;
    cache += clips[i].bytes;
    peak = math.max(
      peak,
      clips[i].bytes + (i + 1 < clips.length ? clips[i + 1].bytes : 0),
    );
  }
  return BufferingReport(
    startupDelay: startup,
    longestGap: longest,
    totalGap: total,
    gaps: gaps,
    realTimeFactor: audio == Duration.zero
        ? 0
        : synthesis.inMicroseconds / audio.inMicroseconds,
    peakBytesHeld: peak,
    cacheBytes: cache,
  );
}
