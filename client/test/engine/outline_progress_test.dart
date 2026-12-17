// A turn's beat proposals move an outline on (#234).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

/// An outline with play started: its first beat is active.
OutlineDraft started({int acts = 1}) => startOutline(
  const DeterministicOutlineProvider().build(
    OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Reach the harbour.',
      'campaign_id': 'c',
      'act_count': acts,
    }),
  ),
  source: 'review',
  reason: 'Approved.',
);

Map<String, dynamic> finish(String status, {String? reason = 'It is done.'}) =>
    {
      'type': 'beat_transition',
      'updates': {'status': status},
      if (reason != null) 'reason': reason,
    };

Turn turn(List<Map<String, dynamic>> proposals) => Turn.validate({
  'campaign_id': 'c',
  'player_input': 'open the gate',
  'narration': 'The gate opens.',
  'proposed_updates': proposals,
});

Beat beatTitled(OutlineDraft outline, String title) =>
    outline.beats.singleWhere((beat) => beat.title == title);

void main() {
  late OutlineDraft outline;
  late String activeId;

  setUp(() {
    outline = started();
    activeId = outlinePosition(outline)!.beat.id;
  });

  OutlineAdvance advance(
    List<Map<String, dynamic>> proposals, {
    OutlineDraft? of,
    String? offered,
  }) => advanceOutline(
    of ?? outline,
    turn(proposals),
    offeredBeatId: offered ?? activeId,
  );

  group('a beat proposal', () {
    test('finishes the active beat and activates the next one', () {
      final played = turn([finish('completed')]);
      final result = advanceOutline(outline, played, offeredBeatId: activeId);

      expect(result.changed, isTrue);
      expect(result.appliedId, played.proposedUpdates.single.id);
      expect(result.rejected, isEmpty);
      expect(result.finished!.title, 'Beat 1.1.1');
      expect(result.finished!.status, BeatStatus.completed);
      expect(result.next!.beat.title, 'Beat 1.1.2');

      final first = beatTitled(result.outline, 'Beat 1.1.1');
      expect(first.status, BeatStatus.completed);
      final finished = first.transitionHistory.last;
      expect(finished.fromStatus, BeatStatus.active);
      expect(finished.toStatus, BeatStatus.completed);
      expect(finished.source, 'llm');
      expect(finished.reason, 'It is done.');

      final second = beatTitled(result.outline, 'Beat 1.1.2');
      expect(second.status, BeatStatus.active);
      expect(second.transitionHistory.single.source, outlineEngineSource);
      expect(second.transitionHistory.single.reason, nextBeatReason);
      expect(outlinePosition(result.outline)!.scene.activeBeatId, second.id);

      final change = result.outline.changeHistory.last;
      expect(change.source, 'llm');
      expect(change.reason, 'It is done.');
      expect(
        result.outline.changeHistory,
        hasLength(outline.changeHistory.length + 1),
      );
      expect(result.outline.version, outline.version);
      // The outline given is not changed in place.
      expect(beatTitled(outline, 'Beat 1.1.1').status, BeatStatus.active);
    });

    test('may skip or invalidate the beat', () {
      for (final status in [BeatStatus.skipped, BeatStatus.invalidated]) {
        final result = advance([finish(status)]);

        expect(result.finished!.status, status);
        expect(result.next!.beat.title, 'Beat 1.1.2');
      }
    });

    test('with no reason records a standing one', () {
      for (final reason in [null, '   ']) {
        final result = advance([finish('completed', reason: reason)]);

        expect(
          result.finished!.transitionHistory.last.reason,
          defaultBeatReason,
        );
      }
    });

    test('moves to the next scene when the scene\'s beats are finished', () {
      var current = outline;
      for (var count = 0; count < 3; count++) {
        final result = advance(
          [finish('completed')],
          of: current,
          offered: outlinePosition(current)!.beat.id,
        );
        expect(result.changed, isTrue);
        current = result.outline;
      }

      final position = outlinePosition(current)!;
      expect(position.beat.title, 'Beat 1.2.1');
      expect(position.beat.status, BeatStatus.active);
      expect(position.scene.activeBeatId, position.beat.id);
      final firstScene = current.scenes.singleWhere(
        (scene) =>
            scene.id != position.scene.id &&
            scene.beatIds.contains(beatTitled(current, 'Beat 1.1.1').id),
      );
      expect(firstScene.activeBeatId, isNull);
    });

    test('finishing the last beat leaves the outline with nowhere to go', () {
      var current = outline;
      OutlineAdvance? last;
      for (var count = 0; count < outline.beats.length; count++) {
        last = advance(
          [finish('completed')],
          of: current,
          offered: outlinePosition(current)!.beat.id,
        );
        current = last.outline;
      }

      expect(last!.changed, isTrue);
      expect(last.next, isNull);
      expect(outlinePosition(current), isNull);
      expect(
        {for (final beat in current.beats) beat.status},
        {BeatStatus.completed},
      );
      expect({for (final scene in current.scenes) scene.activeBeatId}, {null});
      // Every version of the outline along the way was a valid one.
      expect(OutlineDraft.validate(current.json).json, current.json);
    });

    test(
      'an outline saved with more than 3 acts still loads and plays (#410)',
      () {
        // A request for 4 acts is refused now; `raw` builds the kind of
        // outline saved before the limit was lowered.
        final draft = const DeterministicOutlineProvider().build(
          OutlineRequest.raw({
            'mode': 'guided',
            'brief': 'Reach the harbour.',
            'campaign_id': 'c',
            'act_count': 4,
            'scenes_per_act': 1,
            'beats_per_scene': 1,
            'constraints': <String>[],
          }),
        );
        final saved = OutlineDraft.validate(draft.json);
        expect(saved.json, draft.json);
        expect(saved.acts, hasLength(4));

        var current = startOutline(
          saved,
          source: 'review',
          reason: 'Approved.',
        );
        String? lastActive;
        for (var count = 0; count < current.beats.length; count++) {
          final beat = outlinePosition(current)!.beat;
          lastActive = beat.title;
          current = advanceOutline(
            current,
            turn([finish('completed')]),
            offeredBeatId: beat.id,
          ).outline;
        }

        expect(lastActive, 'Beat 4.1.1');
        expect(outlinePosition(current), isNull);
        expect(
          {for (final beat in current.beats) beat.status},
          {BeatStatus.completed},
        );
        expect(OutlineDraft.validate(current.json).json, current.json);
      },
    );
  });

  group('a beat proposal is rejected', () {
    void expectRejected(OutlineAdvance result, {OutlineDraft? from}) {
      expect(result.changed, isFalse);
      expect(result.appliedId, isNull);
      expect(result.finished, isNull);
      expect(result.rejected, hasLength(1));
      expect(result.rejected.single.problem, isNotEmpty);
      expect(result.outline.json, (from ?? outline).json);
    }

    test('when its status is not one a turn may set', () {
      for (final status in ['active', 'planned', 'replaced', 'done', '']) {
        expectRejected(advance([finish(status)]));
      }
    });

    test('when its updates are not just a status', () {
      for (final updates in <Map<String, dynamic>>[
        {},
        {'status': 7},
        {'status': null},
        {'status': 'completed', 'beat_id': 'x'},
        {'state': 'completed'},
      ]) {
        expectRejected(
          advance([
            {'type': 'beat_transition', 'updates': updates, 'reason': 'Done.'},
          ]),
        );
      }
    });

    test('when the turn was not asked for one', () {
      final result = advanceOutline(
        outline,
        turn([finish('completed')]),
        offeredBeatId: null,
      );

      expectRejected(result);
    });

    test('when another beat became active during the turn', () {
      final moved = advance([finish('completed')]).outline;

      expectRejected(
        advance([finish('completed')], of: moved, offered: activeId),
        from: moved,
      );
    });

    test('when no beat is active', () {
      final planned = const DeterministicOutlineProvider().build(
        OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'Reach the harbour.',
          'campaign_id': 'c',
          'act_count': 1,
        }),
      );
      final first = outlinePosition(planned)!.beat.id;

      expectRejected(
        advance([finish('completed')], of: planned, offered: first),
        from: planned,
      );
    });

    test('when the outline it would leave is not a valid one', () {
      // As a damaged row might hold it: the last scene lists a beat twice.
      final last = outline.scenes.last;
      final damaged = outline.copyWith({
        'scenes': [
          for (final scene in outline.scenes)
            scene.id == last.id
                ? {
                    ...scene.json,
                    'beat_ids': [...scene.beatIds, scene.beatIds.first],
                  }
                : scene.json,
        ],
      });

      expectRejected(
        advance([finish('completed')], of: damaged),
        from: damaged,
      );
    });

    test('when it is the second of a turn', () {
      final result = advance([finish('completed'), finish('skipped')]);

      expect(result.changed, isTrue);
      expect(result.finished!.status, BeatStatus.completed);
      expect(result.next!.beat.title, 'Beat 1.1.2');
      expect(result.rejected.single.proposal.payload, {'status': 'skipped'});
    });

    test('and a later valid one is still applied', () {
      final result = advance([finish('replaced'), finish('completed')]);

      expect(result.changed, isTrue);
      expect(result.rejected.single.proposal.payload, {'status': 'replaced'});
    });
  });

  test('other proposals are not the outline\'s business', () {
    final result = advance([
      {
        'type': 'npc_state',
        'updates': {
          'goals': ['Wait'],
        },
      },
    ]);

    expect(result.changed, isFalse);
    expect(result.rejected, isEmpty);
    expect(result.outline.json, outline.json);
  });

  group('the prompt', () {
    final user = Character.validate({
      'id': 'u',
      'name': 'Ari',
      'role': 'user',
      'description': 'A scout.',
    });
    final npc = Character.validate({
      'id': 'n',
      'name': 'Bo',
      'role': 'npc',
      'description': 'A guard.',
    });
    final campaign = Campaign.validate({
      'id': 'c',
      'title': 'Ash Coast',
      'user_character_id': 'u',
      'primary_npc_id': 'n',
    });

    String system({Beat? beat, bool beatProgress = false}) =>
        loadCampaignContext(
          campaign: campaign,
          user: user,
          npc: npc,
          sx5Instructions: 'SX-5.',
          scene: beat == null ? null : outlinePosition(outline)!.scene,
          beat: beat,
          beatProgress: beatProgress,
        ).turnPrompt('open the gate').messages.first.content;

    test('asks for beat proposals when a beat is active', () {
      final beat = outlinePosition(outline)!.beat;
      final text = system(beat: beat, beatProgress: true);

      expect(text, contains(engineInstructions));
      expect(text, contains(beatProgressContract));
      expect(text, contains('"type": "beat_transition"'));
      for (final status in proposableBeatStatuses) {
        expect(text, contains('"$status"'));
      }
      expect(beatProgressContract, isNot(contains('replaced')));
    });

    test('does not ask without an active beat, or unless asked to', () {
      final active = outlinePosition(outline)!.beat;
      final planned = beatTitled(outline, 'Beat 1.1.2');

      expect(system(beatProgress: true), isNot(contains('beat_transition')));
      expect(
        system(beat: planned, beatProgress: true),
        isNot(contains('beat_transition')),
      );
      expect(system(beat: active), isNot(contains('beat_transition')));
    });
  });
}
