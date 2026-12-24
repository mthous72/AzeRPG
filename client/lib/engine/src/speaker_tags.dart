/// Hidden speaker tags in narration (#895, ADR-022): the story model writes
/// `{{handle}}` before the opening quote mark of each spoken line; the app
/// strips every tag from anything shown, copied, spoken or exported, and
/// parses them into spans (who speaks which range of the tag-free text).
///
/// Failure policy: a line is attributed to a character only when it has a
/// well-formed tag whose handle is in the cast. Everything else is the
/// narrator. Nothing is guessed.
///
/// The backend has no counterpart (ADR-009), so there are no parity
/// fixtures.
library;

/// The handle that stands for the player character. The parser accepts it;
/// the prompt does not offer it, so the first build never produces it.
const playerSpeakerHandle = 'p';

/// The handle that means "not in the cast, cannot be told, or not speech".
const unknownSpeakerHandle = '?';

/// One tag: `{{`, up to 40 characters with no brace or newline, `}}`.
final _tag = RegExp(r'\{\{([^{}\n]{0,40})\}\}');

/// A tag that has started but not finished, at the end of text still
/// streaming in: `{`, `{{`, `{{c`, `{{c2}`.
final _openTag = RegExp(r'\{(?:\{[^{}\n]{0,40}\}?)?$');

/// [text] without its speaker tags. Only the tokens go, so the visible text
/// is untouched. With [streaming], a tag still arriving at the end of the
/// text is held back too, so a half-written tag never shows.
String stripSpeakerTags(String text, {bool streaming = false}) {
  if (!text.contains('{')) return text;
  final stripped = text.replaceAll(_tag, '');
  return streaming ? stripped.replaceFirst(_openTag, '') : stripped;
}

/// A tag that opens a line, at the end of the text, with no quote before
/// it: not the `{{/c1}}` or the tag after a line some models close it with.
final _endsOpening = RegExp(
  r'(?:^|[^"\u201d\s])\s*\{\{[^/{}\n][^{}\n]{0,39}\}\}\s*$',
);

/// Whether [text] ends on the tag of a line that never came (#1162): where
/// a reply's narration stops when the model did not escape the quote mark
/// after the tag.
bool endsOnOpeningTag(String text) => _endsOpening.hasMatch(text);

/// Whether [text] holds at least one speaker tag.
bool hasSpeakerTags(String text) => text.contains(_tag);

/// A cast member the story model can name: the [handle] the prompt gives
/// them, and the stable campaign character [characterId] it maps to (a
/// rename changes nothing).
class SpeakerHandle {
  const SpeakerHandle({
    required this.handle,
    required this.characterId,
    required this.name,
    this.isPlayer = false,
  });

  final String handle;
  final String characterId;
  final String name;
  final bool isPlayer;
}

/// The handles of one turn's cast: the primary NPC, then the other NPCs, in
/// order, as `c1`, `c2`, and so on. The player character is [playerHandle]
/// and is accepted when parsing but never listed in the prompt.
class SpeakerCast {
  SpeakerCast._(this.speakers, this.player);

  /// [npcs] are (characterId, name) pairs in prompt order; [player] is the
  /// player character, if any.
  factory SpeakerCast.of(
    List<({String characterId, String name})> npcs, {
    ({String characterId, String name})? player,
  }) => SpeakerCast._(
    [
      for (var i = 0; i < npcs.length; i++)
        SpeakerHandle(
          handle: 'c${i + 1}',
          characterId: npcs[i].characterId,
          name: npcs[i].name,
        ),
    ],
    player == null
        ? null
        : SpeakerHandle(
            handle: playerSpeakerHandle,
            characterId: player.characterId,
            name: player.name,
            isPlayer: true,
          ),
  );

  static final empty = SpeakerCast._(const [], null);

  /// The NPCs the prompt lists.
  final List<SpeakerHandle> speakers;
  final SpeakerHandle? player;

  bool get isEmpty => speakers.isEmpty;

  /// The speaker for [handle] (any case), or null when it is not in the
  /// cast.
  SpeakerHandle? lookup(String handle) {
    final wanted = handle.toLowerCase();
    for (final speaker in [...speakers, ?player]) {
      if (speaker.handle == wanted) return speaker;
    }
    return null;
  }
}

/// The rule for tags, in the protected instructions (the same on every turn
/// of a campaign, so it can be cached).
const speakerTagContract =
    'Speaker tags: write a hidden tag immediately before the opening quote mark of every line a character speaks aloud, '
    'such as {{c1}}"Stay here," Mara said. The tag holds the speaker\'s handle from the speaker list, written exactly as listed, '
    'and nothing else. Use {{?}} when the speaker is not on the list, cannot be told from the text, '
    'or the quote is not spoken aloud (a thought, a sign, a title). '
    'Every quoted line gets a tag, with no exception: a second line by the same speaker and a line in the middle of a paragraph included. '
    'Tag each quoted line once, at its opening quote, and never tag narration. '
    'The tags are hidden from the reader: do not mention them or explain them.';

/// The speaker list for this turn's prompt, or '' with no NPCs.
String speakerListText(SpeakerCast cast) {
  if (cast.isEmpty) return '';
  return 'Speaker list (handle: character):\n'
      '${[for (final speaker in cast.speakers) '- ${speaker.handle}: ${speaker.name}'].join('\n')}';
}

/// Who speaks a span: the narrator, a campaign character, or the player.
sealed class Speaker {
  const Speaker();
}

class NarratorSpeaker extends Speaker {
  const NarratorSpeaker();

  @override
  bool operator ==(Object other) => other is NarratorSpeaker;

  @override
  int get hashCode => 0;

  @override
  String toString() => 'narrator';
}

class CharacterSpeaker extends Speaker {
  const CharacterSpeaker(this.characterId);

  /// The stable campaign character ID (never a name or a handle).
  final String characterId;

  @override
  bool operator ==(Object other) =>
      other is CharacterSpeaker && other.characterId == characterId;

  @override
  int get hashCode => characterId.hashCode;

  @override
  String toString() => 'character($characterId)';
}

class PlayerSpeaker extends Speaker {
  const PlayerSpeaker(this.characterId);

  final String characterId;

  @override
  bool operator ==(Object other) =>
      other is PlayerSpeaker && other.characterId == characterId;

  @override
  int get hashCode => characterId.hashCode ^ 1;

  @override
  String toString() => 'player($characterId)';
}

enum SpanKind { narration, dialogue }

/// A range `[start, end)` of the tag-free text (UTF-16 offsets) and who
/// speaks it. A dialogue span is one quoted line with its quote marks.
class AttributedSpan {
  const AttributedSpan({
    required this.start,
    required this.end,
    required this.speaker,
    required this.kind,
  });

  final int start;
  final int end;
  final Speaker speaker;
  final SpanKind kind;

  String textIn(String text) => text.substring(start, end);

  @override
  bool operator ==(Object other) =>
      other is AttributedSpan &&
      other.start == start &&
      other.end == end &&
      other.speaker == speaker &&
      other.kind == kind;

  @override
  int get hashCode => Object.hash(start, end, speaker, kind);

  @override
  String toString() => '[$start,$end) $speaker $kind';
}

/// Tag-free [text] and its [spans]: in order, covering the whole text, with
/// no gap and no overlap.
class AttributedText {
  const AttributedText(this.text, this.spans, {required this.tagged});

  final String text;
  final List<AttributedSpan> spans;

  /// Whether the stored text carried any tag. A turn without one (stored
  /// before tags, or a model that ignored the instruction) is all narrator.
  final bool tagged;
}

/// A quoted line: straight or curly marks, on one line.
final _quote = RegExp(r'"[^"\n]+"|“[^”\n]+”');

/// Between two quotes: a comma and no sentence end.
final _sentenceEnd = RegExp(r'[.!?…]');

/// [stored] text with tags, read into [AttributedText] using [cast].
///
/// A tag binds to the next quote in the same paragraph, however the text
/// between them reads (markup, a space). A quote reached by two tags, or by
/// none, is the narrator's. The second half of a split line, a comma and no
/// full stop between two quotes, inherits the first half's speaker.
/// A tag that is `?`, unknown or malformed gives the narrator.
AttributedText attributeSpeech(String stored, SpeakerCast cast) {
  // Strip the tags and record where each stood in the tag-free text.
  final tags = <({int at, String raw})>[];
  final clean = StringBuffer();
  var read = 0;
  for (final match in _tag.allMatches(stored)) {
    clean.write(stored.substring(read, match.start));
    tags.add((at: clean.length, raw: match.group(1)!));
    read = match.end;
  }
  clean.write(stored.substring(read));
  final text = clean.toString();
  final quotes = _quote.allMatches(text).toList();

  // The tag(s) in front of each quote, within its paragraph.
  final tagsFor = List.generate(quotes.length, (_) => <String>[]);
  for (final tag in tags) {
    for (var q = 0; q < quotes.length; q++) {
      if (quotes[q].start < tag.at) continue;
      final gap = text.substring(tag.at, quotes[q].start);
      // Only the nearest following quote, and only in the same paragraph.
      if (!gap.contains('\n')) tagsFor[q].add(tag.raw);
      break;
    }
  }

  Speaker resolve(List<String> raws) {
    if (raws.length != 1) return const NarratorSpeaker();
    final handle = raws.single.trim();
    final speaker = cast.lookup(handle);
    if (speaker == null) return const NarratorSpeaker();
    return speaker.isPlayer
        ? PlayerSpeaker(speaker.characterId)
        : CharacterSpeaker(speaker.characterId);
  }

  final spans = <AttributedSpan>[];
  var at = 0;
  Speaker? previous;
  RegExpMatch? previousQuote;
  for (var q = 0; q < quotes.length; q++) {
    final quote = quotes[q];
    var speaker = resolve(tagsFor[q]);
    if (tagsFor[q].isEmpty && previous != null && previousQuote != null) {
      final between = text.substring(previousQuote.end, quote.start);
      if (between.contains(',') &&
          !between.contains('\n') &&
          !_sentenceEnd.hasMatch(between)) {
        speaker = previous;
      }
    }
    if (quote.start > at) {
      spans.add(
        AttributedSpan(
          start: at,
          end: quote.start,
          speaker: const NarratorSpeaker(),
          kind: SpanKind.narration,
        ),
      );
    }
    spans.add(
      AttributedSpan(
        start: quote.start,
        end: quote.end,
        speaker: speaker,
        kind: SpanKind.dialogue,
      ),
    );
    at = quote.end;
    previous = speaker;
    previousQuote = quote;
  }
  if (at < text.length) {
    spans.add(
      AttributedSpan(
        start: at,
        end: text.length,
        speaker: const NarratorSpeaker(),
        kind: SpanKind.narration,
      ),
    );
  }
  return AttributedText(text, spans, tagged: tags.isNotEmpty);
}
