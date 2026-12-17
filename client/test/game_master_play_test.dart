// The play screen of a game master story (#782): the player directs, or
// presses Continue with the box empty; a direction is a note set apart from
// the story; Undo and Regenerate work for both; a player campaign's screen
// is unchanged.
import 'dart:async';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/portable/story_exporter.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

/// Saves each turn it plays, replying with the attempt's number.
class _Provider extends FakeTurnProvider {
  _Provider(List<TurnRecord> turns) : super(turns: [...turns]) {
    undoable = true;
  }

  /// The input of each turn played, in order.
  final inputs = <String>[];

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    inputs.add(playerInput);
    final narration = 'Reply ${inputs.length}.';
    turns = [
      ...turns,
      TurnRecord(id: turnId!, playerInput: playerInput, narration: narration),
    ];
    yield TurnEvent.narration(narration);
  }
}

const _opening = TurnRecord(id: 't0', playerInput: '', narration: 'A quay.');
const _directed = TurnRecord(
  id: 't1',
  playerInput: 'Brann sails at dawn.',
  narration: 'He sails.',
);
const _continued = TurnRecord(
  id: 't2',
  playerInput: gameMasterContinueDirection,
  narration: 'The tide turns.',
);

final _undo = find.byKey(const Key('undo-turn'));
final _regenerate = find.byKey(const Key('regenerate-turn'));
final _continue = find.byKey(const Key('continue-story'));

Future<void> _pump(
  WidgetTester tester,
  FakeTurnProvider provider, {
  bool gameMaster = true,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: ConversationPage(
        campaignId: 'c',
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: provider.client,
        advancedFeatures: false,
        gameMaster: gameMaster,
      ),
    ),
  );
  await _settle(tester);
}

Future<void> _settle(WidgetTester tester) async {
  for (var round = 0; round < 3; round++) {
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await waitFor(tester, pageIdle, reason: 'the page to be idle');
  }
  await tester.pumpAndSettle();
}

String _field(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  group('the composer', () {
    testWidgets('invites a direction, or nothing, with a Continue button', (
      tester,
    ) async {
      await _pump(tester, _Provider([_opening]));
      expect(
        find.text('Direct the story, or leave empty to continue'),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsOneWidget);
      expect(find.byTooltip('Send'), findsNothing);
      expect(tester.widget<ButtonStyleButton>(_continue).onPressed, isNotNull);
    });

    testWidgets('an empty Continue plays a turn and the story goes on', (
      tester,
    ) async {
      final provider = _Provider([_opening]);
      await _pump(tester, provider);

      await tester.tap(_continue);
      await _settle(tester);

      expect(provider.inputs, [gameMasterContinueDirection]);
      expect(find.text('Reply 1.'), findsOneWidget);
      // An empty turn shows no note, and not its stored line.
      expect(find.textContaining('Direction'), findsNothing);
      expect(find.text(gameMasterContinueDirection), findsNothing);
    });

    testWidgets('a typed direction is followed and shown as a note', (
      tester,
    ) async {
      final provider = _Provider([_opening]);
      await _pump(tester, provider);

      await tester.enterText(find.byType(TextField), 'A bell rings.');
      await tester.tap(_continue);
      await _settle(tester);

      expect(provider.inputs, ['A bell rings.']);
      expect(_field(tester), isEmpty);
      expect(find.text('Direction: A bell rings.'), findsOneWidget);
      // The story text is the reply alone.
      expect(find.text('Reply 1.'), findsOneWidget);
      expect(find.text('A bell rings.'), findsNothing);
    });

    testWidgets('a saved direction shows as a note, an empty turn as none', (
      tester,
    ) async {
      await _pump(tester, _Provider([_opening, _directed, _continued]));
      expect(find.text('Direction: Brann sails at dawn.'), findsOneWidget);
      expect(find.text('He sails.'), findsOneWidget);
      expect(find.text('The tide turns.'), findsOneWidget);
      expect(find.textContaining(gameMasterContinueDirection), findsNothing);
    });
  });

  group('Undo and Regenerate', () {
    testWidgets('Undo of a directed turn puts the direction back', (
      tester,
    ) async {
      final provider = _Provider([_opening, _directed]);
      await _pump(tester, provider);

      await tester.tap(_undo);
      await tester.pumpAndSettle();
      expect(
        find.textContaining('your direction goes back in the box'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('confirm-undo')));
      await _settle(tester);

      expect(provider.undos, 1);
      expect(_field(tester), 'Brann sails at dawn.');
    });

    testWidgets('Undo of an empty turn leaves the box empty', (tester) async {
      final provider = _Provider([_opening, _continued]);
      await _pump(tester, provider);

      await tester.tap(_undo);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-undo')));
      await _settle(tester);

      expect(provider.undos, 1);
      expect(_field(tester), isEmpty);
    });

    testWidgets('Regenerate plays the same direction again', (tester) async {
      final provider = _Provider([_opening, _directed]);
      await _pump(tester, provider);

      await tester.tap(_regenerate);
      await _settle(tester);

      expect(provider.inputs, ['Brann sails at dawn.']);
      expect(find.text('Direction: Brann sails at dawn.'), findsOneWidget);
    });

    testWidgets('Regenerate of an empty turn continues again', (tester) async {
      final provider = _Provider([_opening, _continued]);
      await _pump(tester, provider);

      await tester.tap(_regenerate);
      await _settle(tester);

      expect(provider.inputs, [gameMasterContinueDirection]);
      expect(find.textContaining('Direction'), findsNothing);
    });
  });

  group('no player character', () {
    testWidgets('the empty screen does not ask what you do', (tester) async {
      await _pump(tester, _Provider([]));
      expect(find.text('What do you do?'), findsNothing);
      expect(find.text('Direct the story, or press Continue.'), findsOneWidget);
    });

    test('the story text export labels directions, not a player', () {
      final markdown = storyMarkdown(
        title: 'The Quay',
        player: '',
        exported: DateTime.utc(2026, 12, 16),
        gameMaster: true,
        turns: [_opening, _directed, _continued],
      );
      expect(markdown, contains('*Direction: Brann sails at dawn.*'));
      expect(markdown, contains('He sails.'));
      expect(markdown, contains('The tide turns.'));
      expect(markdown, isNot(contains('Player')));
      expect(markdown, isNot(contains(gameMasterContinueDirection)));
    });
  });

  group('a new directed story', () {
    test(
      'shows the hidden layer by default, and is found as directed',
      () async {
        final db = MemoryDatabase();
        for (final id in ['a', 'b']) {
          await db.put('characters', id, {
            'id': id,
            'name': 'Npc $id',
            'role': 'npc',
            'description': 'x',
          });
        }
        final store = LocalCampaignStore(
          campaigns: LocalCampaignRepository(db),
          characters: LocalCharacterRepository(db),
          snapshots: LocalSnapshotRepository(db),
          settings: LocalSettingsRepository(db),
          database: db,
        );
        final story = await store.createGameMasterStory(
          title: 'T',
          premise: '',
          primaryNpcId: 'a',
          additionalNpcIds: ['b'],
        );

        expect(await DirectorModeStore(db).isOn(story.id), isTrue);
        expect(await PlayStyleService(db).isGameMaster(story.id), isTrue);
        expect(await PlayStyleService(db).isGameMaster('missing'), isFalse);
      },
    );
  });

  group('a player campaign', () {
    testWidgets('keeps its composer and its screen', (tester) async {
      await _pump(tester, _Provider([_opening]), gameMaster: false);
      expect(find.text('Describe an action or dialogue'), findsOneWidget);
      expect(find.byTooltip('Send'), findsOneWidget);
      expect(_continue, findsNothing);
    });

    testWidgets('does not send an empty action', (tester) async {
      final provider = _Provider([_opening]);
      await _pump(tester, provider, gameMaster: false);
      await tester.tap(find.byTooltip('Send'));
      await _settle(tester);
      expect(provider.inputs, isEmpty);
    });

    testWidgets('shows its action as the player\'s own words', (tester) async {
      await _pump(
        tester,
        _Provider([
          _opening,
          const TurnRecord(
            id: 'p1',
            playerInput: 'Look around',
            narration: 'A hall.',
          ),
        ]),
        gameMaster: false,
      );
      expect(find.text('Look around'), findsOneWidget);
      expect(find.textContaining('Direction'), findsNothing);
    });
  });
}
