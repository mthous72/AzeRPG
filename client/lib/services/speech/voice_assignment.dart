import 'speech_engine.dart' show SpeechVoice;

/// The voices picked for a story's speakers (#772).
class VoiceAssignment {
  const VoiceAssignment({
    required this.narrator,
    required this.npcs,
    this.shared = 0,
    this.unavailable = const {},
  });

  /// The narrator's voice; null for the engine's default.
  final SpeechVoice? narrator;

  /// Each NPC's voice by character ID; null for the engine's default.
  final Map<String, SpeechVoice?> npcs;

  /// How many speakers (narrator included) repeat a voice another speaker
  /// has: speakers minus distinct voices.
  final int shared;

  /// Speakers whose chosen voice is no longer offered, so they were given an
  /// automatic pick instead.
  final Set<String> unavailable;
}

/// The voices to offer: those in [language], then the rest only when none
/// is, each group by locale and name. [saved] is kept in the list even when
/// it is in another language.
List<SpeechVoice> offeredVoices(
  List<SpeechVoice> voices,
  String language,
  SpeechVoice? saved,
) {
  String languageOf(SpeechVoice voice) =>
      voice.locale.split(RegExp('[-_]')).first.toLowerCase();
  final matching = voices
      .where((voice) => languageOf(voice) == language.toLowerCase())
      .toList();
  final list = matching.isEmpty ? [...voices] : matching;
  if (saved != null && voices.contains(saved) && !list.contains(saved)) {
    list.add(saved);
  }
  list.sort((a, b) {
    final byLocale = a.locale.compareTo(b.locale);
    return byLocale != 0 ? byLocale : a.name.compareTo(b.name);
  });
  return list;
}

/// The group a voice belongs to for spreading, or null for none. Voices in
/// different groups sound more different than voices in one.
typedef VoiceGroup = String? Function(SpeechVoice voice);

/// Groups a Kokoro voice by its accent and gender prefix (`af`, `am`, `bf`,
/// `bm`).
String? kokoroVoiceGroup(SpeechVoice voice) {
  final cut = voice.name.indexOf('_');
  return cut > 0 ? voice.name.substring(0, cut) : null;
}

/// Groups a device voice by its locale.
String? localeVoiceGroup(SpeechVoice voice) =>
    voice.locale.isEmpty ? null : voice.locale;

/// [voices] in the order picks are spread over: sorted by locale then name,
/// then the groups interleaved one voice at a time, so voices next to each
/// other differ in group. Without groups it is the sorted order.
List<SpeechVoice> spreadOrder(List<SpeechVoice> voices, {VoiceGroup? groupOf}) {
  final sorted = [...voices]
    ..sort((a, b) {
      final byLocale = a.locale.compareTo(b.locale);
      return byLocale != 0 ? byLocale : a.name.compareTo(b.name);
    });
  if (groupOf == null) return sorted;
  final groups = <String?, List<SpeechVoice>>{};
  for (final voice in sorted) {
    groups.putIfAbsent(groupOf(voice), () => []).add(voice);
  }
  if (groups.length < 2) return sorted;
  final lists = groups.values.toList();
  final longest = lists.fold<int>(0, (m, l) => l.length > m ? l.length : m);
  return [
    for (var round = 0; round < longest; round++)
      for (final list in lists)
        if (round < list.length) list[round],
  ];
}

/// Picks a voice for the narrator and each NPC of [castIds] (#772).
///
/// [available] are the voices of the provider in use, already filtered to
/// the story's language. [narratorDefault] is the player's existing single
/// voice. [overrides] are the voices the player chose, by speaker
/// (`narrator` or a character ID); an override that is not in [available]
/// is ignored and listed in [VoiceAssignment.unavailable].
///
/// Narrator: its override, else [narratorDefault], else the first voice.
/// Each NPC without an override, in cast order, takes the unused voice
/// farthest (circular distance in the [spreadOrder]) from the voices
/// already in use, ties to the lower position. When every voice is in use
/// the least used is repeated, farthest from the narrator. The result is
/// deterministic, and an NPC added at the end changes nobody else's voice.
///
/// With no [available] voices, everyone takes [narratorDefault] (the engine
/// default when null).
VoiceAssignment assignVoices({
  required List<SpeechVoice> available,
  required SpeechVoice? narratorDefault,
  required List<String> castIds,
  Map<String, SpeechVoice> overrides = const {},
  String narratorKey = 'narrator',
  VoiceGroup? groupOf,
}) {
  if (available.isEmpty) {
    final narrator = overrides[narratorKey] ?? narratorDefault;
    return VoiceAssignment(
      narrator: narrator,
      npcs: {for (final id in castIds) id: overrides[id] ?? narratorDefault},
      shared: castIds.length,
    );
  }

  final order = spreadOrder(available, groupOf: groupOf);
  final unavailable = <String>{};
  SpeechVoice? usable(String speaker) {
    final chosen = overrides[speaker];
    if (chosen == null) return null;
    if (_find(order, chosen) < 0) {
      unavailable.add(speaker);
      return null;
    }
    return order[_find(order, chosen)];
  }

  final counts = List<int>.filled(order.length, 0);
  final used = <int>[];
  void take(int index) {
    counts[index]++;
    used.add(index);
  }

  final narratorChosen = usable(narratorKey);
  final SpeechVoice narrator;
  if (narratorChosen != null) {
    narrator = narratorChosen;
    take(_find(order, narrator));
  } else if (narratorDefault != null) {
    narrator = narratorDefault;
    final at = _find(order, narrator);
    if (at >= 0) take(at);
  } else {
    narrator = order.first;
    take(0);
  }
  final narratorAt = _find(order, narrator);

  final picked = <String, SpeechVoice?>{};
  // Overrides come first, so automatic picks avoid them whatever the order.
  for (final id in castIds) {
    if (usable(id) case final voice?) {
      picked[id] = voice;
      take(_find(order, voice));
    }
  }
  for (final id in castIds) {
    if (picked.containsKey(id)) continue;
    final index = _pick(order.length, counts, used, narratorAt);
    picked[id] = order[index];
    take(index);
  }

  final voices = {narrator, ...picked.values};
  return VoiceAssignment(
    narrator: narrator,
    npcs: {for (final id in castIds) id: picked[id]},
    shared: castIds.length + 1 - voices.length,
    unavailable: unavailable,
  );
}

int _find(List<SpeechVoice> order, SpeechVoice voice) =>
    order.indexWhere((v) => v.name == voice.name);

int _distance(int a, int b, int size) {
  final gap = (a - b).abs();
  return gap < size - gap ? gap : size - gap;
}

/// The position to give the next speaker: an unused one farthest from the
/// ones in use, else the least used, farthest from the narrator.
int _pick(int size, List<int> counts, List<int> used, int narratorAt) {
  int farthest(Iterable<int> candidates, List<int> from) {
    var best = -1;
    var bestGap = -1;
    for (final index in candidates) {
      final gap = from.isEmpty
          ? 0
          : from.map((u) => _distance(index, u, size)).reduce(_min);
      if (gap > bestGap) {
        best = index;
        bestGap = gap;
      }
    }
    return best;
  }

  final unused = [
    for (var i = 0; i < size; i++)
      if (counts[i] == 0) i,
  ];
  if (unused.isNotEmpty) return farthest(unused, used);
  final least = counts.reduce(_min);
  return farthest(
    [
      for (var i = 0; i < size; i++)
        if (counts[i] == least) i,
    ],
    [if (narratorAt >= 0) narratorAt],
  );
}

int _min(int a, int b) => a < b ? a : b;

/// A warning for the Story voices section (#772).
class VoiceWarning {
  const VoiceWarning({required this.message, required this.showCloudLink});

  final String message;

  /// Whether to offer a way to the cloud voice provider setting.
  final bool showCloudLink;
}

/// The warning to show when [availableCount] voices cannot give each of
/// [speakerCount] speakers (narrator plus NPCs) their own, or null. Having
/// as many voices as speakers is no warning.
VoiceWarning? voiceWarning({
  required int availableCount,
  required int speakerCount,
  required String providerId,
}) {
  if (availableCount <= 0 || availableCount >= speakerCount) return null;
  final cloud = providerId == 'device' || providerId == 'server';
  final voices = availableCount == 1 ? 'voice' : 'voices';
  return VoiceWarning(
    message:
        'This ${providerId == 'device' ? 'device' : 'voice source'} has '
        '$availableCount $voices for $speakerCount speakers, so some will '
        'share a voice.${cloud ? ' Cloud voices (Gemini, ElevenLabs) have many more.' : ''}',
    showCloudLink: cloud,
  );
}
