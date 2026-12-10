// Direct and offline turns run through the engine on the device (#266):
// the engine's prompt, narration streamed out of a structured reply, and
// NPC state proposals applied in the turn's own transaction.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

const campaignId = 'c';
const npcId = 'npc-c';

const trustProposal = {
  'type': 'npc_state',
  'updates': {
    'emotions': {'trust': 0.5},
    'goals': ['Keep the gate shut'],
    'memory': {'content': 'Ari asked about the gate.', 'visibility': 'player'},
  },
  'reason': 'Ari was polite.',
};

/// A structured reply, as the output contract asks for it.
String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

/// [text] cut into chunks of [size] characters.
List<String> pieces(String text, [int size = 7]) => [
      for (var start = 0; start < text.length; start += size)
        text.substring(
            start, start + size < text.length ? start + size : text.length),
    ];

/// What a played turn gave out.
class Played {
  final narration = <String>[];
  final outcomes = <String>[];
  final trace = TurnTrace('r');
}

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late List<Map<String, dynamic>> requests;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    requests = [];
    await saveCampaignRows(database, campaignId);
  });

  /// A direct provider whose model sends each of [replies] in turn, cut
  /// into small chunks.
  DirectTurnProvider direct(List<String> replies,
      {LocalDatabaseApi? on, int chunk = 7}) {
    var next = 0;
    final keyStore = FakeKeyStore(key: 'sk-test');
    return DirectTurnProvider(
      store: on == null ? store : LocalTurnStore(on, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: keyStore,
        httpClient: MockClient.streaming((request, body) async {
          requests.add(jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>);
          return sseResponse([
            for (final piece in pieces(replies[next++], chunk))
              openRouterDelta(piece),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<Played> play(TurnProvider provider, String input,
      {String? turnId, String campaign = campaignId}) async {
    final played = Played();
    await for (final event in provider.stream(played.trace,
        campaignId: campaign, playerInput: input, turnId: turnId)) {
      switch (event) {
        case TurnNarration(:final text):
          played.narration.add(text);
        case TurnStateOutcome(:final summary):
          played.outcomes.add(summary);
      }
    }
    return played;
  }

  Matcher failsWith(String code) => throwsA(
      isA<TurnStreamException>().having((error) => error.code, 'code', code));

  Map<String, Map<String, dynamic>> table(String name) =>
      database.tables[name] ?? const {};

  List<String> contents() => [
        for (final message in requests.last['messages'] as List<dynamic>)
          (message as Map<String, dynamic>)['content'] as String,
      ];
  group('direct prompt', () {
    test('protected layers are system text; the campaign is user text',
        () async {
      await saveCampaignRows(database, campaignId, campaign: {
        'prompt_settings': {
          'story_tone': 'Grim.',
          'custom_instructions': 'Rhyme everything.',
          'content_boundaries': 'No gore.',
          'model_settings': {
            'model': 'test/model',
            'temperature': 0.2,
            'max_output_tokens': 900,
          },
        },
      });

      await play(direct(['The gate opens.']), 'open the gate');

      final messages = requests.single['messages'] as List<dynamic>;
      expect([for (final message in messages) message['role']],
          ['system', 'user', 'user']);
      final system = contents().first;
      expect(system, startsWith('[engine]\n'));
      expect(system, contains(structuredOutputContract));
      expect(system, contains('[sx5]\n${Sx5Framework.builtIn.instructions}'));
      expect(system, contains('[rules]\n$rulesInstructions'));
      expect(system, endsWith('[safety]\nNo gore.'));
      expect(system, isNot(contains('Rhyme everything.')));
      final context = contents()[1];
      expect(context, contains('[campaign]\nAsh Coast\nA storm is coming.'));
      expect(context, contains('Grim.'));
      expect(context, contains('Rhyme everything.'));
      expect(context, contains('User character: Ari\nA courier.'));
      expect(context, contains('Primary NPC: Edrin\nThe harbor master.'));
      expect(contents().last, 'Player action: open the gate');
      expect(requests.single['model'], 'test/model');
      expect(requests.single['temperature'], 0.2);
      expect(requests.single['max_tokens'], 900);
    });

    test('unset model settings use the OpenRouter client defaults', () async {
      await play(direct(['The gate opens.']), 'open the gate');

      expect(requests.single['model'], 'openai/gpt-4o-mini');
      expect(requests.single['temperature'], 0.7);
      expect(requests.single['max_tokens'], 2048);
    });

    test('earlier turns are sent as their own user message', () async {
      final provider = direct(['The quay is empty.', 'The gate opens.']);
      await play(provider, 'look around');
      await play(provider, 'open the gate');

      final sent = contents();
      expect(sent, hasLength(4));
      expect(sent[2], contains('look around'));
      expect(sent[2], contains('The quay is empty.'));
      expect(sent.last, 'Player action: open the gate');
    });

    test('the active scene and beat are part of the context', () async {
      final draft =
          const DeterministicOutlineProvider().build(OutlineRequest.validate({
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'campaign_id': campaignId,
        'act_count': 1,
      }));
      await EngineStateStore(database).saveOutline(draft);
      final (scene, beat) = activeSceneAndBeat(draft);

      await play(direct(['The gate opens.']), 'open the gate');

      expect(scene, isNotNull);
      expect(
          contents()[1],
          contains('[scene]\n'
              'Scene: ${scene!.title}\nObjective: ${scene.objective}\n'
              'Beat: ${beat!.title}\nObjective: ${beat.objective}'));
    });

    test('a campaign without an outline has no scene layer', () async {
      await play(direct(['The gate opens.']), 'open the gate');

      expect(contents()[1], isNot(contains('[scene]')));
    });
  });

  group('direct reply', () {
    test('only the narration of a structured reply is streamed', () async {
      final played = await play(
          direct([
            reply('Edrin nods.\n"The gate stays shut."', [trustProposal])
          ]),
          'ask Edrin',
          turnId: 't1');

      expect(played.narration.length, greaterThan(1));
      expect(played.narration.join(), 'Edrin nods.\n"The gate stays shut."');
      expect(table('turns')['t1']!['narration'],
          'Edrin nods.\n"The gate stays shut."');
      expect(played.trace.savedTurnId, 't1');
    });

    test('proposals are applied and saved with the turn', () async {
      final played = await play(
          direct([
            reply('Edrin nods.', [trustProposal])
          ]),
          'ask Edrin',
          turnId: 't1');

      expect(played.outcomes, ['Applied state updates: 1']);
      final state =
          await EngineStateStore(database).npcState(campaignId, npcId);
      expect(state!.emotions, {'trust': 0.5});
      expect(state.goals, ['Keep the gate shut']);
      expect(state.memories.single.content, 'Ari asked about the gate.');
      final turn = table('turns')['t1']!;
      final proposed = turn['proposed_updates'] as List<dynamic>;
      expect(proposed.single['type'], 'npc_state');
      expect(turn['applied_update_ids'], [proposed.single['id']]);
      expect(turn['created_at'], isA<String>());
      // The turn's restore point keeps the state as it is after the turn.
      final kept =
          table('snapshots')['snapshot-t1']!['state'] as Map<String, dynamic>;
      expect(jsonEncode(kept), contains('Keep the gate shut'));
    });

    test('the next prompt carries what the player may know of the state',
        () async {
      final provider = direct([
        reply('Edrin nods.', [trustProposal]),
        reply('Edrin waits.'),
      ]);
      await play(provider, 'ask Edrin');
      final second = await play(provider, 'wait');

      expect(contents()[1], contains('NPC public goals: Keep the gate shut'));
      expect(
          contents()[1], contains('NPC memories: Ari asked about the gate.'));
      expect(second.outcomes, isEmpty);
      // A turn that changes nothing leaves the state as it was.
      final state =
          await EngineStateStore(database).npcState(campaignId, npcId);
      expect(state!.emotions, {'trust': 0.5});
    });

    test('a reply with no proposals saves no NPC state', () async {
      final played = await play(direct([reply('The quay is empty.')]), 'look',
          turnId: 't1');

      expect(played.narration.join(), 'The quay is empty.');
      expect(played.outcomes, isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);
      expect(table('turns')['t1']!['proposed_updates'], isEmpty);
    });

    test('a plain-text reply is the narration', () async {
      final played = await play(
          direct(['The quay is empty.'], chunk: 100), 'look',
          turnId: 't1');

      expect(played.narration.join(), 'The quay is empty.');
      expect(table('turns')['t1']!['narration'], 'The quay is empty.');
    });

    test('a proposal the engine refuses fails the turn and saves nothing',
        () async {
      final refused = {
        'type': 'npc_state',
        'updates': {
          'emotions': {'trust': 5}
        },
        'reason': 'Too much.',
      };

      await expectLater(
          play(
              direct([
                reply('Edrin nods.', [trustProposal, refused])
              ]),
              'ask Edrin'),
          failsWith('model_invalid_update'));

      expect(table('turns'), isEmpty);
      expect(table('snapshots'), isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);
    });

    test('a number too large to store fails the turn', () async {
      const raw = '{"narration": "Edrin nods.", "proposals": '
          '[{"type": "weather", "payload": {"wind": 1e999}}]}';

      await expectLater(
          play(direct([raw]), 'ask Edrin'), failsWith('model_invalid_update'));

      expect(table('turns'), isEmpty);
    });

    test('a structured reply that cannot be read fails the turn', () async {
      await expectLater(
          play(direct(['{"narration": "Edrin nods.", "proposals": [']), 'ask'),
          failsWith('model_invalid_output'));

      expect(table('turns'), isEmpty);
    });

    test('an empty reply fails the turn', () async {
      await expectLater(
          play(direct(['']), 'ask'), failsWith('provider_empty_stream'));

      expect(table('turns'), isEmpty);
    });

    test('a failed save keeps neither the turn nor the state', () async {
      final provider = direct([
        reply('Edrin nods.', [trustProposal]),
        reply('Edrin nods.', [trustProposal]),
      ]);
      database.failNextChanges = true;

      await expectLater(
          play(provider, 'ask Edrin', turnId: 't1'), throwsStateError);
      expect(table('turns'), isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);

      // The retry plays the turn once.
      final played = await play(provider, 'ask Edrin', turnId: 't1');
      expect(played.outcomes, ['Applied state updates: 1']);
      expect(table('turns').keys, ['t1']);
    });

    test('a replayed turn sends nothing and changes nothing', () async {
      final provider = direct([
        reply('Edrin nods.', [trustProposal])
      ]);
      await play(provider, 'ask Edrin', turnId: 't1');

      final again = await play(provider, 'ask Edrin', turnId: 't1');

      expect(again.narration, ['Edrin nods.']);
      expect(again.trace.replayed, isTrue);
      expect(requests, hasLength(1));
    });
  });

  group('direct turn that cannot start', () {
    test('a campaign that is not stored sends nothing', () async {
      await expectLater(play(direct(['x']), 'look', campaign: 'missing'),
          failsWith(DeviceTurnEngine.campaignNotFound));

      expect(requests, isEmpty);
    });

    test('a missing character sends nothing', () async {
      database.tables['characters']!.remove(npcId);

      await expectLater(play(direct(['x']), 'look'),
          failsWith(TurnContextError.characterMissing));

      expect(requests, isEmpty);
    });

    test('a character in the wrong slot sends nothing', () async {
      await saveCampaignRows(database, campaignId,
          campaign: {'primary_npc_id': 'user-c'});

      await expectLater(play(direct(['x']), 'look'),
          failsWith(TurnContextError.characterMissing));
    });

    test('stored state the engine cannot read sends nothing', () async {
      await database.put(EngineTables.npcStates, '$campaignId:$npcId', {
        'id': '$campaignId:$npcId',
        'campaign_id': campaignId,
        'character_id': npcId,
        'state': {'character_id': npcId, 'emotions': 'calm'},
      });

      await expectLater(play(direct(['x']), 'look'),
          failsWith(DeviceTurnEngine.campaignInvalid));

      expect(requests, isEmpty);
    });

    test('an empty action is refused and saves nothing', () async {
      await expectLater(play(direct(['The quay is empty.']), ''),
          failsWith(DeviceTurnEngine.turnInvalid));

      expect(table('turns'), isEmpty);
    });
  });

  group('stored rows in the device shape', () {
    test('fields the engine does not know are left out', () async {
      await database.put('characters', npcId, {
        'id': npcId,
        'name': '  Edrin  ',
        'role': 'npc',
        'description': 'The harbor master.',
        'aliases': ['Ed'],
        'mechanical': {'class': 'warden'},
        'extensions': {'card': 'v2'},
        'source_name': 'edrin.png',
      });
      await saveCampaignRows(database, campaignId, campaign: {
        'title': 'T' * 300,
        'created_at': '2026-01-01',
        'last_played': 12,
      });

      await play(direct(['The gate opens.']), 'open the gate');

      expect(contents()[1], contains('[campaign]\n${'T' * 200}\n'));
      expect(contents()[1], contains('Primary NPC: Edrin\n'));
    });

    test('model settings outside the limits are left unset', () {
      final settings = enginePromptSettings({
        'content_boundaries': ' No gore. ',
        'model_settings': {
          'model': '  ',
          'temperature': 9,
          'max_output_tokens': 4,
        },
        'prompt_version': 0,
      });

      expect(settings['content_boundaries'], ' No gore. ');
      expect(settings['model_settings'],
          {'model': null, 'temperature': null, 'max_output_tokens': null});
      expect(CampaignPromptSettings.validate(settings).promptVersion, 1);
    });

    test('model settings inside the limits are kept', () {
      final settings = enginePromptSettings({
        'model_settings': {
          'model': ' test/model ',
          'temperature': 2,
          'max_output_tokens': 128,
        },
      });

      final model = CampaignPromptSettings.validate(settings).modelSettings;
      expect(model.model, 'test/model');
      expect(model.temperature, 2.0);
      expect(model.maxOutputTokens, 128);
    });

    test('missing settings are the defaults', () {
      expect(CampaignPromptSettings.validate(enginePromptSettings(null)).json,
          CampaignPromptSettings.validate(const <String, dynamic>{}).json);
    });
  });

  group('active scene and beat', () {
    OutlineDraft draft() =>
        const DeterministicOutlineProvider().build(OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'Reach the harbour.',
          'campaign_id': campaignId,
          'act_count': 2,
        }));

    OutlineDraft withStatuses(OutlineDraft outline, List<String> statuses) =>
        outline.copyWith({
          'beats': [
            for (final (index, beat) in outline.beats.indexed)
              {
                ...beat.json,
                if (index < statuses.length) 'status': statuses[index],
              },
          ],
        });

    /// The outline's beats in story order.
    List<Beat> storyOrder(OutlineDraft outline) {
      final scenes = {for (final scene in outline.scenes) scene.id: scene};
      final beats = {for (final beat in outline.beats) beat.id: beat};
      return [
        for (final act in outline.acts)
          for (final sceneId in act.sceneIds)
            for (final beatId in scenes[sceneId]!.beatIds) beats[beatId]!,
      ];
    }

    test('no outline gives neither', () {
      expect(activeSceneAndBeat(null), (null, null));
    });

    test('a new outline starts at its first beat', () {
      final outline = draft();
      final (scene, beat) = activeSceneAndBeat(outline);

      expect(beat!.id, storyOrder(outline).first.id);
      expect(scene!.beatIds, contains(beat.id));
    });

    test('an active beat comes before an earlier planned one', () {
      final outline = draft();
      final order = storyOrder(outline);
      expect(order.length, greaterThan(2));
      final chosen = order[2];
      final changed = outline.copyWith({
        'beats': [
          for (final beat in outline.beats)
            {
              ...beat.json,
              if (beat.id == chosen.id) 'status': BeatStatus.active,
            },
        ],
      });

      final (scene, beat) = activeSceneAndBeat(changed);

      expect(beat!.id, chosen.id);
      expect(scene!.beatIds, contains(chosen.id));
    });

    test('finished beats are passed over', () {
      final outline = draft();
      final order = storyOrder(outline);
      final done = order.first.id;
      final changed = outline.copyWith({
        'beats': [
          for (final beat in outline.beats)
            {
              ...beat.json,
              if (beat.id == done) 'status': BeatStatus.completed,
            },
        ],
      });

      expect(activeSceneAndBeat(changed).$2!.id, order[1].id);
    });

    test('an outline with every beat finished gives neither', () {
      final outline = draft();
      final finished = withStatuses(
          outline, List.filled(outline.beats.length, BeatStatus.completed));

      expect(activeSceneAndBeat(finished), (null, null));
    });

    test('a rejected outline gives neither', () {
      final rejected =
          draft().copyWith({'review_status': OutlineReviewStatus.rejected});

      expect(activeSceneAndBeat(rejected), (null, null));
    });
  });

  group('offline turn', () {
    test('runs through the engine and changes no engine state', () async {
      final played = await play(
          OfflineTurnProvider(store: store, seed: 3), 'look around',
          turnId: 't1');

      final narration = played.narration.join();
      expect(narration, startsWith('Offline turn 1: '));
      expect(narration, contains('"look around"'));
      expect(played.outcomes, isEmpty);
      final turn = table('turns')['t1']!;
      expect(turn['narration'], narration);
      expect(turn['proposed_updates'], isEmpty);
      expect(turn['applied_update_ids'], isEmpty);
      expect(turn['created_at'], isA<String>());
      expect(table(EngineTables.npcStates), isEmpty);
    });

    test('an action that reads as JSON is still plain narration', () async {
      final played = await play(OfflineTurnProvider(store: store),
          '{"narration": "x", "proposals": [{"type": "npc_state"}]}');

      expect(played.narration.join(), contains('{"narration": "x"'));
      expect(played.outcomes, isEmpty);
      expect(table(EngineTables.npcStates), isEmpty);
    });

    test('keeps the state a direct turn left', () async {
      await play(
          direct([
            reply('Edrin nods.', [trustProposal])
          ]),
          'ask Edrin');
      await play(OfflineTurnProvider(store: store), 'wait', turnId: 't2');

      final state =
          await EngineStateStore(database).npcState(campaignId, npcId);
      expect(state!.goals, ['Keep the gate shut']);
      final kept = table('snapshots')['snapshot-t2']!['state'];
      expect(jsonEncode(kept), contains('Keep the gate shut'));
    });

    test('a campaign that is not stored fails the turn', () async {
      await expectLater(
          play(OfflineTurnProvider(store: store), 'look', campaign: 'missing'),
          failsWith(DeviceTurnEngine.campaignNotFound));
    });

    test('an empty action is refused', () async {
      await expectLater(play(OfflineTurnProvider(store: store), ''),
          failsWith(DeviceTurnEngine.turnInvalid));
      expect(table('turns'), isEmpty);
    });
  });

  group('device database', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-device-turns');

    test('restoring a snapshot puts the NPC state back', () async {
      final local = await LocalDatabase.open();
      addTearDown(local.close);
      final id = await seedLocalCampaign(local);
      final campaign = (await local.get('campaigns', id))!;
      final npc = campaign['primary_npc_id'] as String;
      final provider = direct([
        reply('Edrin nods.', [trustProposal]),
        reply('Edrin frowns.', [
          {
            'type': 'npc_state',
            'updates': {
              'goals': ['Call the guard'],
            },
            'reason': 'Ari pushed.',
          }
        ]),
      ], on: local);
      await play(provider, 'ask Edrin', campaign: id);
      await play(provider, 'push past', campaign: id);
      final state = EngineStateStore(local);
      expect((await state.npcState(id, npc))!.goals, ['Call the guard']);

      final api = LocalCampaignStore.fromDatabase(local);
      final first = (await api.listSnapshots(id))
          .singleWhere((snapshot) => snapshot.sequence == 1);
      await api.restoreSnapshot(campaignId: id, snapshotId: first.id);

      expect((await state.npcState(id, npc))!.goals, ['Keep the gate shut']);
      expect(await local.listCampaignItems('turns', id), hasLength(1));
    });
  });
}
