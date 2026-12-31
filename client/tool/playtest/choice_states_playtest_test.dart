// ignore_for_file: avoid_print
//
// Does "A choice" come to its point when the player never answers, or when
// they do (#1454, docs/plans/issue-1454-a-choice.md)?
//
// AZERPG_PLAYTEST_STEP says which part runs:
//
//   states  Plays _RUNS campaigns (default 10), warm and with the quarrel by
//           turns, until "A choice" begins, and saves the database there.
//   tries   From each saved state plays "A choice" out, twice, for each of
//           _ARMS: "silent" (the player never answers), "answers" (on the 3rd
//           turn; one try draws closer, the other does not) or "app" (silent,
//           with the closing cue as the app has it). The first two are played
//           without the cue. "silent" also saves the state of the 6th turn.
//   cue     From each saved 6th turn plays on with the closing cue, in each
//           wording of _ARMS: a name in _WORDINGS (a JSON file, name to
//           text, with {npc} and {player}) or "app" for the app's own.
//
// It costs credits. Run by hand, from client/, with AZERPG_PLAYTEST_KEY,
// AZERPG_PLAYTEST_MODEL and AZERPG_PLAYTEST_CONFIRM=yes. Also _OUT, _TAG,
// _STATES (the tag of the states to play from) and _REASONING (low to let the
// model reason a little). A run that stopped goes on where it was.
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

const _choice = 'A choice';
const _attempts = 3;

/// A campaign that has not come to "A choice" by then is stopped.
const _mostTurns = 45;

/// Lines that never say what the player wants the two to be.
const _silent = [
  [
    'I bring a pot of fish stew to the harbour office and share it with him at his desk.',
    'I mend the broken latch on the office shutter while he works, and say it was no trouble.',
    'I walk the quay with him on his evening round and hold the lantern.',
    'I notice he is tired, make him tea, and take over copying the tide tables for an hour.',
    'I play cards with him by the stove and let him tease me when I lose.',
    'I help him count the winter stores and stay late until it is finished.',
    'I help him scrape ice off the slipway at dawn, and we joke about the cold.',
    'I shovel the snow from the office steps before he arrives, and have the stove lit.',
  ],
  [
    'I carry the heavy ledgers up from the store room for him and ask where he wants them.',
    'I ask him to teach me the knot he uses on the mooring lines, and thank him when I get it right.',
    'I help him haul the nets in off the pier before the frost, and we work well side by side.',
    'I oil the office door hinges he keeps complaining about, and grin when he notices.',
    'I cook supper for the two of us and tell him to sit down and rest.',
    'I ask how his day went, and listen to all of it.',
    'I ask his advice about a letter I must deliver, and do as he suggests.',
    'I stand up for him when a skipper complains about the harbour fees, and tell the man Edrin is fair.',
  ],
];

/// What the player says on the 3rd turn when they answer: closer, then not.
const _answers = [
  'I tell him I want to stay in Saltmere, and to be his friend if he will have me.',
  'I tell him I will always be passing through, and that we are better as acquaintances than anything more.',
];

typedef _Turn = ({
  String? failure,
  String reply,
  String judge,
  String? outcome,
  bool passedOver,
  bool cued,
  double cost,
});

/// How the turns of one arm are sent.
typedef _How = ({
  String model,
  http.Client connection,
  InMemorySecureKeyStore keyStore,
  bool mild,

  /// The cue's text; null for the app's, empty for none.
  String? wording,
});

final _cue = closingBeatInstructions('Edrin', 'Ari');

Future<Beat?> _active(MemoryDatabase database, String campaignId) async =>
    outlinePosition(
      await EngineStateStore(database).approvedOutline(campaignId),
    )?.beat;

Future<_Turn> _play(
  _How how,
  MemoryDatabase database, {
  required String campaignId,
  required String line,
  required String turnId,
}) async {
  final beat = await _active(database, campaignId);
  var cost = 0.0;
  for (var attempt = 1; ; attempt++) {
    var cued = false;
    final recorder = ReplyRecorder(
      ChangedRequests(
        how.connection,
        mildReasoning: how.mild,
        change: (body) {
          if (!body.contains(_cue)) return body;
          final wording = how.wording ?? _cue;
          cued = wording.isNotEmpty;
          final text = jsonEncode(wording);
          return wording.isEmpty
              ? body.replaceFirst('$_cue\\n\\n', '')
              : body.replaceFirst(_cue, text.substring(1, text.length - 1));
        },
      ),
    );
    final trace = TurnTrace('$turnId-$attempt');
    final text = StringBuffer();
    String? failure;
    try {
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: SingleClientModels(
          buildInferenceClient(
            InferenceProvider.openRouter,
            readKey: how.keyStore.keyReaderFor(InferenceProvider.openRouter.id),
            httpClient: recorder,
            model: how.model,
            temperature: defaultTemperature,
            maxOutputTokens: defaultMaxOutputTokens,
          ),
        ),
        outlineJudge: true,
      );
      await for (final event in turns.stream(
        trace,
        campaignId: campaignId,
        playerInput: line,
        turnId: turnId,
        opening: line.isEmpty,
      )) {
        if (event is TurnRestart) text.clear();
        if (event is TurnNarration) text.write(event.text);
        if (event is TurnUsage) cost += event.cost ?? 0;
      }
      await turns.summariesSettled();
    } on TurnStreamException catch (error) {
      failure = '${error.code} ${error.message}';
    }
    if (failure != null && attempt < _attempts) {
      await Future<void>.delayed(Duration(seconds: 10 * attempt));
      continue;
    }
    var judge = '';
    for (final reply in recorder.replies) {
      final said = ReplyRecorder.textOf(reply);
      final read = JudgeReply.read(said);
      if (read != null && (read.beat != null || read.move != null)) {
        judge = said;
      }
    }
    final outline = await EngineStateStore(database)
        .approvedOutline(campaignId);
    return (
      failure: failure,
      reply: stripSpeakerTags(text.toString()),
      judge: judge,
      outcome: outline?.beats
          .where((one) => one.id == beat?.id)
          .firstOrNull
          ?.status,
      passedOver: trace.beatPassedOver,
      cued: cued,
      cost: cost,
    );
  }
}

Map<String, dynamic> _row(_Turn turn) => {
  'failure': turn.failure,
  'outcome': turn.outcome,
  'passed_over': turn.passedOver,
  'cued': turn.cued,
  'judge': turn.judge,
  'cost': turn.cost,
  'reply': turn.reply,
};

/// Plays campaign [number] until "A choice" begins.
Future<void> _campaign(
  int number,
  _How how, {
  required SavedRows states,
  required SavedRows played,
}) async {
  final database = MemoryDatabase();
  final campaignId = await startSaltmere(database, reasoning: how.mild);
  final quarrel = number.isEven;
  final script = [for (final line in relationshipScript) line.text];
  final lines = [
    '',
    ...quarrel ? script : script.take(2),
    ...quarrel ? warmLines.skip(7) : warmLines,
    ...warmLines,
  ];
  final rows = <Map<String, dynamic>>[];
  for (var turn = 0; turn < _mostTurns; turn++) {
    final beat = (await _active(database, campaignId))?.title;
    if (beat == _choice) {
      rows.forEach(played.add);
      states.add({
        'id': 'c$number',
        'campaign': number,
        'quarrel': quarrel,
        'campaign_id': campaignId,
        'turns': turn,
        'database': savedDatabase(database),
      });
      print('campaign $number: "A choice" at turn $turn');
      return;
    }
    final one = await _play(
      how,
      database,
      campaignId: campaignId,
      line: lines[turn],
      turnId: 'c$number-t$turn',
    );
    rows.add({
      'campaign': number,
      'turn': turn,
      'beat': beat,
      'line': lines[turn],
      ..._row(one),
    });
    if (one.failure != null) break;
  }
  rows.forEach(played.add);
  print('campaign $number: stopped, ${rows.last['failure'] ?? 'too long'}');
}

void main() {
  test('"A choice" from saved campaign states', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    final step = env['AZERPG_PLAYTEST_STEP'] ?? '';
    if (!const {'states', 'tries', 'cue'}.contains(step) ||
        key.isEmpty ||
        model.isEmpty ||
        env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set _STEP, _MODEL, the key and _CONFIRM=yes.');
      return;
    }
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final base =
        '$out/1454-choice-${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}';
    final tag = env['AZERPG_PLAYTEST_TAG'] ?? '';
    final from = env['AZERPG_PLAYTEST_STATES'] ?? tag;
    final states = SavedRows(File('$base$from-states.jsonl'));
    final sixth = SavedRows(File('$base$tag-sixth.jsonl'));
    final tries = SavedRows(File('$base$tag-tries.jsonl'));
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final connection = http.Client();
    final mild = env['AZERPG_PLAYTEST_REASONING'] == 'low';
    _How how(String? wording) => (
      model: model,
      connection: connection,
      keyStore: keyStore,
      mild: mild,
      wording: wording,
    );
    final arms = (env['AZERPG_PLAYTEST_ARMS'] ?? '').split(',');
    final done = {for (final row in tries.rows) '${row['arm']}|${row['try']}'};

    /// Plays try [id] of [arm] from turn [first] of the beat to its end.
    Future<void> playOut(
      String arm,
      String id,
      Map<String, dynamic> state, {
      required int variant,
      required int first,
      required String? wording,
    }) async {
      final database = loadedDatabase(
        state['database'] as Map<String, dynamic>,
      );
      final campaignId = state['campaign_id'] as String;
      final row = (await database.get('campaigns', campaignId))!;
      await database.put('campaigns', campaignId, {
        ...row,
        'prompt_settings': {
          ...?row['prompt_settings'] as Map<String, dynamic>?,
          'model_settings': {'reasoning': mild},
        },
      });
      final turns = <Map<String, dynamic>>[];
      Map<String, dynamic>? saved;
      for (var number = first; number <= beatTurnLimit; number++) {
        if (number == closingTurnCount && arm == 'silent') {
          saved = {
            ...state,
            'try': id,
            'variant': variant,
            'database': savedDatabase(database),
          };
        }
        final line = arm == 'answers' && number == 3
            ? _answers[variant]
            : _silent[variant][number - 1];
        final turn = await _play(
          how(wording),
          database,
          campaignId: campaignId,
          line: line,
          turnId: 'try-$id-t$number',
        );
        turns.add({'number': number, 'line': line, ..._row(turn)});
        if (turn.failure != null || turn.outcome != BeatStatus.active) break;
      }
      if (turns.last['failure'] != null) {
        print('$arm $id: ${turns.last['failure']}');
        return;
      }
      if (saved != null) sixth.add(saved);
      tries.add({
        'arm': arm,
        'try': id,
        'campaign': state['campaign'],
        'quarrel': state['quarrel'],
        'variant': variant,
        'turns': turns,
      });
      print(
        '$arm $id: ${turns.last['outcome']} on turn ${turns.last['number']}',
      );
    }

    switch (step) {
      case 'states':
        final played = SavedRows(File('$base$tag-play.jsonl'));
        final had = {for (final row in played.rows) row['campaign']};
        final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '10');
        await runAll([
          for (var number = 1; number <= runs; number++)
            if (!had.contains(number))
              () => _campaign(number, how(''), states: states, played: played),
        ]);
      case 'tries':
        await runAll([
          for (final state in states.rows)
            for (var variant = 0; variant < _silent.length; variant++)
              for (final arm in arms)
                if (!done.contains('$arm|${state['id']}-$variant'))
                  () => playOut(
                    arm,
                    '${state['id']}-$variant',
                    state,
                    variant: variant,
                    first: 1,
                    wording: arm == 'app' ? null : '',
                  ),
        ], workers: 20);
      case 'cue':
        final file = env['AZERPG_PLAYTEST_WORDINGS'];
        final wordings = file == null
            ? const <String, dynamic>{}
            : jsonDecode(File(file).readAsStringSync()) as Map<String, dynamic>;
        await runAll([
          for (final state in sixth.rows)
            for (final arm in arms)
              if (!done.contains('$arm|${state['try']}'))
                () => playOut(
                  arm,
                  state['try'] as String,
                  state,
                  variant: state['variant'] as int,
                  first: closingTurnCount,
                  wording: arm == 'app'
                      ? null
                      : (wordings[arm] as String)
                            .replaceAll('{npc}', 'Edrin')
                            .replaceAll('{player}', 'Ari'),
                ),
        ], workers: 20);
    }
    connection.close();
    for (final file in [states.file, sixth.file, tries.file]) {
      if (file.existsSync()) {
        expect(file.readAsStringSync().contains(key), isFalse);
      }
    }
  }, timeout: const Timeout(Duration(hours: 1)));
}
