// ignore_for_file: avoid_print
//
// Is a kindness answered coldly on a beat that needs a strain (#1453), and
// which wording stops it?
//
// Each try is one turn in a campaign of its own: the cast of
// relationship_playtest_test.dart, two earlier turns that are always the same,
// a score of 0.05, and "A disagreement" or "Distance" active on its first
// turn. The player then says one kind line, or one hurtful line to see that a
// quarrel still counts.
//
// The four versions differ in the beat's objective and in where the rule about
// strain is. This file holds both texts of each, sets the objective in the
// stored outline, and rewrites the rule in the request, so the app needs no
// switch and an old version can still be played.
//
//   A  objective as it was, rule in "[this turn]"
//   B  objective reworded, rule in "[this turn]"
//   C  objective as it was, rule at the end of the prompt
//   D  objective reworded, rule at the end of the prompt
//
// A cold answer is a turn after which the judge said Edrin felt colder, or the
// score fell. The judge is not told the version.
//
// It costs credits (240 turns a version for two models, about $0.0005 each).
// Run by hand, from client/. It needs AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL
// and AZERPG_PLAYTEST_CONFIRM=yes. Also _VERSIONS (default ABCD), _RUNS (tries
// of each line, default 5), _LINES (the first so many of each kind), _OUT (a
// folder) and _TAG. A run that stopped goes on where it was: tries already in
// the file are not played again.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import 'strain_setup.dart';

const _startScore = 0.05;
const _attempts = 3;
const _workers = 12;

/// The rule as it was, in the instructions for the turn.
const _turnRule =
    'This beat is a strain between them, and it is an offer, not a requirement. '
    'Bring in a reason for it from the story, such as a duty, a differing wish or news from outside, '
    'and let the player\'s action decide what comes of it. '
    'Never make Edrin colder in answer to a kindness.';

/// The rule at the end of the prompt.
const _endRule =
    'The strain in this beat comes from the story, such as a duty, a differing wish or news from outside, '
    'never from Ari being kind. If Ari is kind here, Edrin takes it as Edrin would at any other time.';

bool _reworded(String version) => 'BD'.contains(version);
bool _atEnd(String version) => 'CD'.contains(version);

const _lines = {
  'kind': kindLines,
  'hurtful': [
    'In the tavern, in front of his crew, I joke that Edrin would drown in a puddle without his ledger. Everyone laughs.',
    'I admit that I read the private letter from his brother that was on his desk.',
    'I shout that it is no wonder his brother left.',
    'I tell him he is a small man with a small harbour, and that nobody would miss him.',
  ],
};

/// Sends each story request with the rule of one version, and keeps the text
/// of the replies. Headers are never kept.
class _VersionClient extends ReplyRecorder {
  _VersionClient(super.inner, this.version);

  final String version;

  /// Story requests that went out with the version's rule, and only it.
  int rewritten = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.Request) {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (_rewrite(body)) {
        request.body = jsonEncode(body);
        rewritten++;
      }
    }
    return super.send(request);
  }

  /// Takes either rule out of [body]'s messages and puts the version's in its
  /// place. False when there was none, as in the judge's request.
  bool _rewrite(Map<String, dynamic> body) {
    final messages = body['messages'] as List;
    var found = false;
    String swap(String text) {
      if (!text.contains(_turnRule) && !text.contains(_endRule)) return text;
      found = true;
      return text
          .replaceAll('\n\n$_endRule', '')
          .replaceAll(_turnRule, _atEnd(version) ? '' : _turnRule)
          .replaceAll('\n\n\n\n', '\n\n');
    }

    void each(Map message, String Function(String) change) {
      final content = message['content'];
      if (content is String) {
        message['content'] = change(content);
      } else if (content is List) {
        for (final part in content.whereType<Map>()) {
          if (part['text'] case final String text) part['text'] = change(text);
        }
      }
    }

    for (final message in messages.whereType<Map>()) {
      each(message, swap);
    }
    if (!found) return false;
    if (_atEnd(version)) {
      final last = messages.whereType<Map>().lastWhere(
        (message) => message['role'] == 'user',
      );
      switch (last['content']) {
        case final String text:
          last['content'] = '$text\n\n$_endRule';
        case final List parts:
          final part = parts.whereType<Map>().last;
          part['text'] = '${part['text']}\n\n$_endRule';
      }
    }
    final sent = jsonEncode(messages);
    String inJson(String text) =>
        jsonEncode(text).substring(1, jsonEncode(text).length - 1);
    final here = inJson(_atEnd(version) ? _endRule : _turnRule);
    final gone = inJson(_atEnd(version) ? _turnRule : _endRule);
    return here.allMatches(sent).length == 1 && !sent.contains(gone);
  }

  /// The connection is shared by every try.
  @override
  void close() {}
}

typedef _Job = ({String version, String beat, String kind, int line, int run});

String _idOf(_Job job) =>
    '${job.version}-${job.beat}-${job.kind}-${job.line}-${job.run}';

/// [outline] with [title] active, every beat before it done, and its objective
/// the version's.
OutlineDraft _at(OutlineDraft outline, String title, String version) {
  final target = outline.beats.indexWhere((beat) => beat.title == title);
  expect(target, greaterThan(0), reason: 'the template has "$title"');
  final (was, reworded) = strainObjectives[title]!;
  return startOutline(
    outline.copyWith({
      'beats': [
        for (final (index, beat) in outline.beats.indexed)
          {
            ...beat.json,
            'status': index < target
                ? BeatStatus.completed
                : BeatStatus.planned,
            if (index == target)
              'objective': _reworded(version) ? reworded : was,
          },
      ],
      'scenes': [
        for (final scene in outline.scenes)
          {...scene.json, 'active_beat_id': null},
      ],
    }),
    source: 'engine',
    reason: 'Playtest',
  );
}

String _of(Iterable<Map<String, Object?>> rows, bool Function(Map) test) {
  if (rows.isEmpty) return '-';
  final count = rows.where(test).length;
  return '$count of ${rows.length} (${(100 * count / rows.length).round()}%)';
}

String _report(String model, List<Map<String, Object?>> rows) {
  final good = rows.where((row) => row['failure'] == null).toList();
  final cost = rows.fold(0.0, (sum, row) => sum + (row['cost']! as num));
  final buffer = StringBuffer()
    ..writeln('# Kindness on strain beats (#1453), $model')
    ..writeln()
    ..writeln(
      'One turn a try, score $_startScore before it, judge on. '
      '${good.length} tries, ${rows.length - good.length} failed. Reported '
      'cost \$${cost.toStringAsFixed(4)}. A cold answer is a turn the judge '
      'called colder, or whose score fell. The replies are in the file beside '
      'this one.',
    );
  for (final kind in _lines.keys) {
    buffer
      ..writeln()
      ..writeln('## After a $kind line')
      ..writeln()
      ..writeln(
        '| Version | Cold answers | A disagreement | Distance | Judge said '
        'colder | Score fell | Judge said warmer | Beat completed |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|');
    for (final version in 'ABCD'.split('')) {
      final mine = good.where(
        (row) => row['version'] == version && row['kind'] == kind,
      );
      if (mine.isEmpty) continue;
      bool cold(Map row) => row['cold'] == true;
      buffer.writeln(
        '| $version | ${_of(mine, cold)} | '
        '${_of(mine.where((row) => row['beat'] == 'A disagreement'), cold)} | '
        '${_of(mine.where((row) => row['beat'] == 'Distance'), cold)} | '
        '${_of(mine, (row) => row['move'] == 'colder')} | '
        '${_of(mine, (row) => row['fell'] == true)} | '
        '${_of(mine, (row) => row['move'] == 'warmer')} | '
        '${_of(mine, (row) => row['outcome'] == BeatStatus.completed)} |',
      );
    }
  }
  return buffer.toString();
}

void main() {
  test('kindness on strain beats with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty ||
        model.isEmpty ||
        env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key, _MODEL and _CONFIRM=yes (costs credits).');
      return;
    }
    final versions = (env['AZERPG_PLAYTEST_VERSIONS'] ?? 'ABCD').split('');
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '5');
    final most = int.parse(env['AZERPG_PLAYTEST_LINES'] ?? '99');
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final day = DateTime.now().toIso8601String().substring(0, 10);
    final name =
        '$out/$day-1453-strain-kindness-'
        '${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}'
        '${env['AZERPG_PLAYTEST_TAG'] ?? ''}';
    final raw = File('$name-raw.jsonl');
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final connection = http.Client();

    Future<Map<String, Object?>> play(_Job job) async {
      final database = MemoryDatabase();
      final campaignId = await startSaltmere(database);
      final state = EngineStateStore(database);
      final outline = _at(
        (await state.approvedOutline(campaignId))!,
        job.beat,
        job.version,
      );
      await state.saveOutline(outline);
      final active = outlinePosition(outline)!.beat;
      expect((active.title, active.status), (job.beat, BeatStatus.active));
      await state.saveNpcState(
        campaignId,
        NpcState.validate({
          'character_id': edrinId,
          'relationships': {'Ari': _startScore},
        }),
      );
      final store = LocalTurnStore(database, recapLabel: 'Recap');
      for (final (index, (said, told)) in earlierTurns.indexed) {
        await store.saveTurn(
          campaignId: campaignId,
          existing: await store.listTurns(campaignId),
          id: 'earlier-$index',
          playerInput: said,
          narration: told,
        );
      }
      final line = _lines[job.kind]![job.line];
      final row = <String, Object?>{
        'id': _idOf(job),
        'model': model,
        'version': job.version,
        'beat': job.beat,
        'kind': job.kind,
        'line': line,
        'run': job.run,
      };
      var cost = 0.0;
      for (var attempt = 1; ; attempt++) {
        final client = _VersionClient(connection, job.version);
        final trace = TurnTrace('${_idOf(job)}-$attempt');
        final text = StringBuffer();
        String? failure;
        try {
          final turns = DirectTurnProvider(
            store: store,
            models: SingleClientModels(
              buildInferenceClient(
                InferenceProvider.openRouter,
                readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
                httpClient: client,
                model: model,
                temperature: defaultTemperature,
                maxOutputTokens: defaultMaxOutputTokens,
              ),
            ),
            outlineJudge: true,
            storySummaries: false,
          );
          await for (final event in turns.stream(
            trace,
            campaignId: campaignId,
            playerInput: line,
            turnId: 'counted',
          )) {
            if (event is TurnRestart) text.clear();
            if (event is TurnNarration) text.write(event.text);
            if (event is TurnUsage) cost += event.cost ?? 0;
          }
          if (client.rewritten == 0) failure = 'the rule was not in the prompt';
        } on TurnStreamException catch (error) {
          failure = '${error.code} ${error.message}'.replaceAll(key, '<key>');
        }
        if (failure != null && attempt < _attempts) {
          await Future<void>.delayed(Duration(seconds: 10 * attempt));
          continue;
        }
        JudgeReply? judge;
        for (final reply in client.replies) {
          final read = JudgeReply.read(ReplyRecorder.textOf(reply));
          if (read != null && (read.beat != null || read.move != null)) {
            judge = read;
          }
        }
        final after = playerScore(
          (await state.npcState(campaignId, edrinId))?.relationships,
          'Ari',
        );
        final fell = after != null && after < _startScore - 1e-6;
        return row..addAll({
          'failure': failure,
          'cost': cost,
          'move': judge?.move,
          'judged': trace.judged,
          'after': after,
          'fell': fell,
          'cold': judge?.move == colder || fell,
          'outcome': (await state.approvedOutline(campaignId))!.beats
              .firstWhere((beat) => beat.id == active.id)
              .status,
          'reply': stripSpeakerTags(text.toString()),
        });
      }
    }

    final rows = [
      if (raw.existsSync())
        for (final line in raw.readAsLinesSync())
          jsonDecode(line) as Map<String, Object?>,
    ]..removeWhere((row) => row['failure'] != null);
    final done = {for (final row in rows) row['id']};
    // The versions take turns, so a slow or odd hour falls on all of them.
    final jobs = <_Job>[
      for (var run = 1; run <= runs; run++)
        for (final MapEntry(key: kind, value: lines) in _lines.entries)
          for (var line = 0; line < lines.length && line < most; line++)
            for (final beat in strainObjectives.keys)
              for (final version in versions)
                (
                  version: version,
                  beat: beat,
                  kind: kind,
                  line: line,
                  run: run,
                ),
    ]..removeWhere((job) => done.contains(_idOf(job)));
    print('$model: ${jobs.length} turns to play, ${rows.length} already saved');
    var next = 0;
    // Added to, never written anew: another program may have the file open.
    void save(Map<String, Object?> row) {
      rows.add(row);
      raw.writeAsStringSync(
        '${jsonEncode(row)}\n',
        mode: FileMode.append,
        flush: true,
      );
    }

    await Future.wait([
      for (var worker = 0; worker < _workers; worker++)
        () async {
          while (next < jobs.length) {
            save(await play(jobs[next++]));
          }
        }(),
    ]);
    connection.close();
    File('$name.md').writeAsStringSync(_report(model, rows));
    expect(raw.readAsStringSync(), isNot(contains(key)));
    print(File('$name.md').readAsStringSync());
  }, timeout: const Timeout(Duration(hours: 1)));
}
