// Splitting, replacing and moving the beats of an outline (#235): the
// engine's operations, the service that saves each as a new version, and
// the review screen's menu.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/outline_review_page.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
  'scenes_per_act': 2,
  'beats_per_scene': 3,
};

OutlineDraft draft() => const DeterministicOutlineProvider().build(
  OutlineRequest.validate({...parameters, 'campaign_id': campaignId}),
);

/// An outline with play started: its first beat is active.
OutlineDraft started() =>
    startOutline(draft(), source: 'review', reason: 'Approved.');

Beat titled(OutlineDraft outline, String title) =>
    outline.beats.singleWhere((beat) => beat.title == title);

/// The titles of the beats of the scene that holds the beat [title].
List<String> sceneTitles(OutlineDraft outline, String title) {
  final id = titled(outline, title).id;
  final scene = outline.scenes.singleWhere((s) => s.beatIds.contains(id));
  final beats = {for (final beat in outline.beats) beat.id: beat.title};
  return [for (final beatId in scene.beatIds) beats[beatId]!];
}

void main() {
  group('engine', () {
    test('what may be done depends on the beat and its neighbours', () {
      final outline = started();
      BeatEdits edits(String title) =>
          beatEdits(outline, titled(outline, title).id);

      // Active: it can be split or replaced, and keeps its place.
      expect(edits('Beat 1.1.1').split, isTrue);
      expect(edits('Beat 1.1.1').replace, isTrue);
      expect(edits('Beat 1.1.1').moveEarlier, isFalse);
      expect(edits('Beat 1.1.1').moveLater, isFalse);
      // Planned, after the active beat: it cannot pass it.
      expect(edits('Beat 1.1.2').moveEarlier, isFalse);
      expect(edits('Beat 1.1.2').moveLater, isTrue);
      // Planned, last in its scene: beats do not move between scenes.
      expect(edits('Beat 1.1.3').moveEarlier, isTrue);
      expect(edits('Beat 1.1.3').moveLater, isFalse);

      final none = beatEdits(outline, 'no-such-beat');
      expect([
        none.split,
        none.replace,
        none.moveEarlier,
        none.moveLater,
      ], everyElement(isFalse));
    });

    test('nothing may be done to a finished beat', () {
      final first = started();
      final outline = advanceOutline(
        first,
        Turn.validate({
          'campaign_id': campaignId,
          'player_input': 'go',
          'narration': 'Done.',
          'proposed_updates': [
            {
              'type': 'beat_transition',
              'updates': {'status': 'completed'},
            },
          ],
        }),
        offeredBeatId: outlinePosition(first)!.beat.id,
      ).outline;
      final id = titled(outline, 'Beat 1.1.1').id;

      final edits = beatEdits(outline, id);
      expect([
        edits.split,
        edits.replace,
        edits.moveEarlier,
        edits.moveLater,
      ], everyElement(isFalse));
      expect(
        () => splitOutlineBeat(
          outline,
          id,
          title: 'x',
          objective: 'y',
          version: 2,
          source: 'user',
          reason: 'r',
        ),
        throwsA(isA<ConflictError>()),
      );
      expect(
        () => replaceOutlineBeat(
          outline,
          id,
          title: 'x',
          objective: 'y',
          version: 2,
          source: 'user',
          reason: 'r',
        ),
        throwsA(isA<ConflictError>()),
      );
      expect(
        () => moveOutlineBeat(
          outline,
          id,
          earlier: false,
          version: 2,
          source: 'user',
          reason: 'r',
        ),
        throwsA(isA<ConflictError>()),
      );
    });

    test('a split adds a planned beat after the beat, as a new version', () {
      final outline = started();
      final beat = titled(outline, 'Beat 1.1.1');

      final split = splitOutlineBeat(
        outline,
        beat.id,
        title: 'The toll',
        objective: 'Pay or refuse.',
        playerSummary: 'A toll is asked.',
        version: 2,
        source: 'user',
        reason: 'Too much for one beat.',
      );

      expect(split.version, 2);
      expect(split.previousVersion, 1);
      expect(split.reviewStatus, outline.reviewStatus);
      expect(sceneTitles(split, 'Beat 1.1.1'), [
        'Beat 1.1.1',
        'The toll',
        'Beat 1.1.2',
        'Beat 1.1.3',
      ]);
      expect(titled(split, 'Beat 1.1.1').json, beat.json);
      final added = titled(split, 'The toll');
      expect(added.status, BeatStatus.planned);
      expect(added.objective, 'Pay or refuse.');
      expect(added.playerSummary, 'A toll is asked.');
      expect(added.parentBeatId, beat.id);
      expect(added.directorNotes, isEmpty);
      final change = split.changeHistory.last;
      expect(change.source, 'user');
      expect(change.reason, 'Too much for one beat.');
      expect(change.version, 2);
      // Play is where it was, and the next beat is the new one.
      expect(outlinePosition(split)!.beat.id, beat.id);
      // The outline given is not changed.
      expect(outline.version, 1);
      expect(outline.beats, hasLength(6));
    });

    test('replacing a planned beat keeps the old one as history', () {
      final outline = started();
      final beat = titled(outline, 'Beat 1.1.2');

      final replaced = replaceOutlineBeat(
        outline,
        beat.id,
        title: 'The storm',
        objective: 'Find shelter.',
        version: 2,
        source: 'user',
        reason: 'The weather turned.',
      );

      expect(sceneTitles(replaced, 'The storm'), [
        'Beat 1.1.1',
        'Beat 1.1.2',
        'The storm',
        'Beat 1.1.3',
      ]);
      final old = titled(replaced, 'Beat 1.1.2');
      final added = titled(replaced, 'The storm');
      expect(old.status, BeatStatus.replaced);
      final transition = old.transitionHistory.last;
      expect(transition.toStatus, BeatStatus.replaced);
      expect(transition.source, 'user');
      expect(transition.reason, 'The weather turned.');
      expect(transition.json['related_beat_id'], added.id);
      expect(transition.json['outline_version'], 2);
      expect(added.status, BeatStatus.planned);
      expect(added.parentBeatId, old.id);
      expect(outlinePosition(replaced)!.beat.title, 'Beat 1.1.1');
      expect(replaced.changeHistory.last.reason, 'The weather turned.');
    });

    test('replacing the active beat makes the new beat the active one', () {
      final outline = started();
      final beat = outlinePosition(outline)!.beat;

      final replaced = replaceOutlineBeat(
        outline,
        beat.id,
        title: 'The storm',
        objective: 'Find shelter.',
        version: 2,
        source: 'user',
        reason: 'The weather turned.',
      );

      final position = outlinePosition(replaced)!;
      expect(position.beat.title, 'The storm');
      expect(position.beat.status, BeatStatus.active);
      expect(position.scene.activeBeatId, position.beat.id);
      expect(
        position.beat.transitionHistory.single.json['related_beat_id'],
        beat.id,
      );
      expect(titled(replaced, 'Beat 1.1.1').status, BeatStatus.replaced);
      expect(
        [
          for (final other in replaced.beats)
            if (other.status == BeatStatus.active) other.title,
        ],
        ['The storm'],
      );
    });

    test('a move swaps two planned beats within their scene', () {
      final outline = started();
      final beat = titled(outline, 'Beat 1.1.2');

      final later = moveOutlineBeat(
        outline,
        beat.id,
        earlier: false,
        version: 2,
        source: 'user',
        reason: 'Better order.',
      );

      expect(sceneTitles(later, 'Beat 1.1.2'), [
        'Beat 1.1.1',
        'Beat 1.1.3',
        'Beat 1.1.2',
      ]);
      expect(later.version, 2);
      expect(later.changeHistory.last.reason, 'Better order.');
      expect(
        [for (final b in later.beats) b.json],
        [for (final b in outline.beats) b.json],
      );
      expect(
        [for (final position in outlineStoryOrder(later)) position.beat.title]
            .take(3),
        ['Beat 1.1.1', 'Beat 1.1.3', 'Beat 1.1.2'],
      );

      final back = moveOutlineBeat(
        later,
        beat.id,
        earlier: true,
        version: 3,
        source: 'user',
        reason: 'Back again.',
      );
      expect(sceneTitles(back, 'Beat 1.1.2'), [
        'Beat 1.1.1',
        'Beat 1.1.2',
        'Beat 1.1.3',
      ]);
    });

    test('a move the beat may not make is refused', () {
      final outline = started();
      void refused(String title, {required bool earlier}) => expect(
        () => moveOutlineBeat(
          outline,
          titled(outline, title).id,
          earlier: earlier,
          version: 2,
          source: 'user',
          reason: 'r',
        ),
        throwsA(isA<ConflictError>()),
        reason: '$title, earlier: $earlier',
      );

      refused('Beat 1.1.1', earlier: false);
      refused('Beat 1.1.2', earlier: true);
      refused('Beat 1.1.3', earlier: false);
      refused('Beat 1.2.1', earlier: true);
    });

    test('bad text, a missing beat or a stale version is refused', () {
      final outline = started();
      final id = titled(outline, 'Beat 1.1.2').id;

      for (final (title, objective) in [
        ('', 'y'),
        ('x', ''),
        ('x' * 201, 'y'),
      ]) {
        expect(
          () => splitOutlineBeat(
            outline,
            id,
            title: title,
            objective: objective,
            version: 2,
            source: 'user',
            reason: 'r',
          ),
          throwsA(isA<EngineValueError>()),
        );
      }
      expect(
        () => replaceOutlineBeat(
          outline,
          id,
          title: 'x',
          objective: 'y',
          version: 2,
          source: 'user',
          reason: '  ',
        ),
        throwsA(isA<EngineValueError>()),
      );
      expect(
        () => splitOutlineBeat(
          outline,
          'no-such-beat',
          title: 'x',
          objective: 'y',
          version: 2,
          source: 'user',
          reason: 'r',
        ),
        throwsA(isA<ConflictError>()),
      );
      expect(
        () => moveOutlineBeat(
          outline,
          id,
          earlier: false,
          version: 1,
          source: 'user',
          reason: 'r',
        ),
        throwsA(isA<ConflictError>()),
      );
    });
  });

  group('service and screen', () {
    late MemoryDatabase database;
    late EngineStateStore state;
    late OutlineService service;

    setUp(() async {
      database = MemoryDatabase();
      state = EngineStateStore(database);
      service = OutlineService(database: database, mode: ProviderMode.offline);
      await saveCampaignRows(database, campaignId);
    });

    Matcher failsWith(String code) => throwsA(
      isA<OutlineException>().having((error) => error.code, 'code', code),
    );

    String idOf(OutlineDraft outline, String title) =>
        titled(outline, title).id;

    test('a change to a draft is saved as the next version, a draft', () async {
      final first = await service.generate(campaignId, parameters);

      final split = await service.splitBeat(
        campaignId,
        1,
        idOf(first, 'Beat 1.1.1'),
        title: '  The toll ',
        objective: ' Pay or refuse. ',
      );

      expect(split.version, 2);
      expect(split.reviewStatus, OutlineReviewStatus.draft);
      expect(titled(split, 'The toll').objective, 'Pay or refuse.');
      expect(split.changeHistory.last.source, 'user');
      expect(split.changeHistory.last.reason, OutlineService.beatSplitReason);
      final stored = await state.outlines(campaignId);
      expect([for (final outline in stored) outline.version], [1, 2]);
      expect(stored.first.json, first.json);
      expect(stored.last.json, split.json);
      expect(await state.approvedOutline(campaignId), isNull);
    });

    test('a change to the outline in play is the outline in play', () async {
      await service.generate(campaignId, parameters);
      final approved = await service.review(
        campaignId,
        1,
        accept: true,
        reason: 'Good.',
      );

      final replaced = await service.replaceBeat(
        campaignId,
        1,
        idOf(approved, 'Beat 1.1.1'),
        title: 'The storm',
        objective: 'Find shelter.',
      );

      expect(replaced.version, 2);
      expect(replaced.reviewStatus, OutlineReviewStatus.accepted);
      final inPlay = (await state.approvedOutline(campaignId))!;
      expect(inPlay.version, 2);
      expect(outlinePosition(inPlay)!.beat.title, 'The storm');
      expect((await service.load(campaignId)).approvedVersion, 2);
      expect(
        replaced.changeHistory.last.reason,
        OutlineService.beatReplacedReason,
      );

      final moved = await service.moveBeat(
        campaignId,
        2,
        idOf(replaced, 'Beat 1.1.2'),
        earlier: false,
      );
      expect(moved.version, 3);
      expect(sceneTitles(moved, 'Beat 1.1.2'), [
        'Beat 1.1.1',
        'The storm',
        'Beat 1.1.3',
        'Beat 1.1.2',
      ]);
      expect(moved.changeHistory.last.reason, OutlineService.beatMovedReason);
    });

    test('a change to an older version is numbered after the newest', () async {
      final first = await service.generate(campaignId, parameters);
      await service.generate(campaignId, parameters);

      final split = await service.splitBeat(
        campaignId,
        1,
        idOf(first, 'Beat 1.1.1'),
        title: 'The toll',
        objective: 'Pay or refuse.',
      );

      expect(split.version, 3);
      expect(split.previousVersion, 2);
      expect(await state.outlines(campaignId), hasLength(3));
    });

    test('what cannot be done is refused and nothing is saved', () async {
      final first = await service.generate(campaignId, parameters);
      final approved = await service.review(
        campaignId,
        1,
        accept: true,
        reason: 'Good.',
      );
      final active = idOf(approved, 'Beat 1.1.1');

      await expectLater(
        service.moveBeat(campaignId, 1, active, earlier: false),
        failsWith(OutlineException.editRefused),
      );
      await expectLater(
        service.splitBeat(campaignId, 1, active, title: ' ', objective: 'y'),
        failsWith(OutlineException.requestInvalid),
      );
      await expectLater(
        service.replaceBeat(campaignId, 1, active, title: 'x', objective: '  '),
        failsWith(OutlineException.requestInvalid),
      );
      await expectLater(
        service.splitBeat(
          campaignId,
          1,
          'no-such-beat',
          title: 'x',
          objective: 'y',
        ),
        failsWith(OutlineException.outlineNotFound),
      );
      await expectLater(
        service.splitBeat(
          campaignId,
          7,
          idOf(first, 'Beat 1.1.1'),
          title: 'x',
          objective: 'y',
        ),
        failsWith(OutlineException.outlineNotFound),
      );

      expect(await state.outlines(campaignId), hasLength(1));
    });

    Future<void> open(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: OutlineReviewPage(campaignId: campaignId, outlines: service),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, String beat, String action) async {
      await tester.tap(find.byTooltip('More for $beat'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action).last);
      await tester.pumpAndSettle();
    }

    String text(WidgetTester tester, String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;

    /// The beat titles on the screen, top to bottom.
    List<String> shown(WidgetTester tester) => [
      for (final tile in tester.widgetList<ListTile>(find.byType(ListTile)))
        (tile.title! as Text).data!,
    ];

    testWidgets('a beat can be split', (tester) async {
      await service.generate(campaignId, parameters);
      await open(tester);

      await choose(tester, 'Beat 1.1.1', 'Split');
      expect(text(tester, 'new-beat-note'), contains('"Beat 1.1.1" stays'));
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Give the beat a title.'), findsOneWidget);
      expect(find.text('Say what the beat is for.'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('new-beat-title')),
        'The toll',
      );
      await tester.enterText(
        find.byKey(const Key('new-beat-objective')),
        'Pay or refuse.',
      );
      await tester.enterText(
        find.byKey(const Key('new-beat-summary')),
        'A toll is asked.',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(shown(tester).take(3), ['Beat 1.1.1', 'The toll', 'Beat 1.1.2']);
      expect(find.textContaining('A toll is asked.'), findsOneWidget);
      expect(
        text(tester, 'outline-status'),
        'Version 2: draft, not yet approved',
      );
      expect(
        find.text('Beat split. Saved as version 2; version 1 is kept.'),
        findsOneWidget,
      );
      expect(await state.outlines(campaignId), hasLength(2));
    });

    testWidgets('cancelling changes nothing', (tester) async {
      await service.generate(campaignId, parameters);
      await open(tester);

      await choose(tester, 'Beat 1.1.1', 'Replace');
      await tester.enterText(
        find.byKey(const Key('new-beat-title')),
        'The storm',
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('The storm'), findsNothing);
      expect(await state.outlines(campaignId), hasLength(1));
    });

    testWidgets('replacing the current beat keeps the outline in play', (
      tester,
    ) async {
      await service.generate(campaignId, parameters);
      await service.review(campaignId, 1, accept: true, reason: 'Good.');
      await open(tester);

      await choose(tester, 'Beat 1.1.1', 'Replace');
      expect(text(tester, 'new-beat-note'), contains('is the current beat'));
      await tester.enterText(
        find.byKey(const Key('new-beat-title')),
        'The storm',
      );
      await tester.enterText(
        find.byKey(const Key('new-beat-objective')),
        'Find shelter.',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(text(tester, 'outline-status'), 'Version 2: approved');
      expect(
        text(tester, 'outline-play-note'),
        'The campaign is played by this outline.',
      );
      expect(shown(tester).take(2), ['Beat 1.1.1', 'The storm']);
      final old = find.byKey(
        Key(
          'beat-${titled((await state.approvedOutline(campaignId))!, 'Beat 1.1.1').id}',
        ),
      );
      expect(
        find.descendant(of: old, matching: find.textContaining('Replaced')),
        findsOneWidget,
      );
      expect(find.textContaining('Current beat'), findsOneWidget);
      // A replaced beat is history: it has no menu.
      expect(find.byTooltip('More for Beat 1.1.1'), findsNothing);
      expect(find.byTooltip('More for The storm'), findsOneWidget);
    });

    testWidgets('a planned beat can be moved, within what is allowed', (
      tester,
    ) async {
      await service.generate(campaignId, parameters);
      await open(tester);

      await tester.tap(find.byTooltip('More for Beat 1.1.1'));
      await tester.pumpAndSettle();
      expect(find.text('Move earlier'), findsNothing);
      expect(find.text('Move later'), findsOneWidget);
      await tester.tap(find.text('Move later'));
      await tester.pumpAndSettle();

      expect(shown(tester).take(3), ['Beat 1.1.2', 'Beat 1.1.1', 'Beat 1.1.3']);
      expect(
        find.text('Beat moved. Saved as version 2; version 1 is kept.'),
        findsOneWidget,
      );

      await choose(tester, 'Beat 1.1.1', 'Move earlier');
      expect(shown(tester).take(3), ['Beat 1.1.1', 'Beat 1.1.2', 'Beat 1.1.3']);
      expect(text(tester, 'outline-status'), startsWith('Version 3'));
    });

    testWidgets('an outline that is gone reloads what is there', (
      tester,
    ) async {
      await service.generate(campaignId, parameters);
      await open(tester);
      database.tables[EngineTables.outlines]!.clear();

      await choose(tester, 'Beat 1.1.1', 'Move later');

      expect(find.text('This outline is no longer available.'), findsOneWidget);
      expect(find.byKey(const Key('outline-form-intro')), findsOneWidget);
    });
  });
}
