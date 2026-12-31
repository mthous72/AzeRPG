// When a relationship's arc is finished (#1156): the play screen offers a
// new chapter or play with no arc. A new chapter is planned from
// where the two stand now. There is no ending to choose (#1457).

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/arc_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'level_up_test.dart' show withStatus;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _id = 'c';

void main() {
  late MemoryDatabase db;
  late OutlineService outlines;
  late ArcService arcs;

  /// A relationship campaign with an approved two-act outline, its every
  /// beat finished when [finished].
  Future<void> seed({bool finished = true}) async {
    db = MemoryDatabase();
    await saveCampaignRows(
      db,
      _id,
      campaign: {campaignTypeKey: CampaignType.relationship},
    );
    outlines = OutlineService(database: db, mode: ProviderMode.offline);
    arcs = ArcService(db, outlines);
    final draft = await outlines.generate(_id, {
      'mode': 'guided',
      'brief': 'Two strangers at a harbour.',
      'act_count': 2,
    });
    final approved = await outlines.review(
      _id,
      draft.version,
      accept: true,
      reason: 'Good.',
    );
    if (finished) await _finish(db, approved);
  }

  Future<OutlineDraft> approved() async =>
      (await EngineStateStore(db).approvedOutline(_id))!;

  test('nothing is offered until the last beat is finished', () async {
    await seed(finished: false);

    expect(await arcs.offered(_id), isFalse);

    await _finish(db, await approved());

    expect(await arcs.offered(_id), isTrue);
  });

  test('keeping on playing is chosen once', () async {
    await seed();

    await arcs.playOn(_id);

    expect(await arcs.offered(_id), isFalse);
  });

  test(
    'a new chapter starts straight away, never at a first meeting',
    () async {
      await seed();

      await arcs.newChapter(_id);

      final next = await approved();
      expect(next.version, 2);
      expect(outlinePosition(next), isNotNull);
      expect([
        for (final act in next.acts) act.title,
      ], isNot(contains('Meeting')));
      expect(next.brief, startsWith(ArcService.chapterBrief));
      expect(await arcs.offered(_id), isFalse);
    },
  );

  test('a model is told a new chapter is not a first meeting', () {
    final campaign = Campaign.validate({
      'id': _id,
      'title': 'Ash Coast',
      'primary_npc_id': 'npc',
      'user_character_id': 'user',
    });
    String system({required bool chapter}) =>
        outlineSystemPrompt(campaign, relationship: true, chapter: chapter);

    expect(system(chapter: true), contains(relationshipChapterInstructions));
    expect(
      system(chapter: false),
      isNot(contains(relationshipChapterInstructions)),
    );
  });

  test('a campaign that chose an ending before #1457 opens as an ordinary '
      'one', () async {
    await seed();
    final version = (await approved()).version;
    final row = (await db.get('campaigns', _id))!;
    await db.put('campaigns', _id, {
      ...row,
      arcEndKey: {'version': version, 'choice': 'ending', 'after': 0},
    });

    expect(await arcs.offered(_id), isFalse);
  });

  testWidgets('a finished arc puts the choice on the play screen', (
    tester,
  ) async {
    await tester.runAsync(seed);
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: storybookTheme(),
        home: ConversationPage(
          campaignId: _id,
          cache: SecureStorageCacheStore(MemoryStorage()),
          streamClient: HangingProvider.gated().client,
          arcs: arcs,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('arc-new-chapter')), findsOneWidget);
    expect(find.byKey(const Key('arc-play-on')), findsOneWidget);
    expect(find.byKey(const Key('arc-end')), findsNothing);

    await tester.tap(find.byKey(const Key('arc-play-on')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('arc-end-note')), findsNothing);
    expect(await tester.runAsync(() => arcs.offered(_id)), isFalse);
  });
}

/// Marks every beat of [outline] finished.
Future<void> _finish(LocalDatabaseApi db, OutlineDraft outline) =>
    db.applyChanges(
      LocalChanges(
        rows: [
          EngineStateStore.outlineRow(
            withStatus(outline, {
              for (var i = 0; i < outline.acts.length; i++) i,
            }, BeatStatus.completed),
          ),
        ],
      ),
    );
