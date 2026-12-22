import 'package:azerpg_client/engine/src/memory_search.dart' show searchTerms;
import 'package:flutter_test/flutter_test.dart';

import '../tool/measure/memory_probes_test.dart' show replayDetails;
import 'support/long_campaign.dart';
import 'support/paraphrase_questions.dart';

/// The words [question] shares with any of [texts], as the search sees words.
Set<String> _shared(String question, Iterable<String> texts) =>
    searchTerms(question).intersection(searchTerms(texts.join('\n')));

void main() {
  final fixture = LongCampaign.load();

  test('early paraphrases share no word with the planting or the fact', () {
    expect(
      {for (final p in earlyParaphrases) p.detail},
      {for (final q in fixture.recall) q.probe},
    );
    final broken = <String, Set<String>>{};
    for (final paraphrase in earlyParaphrases) {
      final probe = fixture.probes.firstWhere((p) => p.id == paraphrase.detail);
      final recall = fixture.recall.firstWhere((q) => q.probe == probe.id);
      final turn = probe.introducedTurn;
      final planting = fixture.turns[turn - 1];
      final reply = planting['reply'] as Map<String, dynamic>;
      final shared = _shared(paraphrase.question, [
        probe.needle,
        ...recall.keywords,
        planting['player_input'] as String,
        reply['narration'] as String,
        longRunPlantingInputs[turn - 1],
      ]);
      if (shared.isNotEmpty) broken[paraphrase.id] = shared;
    }
    expect(broken, isEmpty);
  });

  test('depth paraphrases share no word with their planting turn', () {
    for (final paraphrase in depthParaphrases) {
      final turn = int.parse(paraphrase.detail.split('-').last);
      expect(
        _shared(paraphrase.question, [longRunDepthPlanting[turn]!]),
        isEmpty,
        reason: paraphrase.id,
      );
    }
  });

  test('replay paraphrases share no word with the planting or the fact', () {
    final details = replayDetails();
    expect(
      {for (final p in replayParaphrases) p.detail},
      {for (final d in details) d.id},
    );
    final broken = <String, Set<String>>{};
    for (final paraphrase in replayParaphrases) {
      final detail = details.firstWhere((d) => d.id == paraphrase.detail);
      final updates = detail.proposal['updates'] as Map<String, dynamic>;
      final shared = _shared(paraphrase.question, [
        detail.needle,
        for (final key in ['content', 'statement', 'label'])
          if (updates[key] case final String text) text,
        '${detail.proposal['reason']}',
      ]);
      if (shared.isNotEmpty) broken[paraphrase.id] = shared;
    }
    expect(broken, isEmpty);
  });
}
