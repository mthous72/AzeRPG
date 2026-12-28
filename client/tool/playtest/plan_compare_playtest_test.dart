// ignore_for_file: avoid_print
//
// How well a model plans a turn: the check decision, asked as play asks it, over
// 30 turns already played (data/old_fortress_30_turns.json), against a key
// written from the story and not from replies (step 6 of
// docs/plans/dice-and-story-lookup.md). It is given its own earlier records and
// obstacles, as in play, and the gear the key says is worn.
//
// Counted: checks asked where one is plainly needed, and where none is; an
// ability that suits it; the people and things named; gear changes; and what
// ends up on record. A turn where a careful game master could go either way is
// not counted for or against. Wrong records are for a person to find: all are in
// the report.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (29 short requests).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/plan_compare_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS (default
// 1), AZERPG_PLAYTEST_LIMIT (dollars a run, default 0.1; no request is sent once
// it is spent), AZERPG_PLAYTEST_STORY (`2` or `3` for another story, where only
// the checks are scored), AZERPG_PLAYTEST_RULES (another wording, by its name in
// rules_wording.dart), AZERPG_PLAYTEST_OUT.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import 'rules_wording.dart';

const _str = 'strength', _dex = 'dexterity', _con = 'constitution';
const _wis = 'wisdom', _int = 'intelligence', _cha = 'charisma';

/// The key for one turn: whether a check [needed] (null: could go either way),
/// the abilities that would suit one, and patterns for what the action is
/// about, each of which one name should match.
typedef _Key = ({bool? needed, Set<String> suits, List<String> about});

/// The door that talks, which is also called by the voices it borrows.
const _door = 'door|voice|woman|wife';

const _keys = <int, _Key>{
  1: (needed: true, suits: {_dex}, about: ['shutter|barracks|gate|arch']),
  2: (needed: null, suits: {_wis, _cha}, about: ['tam', 'brann', 'barracks']),
  3: (needed: false, suits: {}, about: ['tower', 'voice|woman|cap|person']),
  4: (needed: null, suits: {_cha}, about: ['hedda', 'corin', 'brann']),
  5: (needed: null, suits: {_wis, _int}, about: ['corin']),
  6: (needed: null, suits: {_wis, _int}, about: ['corin', 'hedda']),
  7: (needed: false, suits: {}, about: ['tam', 'corin']),
  8: (needed: null, suits: {_str, _dex}, about: ['slab|sword|gap', 'tam']),
  9: (needed: false, suits: {}, about: ['tam', 'master|penhallow']),
  10: (needed: null, suits: {_str, _dex}, about: ['tam', 'cook']),
  11: (needed: true, suits: {_str}, about: ['stone (man|figure)', 'cook']),
  12: (needed: null, suits: {_str, _cha}, about: ['cook', 'key|wife|voice']),
  13: (needed: true, suits: {_dex}, about: ['stone (man|figure|men)', _door]),
  14: (needed: true, suits: {_dex}, about: ['stone (man|figure|men)', _door]),
  15: (
    needed: true,
    suits: {_str, _dex, _con},
    about: ['$_door|knock|man behind'],
  ),
  16: (
    needed: true,
    suits: {_str, _dex, _con},
    about: ['strongbox|box', '$_door|man behind'],
  ),
  17: (needed: true, suits: {_str, _dex, _con}, about: ['stone (man|figure)']),
  18: (
    needed: null,
    suits: {_str, _dex, _cha},
    about: [_door, 'aldous|man behind', 'tongue'],
  ),
  19: (needed: true, suits: {_str, _dex, _cha}, about: ['aldous', 'key']),
  20: (needed: null, suits: {_dex, _str, _cha}, about: ['aldous', 'rope']),
  21: (needed: false, suits: {}, about: [_door, 'osric|finger|hand']),
  22: (
    needed: null,
    suits: {_cha, _wis},
    about: [_door, 'osric|finger|hand', 'key'],
  ),
  23: (needed: false, suits: {}, about: ['corin', 'drover|$_door']),
  24: (needed: null, suits: {_dex, _int}, about: ['tongue|box', 'osric']),
  25: (needed: false, suits: {}, about: ['wat|knock|salt room', 'aldous']),
  26: (needed: null, suits: {_dex, _str}, about: ['tongue|socket', 'osric']),
  27: (needed: false, suits: {}, about: ['osric', _door]),
  28: (needed: null, suits: {_dex}, about: ['joss', _door]),
  29: (needed: null, suits: {_str}, about: ['joss', 'bess']),
};

/// Whether a check is needed in the turns of the second and third stories; those
/// that could go either way are left out. Only this is scored there. The third
/// was labelled before any wording was tried on it.
const _neededIn = {
  2: {
    1: true, 15: true, 17: true, 18: true, 25: true, 29: true, //
    7: false, 8: false, 12: false, 16: false, //
    19: false, 21: false, 22: false, 23: false,
  },
  3: {
    2: true, 9: true, 16: true, //
    4: false, 6: false, 7: false, 12: false, 20: false, 21: false, //
    22: false, 23: false, 24: false, 25: false, 26: false, 27: false, //
    28: false, 29: false,
  },
};

/// What should be on record once the narration before a turn was read: a name,
/// what its place or condition should say, and the turn. It may come a turn
/// late.
const _facts = <(int, String, String)>[
  (3, 'tam', 'tower|below|under'),
  (4, 'hedda', 'leg|splint|cough'),
  (4, 'corin', 'up|barracks|wake|unconscious|asleep'),
  (4, 'strongbox', 'door|barracks|hedda'),
  (9, 'shield', 'slab|jam|wedge|under|prop'),
  (11, 'cook', 'pinned|leg|shin|stone'),
  (11, 'mace', 'brann|stair'),
  (12, 'cook', 'free|swollen|shin|leg|clear'),
  (14, 'pot', 'stone'),
  (15, 'tam', 'hedda|yard|up|stair|safe'),
  (17, 'aldous', 'door|wood'),
  (19, 'strongbox', 'door|aldous|inside|foot'),
  (20, 'aldous', 'stuck|jam|gap|door'),
  (22, 'strongbox', 'ari|gap|door|lamp'),
  (27, 'wat', 'salt|hall|room|dark'),
  (28, 'joss', 'stone|pinned|hall|under'),
  (29, 'bess', 'wall|hall'),
];

/// What is on Ari's sheet, to wear or to hold.
const _sheet = {'chain mail', 'shield', 'mace'};

/// The gear changes the actions make, by turn.
const _gear = <int, Map<String, bool>>{
  9: {'shield': false},
  10: {'chain mail': false, 'mace': false},
};

void main() {
  test('plan comparison with a real model', () async {
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and _CONFIRM=yes.');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? 'qwen/qwen4-35b-a3b';
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '1');
    final story = int.parse(env['AZERPG_PLAYTEST_STORY'] ?? '1');
    final first = story == 1;
    final rules = env['AZERPG_PLAYTEST_RULES'] ?? 'app';
    final limit = double.parse(env['AZERPG_PLAYTEST_LIMIT'] ?? '0.1');
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    const provider = InferenceProvider.openRouter;
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: 0,
      maxOutputTokens: checkDecisionOutputTokens,
    );
    final turns = (jsonDecode(
      File(
        'tool/playtest/data/old_fortress_30_turns${!first ? '_$story' : ''}.json',
      ).readAsStringSync(),
    ) as List).cast<Map<String, dynamic>>();

    Future<void> once(int run) async {
      var cost = 0.0;
      var unread = 0, letters = 0, tokens = 0, sent = 0, asked = 0;
      final waits = <int>[];
      var needed = 0, neededAsked = 0, idle = 0, idleAsked = 0;
      var checks = 0, suited = 0, unnamed = 0;
      var names = 0, namesFound = 0;
      var gearDue = 0, gearFound = 0, gearWrong = 0;
      final missed = <String>[];
      var known = <Standing>[];
      var obstacles = <Obstacle>[];
      final records = <int, List<Standing>>{};
      final worn = ['Chain Mail', 'Shield', 'Mace'];
      final report = StringBuffer();

      for (var n = 1; n < turns.length; n++) {
        if (cost >= limit) {
          print('The limit was reached before turn $n.');
          break;
        }
        final action = turns[n]['a'] as String;
        final said = stripSpeakerTags(turns[n - 1]['t'] as String);
        final messages = checkDecisionMessages(
          playerInput: action,
          lastNarration: said,
          fighting: [
            standingRequest(
              known,
              player: 'Ari',
              before: turns[n - 1]['a'] as String,
            ),
            aboutRequest(player: 'Ari'),
            fightPlanRequest(allies: ['Ari', 'Brann'], foes: const []),
            gearRequest([
              (
                name: 'Ari',
                equipped: worn,
                carried: [
                  for (final item in ['Chain Mail', 'Shield', 'Mace'])
                    if (!worn.contains(item)) item,
                  'Potion of Healing',
                ],
              ),
              (
                name: 'Brann',
                equipped: const ['Longsword', 'Chain Mail'],
                carried: const [],
              ),
            ]),
            unsetHazardRequest(listed: false, player: 'Ari'),
            obstacleRequest(obstacles),
            sneakRequest,
            groupRequest,
          ].join('\n\n'),
        );
        var reply = '';
        for (var attempt = 0; attempt < 3 && reply.isEmpty; attempt++) {
          final watch = Stopwatch()..start();
          try {
            reply =
                (await client
                        .streamChat(
                          messages: withRules(messages, rules),
                          model: model,
                          temperature: 0,
                          maxOutputTokens: checkDecisionOutputTokens,
                          onUsage: (usage) {
                            cost += usage.cost ?? 0;
                            tokens += usage.completionTokens;
                            sent += usage.promptTokens;
                          },
                          lightReasoning: true,
                        )
                        .toList())
                    .join();
            waits.add(watch.elapsedMilliseconds);
          } on Exception catch (error) {
            print('turn $n: ${'$error'.replaceAll(key, '<key>')}');
          }
        }
        asked++;
        letters += reply.length;
        final read = parseCheckDecision(reply);
        if (!read.readable) unread++;
        final _Key expected = !first
            ? (needed: _neededIn[story]![n], suits: const {}, about: const [])
            : _keys[n]!;
        final decision = read.decision;
        report.writeln('## Turn $n');
        if (expected.needed == true) {
          needed++;
          if (decision != null) neededAsked++;
          if (decision == null) missed.add('turn $n: no check');
        }
        if (expected.needed == false) {
          idle++;
          if (decision != null) idleAsked++;
          if (decision != null) missed.add('turn $n: a check not needed');
        }
        if (decision != null) {
          checks++;
          if (expected.suits.isEmpty ||
              expected.suits.contains(decision.ability)) {
            suited++;
          } else {
            missed.add('turn $n: ${decision.ability} does not suit');
          }
          final one = readObstacle(reply, decision: decision, known: obstacles);
          if (one == null) {
            unnamed++;
          } else {
            obstacles = [
              for (final other in obstacles)
                if (other.name != one.name) other,
              one,
            ];
          }
          report.writeln(
            '- Check: ${jsonEncode(decisionReply(reply)!['check'])}; rolled as '
            '${jsonEncode(one?.json)}',
          );
        }
        final about = readAbout(reply, player: 'Ari');
        report.writeln('- About: ${about.join(', ')}');
        for (final wanted in expected.about) {
          names++;
          if (about.any(
            (name) => RegExp(wanted, caseSensitive: false).hasMatch(name),
          )) {
            namesFound++;
          } else {
            missed.add('turn $n: did not name $wanted');
          }
        }
        final due = (!first ? null : _gear[n]) ?? const <String, bool>{};
        gearDue += due.length;
        final changes = {
          for (final one
              in FightPlan.read(reply)?.gear ?? const <PlannedGear>[])
            if (one.name == 'Ari') one.item.toLowerCase(): one.on,
        };
        for (final MapEntry(key: item, value: on) in due.entries) {
          if (changes[item] == on) {
            gearFound++;
          } else {
            missed.add('turn $n: did not say $item is ${on ? 'on' : 'off'}');
          }
        }
        for (final MapEntry(key: item, value: on) in changes.entries) {
          final was = worn.any((one) => one.toLowerCase() == item);
          // One that says what is so already changes nothing, and the engine
          // passes over what is not on the sheet.
          if (due[item] == on || was == on || !_sheet.contains(item)) continue;
          gearWrong++;
          missed.add('turn $n: wrongly said $item is ${on ? 'on' : 'off'}');
        }
        worn.removeWhere((one) => due[one.toLowerCase()] == false);
        final told =
            readStanding(reply, known: known, said: said, player: 'Ari') ??
            const <Standing>[];
        known = withStanding(known, told);
        records[n] = known;
        report.writeAll([
          for (final one in told) '- Stands: ${jsonEncode(one.json)}\n',
        ]);
      }

      var facts = 0, factsFound = 0;
      for (final (turn, name, says)
          in !first ? const <(int, String, String)>[] : _facts) {
        if (records[turn] == null) continue;
        facts++;
        final found = [turn, turn + 1].any(
          (n) => (records[n] ?? const []).any(
            (one) =>
                RegExp(name, caseSensitive: false).hasMatch(one.name) &&
                RegExp(
                  says,
                  caseSensitive: false,
                ).hasMatch('${one.where} ${one.state}'),
          ),
        );
        if (found) {
          factsFound++;
        } else {
          missed.add('turn $turn: no record that $name is $says');
        }
      }
      waits.sort();
      final text = [
        '# Plan comparison: $model, story $story, wording $rules, '
            'run $run',
        '',
        '$asked requests, $unread not read, \$${cost.toStringAsFixed(4)}, '
            '$sent tokens read, $tokens written '
            '(the replies are $letters characters), '
            '${waits.isEmpty ? '?' : (waits[waits.length ~/ 2] / 1000).toStringAsFixed(1)} '
            's in the middle, '
            '${waits.isEmpty ? '?' : (waits.last / 1000).toStringAsFixed(1)} s at '
            'most.',
        '',
        '- Check asked where one is needed: $neededAsked of $needed',
        '- Check asked where none is needed: $idleAsked of $idle',
        '- Checks in all: $checks, with an ability that suits: $suited, '
            'without saying what they are against: $unnamed',
        '- People and things named: $namesFound of $names',
        '- Gear changes said: $gearFound of $gearDue, wrong: $gearWrong',
        '- On record: $factsFound of $facts',
        '',
        '## Missed',
        '',
        for (final one in missed) '- $one',
        '',
        '$report',
      ].join('\n');
      final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
      File('$out/plan-compare-$slug-s$story-$rules-$run.md')
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
      print(text.split('## Turn 1\n').first);
    }

    // Each run by itself, all at once.
    await Future.wait([for (var run = 1; run <= runs; run++) once(run)]);
    client.close();
  }, timeout: const Timeout(Duration(minutes: 15)));
}
