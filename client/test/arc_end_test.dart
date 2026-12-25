// When a relationship's arc is finished (#1156): the play screen offers a
// new chapter, play with no arc, or an ending. A new chapter is planned from
// where the two stand now, the ending is told by the next turn, and open
// play sends no beat instructions.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/arc_service.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'level_up_test.dart' show withStatus;
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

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

    expect(await arcs.stage(_id), isNull);

    await _finish(db, await approved());

    expect(await arcs.stage(_id), ArcStage.offered);
  });

  test('keeping on playing is chosen once', () async {
    await seed();

    await arcs.playOn(_id);

    expect(await arcs.stage(_id), isNull);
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
      expect(await arcs.stage(_id), isNull);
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

  test('the turn after "End the story" tells the ending, and only that one, '
      'with no beat instructions', () async {
    await seed();
    final systems = <String>[];
    final provider = DirectTurnProvider(
      store: LocalTurnStore(db, recapLabel: 'Recap'),
      sx5: Sx5Loader(sourceUrl: ''),
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(
            await utf8.decoder.bind(body).join(),
          ) as Map<String, dynamic>;
          systems.add(messageText((sent['messages'] as List).first));
          return sseResponse([
            openRouterDelta(
              jsonEncode({'narration': 'The tide turns.', 'proposals': []}),
            ),
            openRouterDone,
          ]);
        }),
      ),
    );
    Future<void> turn(String id) => provider
        .stream(TurnTrace(id), campaignId: _id, playerInput: 'talk', turnId: id)
        .drain<void>();
    const ending = 'is complete, and this turn ends it';

    await turn('one');
    await arcs.end(_id);
    expect(await arcs.stage(_id), ArcStage.endingNext);
    await turn('two');
    expect(await arcs.stage(_id), ArcStage.ended);
    await turn('three');

    expect(systems, hasLength(3));
    expect(systems[0], isNot(contains(ending)));
    expect(systems[1], contains(ending));
    expect(systems[2], isNot(contains(ending)));
    for (final system in systems) {
      expect(system, isNot(contains(beatProgressContract)));
    }
    expect(await arcs.stage(_id), isNull);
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
    expect(find.byKey(const Key('arc-end')), findsOneWidget);

    await tester.tap(find.byKey(const Key('arc-play-on')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('arc-end-note')), findsNothing);
    expect(await tester.runAsync(() => arcs.stage(_id)), isNull);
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
