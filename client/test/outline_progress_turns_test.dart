// Turns advance the approved outline (#234): a direct turn's beat proposal
// finishes the active beat in the turn's own transaction, a proposal the
// engine refuses does not cost the turn, and a restore puts the outline
// back where it was.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/snapshot_states.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
};

Map<String, dynamic> finish(String status) => {
  'type': 'beat_transition',
  'updates': {'status': status},
  'reason': 'The gate is open.',
};

const waitProposal = {
  'type': 'npc_state',
  'updates': {
    'goals': ['Keep the gate shut'],
  },
  'reason': 'Ari was polite.',
};

String reply(String narration, [List<Object?> proposals = const []]) =>
    jsonEncode({'narration': narration, 'proposals': proposals});

class Played {
  final outcomes = <String>[];
  final trace = TurnTrace('r');
}

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late EngineStateStore state;
  late OutlineService outlines;
  late List<Map<String, dynamic>> requests;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    state = EngineStateStore(database);
    outlines = OutlineService(database: database, mode: ProviderMode.offline);
    requests = [];
    await saveCampaignRows(database, campaignId);
  });

  /// A direct provider whose model sends each of [replies] in turn.
  DirectTurnProvider direct(List<String> replies) {
    var next = 0;
    return DirectTurnProvider(
      store: store,
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          return sseResponse([
            openRouterDelta(replies[next++]),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  Future<Played> play(
    TurnProvider provider,
    String input, {
    String? turnId,
  }) async {
    final played = Played();
    await for (final event in provider.stream(
      played.trace,
      campaignId: campaignId,
      playerInput: input,
      turnId: turnId,
    )) {
      if (event case TurnStateOutcome(:final summary)) {
        played.outcomes.add(summary);
      }
    }
    return played;
  }

  /// Generates an outline and approves it, so its first beat is active.
  Future<OutlineDraft> approve() async {
    final draft = await outlines.generate(campaignId, parameters);
    return outlines.review(
      campaignId,
      draft.version,
      accept: true,
      reason: 'Good.',
    );
  }

  Future<OutlinePosition?> position() async =>
      outlinePosition(await state.approvedOutline(campaignId));

  Map<String, dynamic> savedTurn(int index) =>
      (database.tables['turns'] ?? const {}).values.toList()[index];

  String systemPrompt() =>
      messageText((requests.last['messages'] as List).first);

  group('the prompt', () {
    test('asks about the active beat of an approved outline', () async {
      await approve();

      await play(direct([reply('The gate opens.')]), 'open the gate');

      expect(systemPrompt(), contains(beatProgressContract));
      final context = messageText((requests.last['messages'] as List)[1]);
      expect(context, contains('Beat: Beat 1.1.1'));
    });

    test('does not ask when no outline is approved', () async {
      await outlines.generate(campaignId, parameters);

      await play(direct([reply('The gate opens.')]), 'open the gate');

      expect(systemPrompt(), isNot(contains('beat_transition')));
    });
  });

  group('a turn that finishes the beat', () {
    test('moves the outline to the next beat and says so', () async {
      final approved = await approve();
      final provider = direct([
        reply('The gate opens.', [finish('completed')]),
      ]);

      final played = await play(provider, 'open the gate');

      // A completed beat also pays (#1345).
      expect(played.outcomes, [
        'Ari gains 10 GP (10 GP).',
        'Beat completed: Beat 1.1.1. Next: Beat 1.1.2',
      ]);
      expect(played.trace.beatAdvanced, isTrue);
      expect(played.trace.beatProposalsRejected, 0);
      final now = (await state.approvedOutline(campaignId))!;
      expect(now.version, approved.version);
      expect(now.reviewStatus, OutlineReviewStatus.accepted);
      final first = now.beats.firstWhere((beat) => beat.title == 'Beat 1.1.1');
      expect(first.status, BeatStatus.completed);
      expect(first.transitionHistory.last.source, 'llm');
      expect(first.transitionHistory.last.reason, 'The gate is open.');
      expect((await position())!.beat.title, 'Beat 1.1.2');
      expect((await position())!.beat.status, BeatStatus.active);

      final turn = savedTurn(0);
      final proposed = turn['proposed_updates'] as List;
      expect(turn['applied_update_ids'], [(proposed.single as Map)['id']]);

      final scene = await provider.loadScene(campaignId);
      expect(scene!.objective, (await position())!.beat.objective);
    });

    test('applies its NPC proposals too', () async {
      await approve();

      final played = await play(
        direct([
          reply('The gate opens.', [waitProposal, finish('skipped')]),
        ]),
        'walk past',
      );

      expect(played.outcomes, [
        'Applied state updates: 1',
        'Beat skipped: Beat 1.1.1. Next: Beat 1.1.2',
      ]);
      expect(savedTurn(0)['applied_update_ids'], hasLength(2));
      expect((await state.npcState(campaignId, 'npc-c'))!.goals, [
        'Keep the gate shut',
      ]);
    });

    test('playing through a scene reaches the next scene', () async {
      final firstScene = (await approve()).scenes.first.title;
      final provider = direct([
        for (var turn = 0; turn < 3; turn++)
          reply('Step $turn.', [finish('completed')]),
      ]);

      for (var turn = 0; turn < 3; turn++) {
        await play(provider, 'go on $turn');
      }

      final now = (await position())!;
      expect(now.beat.title, 'Beat 1.2.1');
      expect(now.scene.title, isNot(firstScene));
      expect(now.scene.activeBeatId, now.beat.id);
    });

    test('says when the outline is finished', () async {
      final approved = await approve();
      final count = approved.beats.length;
      final provider = direct([
        for (var turn = 0; turn < count; turn++)
          reply('Step $turn.', [finish('completed')]),
        reply('After the end.', [finish('completed')]),
      ]);
      Played? last;
      for (var turn = 0; turn < count; turn++) {
        last = await play(provider, 'go on $turn');
      }

      expect(last!.outcomes.last, endsWith('The outline is finished.'));
      expect(await position(), isNull);
      expect(await provider.loadScene(campaignId), isNull);

      // With no beat left the model is not asked, and a proposal it sends
      // anyway is left out.
      final after = await play(provider, 'and then');
      expect(systemPrompt(), isNot(contains('beat_transition')));
      expect(after.outcomes, isEmpty);
      expect(after.trace.beatProposalsRejected, 1);
      expect(database.tables['turns'], hasLength(count + 1));
    });

    test('changes nothing when the turn cannot be saved', () async {
      final approved = await approve();
      database.failNextChanges = true;

      await expectLater(
        play(
          direct([
            reply('The gate opens.', [finish('completed')]),
          ]),
          'open the gate',
        ),
        throwsA(anything),
      );

      expect(database.tables['turns'] ?? const {}, isEmpty);
      expect((await state.approvedOutline(campaignId))!.json, approved.json);
    });
  });

  group('a beat proposal the engine refuses', () {
    test('is left out, and the turn is saved', () async {
      final approved = await approve();

      final played = await play(
        direct([
          reply('The gate opens.', [waitProposal, finish('replaced')]),
        ]),
        'open the gate',
      );

      expect(played.outcomes, ['Applied state updates: 1']);
      expect(played.trace.beatAdvanced, isFalse);
      expect(played.trace.beatProposalsRejected, 1);
      final turn = savedTurn(0);
      expect(turn['narration'], 'The gate opens.');
      expect(turn['proposed_updates'], hasLength(2));
      expect(turn['applied_update_ids'], hasLength(1));
      expect((await state.approvedOutline(campaignId))!.json, approved.json);
    });

    test('is ignored when the campaign has no approved outline', () async {
      final draft = await outlines.generate(campaignId, parameters);

      final played = await play(
        direct([
          reply('The gate opens.', [finish('completed')]),
        ]),
        'open the gate',
      );

      expect(played.outcomes, isEmpty);
      expect(database.tables['turns'], hasLength(1));
      expect((await state.latestOutline(campaignId))!.json, draft.json);
    });

    test(
      'is left out when another outline was approved during the turn',
      () async {
        await approve();
        final second = await outlines.generate(campaignId, parameters);
        final keyStore = FakeKeyStore(key: 'sk-test');
        final provider = DirectTurnProvider(
          store: store,
          sx5: Sx5Loader(sourceUrl: ''),
          openRouter: OpenRouterClient(
            keyStore: keyStore,
            httpClient: MockClient.streaming((request, body) async {
              // The player approves the new version while the model writes.
              await outlines.review(
                campaignId,
                second.version,
                accept: true,
                reason: 'Better.',
              );
              return sseResponse([
                openRouterDelta(
                  reply('The gate opens.', [finish('completed')]),
                ),
                openRouterDone,
              ]);
            }),
          ),
        );

        final played = await play(provider, 'open the gate');

        expect(played.outcomes, isEmpty);
        expect(played.trace.beatProposalsRejected, 1);
        final now = (await position())!;
        expect((await state.approvedOutline(campaignId))!.version, 2);
        expect(now.beat.title, 'Beat 1.1.1');
        expect(now.beat.status, BeatStatus.active);
      },
    );
  });

  test('an offline turn does not move the outline', () async {
    final approved = await approve();

    await play(OfflineTurnProvider(store: store), 'open the gate');

    expect(database.tables['turns'], hasLength(1));
    expect((await state.approvedOutline(campaignId))!.json, approved.json);
  });

  group('a restore', () {
    test('puts the outline back where the kept turn left it', () async {
      await approve();
      final provider = direct([
        reply('One.', [finish('completed')]),
        reply('Two.', [finish('completed')]),
        reply('Three.'),
      ]);
      await play(provider, 'one');
      final afterOne = (await state.approvedOutline(campaignId))!;
      await play(provider, 'two');
      await play(provider, 'three');
      expect((await position())!.beat.title, 'Beat 1.1.3');

      await database.restoreCampaignTo(campaignId, 1);

      expect((await state.approvedOutline(campaignId))!.json, afterOne.json);
      expect((await position())!.beat.title, 'Beat 1.1.2');
    });

    test('puts it back when a newer draft is the latest outline', () async {
      await approve();
      final draft = await outlines.generate(campaignId, parameters);
      final provider = direct([
        reply('One.', [finish('completed')]),
        reply('Two.', [finish('completed')]),
      ]);
      await play(provider, 'one');
      final afterOne = (await state.approvedOutline(campaignId))!;
      await play(provider, 'two');

      final snapshots = await wholeSnapshots(database, campaignId);
      for (final snapshot in snapshots) {
        final kept = SnapshotState.of(snapshot);
        expect(kept.outline!['version'], 2);
        expect(kept.approvedOutline!['version'], 1);
      }

      await database.restoreCampaignTo(campaignId, 1);

      expect((await state.approvedOutline(campaignId))!.json, afterOne.json);
      expect((await state.latestOutline(campaignId))!.json, draft.json);
      expect(await state.outlines(campaignId), hasLength(2));
    });
  });
}
