// ignore_for_file: avoid_print

// The NPC agency A/B playtest (#834): the same opening and two scripted
// player lines, played 5 times for each of three setups through the real
// DirectTurnProvider and a real model:
//
//   current  the narration rules as they were before #834
//   rules    the new NPC behaviour rules only
//   prompts  the new rules and two dealt starting points each turn
//
// Counted per setup (heuristics, so a reader should check the quoted text):
//   NPC speaks     reply turns where Edrin speaks a quoted line
//   question       turns whose narration ends on a question
//   commentary     turns whose last sentence has no speech and starts with
//                  a stock explaining phrase
//   distinct       how many different first sentences the openings have
//
// It costs credits (3 setups x 5 runs x 3 turns = 45 requests per model).
// It lives outside test/, so `flutter test` and the gate never run it:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/npc_agency_playtest_test.dart
//
// Settings: AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL,
// AZERPG_PLAYTEST_CONFIRM, AZERPG_PLAYTEST_OUT (default
// ../thoughts/shared/playtests), AZERPG_PLAYTEST_MAX_OUTPUT,
// AZERPG_PLAYTEST_RUNS (default 5).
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
const _retryDelay = Duration(seconds: 10);

/// The scripted player lines after the opening.
const _lines = [
  'Ari sets the sealed letter on the table and says she is not sure she '
      'should carry it any more.',
  'Ari shrugs, picks up her pack and says the storm is closing in.',
];

enum _Setup { current, rules, prompts }

class _Run {
  _Run(this.setup, this.index);
  final _Setup setup;
  final int index;
  final narrations = <String>[];
  String? failed;
}

String _lastSentence(String text) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final parts = flat.split(RegExp(r'(?<=[.!?”"])\s+'));
  return parts.isEmpty ? '' : parts.last;
}

bool _endsOnQuestion(String text) {
  final flat = text.trim().replaceAll(RegExp(r'[”"’\s*]+$'), '');
  return flat.endsWith('?');
}

bool _speaks(String text) =>
    RegExp('[“"][^”"]{3,}[”"]').hasMatch(text) && text.contains('Edrin');

const _stock = [
  'it was clear',
  'it was a ',
  'it was the ',
  'it was an ',
  'a testament',
  'as if to',
  'the message was clear',
];

bool _commentary(String text) {
  final last = _lastSentence(text).toLowerCase();
  return !RegExp('[“"]').hasMatch(last) &&
      _stock.any((phrase) => last.contains(phrase));
}

String _firstSentence(String text) {
  final flat = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  final m = RegExp(r'^.*?[.!?](?=\s|$)').firstMatch(flat);
  return m?.group(0) ?? flat;
}

String _cell(String text) =>
    text.replaceAll('|', '\\|').replaceAll(RegExp(r'\s+'), ' ').trim();

void main() {
  test('NPC agency playtest with a real model', () async {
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
    final planned = _Setup.values.length * runs * (1 + _lines.length);
    print('NPC agency playtest: model $model, about $planned requests');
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
    var promptTokens = 0, completionTokens = 0;
    var cost = 0.0;
    final started = DateTime.now();
    final results = <_Run>[];
    final dealtLog = <String>[];

    for (final setup in _Setup.values) {
      for (var i = 1; i <= runs; i++) {
        final run = _Run(setup, i);
        results.add(run);
        final database = MemoryDatabase();
        await database.put('characters', _userId, {
          'id': _userId,
          'name': 'Ari',
          'role': 'user',
          'description': 'A former soldier who carries sealed letters along the Ash Coast.',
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
        final turns = DirectTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Recap'),
          models: models,
          npcRules: setup != _Setup.current,
          dealPrompts: setup == _Setup.prompts,
        );
        final inputs = ['', ..._lines];
        for (final (t, input) in inputs.indexed) {
          final turnId = '${setup.name}-$i-t$t';
          for (var attempt = 1; ; attempt++) {
            final text = StringBuffer();
            try {
              await for (final event in turns.stream(
                TurnTrace(turnId),
                campaignId: campaign.id,
                playerInput: input,
                turnId: turnId,
                opening: input.isEmpty,
              )) {
                switch (event) {
                  case TurnNarration(text: final part):
                    text.write(part);
                  case TurnUsage():
                    promptTokens += event.promptTokens;
                    completionTokens += event.completionTokens;
                    cost += event.cost ?? 0;
                  default:
                    break;
                }
              }
              run.narrations.add(text.toString());
              break;
            } on TurnStreamException catch (error) {
              if (attempt >= 2) {
                run.failed = error.message.replaceAll(key, '<key>');
                break;
              }
              await Future<void>.delayed(_retryDelay);
            }
          }
          if (run.failed != null) break;
        }
        if (setup == _Setup.prompts) {
          dealtLog.add(
            '$i: ${[for (var t = 0; t < inputs.length; t++) dealStartingPrompts('${setup.name}-$i-t$t').join(' / ')].join(' | ')}',
          );
        }
        print(
          '  ${setup.name} $i done${run.failed == null ? '' : ' (failed)'}',
        );
      }
    }

    final report = StringBuffer()
      ..writeln('# NPC agency A/B playtest (#834), $model')
      ..writeln()
      ..writeln(
        'Date ${DateTime.now().toIso8601String().substring(0, 10)}. $runs runs per setup, '
        'each an opening and ${_lines.length} scripted player lines, Narrative '
        'play style, through `DirectTurnProvider`. Counts are heuristics; the '
        'full text is in the raw file.',
      )
      ..writeln()
      ..writeln(
        '| Setup | Reply turns | NPC speaks | Ends on a question | '
        'Last sentence commentary | Distinct opening first sentences | '
        'Failed runs |',
      )
      ..writeln('|---|---|---|---|---|---|---|');
    for (final setup in _Setup.values) {
      final mine = results.where((r) => r.setup == setup).toList();
      final replies = [for (final r in mine) ...r.narrations.skip(1)];
      final all = [for (final r in mine) ...r.narrations];
      final openings = {
        for (final r in mine)
          if (r.narrations.isNotEmpty) _firstSentence(r.narrations.first),
      };
      report.writeln(
        '| ${setup.name} | ${replies.length} | '
        '${replies.where(_speaks).length} | '
        '${all.where(_endsOnQuestion).length} of ${all.length} | '
        '${all.where(_commentary).length} of ${all.length} | '
        '${openings.length} of ${mine.length} | '
        '${mine.where((r) => r.failed != null).length} |',
      );
    }
    report
      ..writeln()
      ..writeln(
        'Usage: $promptTokens prompt and $completionTokens completion tokens'
        '${cost > 0 ? ', cost \$${cost.toStringAsFixed(3)}' : ''}; '
        '${DateTime.now().difference(started).inSeconds} s.',
      )
      ..writeln()
      ..writeln('## Opening first sentences')
      ..writeln();
    for (final setup in _Setup.values) {
      report.writeln('**${setup.name}**');
      for (final r in results.where((r) => r.setup == setup)) {
        report.writeln(
          '- ${r.index}: ${r.narrations.isEmpty ? '(none)' : _cell(_firstSentence(r.narrations.first))}',
        );
      }
      report.writeln();
    }
    report
      ..writeln('## Prompts dealt (prompts setup, per turn)')
      ..writeln();
    for (final line in dealtLog) {
      report.writeln('- $line');
    }
    final raw = StringBuffer()..writeln('# Raw replies, $model\n');
    for (final r in results) {
      for (final (t, n) in r.narrations.indexed) {
        raw
          ..writeln('## ${r.setup.name} ${r.index} turn $t')
          ..writeln()
          ..writeln(n)
          ..writeln();
      }
      if (r.failed != null) raw.writeln('FAILED: ${r.failed}\n');
    }
    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    Directory(out).createSync(recursive: true);
    File('$out/$day-npc-agency-$name.md').writeAsStringSync(report.toString());
    File('$out/$day-npc-agency-$name-raw.md').writeAsStringSync(raw.toString());
    print(report);
    expect(report.toString(), isNot(contains(key)));
  }, timeout: const Timeout(Duration(minutes: 40)));
}
