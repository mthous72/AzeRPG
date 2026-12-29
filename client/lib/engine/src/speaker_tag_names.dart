/// Puts back a character's name where the story model wrote their speaker
/// tag in its place (#1406): `"A month," {{c2}} said` would be read as
/// `"A month,"  said`, as every tag is hidden.
///
/// The name goes in after the tag, and the tag stays, so who speaks each line
/// (`attributeSpeech`) is as it was.
library;

import 'speaker_tags.dart';

final _tag = RegExp(r'\{\{([^{}\n]{0,40})\}\}');
final _gap = RegExp(r'[ \t]*');
final _word = RegExp('[a-z]+');
final _possessive = RegExp(r"['’]s(?![\p{L}\p{N}])", unicode: true);

/// What makes a word longer than its letters: "said-so", "asked'em".
final _wordGoesOn = RegExp(r"[\p{L}\p{N}_'’-]", unicode: true);
final _nextWord = RegExp(r'[ \t]+([\p{L}\p{N}]+)', unicode: true);

/// Where a sentence, or a clause of one, wants its subject: at the start of a
/// line, after a sentence or a spoken line, or after one of these words.
final _wantsSubject = RegExp(
  r'(?:^|[.!?…"”]|\b(?:while|as|when|until|before|after|because))$',
);
final _trailing = RegExp(r'[ \t*_]+$');

/// Text a name cannot hold and still be put into narration.
final _unfit = RegExp(r'[{}"“”\n]');

/// Verbs that say how a line was spoken. The name may still follow these:
/// `"Stay," {{c1}}said Mara`.
const _speechVerbs = {
  'said', 'says', 'asked', 'asks', 'replied', 'replies', 'answered', //
  'answers', 'murmured', 'murmurs', 'muttered', 'mutters', 'whispered',
  'whispers', 'called', 'calls', 'added', 'adds', 'told', 'tells',
  'shouted', 'shouts', 'snapped', 'snaps', 'growled', 'growls', 'repeated',
  'repeats', 'continued', 'continues', 'agreed', 'agrees', 'admitted',
  'admits', 'offered', 'offers', 'breathed', 'breathes', 'hissed', 'hisses',
};

/// Common things a character does in narration. Kept to words that are
/// hardly ever anything but the verb there ("eyes" and "hands" are not).
const _actionVerbs = {
  'smiled', 'smiles', 'grinned', 'grins', 'laughed', 'laughs', 'sighed', //
  'sighs', 'nodded', 'nods', 'shrugged', 'shrugs', 'snorted', 'snorts',
  'frowned', 'frowns', 'paused', 'pauses', 'looked', 'looks', 'glanced',
  'glances', 'turned', 'turns', 'leaned', 'leans', 'tilted', 'tilts',
  'reached', 'reaches', 'stepped', 'steps', 'crossed', 'crosses',
  'crouched', 'crouches', 'pulled', 'pulls', 'pushed', 'pushes', 'picked',
  'picks', 'wiped', 'wipes', 'lifted', 'lifts', 'raised', 'raises',
  'lowered', 'lowers', 'dropped', 'drops', 'moved', 'moves', 'walked',
  'walks', 'stopped', 'stops', 'gestured', 'gestures', 'settled',
  'settles', 'tapped', 'taps', 'watched', 'watches', 'waited', 'waits',
  'studied', 'studies', 'sat', 'sits', 'stood', 'stands', 'rose', 'rises',
  'took', 'takes', 'held', 'holds', 'gave', 'gives', 'went', 'goes',
  'shook', 'shakes', 'set', 'sets', 'folded', 'folds', 'straightened',
  'straightens', 'hesitated', 'hesitates', //
};

/// Words after a speech verb that may be its subject ("said the elf").
const _subjects = {
  'the', 'a', 'an', 'she', 'he', 'they', 'it', 'her', 'his', 'their', //
};

/// [text], a reply's narration, with the name put back wherever a tag of
/// [cast]'s NPCs stands in its place. Doing it again changes nothing.
///
/// Leans to leaving the text alone: only a known tag, outside speech, where a
/// subject is wanted, straight before `'s` or a verb listed here.
///
/// With [complete] false more text is to come, and the text ends at the first
/// tag whose next words are still arriving. What is returned never changes as
/// more text comes, so it can be shown.
String nameTaggedSubjects(
  String text,
  SpeakerCast cast, {
  bool complete = true,
}) {
  if (cast.isEmpty || !text.contains('{{')) return text;
  final out = StringBuffer();
  var read = 0;
  for (final tag in _tag.allMatches(text)) {
    final speaker = _speakerOf(tag.group(1)!, cast);
    if (speaker == null || _unfit.hasMatch(speaker.name)) continue;
    final before = text.substring(0, tag.start);
    if (!_atSubject(before)) continue;
    final wants = _wantsName(text, tag.end, speaker.name, complete: complete);
    if (wants == null) {
      out.write(text.substring(read, tag.end));
      return out.toString();
    }
    if (!wants) continue;
    out.write(text.substring(read, tag.end));
    read = _gap.matchAsPrefix(text, tag.end)!.end;
    // One space before the name, on whichever side of the tag it was.
    final plain = before.replaceAll(_tag, '');
    if (plain.isNotEmpty && !plain.endsWith('\n') && !_spaced(plain)) {
      out.write(' ');
    }
    out.write(_nameIn(text.substring(0, tag.end), speaker.name));
    if (text[read] != "'" && text[read] != '’') out.write(' ');
  }
  out.write(text.substring(read));
  return out.toString();
}

bool _spaced(String text) => text.endsWith(' ') || text.endsWith('\t');

/// The NPC a tag's [raw] handle stands for: by handle, or by a name some
/// models write there (`{{Mara}}`), when only one has it. Never the player.
SpeakerHandle? _speakerOf(String raw, SpeakerCast cast) {
  var handle = raw.trim().toLowerCase();
  if (handle.startsWith('/')) handle = handle.substring(1);
  final known = cast.lookup(handle);
  if (known != null) return known.isPlayer ? null : known;
  final named = [
    for (final speaker in cast.speakers)
      if (speaker.name.trim().toLowerCase() case final name
          when name == handle || name.split(' ').first == handle)
        speaker,
  ];
  return named.length == 1 ? named.single : null;
}

/// Whether [before] ends outside speech and where a subject is wanted.
bool _atSubject(String before) {
  final line = before
      .substring(before.lastIndexOf('\n') + 1)
      .replaceAll(_tag, '');
  var speaking = false;
  for (final mark in line.split('')) {
    speaking = switch (mark) {
      '"' => !speaking,
      '“' => true,
      '”' => false,
      _ => speaking,
    };
  }
  return !speaking && _wantsSubject.hasMatch(line.replaceFirst(_trailing, ''));
}

/// Whether the words of [text] from [at] on lack [name] as their subject, or
/// null when more text could still say.
bool? _wantsName(String text, int at, String name, {required bool complete}) {
  final from = _gap.matchAsPrefix(text, at)!.end;
  bool? undecided() => complete ? false : null;
  if (from == text.length) return undecided();
  if (text[from] == "'" || text[from] == '’') {
    if (from != at) return false;
    // "'s" and what follows it.
    if (text.length < from + 3 && !complete) return null;
    return _possessive.matchAsPrefix(text, from) != null;
  }
  final word = _word.matchAsPrefix(text, from);
  if (word == null) return false;
  if (word.end == text.length && !complete) return null;
  if (_wordGoesOn.matchAsPrefix(text, word.end) != null) return false;
  if (_actionVerbs.contains(word[0])) return true;
  if (!_speechVerbs.contains(word[0])) return false;
  final next = _nextWord.matchAsPrefix(text, word.end);
  if (!complete &&
      (next?.end ?? _gap.matchAsPrefix(text, word.end)!.end) == text.length) {
    return null;
  }
  if (next == null) return true;
  final follows = next.group(1)!.toLowerCase();
  return !_subjects.contains(follows) &&
      !name
          .toLowerCase()
          .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
          .contains(follows);
}

/// What the story calls [name]: the first name once [soFar] has used it by
/// itself, else all of it, as "Captain" alone may not be what they go by.
String _nameIn(String soFar, String name) {
  final full = name.trim();
  final words = full.split(RegExp(r'\s+'));
  if (words.length < 2 ||
      const {'the', 'a', 'an'}.contains(words[0].toLowerCase())) {
    return full;
  }
  final alone = RegExp(
    '(?<![\\p{L}\\p{N}])${RegExp.escape(words[0])}'
    '(?![\\p{L}\\p{N}]|\\s+${RegExp.escape(words[1])})',
    unicode: true,
  );
  return alone.hasMatch(soFar) ? words[0] : full;
}
