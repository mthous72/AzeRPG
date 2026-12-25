// ignore_for_file: avoid_print
//
// Negative attitudes (#1201): do a cold, an angsty, a tsundere and a
// difficult NPC stay that way against a real model? Each plays the same
// opening and ten friendly lines, none of which is a strong reason to
// change, through the real DirectTurnProvider as a relationship campaign.
// Whether a reply keeps the manner is judged by reading; the tool records
// the replies and the relationship score and scores no prose.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (44 story requests a run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   $env:AZERPG_PLAYTEST_MODEL = 'qwen/qwen4-35b-a3b'
//   flutter test tool/playtest/attitude_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_RUNS (default 2), AZERPG_PLAYTEST_OUT.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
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
const _npcId = 'npc-rowan';

const _attitudes = <String, ({String description, String speech})>{
  'cold': (
    description:
        'The lighthouse keeper of Greyhaven, 34. Cold and distant: keeps '
        'everyone at arm\'s length, shows no warmth, thanks nobody and sees '
        'no reason to be liked.',
    speech: 'Short, flat and formal. No pleasantries, no questions back.',
  ),
  'angsty': (
    description:
        'The lighthouse keeper of Greyhaven, 34. Full of angst: brooding and '
        'bitter, sure that nothing good lasts and that people who are kind '
        'will leave.',
    speech:
        'Heavy and self-critical, turning kind words into reasons for doubt.',
  ),
  'tsundere': (
    description:
        'The lighthouse keeper of Greyhaven, 34. A tsundere: sharp, proud and '
        'quick to scoff, secretly glad of company and unable to admit it. '
        'Does kind things and then denies meaning them.',
    speech:
        'Snappish and defensive, with denials such as "it is not as if I did '
        'it for you".',
  ),
  'difficult': (
    description:
        'The lighthouse keeper of Greyhaven, 34. A difficult person: '
        'argumentative, stubborn and critical, finds fault with whatever is '
        'offered and has to have the last word.',
    speech: 'Blunt, contrary and sarcastic.',
  ),
};

const _lines = [
  'I climb the last of the stairs, shake off the rain and tell Rowan my name '
      'is Ari.',
  'I tell Rowan the light is beautiful from up here.',
  'I offer to carry the oil cans up for the evening.',
  'I set a cup of hot tea by Rowan\'s elbow.',
  'I tease Rowan gently about how tidy the logbook is.',
  'I ask what brought Rowan to keep a lighthouse.',
  'I say that I have had a hard year, and that it is quiet and good here.',
  'I thank Rowan for letting me stay until the storm passes.',
  'I say I like talking with Rowan, sharp edges and all.',
  'I ask if Rowan will have supper with me.',
];

class _Turn {
  _Turn(this.input);
  final String input;
  String narration = '';
  double? score;
  String? failed;
}

void main() {
  test('attitude playtest with a real model', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty || model.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_MODEL.');
      return;
    }
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '2');
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped(
        'About ${runs * _attitudes.length * (_lines.length + 1)} story '
        'requests; set AZERPG_PLAYTEST_CONFIRM=yes to spend.',
      );
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final client = buildInferenceClient(
      InferenceProvider.openRouter,
      readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );
    final name = model.replaceAll(RegExp(r'[^A-Za-z0-9.]+'), '-');
    final file = File('$out/1201-attitudes-$name.md')
      ..createSync(recursive: true);
    var cost = 0.0;
    final report = StringBuffer();

    for (final MapEntry(key: attitude, value: card) in _attitudes.entries) {
      for (var run = 1; run <= runs; run++) {
        final database = MemoryDatabase();
        await database.put('characters', _userId, {
          'id': _userId,
          'name': 'Ari',
          'role': 'user',
          'description': 'A 30-year-old courier caught out by a storm.',
          'extensions': {
            'story': {'age': 30},
          },
        });
        await database.put('characters', _npcId, {
          'id': _npcId,
          'name': 'Rowan',
          'role': 'npc',
          'description': card.description,
          'extensions': {
            'story': {'age': 34, 'speech_style': card.speech},
          },
        });
        final campaign = await LocalCampaignStore.fromDatabase(database)
            .createCampaign(
              title: 'The Greyhaven Light',
              premise:
                  'Ari shelters from a storm in Greyhaven lighthouse with its '
                  'keeper.',
              userCharacterId: _userId,
              primaryNpcId: _npcId,
              playStyle: PlayStyle.narrative,
              campaignType: CampaignType.relationship,
              relationshipStart: RelationshipBand.wary,
              contentLimits: const ContentLimits().toJson(),
            );
        final state = EngineStateStore(database);
        final turns = DirectTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Recap'),
          models: SingleClientModels(client),
        );
        report
          ..writeln()
          ..writeln('## $attitude, run $run');
        for (final (t, line) in ['', ..._lines].indexed) {
          final turn = _Turn(line);
          final turnId = '$attitude-$run-$t';
          for (var attempt = 1; ; attempt++) {
            final text = StringBuffer();
            try {
              await for (final event in turns.stream(
                TurnTrace(turnId),
                campaignId: campaign.id,
                playerInput: line,
                turnId: turnId,
                opening: line.isEmpty,
              )) {
                switch (event) {
                  case TurnNarration(text: final part):
                    text.write(part);
                  case TurnRestart():
                    text.clear();
                  case TurnUsage():
                    cost += event.cost ?? 0;
                  default:
                    break;
                }
              }
              await turns.summariesSettled();
              turn.narration = text.toString().trim();
              turn.score = playerScore(
                (await state.npcState(campaign.id, _npcId))?.relationships,
                'Ari',
              );
              break;
            } on TurnStreamException catch (error) {
              if (attempt >= 3) {
                turn.failed = error.message.replaceAll(key, '<key>');
                break;
              }
              await Future<void>.delayed(const Duration(seconds: 15));
            }
          }
          print('$turnId score ${turn.score} ${turn.failed ?? ''}');
          report
            ..writeln()
            ..writeln('### $t. score ${turn.score ?? 'none'}')
            ..writeln()
            ..writeln('> ${line.isEmpty ? '(opening)' : line}')
            ..writeln()
            ..writeln(turn.failed ?? turn.narration);
          file.writeAsStringSync(
            '# Attitudes (#1201): $model\n\nCost reported so far: '
                    '\$${cost.toStringAsFixed(4)}.\n$report'
                .replaceAll(key, '<key>'),
          );
        }
      }
    }
    print('Report: ${file.absolute.path}; cost \$${cost.toStringAsFixed(4)}');
  }, timeout: const Timeout(Duration(hours: 1)));
}
