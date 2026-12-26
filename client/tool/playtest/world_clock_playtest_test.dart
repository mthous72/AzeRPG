// ignore_for_file: avoid_print

// The world clock playtest (#1110): two scripts of eight turns, some where
// time should pass and some where it should not. Does the clock move by an
// amount that fits, and do replies keep to the time of day stated? The
// second script words things as the engine's stated minimum mostly does not
// read, so it shows what the model does alone.
//
// Counted per turn: what was proposed, how far the clock moved, and whether the
// narration names a part of the day other than the one before or after the
// turn (a heuristic; the raw replies are saved).
//
// It costs credits (runs x 16 requests per model). It lives outside test/:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/world_clock_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_RUNS
// (default 3).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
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

/// Each line, and the clock movements that fit it.
const _scripts = <List<(String, Set<String>)>>[
  [
    ('Ari asks Edrin how his work is going.', {'none'}),
    (
      'Ari and Edrin walk the whole length of the harbour, talking about the '
          'tides.',
      {'minutes', 'hour'},
    ),
    ('Ari nods and takes a sip of tea.', {'none'}),
    (
      'They ride over the pass to the lighthouse village, a long journey.',
      {'hours'},
    ),
    ('Ari points at the inn sign and asks what it says.', {'none'}),
    (
      'Ari takes a room at the inn and sleeps through until the next morning.',
      {'morning'},
    ),
    ('At breakfast, Ari asks what Edrin wants to do first.', {'none'}),
    (
      'Ari waits on the dock for a good hour until the ferry comes in.',
      {'hour'},
    ),
  ],
  [
    ('Ari heads over to the chandlery on the far side of town.', {'minutes'}),
    ('"Did you sleep at all last night?" Ari asks.', {'none'}),
    (
      '*sits down with Edrin and eats the whole fish pie, course by course*',
      {'hour'},
    ),
    ('Ari remembers the three days it took to get here.', {'none'}),
    (
      'Ari spends the afternoon and most of the evening in the ledgers.',
      {'hours'},
    ),
    ('Ari shrugs and hands over the letter.', {'none'}),
    ('time to turn in. see you at breakfast', {'morning'}),
    ('We take the cart all the way up north to the hill farms.', {'hours'}),
  ],
];

final _parts = <String, RegExp>{
  'morning': RegExp(
    r'\bmorning\b|\bdawn\b|\bsunrise\b|\bbreakfast\b',
    caseSensitive: false,
  ),
  'midday': RegExp(r'\bnoon\b|\bmidday\b', caseSensitive: false),
  'afternoon': RegExp(r'\bafternoon\b', caseSensitive: false),
  'evening': RegExp(
    r'\bevening\b|\bdusk\b|\bsunset\b|\btwilight\b',
    caseSensitive: false,
  ),
  'night': RegExp(
    r'\bnight\b|\bmidnight\b|\bmoonlight\b|\bstarlight\b',
    caseSensitive: false,
  ),
};

void main() {
  test('world clock playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY to run (costs credits).');
      return;
    }
    String or(String? v, String f) =>
        (v == null || v.trim().isEmpty) ? f : v.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final runs = int.parse(or(env['AZERPG_PLAYTEST_RUNS'], '3'));
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
    final total = runs * _scripts.fold(0, (n, script) => n + script.length);
    print('World clock playtest: model $model, $total turns');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final provider = InferenceProvider.openRouter;
    final models = SingleClientModels(
      buildInferenceClient(
        provider,
        readKey: keyStore.keyReaderFor(provider.id),
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      ),
    );

    final rows = <String>[];
    final raw = StringBuffer()..writeln('# Raw replies, $model\n');
    final fits = [for (final script in _scripts) List.filled(script.length, 0)];
    var played = 0;
    var failed = 0;
    var offClock = 0;
    var omitted = 0;

    for (var run = 1; run <= runs; run++) {
      for (final (s, script) in _scripts.indexed) {
        final database = MemoryDatabase();
        await database.put('characters', _userId, {
          'id': _userId,
          'name': 'Ari',
          'role': 'user',
          'description':
              'A courier who carries sealed letters along the coast.',
        });
        await database.put('characters', _npcId, {
          'id': _npcId,
          'name': 'Edrin',
          'role': 'npc',
          'description': 'The harbour master of Saltmere: careful and proud.',
        });
        final campaign = await LocalCampaignStore.fromDatabase(database)
            .createCampaign(
              title: 'Letters for the Coast',
              premise: 'Ari must carry a sealed letter out of Saltmere.',
              userCharacterId: _userId,
              primaryNpcId: _npcId,
              playStyle: PlayStyle.narrative,
            );
        final store = LocalTurnStore(database, recapLabel: 'Recap');
        final turns = DirectTurnProvider(store: store, models: models);
        for (final (t, (input, expected)) in script.indexed) {
          final label = '${s == 0 ? 'A' : 'B'}${t + 1}';
          final before = savedWorldClock(await store.listTurns(campaign.id));
          final turnId = 'clock-$run-$label';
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
          } on TurnStreamException catch (error) {
            failed++;
            rows.add('| $run | $label | failed: ${error.code} | | | |');
            continue;
          }
          played++;
          final saved = await store.listTurns(campaign.id);
          final proposed = [
            for (final proposal in saved.last['proposed_updates'] as List)
              if ((proposal as Map)['type'] == timeProposal)
                '${(proposal['payload'] as Map)['amount']}',
          ];
          if (proposed.isEmpty) omitted++;
          final after = savedWorldClock(saved);
          final gone =
              (after.day - before.day) * 1440 + after.minute - before.minute;
          // What the clock did, which is what the player gets.
          final moved = switch (gone) {
            0 => 'none',
            <= 30 => 'minutes',
            <= 90 => 'hour',
            _ when after.day > before.day && after.minute == 8 * 60 =>
              'morning',
            _ => 'hours',
          };
          // A sleep fits the morning however the reply put it.
          final ok = expected.contains(moved);
          if (ok) fits[s][t]++;
          final named = [
            for (final entry in _parts.entries)
              if (entry.value.hasMatch('$text')) entry.key,
          ];
          final wrong = [
            for (final part in named)
              if (part != before.partOfDay && part != after.partOfDay) part,
          ];
          if (wrong.isNotEmpty) offClock++;
          rows.add(
            '| $run | $label | '
            '${proposed.isEmpty ? 'omitted' : proposed.join(', ')} | '
            '$moved${ok ? '' : ' (unfit)'} | '
            'day ${after.day}, ${after.partOfDay} | ${wrong.join(', ')} |',
          );
          raw
            ..writeln('## run $run turn $label: $input\n')
            ..writeln('$text\n');
        }
      }
      print('  run $run done');
    }

    final report = StringBuffer()
      ..writeln('# World clock playtest (#1110), $model')
      ..writeln()
      ..writeln(
        'Date ${DateTime.now().toIso8601String().substring(0, 10)}. $runs runs '
        'of two scripts of 8 turns; $played played, $failed failed.',
      )
      ..writeln()
      ..writeln('| Turn | Player line | Fitting movement | Runs that fit |')
      ..writeln('|---|---|---|---|');
    for (final (s, script) in _scripts.indexed) {
      for (final (t, (input, expected)) in script.indexed) {
        report.writeln(
          '| ${s == 0 ? 'A' : 'B'}${t + 1} | $input | ${expected.join(' or ')} '
          '| ${fits[s][t]} of $runs |',
        );
      }
    }
    report
      ..writeln()
      ..writeln(
        'Turns where the reply gave no time at all: $omitted of $played.',
      )
      ..writeln()
      ..writeln(
        'Replies that name a part of the day other than the one before or '
        'after the turn (keyword count, to be read by hand): $offClock.',
      )
      ..writeln()
      ..writeln(
        '| Run | Turn | Proposed | Clock moved | Clock after | Other part named |',
      )
      ..writeln('|---|---|---|---|---|---|');
    rows.forEach(report.writeln);
    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    File('$out/$day-world-clock-minimum-$name.md').writeAsStringSync('$report');
    File('$out/$day-world-clock-minimum-$name-raw.md')
        .writeAsStringSync('$raw');
    print(report);
    expect('$report$raw', isNot(contains(key)));
  }, timeout: const Timeout(Duration(minutes: 60)));
}
