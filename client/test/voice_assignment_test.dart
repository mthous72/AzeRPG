// Automatic voice assignment and the fewer-voices warning (#772).
import 'package:azerpg_client/services/speech/kokoro/kokoro_clip_source.dart';
import 'package:azerpg_client/services/speech/speech_engine.dart';
import 'package:azerpg_client/services/speech/voice_assignment.dart';
import 'package:flutter_test/flutter_test.dart';

List<SpeechVoice> _kokoro() => [
  for (final v in kokoroEnglishVoices) (name: v.name, locale: v.locale),
];

List<SpeechVoice> _device(int count) => [
  for (var i = 0; i < count; i++) (name: 'voice-$i', locale: 'en-US'),
];

void main() {
  group('assignVoices', () {
    test('Kokoro voices: seven speakers all differ, spread apart', () {
      final voices = _kokoro();
      final cast = ['a', 'b', 'c', 'd', 'e', 'f'];
      final result = assignVoices(
        available: voices,
        narratorDefault: (name: 'af_heart', locale: 'en-US'),
        castIds: cast,
        groupOf: kokoroVoiceGroup,
      );
      final picked = [
        result.narrator!,
        for (final id in cast) result.npcs[id]!,
      ];
      expect(picked.map((v) => v.name).toSet(), hasLength(7));
      expect(result.shared, 0);
      expect(result.narrator!.name, 'af_heart');
      // Accent and gender groups are mixed, not one run of the same.
      expect(
        picked.map((v) => v.name.substring(0, 2)).toSet().length,
        greaterThanOrEqualTo(3),
      );
      // Positions in the spread order are well apart.
      final order = spreadOrder(voices, groupOf: kokoroVoiceGroup);
      final at = [
        for (final v in picked) order.indexWhere((o) => o.name == v.name),
      ]..sort();
      var minGap = order.length;
      for (var i = 0; i < at.length; i++) {
        final next = at[(i + 1) % at.length];
        final gap = (next - at[i] + order.length) % order.length;
        if (gap < minGap) minGap = gap;
      }
      expect(minGap, greaterThanOrEqualTo(2));
    });

    test('fewer voices than speakers repeats; narrator not shared first', () {
      final result = assignVoices(
        available: _device(3),
        narratorDefault: null,
        castIds: ['a', 'b', 'c', 'd'],
      );
      final firstTwo = {result.npcs['a']!.name, result.npcs['b']!.name};
      expect(firstTwo, hasLength(2));
      expect(firstTwo, isNot(contains(result.narrator!.name)));
      expect(result.npcs['c'], isNotNull);
      expect(result.npcs['d'], isNotNull);
      expect(result.shared, 2);
    });

    test('one voice: everyone shares it; none: engine default for all', () {
      final one = assignVoices(
        available: _device(1),
        narratorDefault: null,
        castIds: ['a', 'b'],
      );
      expect(
        {one.narrator, ...one.npcs.values},
        {(name: 'voice-0', locale: 'en-US')},
      );
      expect(one.shared, 2);

      final none = assignVoices(
        available: const [],
        narratorDefault: null,
        castIds: ['a', 'b'],
      );
      expect(none.narrator, isNull);
      expect(none.npcs.values, everyElement(isNull));

      final saved = assignVoices(
        available: const [],
        narratorDefault: (name: 'Kore', locale: ''),
        castIds: ['a'],
      );
      expect(saved.npcs['a']!.name, 'Kore');
    });

    test('an override is honoured and the others avoid it', () {
      final voices = _device(5);
      final base = assignVoices(
        available: voices,
        narratorDefault: voices.first,
        castIds: ['a', 'b'],
      );
      final taken = base.npcs['a']!;
      final result = assignVoices(
        available: voices,
        narratorDefault: voices.first,
        castIds: ['a', 'b'],
        overrides: {'b': taken},
      );
      expect(result.npcs['b'], taken);
      expect(result.npcs['a'], isNot(taken));
      final narrator = assignVoices(
        available: voices,
        narratorDefault: voices.first,
        castIds: ['a'],
        overrides: {'narrator': voices[3]},
      );
      expect(narrator.narrator, voices[3]);
      expect(narrator.npcs['a'], isNot(voices[3]));
    });

    test('an override no longer offered is ignored and reported', () {
      final result = assignVoices(
        available: _device(4),
        narratorDefault: null,
        castIds: ['a'],
        overrides: {'a': (name: 'gone', locale: 'en-US')},
      );
      expect(result.unavailable, {'a'});
      expect(result.npcs['a']!.name, startsWith('voice-'));
    });

    test('adding an NPC does not change the others; deterministic', () {
      final voices = _kokoro();
      List<String?> names(List<String> cast) {
        final r = assignVoices(
          available: voices,
          narratorDefault: voices.first,
          castIds: cast,
          groupOf: kokoroVoiceGroup,
        );
        return [for (final id in cast) r.npcs[id]?.name];
      }

      final three = names(['a', 'b', 'c']);
      final four = names(['a', 'b', 'c', 'd']);
      expect(four.sublist(0, 3), three);
      expect(names(['a', 'b', 'c']), three);
    });
  });

  group('voiceWarning', () {
    test('equal is no warning, one fewer warns', () {
      expect(
        voiceWarning(availableCount: 3, speakerCount: 3, providerId: 'device'),
        isNull,
      );
      final warning = voiceWarning(
        availableCount: 2,
        speakerCount: 3,
        providerId: 'device',
      )!;
      expect(warning.message, contains('2 voices for 3 speakers'));
      expect(warning.message, contains('Cloud voices'));
      expect(warning.showCloudLink, isTrue);
    });

    test('no cloud pointer for cloud or Kokoro, none with no voices', () {
      final kokoro = voiceWarning(
        availableCount: 2,
        speakerCount: 5,
        providerId: 'kokoro',
      )!;
      expect(kokoro.showCloudLink, isFalse);
      expect(kokoro.message, isNot(contains('Cloud voices')));
      expect(
        voiceWarning(availableCount: 0, speakerCount: 5, providerId: 'device'),
        isNull,
      );
    });
  });
}
