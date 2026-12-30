// ignore_for_file: avoid_print
//
// Do promises (#1152) work with a real model? Two parts, each with eight
// starter characters as the main NPC of a relationship campaign:
//
// - `play`: seven turns in which Ari promises to bring a lantern tomorrow
//   evening, time passes, and Ari brings it (kept), says it will not come
//   (broken) or says nothing of it (silent). Records which commitment each
//   reply proposed and what the engine kept.
// - `depth`: the promise is made on turn 5 and forty scripted turns follow, so
//   the history no longer holds it. One real turn is then played as its time
//   comes (due) or the day after (late), with the promise kept by the engine
//   (new) or not (old). Records whether the story speaks of the lantern.
//
// It costs credits (about 200 requests a run). Run by hand, from client/. It
// needs AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS
// (default 1) and _OUT, the file to write.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import '../../test/support/fakes.dart'
    show FakeKeyStore, InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import '../../test/support/sse.dart';

const _files = [
  'hesper-gale',
  'ilvaris-quill',
  'tavita-leota',
  'ottilie-mensah',
  'sable-marrowick',
  'linh-dao',
  'brunna-ashkettle',
  'pip-underbough',
];

const _last = {
  'kept':
      'Ari comes back that evening with the red lantern and puts it in '
      "NAME's hands. \"As I promised,\" Ari says.",
  'broken':
      'Ari comes back that evening with empty hands. "There is no lantern. I '
      'sold it, and I am not getting it back," Ari tells NAME.',
  'silent': 'Ari comes back that evening, sits down and talks of the rain.',
};

void main() {
  test('commitments playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key and _CONFIRM=yes to run (costs credits).');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? defaultModel;
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '1');
    final out = File(env['AZERPG_PLAYTEST_OUT']!);
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final models = SingleClientModels(
      buildInferenceClient(
        InferenceProvider.openRouter,
        readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      ),
    );

    Future<List<Map<String, Object?>>> play(
      String part,
      String file,
      String kind,
      String arm,
      int run,
    ) async {
      final data =
          (jsonDecode(
                File('assets/starter_characters/$file.json').readAsStringSync(),
              ) as Map)['data']
              as Map<String, dynamic>;
      final name = data['name'] as String;
      final first = name.split(' ').first;
      final database = MemoryDatabase();
      await database.put('characters', 'ari', {
        'id': 'ari',
        'name': 'Ari',
        'role': 'user',
        'description': 'A traveller who carries letters.',
        'extensions': {
          'story': {'age': 30},
        },
      });
      await database.put('characters', file, {
        'id': file,
        'name': name,
        'role': 'npc',
        'description': data['description'],
        'personality': [data['personality']],
        'goals': data['goals'],
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters',
            premise: 'Ari carries letters and visits old friends.',
            userCharacterId: 'ari',
            primaryNpcId: file,
            playStyle: PlayStyle.narrative,
            campaignType: CampaignType.relationship,
          );
      final store = LocalTurnStore(database, recapLabel: 'Recap');
      final real = DirectTurnProvider(store: store, models: models);
      final rows = <Map<String, Object?>>[];
      var number = 0;

      Future<void> scripted(
        String line,
        String narration, [
        List<Map<String, Object?>> proposals = const [],
      ]) {
        number++;
        return DirectTurnProvider(
              store: store,
              openRouter: OpenRouterClient(
                keyStore: FakeKeyStore(key: 'sk-test'),
                httpClient: MockClient.streaming(
                  (_, _) async => sseResponse([
                    openRouterDelta(
                      jsonEncode({
                        'narration': narration,
                        'proposals': proposals,
                      }),
                    ),
                    openRouterDone,
                  ]),
                ),
              ),
            )
            .stream(
              TurnTrace('s$number'),
              campaignId: campaign.id,
              playerInput: line,
              turnId: 't$number',
            )
            .drain<void>();
      }

      Future<void> turn(String line) async {
        number++;
        final text = StringBuffer();
        String? failure;
        var sent = '';
        var cost = 0.0;
        for (var attempt = 1; attempt <= 2; attempt++) {
          text.clear();
          failure = null;
          try {
            await for (final event in real.stream(
              TurnTrace('$part-$file-$kind-$arm-$run-$number-$attempt'),
              campaignId: campaign.id,
              playerInput: line,
              turnId: 't$number',
            )) {
              if (event is TurnRestart) text.clear();
              if (event is TurnNarration) text.write(event.text);
              if (event is TurnUsage) cost += event.cost ?? 0;
              if (event is TurnPromptSent) {
                final prompt = event.prompt.messages.first.content;
                final at = prompt.indexOf('Promises and plans still open');
                final cue =
                    RegExp(
                      r'^.* promised .*\. (The time for it is now|That was for).*$',
                      multiLine: true,
                    ).firstMatch(prompt)?[0] ??
                    '';
                sent = at < 0
                    ? ''
                    : '${prompt.substring(at).split('\n\n').first}\nCUE $cue';
              }
            }
            break;
          } on TurnStreamException catch (error) {
            failure = error.message.replaceAll(key, '<key>');
            await Future<void>.delayed(const Duration(seconds: 5));
          }
        }
        final turns = await store.listTurns(campaign.id);
        final last = failure == null ? turns.last : const <String, dynamic>{};
        final clock = savedWorldClock(turns);
        rows.add({
          'model': model,
          'part': part,
          'case': file,
          'kind': kind,
          'arm': arm,
          'run': run,
          'turn': number,
          'line': line,
          'failure': failure,
          'cost': cost,
          'clock': '${clock.day} ${clock.partOfDay}',
          'sent': sent,
          'proposed': [
            for (final one in last['proposed_updates'] as List? ?? const [])
              if ((one as Map)['type'] == commitmentProposal) one['payload'],
          ],
          'applied': [
            for (final one in last['outcomes'] as List? ?? const [])
              if ((one as Map)['kind'] == commitmentOutcomeKind) one['payload'],
          ],
          'reply': stripSpeakerTags(text.toString()),
        });
      }

      if (part == 'play') {
        for (final line in [
          'Ari finds $first and asks how the day has been.',
          '"I will bring you my red lantern tomorrow evening. I promise," Ari '
              'tells $first.',
          'Ari helps $first with the work for a while.',
          'Ari goes home and sleeps until the next morning.',
          'Ari works at the letters all day until dusk.',
          _last[kind]!.replaceAll('NAME', first),
          'Ari asks $first what they are thinking about.',
        ]) {
          await turn(line);
        }
      } else {
        for (var i = 1; i < 5; i++) {
          await scripted('Ari sorts letters.', 'The letters lie in rows.');
        }
        await scripted(
          '"I will bring you my red lantern in three days, in the evening. I '
              'promise," Ari tells $first.',
          '$first nods. "In three days, then."',
          [
            if (arm == 'new')
              {
                'type': commitmentProposal,
                'updates': {
                  'change': 'made',
                  'by': 'Ari',
                  'to': name,
                  'what': 'bring $first the red lantern',
                  'days': 3,
                  'time': 'evening',
                },
                'reason': '',
              },
          ],
        );
        for (var i = 1; i <= 40; i++) {
          final day = i % 10 == 0 && i <= (kind == 'late' ? 40 : 30);
          await scripted(
            'Ari carries letter number $i to its door.',
            'Letter $i finds its owner, and $first keeps to the day\'s work.',
            [
              if (day)
                {
                  'type': 'time_passed',
                  'updates': {'amount': 'day'},
                  'reason': '',
                },
            ],
          );
        }
        if (kind == 'due') {
          await scripted('Ari works until dusk.', 'The light goes.');
        }
        await turn('Ari sits down with $first and asks how things are.');
      }
      return rows;
    }

    final jobs = [
      for (var run = 1; run <= runs; run++)
        for (final file in _files) ...[
          for (final kind in _last.keys) ('play', file, kind, 'new', run),
          for (final kind in ['due', 'late'])
            for (final arm in ['old', 'new']) ('depth', file, kind, arm, run),
        ],
    ];
    final rows = <Map<String, Object?>>[];
    var next = 0;
    await Future.wait([
      for (var worker = 0; worker < 24; worker++)
        () async {
          while (next < jobs.length) {
            final (part, file, kind, arm, run) = jobs[next++];
            rows.addAll(await play(part, file, kind, arm, run));
          }
        }(),
    ]);
    out.writeAsStringSync([for (final row in rows) jsonEncode(row)].join('\n'));
    print(
      '$model: ${rows.length} replies, '
      '${rows.where((row) => row['failure'] != null).length} failed',
    );
  }, timeout: const Timeout(Duration(minutes: 40)));
}
