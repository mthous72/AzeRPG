// ignore_for_file: avoid_print

// The memory note (#1481): on two saved 100-turn adventures, does the app see
// that an action calls on the past, and is the stored line it picks the right
// one? No model is called. Run by path, from client/:
//
//   flutter test tool/measure/memory_note_test.dart
//
// Settings: AZERPG_NOTE_QUESTIONS, a file of questions as
// thoughts/shared/playtests/2027-01-01-1481-questions.json (the default).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/engine/src/memory_note.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:flutter_test/flutter_test.dart';

import '../playtest/strain_setup.dart' show loadedDatabase;

const _folder = '../thoughts/shared/playtests/2027-01-01-1481';

String _cut(String text, [int most = 150]) =>
    text.length > most ? text.substring(0, most) : text;

void main() {
  test('the memory note on saved adventures', () async {
    final asked = (jsonDecode(
      File(
        Platform.environment['AZERPG_NOTE_QUESTIONS'] ??
            '$_folder-questions.json',
      ).readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();
    final tally = <String, int>{};
    void count(String key, [bool yes = true]) =>
        tally[key] = (tally[key] ?? 0) + (yes ? 1 : 0);

    for (final adventure in [1, 2]) {
      final saved = jsonDecode(
        utf8.decode(
          gzip.decode(
            File('$_folder-adventure-$adventure.json.gz').readAsBytesSync(),
          ),
        ),
      ) as Map<String, dynamic>;
      final database = loadedDatabase(saved);
      final facts = await EngineStateStore(database)
          .campaignFacts('long-campaign');
      final names = {
        for (final one in database.tables['characters']!.values)
          one['id'] as String: one['name'] as String,
      };
      final rows = database.tables['turns']!.values.toList()
        ..sort(
          (a, b) => (a['sequence'] as int).compareTo(b['sequence'] as int),
        );
      final turns = [
        for (final row in rows)
          Turn.validate({
            for (final key in const [
              'id',
              'campaign_id',
              'narration',
              'created_at',
            ])
              key: row[key],
            'player_input': '${row['player_input']}'.isEmpty
                ? '-'
                : row['player_input'],
          }),
      ];
      // What the app would find for [action] as turn [at], with the newest
      // eight turns quoted in the prompt already.
      List<StoredLine> found(String action, int at) => storedLinesFor(
        action: action,
        names: names,
        facts: [
          for (final fact in facts)
            if (at >= rows.length ||
                compareTimestamps(
                      fact.changedAt,
                      rows[at]['created_at'] as String,
                    ) <
                    0)
              fact,
        ],
        olderTurns: turns.take(at - 8).toList(),
      );

      for (final one in asked.where((one) => one['adventure'] == adventure)) {
        final action = one['action'] as String;
        final wording = one['wording'] as String;
        bool right(String line) => (one['answer'] as List).any(
          (word) => RegExp('\\b$word', caseSensitive: false).hasMatch(line),
        );
        final due = callsOnPast(action);
        final matches = found(action, rows.length);
        final lines = [for (final match in matches) match.text];
        final note = calledFor(action, matches);
        final rank = lines.indexWhere(right) + 1;
        count('$wording: asked');
        count('$wording: seen as calling on the past', due);
        count('$wording: right line first', rank == 1);
        count('$wording: right line in the first 3', rank > 0 && rank < 4);
        count('$wording: right note', note != null && rank == 1);
        count('$wording: wrong note', note != null && rank != 1);
        print(
          '${note != null ? 'NOTE' : '-   '} rank $rank of ${lines.length} '
          '[$adventure $wording] ${_cut(action, 110)}\n'
          '       => ${lines.isEmpty ? '(none)' : _cut(lines.first)}',
        );
      }
      for (var at = 15; at < rows.length; at++) {
        final action = rows[at]['player_input'] as String;
        final clause = action.split(RegExp(r'(?<=[.!?])\s|[,;]| — ')).first;
        for (final (kind, text) in [('whole', action), ('clause', clause)]) {
          final due = callsOnPast(text);
          final note = calledFor(text, found(text, at));
          count('ordinary $kind: note', note != null);
          if (note != null) {
            print(
              'NEEDLESS? $kind T$at ${_cut(text)}\n       => ${_cut(note)}',
            );
          }
        }
      }
    }
    for (final MapEntry(:key, :value) in tally.entries) {
      print('$key: $value');
    }
  });
}
