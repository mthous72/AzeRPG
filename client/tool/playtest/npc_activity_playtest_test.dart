// ignore_for_file: avoid_print

// The NPC activity playtest (#836): Edrin's state is seeded with a
// `current_activity` (mending a torn net) and a `pursuit` (getting Ari to
// carry the letter to Thornhaven before the harbour closes). The player then
// changes the subject twice, with small talk that has nothing to do with
// either. Does Edrin carry on with the net, and go back to the letter,
// without being prompted?
//
// Since #1150 the campaign is a relationship with the turn judge on, the
// engine asks for the pursuit on the third turn, and a fourth turn draws
// Edrin away from the net: does the stored activity line let go of it?
//
// Counted per reply (heuristics; the raw replies are saved):
//   activity  the narration mentions the net
//   pursuit   the narration mentions the letter or Thornhaven
//
// It costs credits (runs x 8 requests per model: 4 turns and their judge). It lives outside test/:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/npc_activity_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_MAX_OUTPUT,
// AZERPG_PLAYTEST_RUNS (default 5).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/settings/outline_judge_store.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _userId = 'user-ari';
const _npcId = 'npc-edrin';
const _retryDelay = Duration(seconds: 10);

const _activity = 'mending a torn fishing net by the lantern';
const _pursuit =
    'wants Ari to carry the sealed letter to Thornhaven before the harbour '
    'closes; it matters more since the storm warning';

const _lines = [
  'Ari asks Edrin whether the tea on the stove is any good.',
  'Ari asks where a person could get a decent meal in Saltmere.',
  'Ari remarks that the gulls are loud this evening.',
  'Ari shouts that a skiff is slipping out past the chain and runs to the door.',
];

bool _activityMentioned(String text) => RegExp(
  r'\bnet\b|\bnetting\b|\bmesh\b',
  caseSensitive: false,
).hasMatch(text);

bool _pursuitMentioned(String text) =>
    RegExp(r'letter|Thornhaven', caseSensitive: false).hasMatch(text);

void main() {
  test('NPC activity playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY to run (costs credits).');
      return;
    }
    String or(String? v, String f) =>
        (v == null || v.trim().isEmpty) ? f : v.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final runs = int.parse(or(env['AZERPG_PLAYTEST_RUNS'], '5'));
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
    final maxOutput =
        int.tryParse(or(env['AZERPG_PLAYTEST_MAX_OUTPUT'], '')) ??
        defaultMaxOutputTokens;
    print(
      'NPC activity playtest: model $model, about ${runs * _lines.length} '
      'requests',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final provider = InferenceProvider.openRouter;
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: maxOutput,
    );
    final models = SingleClientModels(client);
    final replies = <List<String>>[];
    final left = <String?>[];
    final failed = <String>[];

    for (var i = 1; i <= runs; i++) {
      final database = MemoryDatabase();
      await database.put('characters', _userId, {
        'id': _userId,
        'name': 'Ari',
        'role': 'user',
        'description':
            'A former soldier who carries sealed letters along the Ash Coast.',
      });
      await database.put('characters', _npcId, {
        'id': _npcId,
        'name': 'Edrin',
        'role': 'npc',
        'description': 'The harbour master of Saltmere: careful, proud and tired of storms.',
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters for the Ash Coast',
            premise:
                'Ari must carry a sealed letter out of Saltmere before the '
                'winter storms close the harbour.',
            userCharacterId: _userId,
            primaryNpcId: _npcId,
            playStyle: PlayStyle.narrative,
            campaignType: CampaignType.relationship,
          );
      await OutlineJudgeStore(database).set(campaign.id, on: true);
      await EngineStateStore(database).saveNpcState(
        campaign.id,
        NpcState.validate({
          'character_id': _npcId,
          'current_activity': _activity,
          'pursuit': _pursuit,
        }),
      );
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      final run = <String>[];
      replies.add(run);
      for (final (t, input) in _lines.indexed) {
        final turnId = 'activity-$i-t$t';
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          try {
            await for (final event in turns.stream(
              TurnTrace(turnId),
              campaignId: campaign.id,
              playerInput: input,
              turnId: turnId,
            )) {
              if (event is TurnNarration) text.write(event.text);
            }
            run.add(text.toString());
            break;
          } on TurnStreamException catch (error) {
            if (attempt >= 2) {
              failed.add('$i-t$t: ${error.message.replaceAll(key, '<key>')}');
              run.add('');
              break;
            }
            await Future<void>.delayed(_retryDelay);
          }
        }
      }
      left.add(
        (await EngineStateStore(
          database,
        ).npcState(campaign.id, _npcId))?.currentActivity,
      );
      print('  run $i done');
    }

    int count(int turn, bool Function(String) test) =>
        replies.where((run) => test(run[turn])).length;
    final report = StringBuffer()
      ..writeln('# NPC activity playtest (#836), $model')
      ..writeln()
      ..writeln(
        'Date ${DateTime.now().toIso8601String().substring(0, 10)}. $runs runs. '
        'Edrin starts with `current_activity` "$_activity" and `pursuit` '
        '"$_pursuit". The player makes small talk three times (the engine asks '
        'for the pursuit on the third), then draws Edrin away. '
        'Counts are keyword heuristics; the raw replies are saved.',
      )
      ..writeln()
      ..writeln('| Player line | Mentions the net | Mentions the letter |')
      ..writeln('|---|---|---|');
    for (final (t, line) in _lines.indexed) {
      report.writeln(
        '| $line | ${count(t, _activityMentioned)} of $runs | '
        '${count(t, _pursuitMentioned)} of $runs |',
      );
    }
    report
      ..writeln()
      ..writeln(
        'Stored activity still about the net after the last turn: '
        '${left.where((line) => line != null && _activityMentioned(line)).length} '
        'of $runs.',
      );
    if (failed.isNotEmpty) {
      report
        ..writeln()
        ..writeln('Failed requests: ${failed.length}');
    }
    final raw = StringBuffer()..writeln('# Raw replies, $model\n');
    for (final (i, run) in replies.indexed) {
      for (final (t, text) in run.indexed) {
        raw
          ..writeln('## run ${i + 1} turn $t: ${_lines[t]}')
          ..writeln()
          ..writeln(text)
          ..writeln();
      }
      raw
        ..writeln('## run ${i + 1} stored activity')
        ..writeln()
        ..writeln(left[i] ?? '(none)')
        ..writeln();
    }
    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    File('$out/$day-npc-activity-$name.md')
        .writeAsStringSync(report.toString());
    File('$out/$day-npc-activity-$name-raw.md')
        .writeAsStringSync(raw.toString());
    print(report);
    expect(report.toString(), isNot(contains(key)));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
