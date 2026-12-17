import 'dart:math';

import '../engine/engine.dart' show cutText, stripSpeakerTags;

/// Builds the recap for campaigns played offline or in direct mode, from the
/// turns themselves and without a model call. The same turns and seed always
/// give the same text.
class LocalRecap {
  const LocalRecap._();

  /// The recap of a campaign with no turns. It is not stored.
  static const empty = 'No turns have been played yet.';

  /// How many earlier actions the recap names between the first and latest.
  static const _middleActions = 3;

  static const _openers = [
    'The story began when you chose',
    'It all started with',
    'Your journey opened with',
  ];

  /// Summarizes [turns], in sequence order, under [label] (for example
  /// "Offline recap"). [seed] picks the wording.
  static String build(
    List<Map<String, dynamic>> turns, {
    required String label,
    int seed = 0,
  }) {
    if (turns.isEmpty) return empty;
    final count = turns.length;
    final parts = <String>[
      '$label: $count turn${count == 1 ? '' : 's'} recorded.',
    ];
    final actions = [
      for (final turn in turns)
        if (turn['player_input'] case final String input
            when input.trim().isNotEmpty)
          input.trim(),
    ];
    if (actions.isNotEmpty) {
      final opener = _openers[Random(seed + count).nextInt(_openers.length)];
      parts.add('$opener ${_quote(actions.first)}.');
    }
    if (actions.length > 2) {
      final middle = actions.sublist(1, actions.length - 1);
      final named = middle.take(_middleActions).map(_quote).join(', ');
      final more = middle.length > _middleActions
          ? ' and ${middle.length - _middleActions} more'
          : '';
      parts.add('Along the way: $named$more.');
    }
    final latest = turns.last;
    final narration = switch (latest['narration']) {
      final String text => stripSpeakerTags(text),
      final other => other,
    };
    final latestAction = actions.length > 1 ? actions.last : null;
    if (latestAction != null || narration is String) {
      final buffer = StringBuffer('Most recently');
      if (latestAction != null) buffer.write(': ${_quote(latestAction)}');
      if (narration is String && narration.trim().isNotEmpty) {
        buffer.write(latestAction == null ? ': ' : ' — ');
        buffer.write(_clip(narration.trim(), 120));
      }
      final text = buffer.toString();
      if (text != 'Most recently') parts.add(_endSentence(text));
    }
    return parts.join(' ');
  }

  static String _quote(String text) => '"${_clip(text, 60)}"';

  static String _clip(String text, int limit) {
    final flat = text.replaceAll(RegExp(r'\s+'), ' ');
    if (flat.length <= limit) return flat;
    return '${cutText(flat, limit - 1).trimRight()}…';
  }

  static String _endSentence(String text) =>
      RegExp(r'[.!?…"]$').hasMatch(text) ? text : '$text.';
}
