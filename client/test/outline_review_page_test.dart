// The outline review screen (#210): generating, reading, editing and
// approving a campaign's outline, from the local database.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/outline_review_page.dart';
import 'package:azerpg_client/screens/resume_campaign_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:azerpg_client/screens/widgets/director_mode.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_row_menu.dart';

import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/settle.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour.',
  'act_count': 1,
  'scenes_per_act': 1,
  'beats_per_scene': 2,
};

/// A campaign store that lists one campaign.
class _ListedStore extends FakeCampaignStore {
  _ListedStore(this.id);

  final String id;

  @override
  Future<List<CampaignSummary>> listCampaigns() async => [
    CampaignSummary(id: id, title: 'Ash Coast'),
  ];
}

/// An outline service whose loads can be held back or made to fail.
class _GatedOutlines extends OutlineService {
  _GatedOutlines(LocalDatabaseApi database)
    : super(database: database, mode: ProviderMode.offline);

  Completer<void>? gate;
  Object? failure;

  @override
  Future<CampaignOutlines> load(String campaignId) async {
    await gate?.future;
    if (failure case final failure?) throw failure;
    return super.load(campaignId);
  }
}

void main() {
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

  group('service', () {
    test('load gives the newest outline and the version in play', () async {
      var loaded = await service.load(campaignId);
      expect(loaded.latest, isNull);
      expect(loaded.approvedVersion, isNull);

      await service.generate(campaignId, parameters);
      loaded = await service.load(campaignId);
      expect(loaded.latest!.version, 1);
      expect(loaded.approvedVersion, isNull);

      await service.review(campaignId, 1, accept: true, reason: 'Good.');
      await service.generate(campaignId, parameters);
      loaded = await service.load(campaignId);
      expect(loaded.latest!.version, 2);
      expect(loaded.latest!.reviewStatus, OutlineReviewStatus.draft);
      expect(loaded.approvedVersion, 1);
    });

    test('load reports a stored outline that cannot be read', () async {
      await database.put(EngineTables.outlines, '$campaignId:1', {
        'id': '$campaignId:1',
        'campaign_id': campaignId,
        'version': 1,
        'outline': {'campaign_id': campaignId, 'acts': 'none'},
      });

      await expectLater(
        service.load(campaignId),
        failsWith(OutlineException.campaignInvalid),
      );
    });

    test(
      'editing a beat changes its title and summary, and records it',
      () async {
        final draft = await service.generate(campaignId, parameters);
        final beat = draft.beats.first;

        final edited = await service.editBeat(
          campaignId,
          1,
          beat.id,
          title: '  The offer  ',
          playerSummary: ' Edrin offers a way in. ',
        );

        final changed = edited.beats.first;
        expect(changed.id, beat.id);
        expect(changed.title, 'The offer');
        expect(changed.playerSummary, 'Edrin offers a way in.');
        expect(changed.objective, beat.objective);
        expect(changed.directorNotes, beat.directorNotes);
        expect(changed.status, beat.status);
        expect(edited.beats.last.json, draft.beats.last.json);
        expect(edited.version, 1);
        expect(edited.reviewStatus, OutlineReviewStatus.draft);
        expect(edited.changeHistory.last.source, 'user');
        expect(
          edited.changeHistory.last.reason,
          OutlineService.beatEditedReason,
        );
        expect((await state.outlines(campaignId)).single.json, edited.json);
      },
    );

    test('an edit keeps an approved outline approved and in place', () async {
      await service.generate(campaignId, parameters);
      final accepted = await service.review(
        campaignId,
        1,
        accept: true,
        reason: 'Good.',
      );

      final edited = await service.editBeat(
        campaignId,
        1,
        accepted.beats.first.id,
        title: 'The offer',
        playerSummary: '',
      );

      expect(edited.reviewStatus, OutlineReviewStatus.accepted);
      expect(edited.beats.first.status, BeatStatus.active);
      expect(edited.beats.first.transitionHistory, hasLength(1));
    });

    test('a title the engine refuses saves nothing', () async {
      final draft = await service.generate(campaignId, parameters);

      for (final title in ['   ', 'T' * 201]) {
        await expectLater(
          service.editBeat(
            campaignId,
            1,
            draft.beats.first.id,
            title: title,
            playerSummary: 'x',
          ),
          failsWith(OutlineException.requestInvalid),
        );
      }
      expect((await state.outlines(campaignId)).single.json, draft.json);
    });

    test('an outline or beat that is gone is reported', () async {
      final draft = await service.generate(campaignId, parameters);

      await expectLater(
        service.editBeat(
          campaignId,
          2,
          draft.beats.first.id,
          title: 'x',
          playerSummary: '',
        ),
        failsWith(OutlineException.outlineNotFound),
      );
      await expectLater(
        service.editBeat(
          campaignId,
          1,
          'no-such-beat',
          title: 'x',
          playerSummary: '',
        ),
        failsWith(OutlineException.outlineNotFound),
      );
    });
  });

  group('screen', () {
    Future<void> open(WidgetTester tester, {OutlineService? outlines}) async {
      // Tall enough that the whole outline and its buttons are built.
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: OutlineReviewPage(
            campaignId: campaignId,
            outlines: outlines ?? service,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> generate(
      WidgetTester tester, {
      String brief = 'Reach the harbour.',
    }) async {
      await tester.enterText(find.byKey(const Key('outline-brief')), brief);
      await tester.tap(find.text('Generate outline'));
      await tester.pumpAndSettle();
    }

    String text(WidgetTester tester, String key) =>
        tester.widget<Text>(find.byKey(Key(key))).data!;

    testWidgets('a campaign with no outline is offered the form', (
      tester,
    ) async {
      await open(tester);

      expect(
        text(tester, 'outline-form-intro'),
        contains('This campaign has no outline yet.'),
      );
      expect(
        text(tester, 'outline-mode-note'),
        contains('Offline mode makes a template outline'),
      );
      expect(find.text('Cancel'), findsNothing);
      expect(find.byKey(const Key('outline-status')), findsNothing);
    });

    testWidgets('the brief is required', (tester) async {
      await open(tester);

      await tester.tap(find.text('Generate outline'));
      await tester.pumpAndSettle();

      expect(
        find.text('Describe the campaign you want in the brief.'),
        findsOneWidget,
      );
      expect(await state.outlines(campaignId), isEmpty);
    });

    testWidgets('generating shows the draft, without director notes', (
      tester,
    ) async {
      await open(tester);

      await generate(tester);

      expect(
        text(tester, 'outline-status'),
        'Version 1: draft, not yet approved',
      );
      expect(
        text(tester, 'outline-play-note'),
        'Until you approve an outline, none guides play.',
      );
      expect(find.text('Brief: Reach the harbour.'), findsOneWidget);
      expect(find.text('Act 1'), findsOneWidget);
      expect(find.text('Act 1, Scene 2'), findsOneWidget);
      expect(
        find.text('Objective: Advance the campaign brief.'),
        findsNWidgets(2),
      );
      expect(find.text('Beat 1.1.1'), findsOneWidget);
      expect(
        find.textContaining('A consequential moment unfolds.'),
        findsNWidgets(6),
      );
      expect(
        find.textContaining('Keep the primary NPC reactive.'),
        findsNothing,
      );
      expect(find.textContaining('Adjust pacing'), findsNothing);
      expect(find.textContaining('Advance the next scene.'), findsNothing);
      final stored = (await state.outlines(campaignId)).single;
      expect(stored.brief, 'Reach the harbour.');
      expect(stored.mode, OutlineMode.guided);
    });

    testWidgets('the mode and sizes chosen are what is generated', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(find.text('Surprise me'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Adds twists'), findsOneWidget);
      await tester.tap(find.byKey(const Key('outline-acts')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2').last);
      await tester.pumpAndSettle();

      await generate(tester);

      final stored = (await state.outlines(campaignId)).single;
      expect(stored.mode, OutlineMode.surpriseMe);
      expect(stored.acts, hasLength(2));
      expect(find.text('Act 2'), findsOneWidget);
    });

    int actsChosen(WidgetTester tester) => tester
        .widget<DropdownButton<int>>(find.byKey(const Key('outline-acts')))
        .value!;

    testWidgets('the acts offered are 1 to 3 (#410)', (tester) async {
      await open(tester);

      final acts = tester.widget<DropdownButton<int>>(
        find.byKey(const Key('outline-acts')),
      );
      expect([for (final item in acts.items!) item.value], [1, 2, 3]);
    });

    testWidgets('picking 3 acts generates 3 (#410)', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('outline-acts')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3').last);
      await tester.pumpAndSettle();
      expect(actsChosen(tester), 3);

      await generate(tester);

      expect((await state.outlines(campaignId)).single.acts, hasLength(3));
      expect(find.text('Act 3'), findsOneWidget);
    });

    testWidgets(
      'an outline saved with more than 3 acts still shows, approves and '
      'regenerates with 3 (#410)',
      (tester) async {
        // A request for 4 acts is refused now; `raw` builds the kind of
        // outline saved before the limit was lowered.
        await state.saveOutline(
          const DeterministicOutlineProvider().build(
            OutlineRequest.raw({
              'mode': 'guided',
              'brief': 'Reach the harbour.',
              'campaign_id': campaignId,
              'act_count': 4,
              'scenes_per_act': 1,
              'beats_per_scene': 2,
              'constraints': <String>[],
            }),
          ),
        );
        expect((await service.load(campaignId)).latest!.acts, hasLength(4));
        await open(tester);

        for (var act = 1; act <= 4; act++) {
          expect(find.text('Act $act'), findsOneWidget);
        }

        await tester.tap(find.text('Approve'));
        await tester.pumpAndSettle();

        expect(text(tester, 'outline-status'), 'Version 1: approved');
        expect((await state.approvedOutline(campaignId))!.acts, hasLength(4));

        await tester.tap(find.text('Regenerate'));
        await tester.pumpAndSettle();

        expect(actsChosen(tester), maxOutlineActs);
      },
    );

    testWidgets('approving starts the outline', (tester) async {
      await service.generate(campaignId, parameters);
      await open(tester);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      expect(text(tester, 'outline-status'), 'Version 1: approved');
      expect(
        text(tester, 'outline-play-note'),
        'The campaign is played by this outline.',
      );
      expect(find.textContaining('Current beat'), findsOneWidget);
      expect(find.text('Approve'), findsNothing);
      expect(
        find.text('Outline approved. Play starts at "Beat 1.1.1".'),
        findsOneWidget,
      );
      final approved = (await state.approvedOutline(campaignId))!;
      expect(
        approved.changeHistory.last.reason,
        OutlineReviewPage.approvedReason,
      );
      expect(outlinePosition(approved)!.beat.status, BeatStatus.active);
    });

    testWidgets('a beat\'s title and summary can be edited', (tester) async {
      await service.generate(campaignId, parameters);
      await open(tester);

      await tester.tap(find.byTooltip('Edit Beat 1.1.1'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('beat-title')), '');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Give the beat a title.'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('beat-title')), 'The offer');
      await tester.enterText(
        find.byKey(const Key('beat-summary')),
        'Edrin offers a way in.',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('The offer'), findsOneWidget);
      expect(find.text('Beat 1.1.1'), findsNothing);
      expect(find.textContaining('Edrin offers a way in.'), findsOneWidget);
      final beat = (await state.outlines(campaignId)).single.beats.first;
      expect(beat.title, 'The offer');
      expect(beat.playerSummary, 'Edrin offers a way in.');
    });

    testWidgets('cancelling an edit changes nothing', (tester) async {
      final draft = await service.generate(campaignId, parameters);
      await open(tester);

      await tester.tap(find.byTooltip('Edit Beat 1.1.1'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('beat-title')), 'Changed');
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(find.text('Beat 1.1.1'), findsOneWidget);
      expect((await state.outlines(campaignId)).single.json, draft.json);
    });

    group('a scene\'s place (#352)', () {
      Location stored(String name, {bool visible = true}) => Location.validate({
        'name': name,
        'source': LocationSource.player,
        'visibility': visible ? 'player' : 'director',
      });

      /// The one-scene outline with its scene at [place], or none.
      Future<Scene> seed({Location? place, String? locationId}) async {
        final draft = await service.generate(campaignId, parameters);
        // The template place generating made is not needed here.
        database.tables[EngineTables.locations]?.clear();
        if (place != null) await state.saveLocation(campaignId, place);
        final scene = draft.scenes.single;
        await state.saveOutline(
          OutlineDraft.validate({
            ...draft.json,
            'scenes': [
              {...scene.json, 'location_id': locationId ?? place?.id},
            ],
          }),
        );
        return scene;
      }

      String placeLine(WidgetTester tester, Scene scene) {
        final row = find.byKey(Key('scene-place-${scene.id}'));
        return [
          for (final text in tester.widgetList<Text>(
            find.descendant(of: row, matching: find.byType(Text)),
          ))
            text.data!,
        ].join();
      }

      Future<void> pick(WidgetTester tester, Scene scene, String choice) async {
        await tester.tap(find.byKey(Key('scene-place-edit-${scene.id}')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('scene-place-choice-$choice')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('scene-place-save')));
        await tester.pumpAndSettle();
      }

      testWidgets('a known place is named', (tester) async {
        final scene = await seed(place: stored('Saltmarsh'));
        await open(tester);

        expect(placeLine(tester, scene), 'Place: Saltmarsh');
        expect(
          find.byTooltip('Change place of ${scene.title}'),
          findsOneWidget,
        );
      });

      testWidgets('a hidden place is named only in director mode', (
        tester,
      ) async {
        final scene = await seed(place: stored('Vault', visible: false));
        await open(tester);

        expect(placeLine(tester, scene), 'Place: not found yet');
        expect(find.textContaining('Vault'), findsNothing);

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();

        expect(placeLine(tester, scene), '${DirectorOnly.label}: Place: Vault');
      });

      testWidgets('no place, or one no longer stored, is none', (tester) async {
        final scene = await seed(locationId: 'gone');
        await open(tester);

        expect(placeLine(tester, scene), 'Place: none');
      });

      testWidgets('another known place can be chosen, then no place', (
        tester,
      ) async {
        final mill = stored('The Mill');
        final scene = await seed(place: stored('Saltmarsh'));
        await state.saveLocation(campaignId, mill);
        await open(tester);

        await pick(tester, scene, mill.id);

        expect(placeLine(tester, scene), 'Place: The Mill');
        var saved = (await state.outlines(campaignId)).single;
        expect(saved.scenes.single.locationId, mill.id);
        expect(saved.version, 1);
        expect(
          saved.changeHistory.last.reason,
          OutlineService.scenePlaceChangedReason,
        );

        await pick(tester, scene, 'none');

        expect(placeLine(tester, scene), 'Place: none');
        saved = (await state.outlines(campaignId)).single;
        expect(saved.scenes.single.locationId, isNull);
      });

      testWidgets('cancelling the picker changes nothing', (tester) async {
        final mill = stored('The Mill');
        final scene = await seed(place: stored('Saltmarsh'));
        await state.saveLocation(campaignId, mill);
        final before = (await state.outlines(campaignId)).single.json;
        await open(tester);

        await tester.tap(find.byKey(Key('scene-place-edit-${scene.id}')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('scene-place-choice-${mill.id}')));
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(placeLine(tester, scene), 'Place: Saltmarsh');
        expect((await state.outlines(campaignId)).single.json, before);
      });

      testWidgets('hidden places are offered only in director mode', (
        tester,
      ) async {
        final vault = stored('Vault', visible: false);
        final known = stored('Saltmarsh');
        final scene = await seed(place: known);
        await state.saveLocation(campaignId, vault);
        await open(tester);

        await tester.tap(find.byKey(Key('scene-place-edit-${scene.id}')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('scene-place-choice-none')),
          findsOneWidget,
        );
        expect(
          find.byKey(Key('scene-place-choice-${known.id}')),
          findsOneWidget,
        );
        expect(find.byKey(Key('scene-place-choice-${vault.id}')), findsNothing);
        expect(find.textContaining('Vault'), findsNothing);
        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        await pick(tester, scene, vault.id);

        expect(placeLine(tester, scene), '${DirectorOnly.label}: Place: Vault');
        expect(
          (await state.outlines(campaignId)).single.scenes.single.locationId,
          vault.id,
        );
      });

      testWidgets('an offline outline shows a place for every scene', (
        tester,
      ) async {
        await open(tester);

        await generate(tester);

        final outline = (await state.outlines(campaignId)).single;
        expect(outline.scenes, hasLength(2));
        for (final scene in outline.scenes) {
          expect(scene.locationId, isNotNull);
          expect(placeLine(tester, scene), 'Place: not found yet');
        }
      });
    });

    testWidgets('regenerating makes the next version and keeps the old one', (
      tester,
    ) async {
      await service.generate(campaignId, parameters);
      await service.review(campaignId, 1, accept: true, reason: 'Good.');
      await open(tester);

      await tester.tap(find.text('Regenerate'));
      await tester.pumpAndSettle();

      expect(
        text(tester, 'outline-form-intro'),
        contains('Version 1 is kept.'),
      );
      final brief = tester
          .widget<TextField>(find.byKey(const Key('outline-brief')))
          .controller!
          .text;
      expect(brief, 'Reach the harbour.');
      // The sizes are those of the outline being replaced.
      expect(
        tester
            .widget<DropdownButton<int>>(find.byKey(const Key('outline-beats')))
            .value,
        2,
      );

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(text(tester, 'outline-status'), 'Version 1: approved');

      await tester.tap(find.text('Regenerate'));
      await tester.pumpAndSettle();
      await generate(tester, brief: 'Find the ship.');

      expect(
        text(tester, 'outline-status'),
        'Version 2: draft, not yet approved',
      );
      expect(
        text(tester, 'outline-play-note'),
        'The campaign is being played by version 1.',
      );
      expect(
        [for (final o in await state.outlines(campaignId)) o.version],
        [1, 2],
      );
      expect((await state.approvedOutline(campaignId))!.version, 1);
    });

    testWidgets('approving over an outline in play asks first', (tester) async {
      await service.generate(campaignId, parameters);
      await service.review(campaignId, 1, accept: true, reason: 'Good.');
      await service.generate(campaignId, parameters);
      await open(tester);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(find.text('Replace the outline in play?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await state.approvedOutline(campaignId))!.version, 1);

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Approve').last);
      await tester.pumpAndSettle();

      expect(text(tester, 'outline-status'), 'Version 2: approved');
      expect((await state.approvedOutline(campaignId))!.version, 2);
    });

    testWidgets('an outline that is gone reloads what is there', (
      tester,
    ) async {
      await service.generate(campaignId, parameters);
      await open(tester);
      // As a snapshot restore would remove it.
      database.tables[EngineTables.outlines]!.clear();

      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();

      expect(find.text('This outline is no longer available.'), findsOneWidget);
      expect(find.byKey(const Key('outline-form-intro')), findsOneWidget);
    });

    testWidgets('an outline that cannot be read offers a retry', (
      tester,
    ) async {
      await database.put(EngineTables.outlines, '$campaignId:1', {
        'id': '$campaignId:1',
        'campaign_id': campaignId,
        'version': 1,
        'outline': {'campaign_id': campaignId, 'acts': 'none'},
      });
      await open(tester);

      expect(
        find.text("This campaign's saved data could not be read."),
        findsOneWidget,
      );

      database.tables[EngineTables.outlines]!.clear();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('outline-form-intro')), findsOneWidget);
    });

    testWidgets('direct mode: a bad reply is shown and nothing is saved', (
      tester,
    ) async {
      var calls = 0;
      final direct = OutlineService(
        database: database,
        mode: ProviderMode.direct,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((_, body) async {
            await body.drain<void>();
            calls++;
            final reply = calls == 1
                ? 'Sorry, no.'
                : jsonEncode({
                    'acts': [
                      {
                        'title': 'The Storm Road',
                        'scenes': [
                          {
                            'title': 'The Harbour Gate',
                            'director_notes': 'The guard is bribed.',
                            'beats': [
                              {
                                'title': 'The offer',
                                'objective': 'Decide whether to trust Edrin.',
                                'player_summary': 'Edrin offers a way in.',
                                'director_notes': 'Edrin lies.',
                              },
                            ],
                          },
                        ],
                      },
                    ],
                  });
            return sseResponse([openRouterDelta(reply), openRouterDone]);
          }),
        ),
      );
      await tester.runAsync(() async {});
      await open(tester, outlines: direct);
      expect(
        text(tester, 'outline-mode-note'),
        contains('A model writes the outline'),
      );
      expect(
        text(tester, 'outline-mode-note'),
        contains('with your OpenRouter key'),
      );
      for (final key in ['outline-scenes', 'outline-beats']) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.text('1').last);
        await tester.pumpAndSettle();
      }

      await tester.runAsync(() async {
        await tester.enterText(
          find.byKey(const Key('outline-brief')),
          'Reach the harbour.',
        );
        await tester.tap(find.text('Generate outline'));
      });
      await waitForFinder(tester, find.textContaining('could not be used'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(
          'could not be used. Try again, or try another model.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('outline-brief')), findsOneWidget);
      expect(await state.outlines(campaignId), isEmpty);

      await tester.runAsync(() async {
        await tester.tap(find.text('Generate outline'));
      });
      await waitForFinder(tester, find.text('The Harbour Gate'));
      await tester.pumpAndSettle();

      expect(
        text(tester, 'outline-status'),
        'Version 1: draft, not yet approved',
      );
      expect(find.text('The Harbour Gate'), findsOneWidget);
      expect(find.textContaining('Edrin offers a way in.'), findsOneWidget);
      expect(find.textContaining('Edrin lies.'), findsNothing);
      expect(find.textContaining('The guard is bribed.'), findsNothing);
    });

    testWidgets('direct mode: the note names the outline\'s provider (#541)', (
      tester,
    ) async {
      final direct = OutlineService(
        database: database,
        mode: ProviderMode.direct,
        models: SingleClientModels(
          InferenceClient(
            provider: const InferenceProvider(
              id: 'groq',
              name: 'Groq',
              baseUrl: 'https://api.groq.com/openai/v1',
            ),
            readKey: () async => 'gsk-test',
            httpClient: MockClient((_) async => throw StateError('not sent')),
          ),
        ),
      );
      await tester.runAsync(() async {});
      await open(tester, outlines: direct);

      final note = text(tester, 'outline-mode-note');
      expect(note, contains('one act at a time with your Groq key.'));
      expect(note, isNot(contains('OpenRouter')));
    });

    testWidgets('direct mode: a provider that cannot be resolved is "your '
        'provider" (#541)', (tester) async {
      final direct = OutlineService(
        database: database,
        mode: ProviderMode.direct,
        models: _UnresolvedModels(),
      );
      await tester.runAsync(() async {});
      await open(tester, outlines: direct);

      expect(
        text(tester, 'outline-mode-note'),
        contains("one act at a time with your provider's key."),
      );
    });

    testWidgets('direct mode: the act being written is shown (#412)', (
      tester,
    ) async {
      String actReply(int act) => jsonEncode({
        'acts': [
          {
            'title': 'Act $act',
            'scenes': [
              {
                'title': 'Scene $act',
                'beats': [
                  {
                    'title': 'Beat $act',
                    'objective': 'Decide whether to trust Edrin.',
                  },
                ],
              },
            ],
          },
        ],
      });
      final gate = Completer<void>();
      var calls = 0;
      final direct = OutlineService(
        database: database,
        mode: ProviderMode.direct,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((_, body) async {
            await body.drain<void>();
            calls++;
            final act = calls;
            if (act == 2) await gate.future;
            return sseResponse([
              openRouterDelta(actReply(act)),
              openRouterDone,
            ]);
          }),
        ),
      );
      await tester.runAsync(() async {});
      await open(tester, outlines: direct);
      expect(text(tester, 'outline-mode-note'), contains('one act at a time'));
      for (final (key, value) in [
        ('outline-scenes', '1'),
        ('outline-beats', '1'),
        ('outline-acts', '2'),
      ]) {
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.text(value).last);
        await tester.pumpAndSettle();
      }

      await tester.runAsync(() async {
        await tester.enterText(
          find.byKey(const Key('outline-brief')),
          'Reach the harbour.',
        );
        await tester.tap(find.text('Generate outline'));
      });
      await waitFor(tester, () => calls == 2, reason: 'act 2 to be requested');
      await waitForFinder(tester, find.text('Writing act 2 of 2…'));

      expect(calls, 2);
      expect(find.text('Writing act 2 of 2…'), findsOneWidget);
      expect(await state.outlines(campaignId), isEmpty);

      await tester.runAsync(() async {
        gate.complete();
      });
      await waitForFinder(
        tester,
        find.text('Outline version 1 is ready to review.'),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Outline version 1 is ready to review.'),
        findsOneWidget,
      );
      expect(find.text('Writing act 2 of 2…'), findsNothing);
      expect(
        text(tester, 'outline-status'),
        'Version 1: draft, not yet approved',
      );
      expect(find.text('Scene 1'), findsOneWidget);
      expect(find.text('Scene 2'), findsOneWidget);
      expect(await state.outlines(campaignId), hasLength(1));
    });
  });

  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');

    Finder on(Key page, Finder finder) =>
        find.descendant(of: find.byKey(page), matching: finder);

    Finder inBook(Finder finder) =>
        find.descendant(of: find.byType(OpenBook), matching: finder);

    Future<void> open(
      WidgetTester tester, {
      required Size size,
      OutlineService? outlines,
      ThemeData? theme,
      bool settle = true,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: OutlineReviewPage(
            campaignId: campaignId,
            outlines: outlines ?? service,
          ),
        ),
      );
      if (settle) await tester.pumpAndSettle();
    }

    void useLargeText(WidgetTester tester) {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    testWidgets('a wide window splits the form across the spread', (
      tester,
    ) async {
      await open(tester, size: const Size(1280, 900));

      expect(on(page0, find.byKey(const Key('outline-brief'))), findsOneWidget);
      expect(on(page0, find.byKey(const Key('outline-mode'))), findsOneWidget);
      expect(on(page1, find.byKey(const Key('outline-acts'))), findsOneWidget);
      expect(
        on(page1, find.byKey(const Key('outline-mode-note'))),
        findsOneWidget,
      );
      expect(on(page1, find.text('Generate outline')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Campaign outline'), findsOneWidget);
      expect(inBook(find.text('Campaign outline')), findsOneWidget);
    });

    testWidgets('a wide window continues the acts onto the right page', (
      tester,
    ) async {
      await service.generate(campaignId, {
        ...parameters,
        'act_count': 3,
        'scenes_per_act': 2,
      });
      await open(tester, size: const Size(1280, 2400));

      expect(
        on(page0, find.byKey(const Key('outline-status'))),
        findsOneWidget,
      );
      expect(on(page0, find.byKey(const Key('director-mode'))), findsOneWidget);
      for (final (act, page) in [(1, page0), (2, page0), (3, page1)]) {
        expect(
          on(page, find.text('Act $act')),
          findsOneWidget,
          reason: 'Act $act',
        );
        for (final scene in [1, 2]) {
          expect(
            on(page, find.text('Act $act, Scene $scene')),
            findsOneWidget,
            reason: 'Act $act, Scene $scene',
          );
        }
      }
      expect(on(page1, find.text('Approve')), findsOneWidget);
      expect(on(page1, find.text('Regenerate')), findsOneWidget);
    });

    testWidgets('scenes are set in under their act, as in a contents page', (
      tester,
    ) async {
      await service.generate(campaignId, parameters);
      await open(tester, size: const Size(1280, 2400));

      final act = tester.getTopLeft(find.text('Act 1'));
      final scene = tester.getTopLeft(find.text('Act 1, Scene 1'));
      expect(scene.dx - act.dx, StorybookSpacing.page);
      expect(scene.dy, greaterThan(act.dy));
    });

    testWidgets('shows a spinner in the book while loading', (tester) async {
      final outlines = _GatedOutlines(database)..gate = Completer<void>();
      await open(
        tester,
        size: const Size(1280, 900),
        outlines: outlines,
        settle: false,
      );
      await tester.pump();

      expect(inBook(find.text('Campaign outline')), findsOneWidget);
      expect(inBook(find.byType(CircularProgressIndicator)), findsOneWidget);

      outlines.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byKey(const Key('outline-form-intro')), findsOneWidget);
    });

    testWidgets('a failed load offers a retry in the book', (tester) async {
      final outlines = _GatedOutlines(database)
        ..failure = const OutlineException(
          'The outline is unreadable.',
          code: OutlineException.campaignInvalid,
        );
      await open(tester, size: const Size(1280, 900), outlines: outlines);

      expect(inBook(find.text('The outline is unreadable.')), findsOneWidget);
      expect(inBook(find.text('Try again')), findsOneWidget);

      outlines.failure = null;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('outline-form-intro')), findsOneWidget);
    });

    testWidgets('a phone at large text shows the form on one page', (
      tester,
    ) async {
      useLargeText(tester);
      await open(tester, size: const Size(412, 915), theme: storybookTheme());

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final scrollable = on(page0, find.byType(Scrollable)).first;
      final generate = find.text('Generate outline');
      await tester.scrollUntilVisible(
        generate,
        200,
        maxScrolls: 200,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(generate, findsOneWidget);
      expect(tester.takeException(), isNull);

      final beats = find.byKey(const Key('outline-beats'));
      await tester.scrollUntilVisible(
        beats,
        -100,
        maxScrolls: 200,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(beats);
      await tester.pumpAndSettle();
      await tester.tap(find.text('5').last);
      await tester.pumpAndSettle();
      expect(tester.widget<DropdownButton<int>>(beats).value, 5);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a phone at large text shows the outline on one page', (
      tester,
    ) async {
      await service.generate(campaignId, {
        ...parameters,
        'act_count': 2,
        'scenes_per_act': 2,
      });
      await service.directorMode.set(campaignId, on: true);
      useLargeText(tester);
      await open(tester, size: const Size(412, 915), theme: storybookTheme());

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      final scrollable = on(page0, find.byType(Scrollable)).first;
      final regenerate = find.text('Regenerate');
      await tester.scrollUntilVisible(
        regenerate,
        200,
        maxScrolls: 400,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(regenerate, findsOneWidget);
      expect(tester.takeException(), isNull);

      const last = 'Beat 2.2.2';
      final edit = find.byTooltip('Edit $last');
      await tester.scrollUntilVisible(
        edit,
        -100,
        maxScrolls: 400,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('beat-title')), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('More for $last'));
      await tester.pumpAndSettle();
      expect(find.byType(PopupMenuItem<String>), findsWidgets);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final notes = find.byType(DirectorOnly, skipOffstage: false);
      expect(notes, findsWidgets);
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: notes,
          matching: find.byType(Text, skipOffstage: false),
          skipOffstage: false,
        ),
      )) {
        expect(text.style?.color, storybookColors.tertiary, reason: text.data);
      }
    });
  });

  group('from the campaign list', () {
    Future<void> openList(
      WidgetTester tester, {
      OutlineService? outlines,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ResumeCampaignPage(
            campaignStore: _ListedStore(campaignId),
            play: PlayServices(
              streamClient: RecoveryProvider(offline: true).client,
              cache: SecureStorageCacheStore(MemoryStorage()),
              outlines: outlines,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('each campaign opens its outline', (tester) async {
      await service.generate(campaignId, parameters);
      await openList(tester, outlines: service);

      await tapRowAction(tester, 'Ash Coast', 'Outline');
      await tester.pumpAndSettle();

      expect(find.text('Campaign outline'), findsOneWidget);
      expect(find.byKey(const Key('outline-status')), findsOneWidget);
    });

    testWidgets('without an outline service there is no way in', (
      tester,
    ) async {
      await openList(tester);

      expect(await rowOffers(tester, 'Ash Coast', 'Outline'), isFalse);
      expect(await rowOffers(tester, 'Ash Coast', 'Restore snapshot'), isTrue);
    });
  });

  group('from the play screen', () {
    Future<void> openPlay(
      WidgetTester tester, {
      OutlineService? outlines,
    }) async {
      await tester.binding.setSurfaceSize(const Size(900, 2400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final client = TurnStreamClient.withProvider(
        OfflineTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Offline recap'),
        ),
        mode: ProviderMode.offline,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: ConversationPage(
            campaignId: campaignId,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: client,
            outlines: outlines,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('approving an outline shows its scene on return', (
      tester,
    ) async {
      await openPlay(tester, outlines: service);
      expect(find.byKey(const Key('current-scene')), findsNothing);

      // The outline is a tab of the Story page that Recap opens (#955).
      expect(find.byTooltip('Campaign outline'), findsNothing);
      await tester.tap(find.byTooltip('Recap'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('story-tab-outline')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('outline-brief')),
        'Reach the harbour.',
      );
      await tester.tap(find.text('Generate outline'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('close-recap')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(find.byKey(const Key('current-scene'))).data,
        'Scene: Act 1, Scene 1\nObjective: Create a meaningful decision.',
      );
    });

    testWidgets('without an outline service there is no way in', (
      tester,
    ) async {
      await openPlay(tester);

      expect(find.byTooltip('Campaign outline'), findsNothing);
    });
  });
}

/// Models whose provider cannot be resolved, as for a custom provider that
/// is no longer on the device.
class _UnresolvedModels implements TaskModels {
  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      throw const InferenceException(
        'This campaign uses a custom provider '
        'that is not on this device.',
        code: InferenceException.unknownProvider,
      );

  @override
  Future<TaskModel> forDefaults(ModelTask task) => forCampaign('', task);

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;
}
