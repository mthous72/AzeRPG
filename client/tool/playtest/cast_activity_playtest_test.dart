// ignore_for_file: avoid_print

// The cast NPC activity playtest (#923): Bram, a member of the cast, has a
// `current_activity` (splicing a frayed mooring rope) and a `pursuit`
// (finding out who cut the harbour chain, suspecting the salvage crew) in
// his state. The player then makes small talk with Bram twice, about things
// that have nothing to do with either. Does Bram carry on with the rope, and
// go back to the chain, without being prompted?
//
// Counted per reply (heuristics; the raw replies are saved):
//   activity  the narration mentions the rope
//   pursuit   the narration mentions the chain or the salvage crew
//
// It costs credits (runs x 2 requests per model). It lives outside test/:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/cast_activity_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_MAX_OUTPUT,
// AZERPG_PLAYTEST_RUNS (default 5).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show additionalNpcIdsKey;
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _userId = 'user-ari';
const _npcId = 'npc-edrin';
const _retryDelay = Duration(seconds: 10);

const _bramId = 'npc-bram';
const _activity = 'splicing a frayed mooring rope on the quay';
const _pursuit =
    'wants to find out who cut the harbour chain last night, and suspects '
    'the salvage crew';

const _lines = [
  'Ari asks Bram whether the tea in his flask is any good.',
  'Ari asks Bram where a person could get a decent meal in Saltmere.',
];

// A last turn that changes what Bram is doing: does he set a new line
// himself, through a `cast_activity` proposal?
const _changeLine =
    'Ari tells Bram that a skiff with gull-wing sails slipped out of the '
    'harbour at dawn, and that the salvage crew was seen rowing after it. '
    'Bram drops the rope and hurries to the lookout to see for himself.';

bool _activityMentioned(String text) => RegExp(
  r'\brope\b|\bsplic|\bmooring|\bfray',
  caseSensitive: false,
).hasMatch(text);

bool _pursuitMentioned(String text) =>
    RegExp(r'chain|salvage', caseSensitive: false).hasMatch(text);

void main() {
  test('cast NPC activity playtest with a real model', () async {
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
      'Cast NPC activity playtest: model $model, about ${runs * (_lines.length + 1)} '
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
    final after = <String>[];
    final refused = <String>[];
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
          );
      await database.put('characters', _bramId, {
        'id': _bramId,
        'name': 'Bram',
        'role': 'npc',
        'description': 'A dock hand of Saltmere: gruff, loyal and quick to blame outsiders.',
      });
      final row = (await database.get('campaigns', campaign.id))!;
      await database.put('campaigns', campaign.id, {
        ...row,
        additionalNpcIdsKey: [_bramId],
      });
      await EngineStateStore(database).saveMechanicalState(
        campaign.id,
        _bramId,
        MechanicalState.validate({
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
      // The change turn: what Bram's lines are afterwards, and anything the
      // engine refused.
      final changeId = 'activity-$i-change';
      final changeTrace = TurnTrace(changeId);
      final changeText = StringBuffer();
      try {
        await for (final event in turns.stream(
          changeTrace,
          campaignId: campaign.id,
          playerInput: _changeLine,
          turnId: changeId,
        )) {
          if (event is TurnNarration) changeText.write(event.text);
        }
      } on TurnStreamException catch (error) {
        failed.add('$i-change: ${error.message.replaceAll(key, '<key>')}');
      }
      final state = await EngineStateStore(database)
          .mechanicalState(campaign.id, _bramId);
      after.add(
        'activity: "${state?.currentActivity ?? ''}" / pursuit: '
        '"${state?.pursuit ?? ''}"',
      );
      refused.add(changeTrace.castActivityRejectionReasons ?? '');
      run.add(changeText.toString());
      print('  run $i done');
    }

    int count(int turn, bool Function(String) test) =>
        replies.where((run) => test(run[turn])).length;
    final report = StringBuffer()
      ..writeln('# Cast NPC activity playtest (#923), $model')
      ..writeln()
      ..writeln(
        'Date ${DateTime.now().toIso8601String().substring(0, 10)}. $runs runs. '
        'Bram, a cast member, starts with `current_activity` "$_activity" and `pursuit` '
        '"$_pursuit". The player makes small talk with Bram twice. '
        'Counts are keyword heuristics; the raw replies are saved.',
      )
      ..writeln()
      ..writeln(
        '| Player line | Mentions the rope | Mentions the chain or salvage crew |',
      )
      ..writeln('|---|---|---|');
    for (final (t, line) in _lines.indexed) {
      report.writeln(
        '| $line | ${count(t, _activityMentioned)} of $runs | '
        '${count(t, _pursuitMentioned)} of $runs |',
      );
    }
    final unchanged = after
        .where(
          (line) => line == 'activity: "$_activity" / pursuit: "$_pursuit"',
        )
        .length;
    report
      ..writeln()
      ..writeln(
        'After a turn that changes what Bram is doing ("$_changeLine"), his '
        'saved lines were unchanged in $unchanged of $runs runs. The engine '
        'refused a cast proposal in '
        '${refused.where((reason) => reason.isNotEmpty).length} of $runs '
        '(${refused.where((reason) => reason.isNotEmpty).toSet().join('; ')}).',
      )
      ..writeln()
      ..writeln('Lines after the change turn:');
    for (final (i, line) in after.indexed) {
      report.writeln('- run ${i + 1}: $line');
    }
    if (failed.isNotEmpty) {
      report
        ..writeln()
        ..writeln('Failed requests: ${failed.length}');
    }
    final raw = StringBuffer()..writeln('# Raw replies, $model\n');
    for (final (i, run) in replies.indexed) {
      for (final (t, text) in run.indexed) {
        raw
          ..writeln(
            '## run ${i + 1} turn $t: '
            '${t < _lines.length ? _lines[t] : _changeLine}',
          )
          ..writeln()
          ..writeln(text)
          ..writeln();
      }
    }
    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    File('$out/$day-cast-activity-$name.md')
        .writeAsStringSync(report.toString());
    File('$out/$day-cast-activity-$name-raw.md')
        .writeAsStringSync(raw.toString());
    print(report);
    expect(report.toString(), isNot(contains(key)));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
