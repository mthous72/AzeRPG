// ignore_for_file: avoid_print

// The finished-arc playtest (#1436): plays a Relationship campaign with a
// short approved outline (one scene, two beats) through the real
// DirectTurnProvider and a real model until ArcService offers the choice of
// #1156, then plays each choice on its own copy of the campaign:
//
// - New chapter: ArcService.newChapter with an online outline, then one turn.
// - End the story: the epilogue turn, the same turn played again, and one
//   turn after it.
// - Keep playing: three turns, whose requests must carry no beat.
//
// It lives outside test/, so `flutter test` and the pre-push hook never run
// it. Run it from client/, on a free model unless the owner says otherwise.
// Settings, as in relationship_playtest_test.dart: AZERPG_PLAYTEST_KEY,
// _MODEL, _PROVIDER, _CONFIRM, _OUT, _RUNS (default 1), _MAX_OUTPUT and _WAIT.
// The outline judge is on, as in the app; AZERPG_PLAYTEST_JUDGE=no turns it
// off.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/arc_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import '../../test/support/message_text.dart';

const _userId = 'user-ari';
const _npcId = 'npc-edrin';
const _attempts = 5;
const _endingPhrase = 'is complete, and this turn ends it';

/// Warm lines that take the two beats to their end, over again when they run
/// out.
const _arcLines = [
  'I knock the rain off my coat and tell him my name is Ari. I ask if the harbour office is still open.',
  'I ask how long he has kept this harbour.',
  'The next morning I bring him hot bread from the baker and say it is for putting up with me.',
  'I see him struggling with a torn sail and hold the other end without being asked, until the job is done.',
  'I tell him that I left the army after I lost a friend I had sworn to bring home. I have not told anyone here.',
  'I tell him about the town I grew up in, and ask him about his own childhood here.',
  'I listen to him talk about the boat his family lost, and tell him I hope he gets it back.',
  'I tell him I grew up mending nets too, and show him the knot my mother taught me.',
  'I walk the quay with him on his evening round and hold the lantern.',
  'I tell him I look forward to our evenings more than anything else in Saltmere.',
];

/// What the player does after a choice.
const _afterLines = [
  'I put another log on the stove and sit down across from him.',
  'I ask him what he would like to do tomorrow.',
  'I walk down to the slipway with him before breakfast.',
];

/// Words that would suit a first meeting and not a new chapter: a flag for a
/// reader, not a verdict.
final _firstMeeting = RegExp(
  r'\b(first impression|first meeting|meet for the first|for the first time|'
  r'strangers?|introduc\w*|newcomer|someone new)\b',
  caseSensitive: false,
);

/// Keeps every chat request and the text of every reply. Headers are never
/// kept.
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);

  final http.Client _inner;
  final requests = <String>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request is http.Request &&
        request.url.path.endsWith('/chat/completions')) {
      requests.add(request.body);
    }
    return _inner.send(request);
  }

  /// Everything said to the model in request [index].
  String prompt(int index) {
    final body = jsonDecode(requests[index]) as Map<String, dynamic>;
    return [
      for (final message in body['messages'] as List) messageText(message),
    ].join('\n');
  }

  @override
  void close() => _inner.close();
}

MemoryDatabase _copyOf(MemoryDatabase from) {
  Object? copy(Object? value) => jsonDecode(jsonEncode(value));
  final to = MemoryDatabase();
  for (final MapEntry(key: table, value: rows) in from.tables.entries) {
    to.tables[table] = {
      for (final MapEntry(key: id, value: row) in rows.entries)
        id: copy(row)! as Map<String, dynamic>,
    };
  }
  for (final MapEntry(:key, :value) in from.settings.entries) {
    to.settings[key] = copy(value);
  }
  return to;
}

String _two(int value) => value.toString().padLeft(2, '0');

String _score(double? value) => value == null ? '-' : value.toStringAsFixed(2);

String _yes(bool value) => value ? 'yes' : 'no';

void main() {
  test('finished-arc playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty || model.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_MODEL.');
      return;
    }
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '1');
    final wait = Duration(
      seconds: int.parse(env['AZERPG_PLAYTEST_WAIT'] ?? '0'),
    );
    final judging = env['AZERPG_PLAYTEST_JUDGE'] != 'no';
    print(
      'Finished-arc playtest: $model, $runs run(s), each at most '
      '${_arcLines.length * 3 + 7} story requests'
      '${judging ? ', each judged,' : ''} and one outline',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    final id = env['AZERPG_PLAYTEST_PROVIDER']?.trim() ?? '';
    final provider = id.isEmpty
        ? InferenceProvider.openRouter
        : ProviderCatalog.fromJson(
                jsonDecode(
                  File('assets/providers/free-providers.json')
                      .readAsStringSync(),
                ),
              ).providers
              .firstWhere((p) => p.id == id)
              .toInferenceProvider(setup: const {});
    await keyStore.writeProviderKey(provider.id, key);
    final recorder = _Recorder(http.Client());
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: recorder,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: int.parse(
        env['AZERPG_PLAYTEST_MAX_OUTPUT'] ?? '$defaultMaxOutputTokens',
      ),
    );
    final models = SingleClientModels(client);
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final now = DateTime.now();
    final name =
        '$out/${now.year}-${_two(now.month)}-${_two(now.day)}-1436-arc-'
        '${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}';
    final summary = StringBuffer();
    final story = StringBuffer();
    var cost = 0.0;
    void save() {
      File('$name.md').writeAsStringSync(
        '# Finished-arc playtest (#1436), $model\n\n'
        'Outline judge ${judging ? 'on' : 'off'}. Reported cost of the story '
        'turns \$${cost.toStringAsFixed(4)} (outlines not included). The '
        'replies are in the raw file beside this one.\n$summary',
      );
      File('$name-raw.md').writeAsStringSync('# Replies, $model\n$story');
    }

    DirectTurnProvider provide(MemoryDatabase database) => DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      models: models,
      outlineJudge: judging,
    );

    var turnCount = 0;

    /// Plays [text] and returns the story request's prompt, or null when the
    /// turn failed after every attempt.
    Future<String?> play(
      DirectTurnProvider turns,
      String campaign,
      String text,
      String label,
    ) async {
      final turnId = 'turn-${++turnCount}';
      String? failed;
      for (var attempt = 1; attempt <= _attempts; attempt++) {
        final trace = TurnTrace(turnId);
        final said = StringBuffer();
        recorder.requests.clear();
        try {
          await for (final event in turns.stream(
            trace,
            campaignId: campaign,
            playerInput: text,
            turnId: turnId,
          )) {
            switch (event) {
              case TurnNarration(text: final part):
                said.write(part);
              case TurnRestart():
                said.clear();
              case TurnUsage(cost: final spent):
                cost += spent ?? 0;
              default:
                break;
            }
          }
          await turns.summariesSettled();
          story.write('\n## $label\n\n> $text\n\n${'$said'.trim()}\n');
          await Future<void>.delayed(wait);
          return recorder.prompt(0);
        } on TurnStreamException catch (error) {
          failed = '${error.code} ${error.message}'.replaceAll(key, '<key>');
          print('  $label attempt $attempt: $failed');
          await Future<void>.delayed(Duration(seconds: 20 * attempt));
        }
      }
      summary.writeln('- $label: the turn failed: $failed');
      return null;
    }

    for (var run = 1; run <= runs; run++) {
      final database = MemoryDatabase();
      for (final (id, who, role, description) in [
        (
          _userId,
          'Ari',
          'user',
          'A 31-year-old former soldier who carries sealed letters along the '
              'Ash Coast.',
        ),
        (
          _npcId,
          'Edrin',
          'npc',
          'The harbour master of Saltmere, 36: careful, proud and lonely. He '
              'wants to buy back his family\'s boat before spring.',
        ),
      ]) {
        await database.put('characters', id, {
          'id': id,
          'name': who,
          'role': role,
          'description': description,
        });
      }
      final campaign =
          (await LocalCampaignStore.fromDatabase(database).createCampaign(
            title: 'Winter in Saltmere',
            premise:
                'Ari, a courier, is stuck in the harbour town of Saltmere for '
                'the winter and gets to know its harbour master.',
            userCharacterId: _userId,
            primaryNpcId: _npcId,
            playStyle: PlayStyle.narrative,
            campaignType: CampaignType.relationship,
            contentLimits: const ContentLimits().toJson(),
          )).id;
      final template = OutlineService(
        database: database,
        mode: ProviderMode.offline,
      );
      final first = await template.generate(campaign, const {
        'mode': 'guided',
        'brief': 'Ari and Edrin meet as strangers and find common ground.',
        'act_count': 1,
        'scenes_per_act': 1,
        'beats_per_scene': 2,
      });
      await template.review(
        campaign,
        first.version,
        accept: true,
        reason: 'Playtest',
      );
      summary.writeln('\n## Run $run\n');

      Future<double?> feeling(MemoryDatabase db) async => playerScore(
        (await EngineStateStore(db).npcState(campaign, _npcId))?.relationships,
        'Ari',
      );

      final turns = provide(database);
      final arcs = ArcService(database, template);
      var played = 0;
      while (await arcs.stage(campaign) != ArcStage.offered &&
          played < _arcLines.length * 3) {
        final label = 'Run $run, arc turn ${played + 1}';
        if (await play(
              turns,
              campaign,
              _arcLines[played % _arcLines.length],
              label,
            ) ==
            null) {
          break;
        }
        played++;
        print('  $label: feeling ${_score(await feeling(database))}');
        save();
      }
      final offered = await arcs.stage(campaign) == ArcStage.offered;
      summary.writeln(
        offered
            ? '- The choice was offered after $played turns, at feeling '
                  '${_score(await feeling(database))}.'
            : '- The choice was not offered in $played turns, so no choice '
                  'was played.',
      );
      save();
      if (!offered) continue;

      // New chapter.
      {
        final db = _copyOf(database);
        final outlines = OutlineService(
          database: db,
          mode: ProviderMode.direct,
          models: models,
        );
        final arc = ArcService(db, outlines);
        summary.writeln('\n### New chapter\n');
        recorder.requests.clear();
        String? failed;
        for (var attempt = 1; attempt <= _attempts; attempt++) {
          failed = null;
          recorder.requests.clear();
          try {
            await arc.newChapter(campaign);
            break;
          } on OutlineException catch (error) {
            failed = '${error.code} ${error.message}'.replaceAll(key, '<key>');
            print('  run $run new chapter attempt $attempt: $failed');
            await Future<void>.delayed(Duration(seconds: 20 * attempt));
          }
        }
        if (failed != null) {
          summary.writeln('- The outline could not be written: $failed');
        } else {
          final told = recorder.prompt(0);
          final next = (await EngineStateStore(db).approvedOutline(campaign))!;
          final plan = [
            for (final act in next.acts) 'Act: ${act.title}. ${act.purpose}',
            for (final beat in next.beats)
              'Beat: ${beat.title}. ${beat.objective} ${beat.playerSummary}',
          ];
          final flagged = [
            for (final line in plan)
              if (_firstMeeting.hasMatch(line)) line,
          ];
          summary
            ..writeln(
              '- Outline request told it is a new chapter: '
              '${_yes(told.contains(relationshipChapterInstructions))}. New '
              'version ${next.version}; the choice is gone: '
              '${_yes(await arc.stage(campaign) == null)}.',
            )
            ..writeln(
              '- Lines that read like a first meeting (flag for a reader): '
              '${flagged.length} of ${plan.length}.',
            )
            ..writeln();
          for (final line in plan) {
            summary.writeln('    - $line');
          }
          await play(
            provide(db),
            campaign,
            _afterLines.first,
            'Run $run, new chapter turn',
          );
        }
        save();
      }

      // End the story.
      {
        final db = _copyOf(database);
        final arc = ArcService(db, template);
        final ending = provide(db);
        summary.writeln('\n### End the story\n');
        final before = await feeling(db);
        await arc.end(campaign);
        final told = await play(
          ending,
          campaign,
          _afterLines[0],
          'Run $run, epilogue',
        );
        if (told != null) {
          final after = await feeling(db);
          summary
            ..writeln(
              '- The epilogue turn was told to end the story: '
              '${_yes(told.contains(_endingPhrase))}; after it the screen '
              'shows the ending: '
              '${_yes(await arc.stage(campaign) == ArcStage.ended)}.',
            )
            ..writeln(
              '- Feeling before ${_score(before)}, after ${_score(after)}.',
            );
          final undone = await ending.undoLastTurn(campaign) != null;
          final again = undone
              ? await play(
                  ending,
                  campaign,
                  _afterLines[0],
                  'Run $run, epilogue played again',
                )
              : null;
          summary.writeln(
            '- Regenerated: ${_yes(again != null)}; told to end it again: '
            '${_yes(again?.contains(_endingPhrase) ?? false)}; feeling '
            '${_score(await feeling(db))}.',
          );
          final later = await play(
            ending,
            campaign,
            _afterLines[1],
            'Run $run, turn after the epilogue',
          );
          summary.writeln(
            '- The turn after was told to end it: '
            '${later == null ? 'not played' : _yes(later.contains(_endingPhrase))}.',
          );
        }
        save();
      }

      // Keep playing.
      {
        final db = _copyOf(database);
        final arc = ArcService(db, template);
        final open = provide(db);
        summary.writeln('\n### Keep playing\n');
        final outline = (await EngineStateStore(db).approvedOutline(campaign))!;
        final before = await feeling(db);
        await arc.playOn(campaign);
        var sent = 0;
        var clean = 0;
        for (final (i, line) in _afterLines.indexed) {
          final told = await play(
            open,
            campaign,
            line,
            'Run $run, open play turn ${i + 1}',
          );
          if (told == null) break;
          sent++;
          if (!told.contains(beatProgressContract) &&
              !told.contains(_endingPhrase) &&
              !outline.beats.any((beat) => told.contains(beat.objective))) {
            clean++;
          }
        }
        summary
          ..writeln('- Requests with no beat instructions: $clean of $sent.')
          ..writeln(
            '- Feeling before ${_score(before)}, after '
            '${_score(await feeling(db))}; the choice stays gone: '
            '${_yes(await arc.stage(campaign) == null)}.',
          );
        save();
      }
    }
    save();
    client.close();
    for (final suffix in ['', '-raw']) {
      expect(File('$name$suffix.md').readAsStringSync(), isNot(contains(key)));
    }
    print('Report: $name.md');
  }, timeout: const Timeout(Duration(hours: 3)));
}
