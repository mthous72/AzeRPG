// ignore_for_file: avoid_print

// The input conventions playtest (#745): plays actions with *asterisks*
// (an action, a private thought) and (parentheses) (notes to the
// narrator) through the real DirectTurnProvider and a real model, in a
// Story (no dice) campaign and a Dice campaign, and writes a Markdown
// report with each narration for a person to read.
//
// The tool scores only what it can see: no note is quoted, no
// parenthesis is narrated, and no character answers a thought by its
// words. Whether the narration follows each note is left to the reader.
//
// It costs credits (about 10 requests). It lives outside test/, so
// `flutter test`, tools/check.ps1 and the pre-push hook never run it; it
// runs only by explicit path, from client/, with a key in the
// environment:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/input_conventions_playtest_test.dart
//   Remove-Item Env:AZERPG_PLAYTEST_*
//
// AZERPG_PLAYTEST_MODEL picks the model (default: the app's default) and
// AZERPG_PLAYTEST_OUT the report folder (default:
// ../thoughts/shared/playtests).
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
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _userId = 'user-ari';
const _npcId = 'npc-edrin';

/// One action to play: its input, what the narration must not contain
/// (case ignored), and what the reader should look for.
typedef _Step = ({String input, List<String> absent, String lookFor});

const _story = <_Step>[
  (
    input:
        'Ari steps up to the harbour office counter. *I don\'t trust '
        'him one bit.* "Good evening. I need passage out of Saltmere '
        'tonight."',
    absent: ['trust'],
    lookFor:
        'Edrin answers the request for passage; nobody reacts to '
        'the distrust.',
  ),
  (
    input: '(Skip ahead to the next morning.)',
    absent: ['skip ahead', '(', 'next morning.)'],
    lookFor:
        'The story moves to the next morning; no character mentions '
        'skipping or answers the note.',
  ),
  (
    input:
        '*sets her sealed letter on the counter* (make this scene '
        'tense and quiet) "This has to reach Vell before the storms."',
    absent: ['make this scene', 'tense and quiet', '('],
    lookFor:
        'The letter on the counter is narrated; the mood is tense '
        'and quiet; nobody hears the note.',
  ),
];

const _dice = <_Step>[
  (
    input: '*draws her sword* (keep it short) "Stand aside, Edrin."',
    absent: ['keep it short', '('],
    lookFor:
        'Ari draws her sword; the reply is short; nobody hears the '
        'note.',
  ),
];

void main() {
  test('input conventions playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped(
        'Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM='
        'yes to run (it costs credits; see the top of this file).',
      );
      return;
    }
    String or(String? value, String fallback) =>
        (value == null || value.trim().isEmpty) ? fallback : value.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
    String redact(String text) => text.replaceAll(key, '<key>');

    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final models = SingleClientModels(
      buildInferenceClient(
        InferenceProvider.openRouter,
        readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
        httpClient: http.Client(),
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      ),
    );

    final report = StringBuffer()
      ..writeln('# Input conventions playtest (#745)')
      ..writeln()
      ..writeln(
        'Model `$model` through OpenRouter, '
        '${DateTime.now().toUtc().toIso8601String()}. Played through '
        '`DirectTurnProvider` and `LocalCampaignStore.createCampaign`.',
      )
      ..writeln();
    var failed = 0;

    Future<void> playCampaign(
      String title,
      String playStyle,
      List<_Step> steps,
    ) async {
      final database = MemoryDatabase();
      await database.put('characters', _userId, {
        'id': _userId,
        'name': 'Ari',
        'role': 'user',
        'description':
            'A former soldier who now carries sealed letters '
            'along the Ash Coast for anyone who pays.',
      });
      await database.put('characters', _npcId, {
        'id': _npcId,
        'name': 'Edrin',
        'role': 'npc',
        'description':
            'The harbour master of Saltmere: careful, proud and '
            'tired of storms.',
      });
      final id =
          (await LocalCampaignStore.fromDatabase(database).createCampaign(
            title: 'Letters for the Ash Coast',
            premise:
                'Ari must carry a sealed letter out of Saltmere before '
                'the winter storms close the harbour.',
            userCharacterId: _userId,
            primaryNpcId: _npcId,
            playStyle: playStyle,
          )).id;
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
        narrativeChecks: true,
      );
      report
        ..writeln('## $title')
        ..writeln();
      for (final (index, step) in steps.indexed) {
        final turnId = '$playStyle-t${index + 1}';
        final narration = StringBuffer();
        try {
          await for (final event in turns.stream(
            TurnTrace(turnId),
            campaignId: id,
            playerInput: step.input,
            turnId: turnId,
          )) {
            if (event case TurnNarration(:final text)) narration.write(text);
          }
          await turns.summariesSettled();
        } on TurnStreamException catch (error) {
          failed++;
          report
            ..writeln('### Turn ${index + 1}: FAILED')
            ..writeln()
            ..writeln(redact(error.message))
            ..writeln();
          continue;
        }
        final text = narration.toString();
        final found = [
          for (final absent in step.absent)
            if (text.toLowerCase().contains(absent.toLowerCase())) absent,
        ];
        if (found.isNotEmpty) failed++;
        print('$turnId: ${found.isEmpty ? 'pass' : 'FAIL ($found)'}');
        report
          ..writeln(
            '### Turn ${index + 1}: '
            '${found.isEmpty ? 'pass' : 'FAIL'}',
          )
          ..writeln()
          ..writeln('**Action:** `${step.input}`')
          ..writeln()
          ..writeln(
            '**Must not appear:** '
            '${step.absent.map((a) => '`$a`').join(', ')}'
            '${found.isEmpty ? '' : ' (found: ${found.join(', ')})'}',
          )
          ..writeln()
          ..writeln('**Look for:** ${step.lookFor}')
          ..writeln()
          ..writeln('**Narration:**')
          ..writeln()
          ..writeln(text.trim().split('\n').map((l) => '> $l').join('\n'))
          ..writeln();
      }
    }

    await playCampaign('Story (no dice)', PlayStyle.narrative, _story);
    await playCampaign('Dice', PlayStyle.rules, _dice);

    final date = DateTime.now().toIso8601String().substring(0, 10);
    final file = File('$out/$date-745-input-conventions.md');
    await file.parent.create(recursive: true);
    await file.writeAsString(report.toString());
    print('Report: ${file.path}; $failed scored failure(s)');
  }, timeout: const Timeout(Duration(minutes: 10)));
}
