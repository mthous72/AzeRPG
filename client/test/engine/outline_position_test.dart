// Where a campaign is in its outline, and starting an outline (#233).
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

OutlineDraft draft({int acts = 2}) =>
    const DeterministicOutlineProvider().build(
      OutlineRequest.validate({
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'campaign_id': 'c',
        'act_count': acts,
      }),
    );

/// [outline] with the status of each beat named in [statuses] changed.
OutlineDraft withStatuses(OutlineDraft outline, Map<String, String> statuses) =>
    outline.copyWith({
      'beats': [
        for (final beat in outline.beats)
          {
            ...beat.json,
            if (statuses[beat.id] case final status?) 'status': status,
          },
      ],
    });

void main() {
  group('story order', () {
    test('acts, then their scenes, then their beats', () {
      final outline = draft();
      final order = outlineStoryOrder(outline);

      expect(order, hasLength(outline.beats.length));
      expect([for (final position in order) position.beat.title].take(4), [
        'Beat 1.1.1',
        'Beat 1.1.2',
        'Beat 1.1.3',
        'Beat 1.2.1',
      ]);
      expect(order.last.act.title, 'Act 2');
      for (final position in order) {
        expect(position.act.sceneIds, contains(position.scene.id));
        expect(position.scene.beatIds, contains(position.beat.id));
      }
    });

    test('follows the acts\' own order, not the order beats are stored in', () {
      final outline = draft();
      final reversed = outline.copyWith({
        'beats': [for (final beat in outline.beats.reversed) beat.json],
        'scenes': [for (final scene in outline.scenes.reversed) scene.json],
      });

      expect(
        [for (final p in outlineStoryOrder(reversed)) p.beat.id],
        [for (final p in outlineStoryOrder(outline)) p.beat.id],
      );
    });
  });

  group('position', () {
    test('no outline has no position', () {
      expect(outlinePosition(null), isNull);
    });

    test('an outline not yet started is at its first beat', () {
      final outline = draft();
      final position = outlinePosition(outline)!;

      expect(position.beat.title, 'Beat 1.1.1');
      expect(position.scene.title, 'Act 1, Scene 1');
      expect(position.act.title, 'Act 1');
    });

    test('the active beat is the position, even after a planned one', () {
      final outline = draft();
      final chosen = outlineStoryOrder(outline)[4];
      final position = outlinePosition(
        withStatuses(outline, {chosen.beat.id: BeatStatus.active}),
      )!;

      expect(position.beat.id, chosen.beat.id);
      expect(position.scene.id, chosen.scene.id);
      expect(position.act.id, chosen.act.id);
    });

    test('finished beats are passed over', () {
      final outline = draft();
      final order = outlineStoryOrder(outline);
      final position = outlinePosition(
        withStatuses(outline, {
          order[0].beat.id: BeatStatus.completed,
          order[1].beat.id: BeatStatus.skipped,
          order[2].beat.id: BeatStatus.invalidated,
        }),
      )!;

      expect(position.beat.id, order[3].beat.id);
      expect(position.scene.title, 'Act 1, Scene 2');
    });

    test('an outline with every beat finished has no position', () {
      final outline = draft();
      final finished = withStatuses(outline, {
        for (final beat in outline.beats) beat.id: BeatStatus.completed,
      });

      expect(outlinePosition(finished), isNull);
    });
  });

  group('starting an outline', () {
    test('the first planned beat becomes active, and the move is recorded', () {
      final outline = draft().copyWith({'version': 3, 'previous_version': 2});

      final started = startOutline(
        outline,
        source: 'review',
        reason: 'Looks good.',
      );

      final position = outlinePosition(started)!;
      expect(position.beat.title, 'Beat 1.1.1');
      expect(position.beat.status, BeatStatus.active);
      final move = position.beat.transitionHistory.single;
      expect(move.fromStatus, BeatStatus.planned);
      expect(move.toStatus, BeatStatus.active);
      expect(move.source, 'review');
      expect(move.reason, 'Looks good.');
      expect(move.outlineVersion, 3);
      expect(position.scene.activeBeatId, position.beat.id);
      expect(
        [
          for (final beat in started.beats)
            if (beat.status == BeatStatus.active) beat.id,
        ],
        [position.beat.id],
      );
      expect(OutlineDraft.validate(started.json).json, started.json);
    });

    test('the outline given is not changed', () {
      final outline = draft();
      final before = OutlineDraft.validate(outline.json).json;

      startOutline(outline, source: 'review', reason: 'Looks good.');

      expect(outline.json, before);
    });

    test('an outline that is already started stays as it is', () {
      final started = startOutline(
        draft(),
        source: 'review',
        reason: 'Looks good.',
      );

      final again = startOutline(started, source: 'review', reason: 'Again.');

      expect(again.json, started.json);
    });

    test('it starts at the first beat still planned', () {
      final outline = draft();
      final order = outlineStoryOrder(outline);
      final partly = withStatuses(outline, {
        order.first.beat.id: BeatStatus.completed,
      });

      final started = startOutline(
        partly,
        source: 'review',
        reason: 'Looks good.',
      );

      expect(outlinePosition(started)!.beat.id, order[1].beat.id);
      expect(outlinePosition(started)!.beat.status, BeatStatus.active);
    });

    test('the scene that holds the beat names it as active', () {
      final outline = draft();
      final order = outlineStoryOrder(outline);
      final partly = withStatuses(outline, {
        for (final position in order.take(3))
          position.beat.id: BeatStatus.completed,
      });

      final started = startOutline(
        partly,
        source: 'review',
        reason: 'Looks good.',
      );

      final position = outlinePosition(started)!;
      expect(position.scene.title, 'Act 1, Scene 2');
      expect(position.scene.activeBeatId, position.beat.id);
    });

    test('an outline with nothing left to play stays as it is', () {
      final outline = draft(acts: 1);
      final finished = withStatuses(outline, {
        for (final beat in outline.beats) beat.id: BeatStatus.completed,
      });

      expect(
        startOutline(finished, source: 'review', reason: 'Looks good.').json,
        finished.json,
      );
    });

    test('a blank source or reason is refused', () {
      expect(
        () => startOutline(draft(), source: ' ', reason: 'Looks good.'),
        throwsA(isA<InvalidInputError>()),
      );
      expect(
        () => startOutline(draft(), source: 'review', reason: ''),
        throwsA(isA<InvalidInputError>()),
      );
    });
  });
}
