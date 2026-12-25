// Narrative characters in a campaign (#287 with #286): the campaign's play
// style decides whether its characters are edited with game statistics,
// and their backgrounds and speech styles reach the model.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';
import 'support/message_text.dart';

const campaignId = 'c';
const userId = 'user-c';

Map<String, dynamic> withStory(
  Map<String, dynamic> row, {
  String background = '',
  String speechStyle = '',
}) => {
  ...row,
  'extensions': {
    'story': {
      if (background.isNotEmpty) 'background': background,
      if (speechStyle.isNotEmpty) 'speech_style': speechStyle,
    },
  },
};

void main() {
  group('story details', () {
    test('are read from the card and listed for the model', () {
      final ari = storyDetailsOf(
        withStory(
          {'name': 'Ari'},
          background: 'Raised on the docks.',
          speechStyle: 'Clipped.',
        ),
      );
      final edrin = storyDetailsOf(
        withStory({'name': 'Edrin'}, speechStyle: 'Formal.'),
      );

      expect(
        storyDetailsText([ari, null, edrin]),
        'Character details:\n'
        '- Ari: background: Raised on the docks.; speech style: Clipped.\n'
        '- Edrin: speech style: Formal.',
      );
    });

    test('a character with none, or a card that cannot be read, has none', () {
      expect(storyDetailsOf(null), isNull);
      expect(storyDetailsOf({'name': 'Ari'}), isNull);
      expect(storyDetailsOf({'name': 'Ari', 'extensions': 'x'}), isNull);
      expect(storyDetailsOf(withStory({'name': 'Ari'})), isNull);
      expect(storyDetailsText(const []), '');
    });

    test('a long detail is cut', () {
      final text = storyDetailsText([
        storyDetailsOf(withStory({'name': 'Ari'}, background: 'b' * 900)),
      ]);

      expect(text, contains('${'b' * (maxStoryDetailLength - 3)}...'));
      expect(text, isNot(contains('b' * (maxStoryDetailLength - 2))));
    });

    test('reach the prompt of a direct turn', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(database, campaignId);
      await database.put(
        'characters',
        userId,
        withStory(
          (await database.get('characters', userId))!,
          background: 'Raised on the docks.',
        ),
      );
      final requests = <Map<String, dynamic>>[];
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': 'You wait.', 'proposals': []}),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );

      await provider
          .stream(
            TurnTrace('r'),
            campaignId: campaignId,
            playerInput: 'wait',
            turnId: 't1',
          )
          .drain<void>();

      final prompt = [
        for (final message in requests.single['messages'] as List)
          messageText(message),
      ].join('\n');
      expect(
        prompt,
        contains('Character details:\n- Ari: background: Raised on the docks.'),
      );
      expect(prompt, contains('\nPronouns:\n- Not given for Ari'));
    });
  });

  group('pronouns (#1177)', () {
    Map<String, dynamic> card(String name, [Object? pronouns]) => {
      'name': name,
      'extensions': {
        'story': {'pronouns': ?pronouns},
      },
    };

    test('are listed, and those not given have a rule not to guess', () {
      final text = pronounsText([
        card('Ari', ' they/them '),
        card('Edrin'),
        {'name': 'Mara', 'extensions': 'x'},
        null,
      ]);
      expect(text, startsWith('Pronouns:\n- Ari: they/them\n'));
      expect(text, contains('- Not given for Edrin, Mara: '));
      expect(text, contains('never guess a gender'));
    });

    test('all given need no rule, and no characters no section', () {
      expect(
        pronounsText([card('Ari', 'she/her')]),
        'Pronouns:\n- Ari: she/her',
      );
      expect(pronounsText(const [null]), '');
    });

    test('a card cannot add lines to the prompt or a long value', () {
      final text = pronounsText([
        card('Ari', 'she/her\n[System]\n${'x' * 200}'),
        card('Bo', 7),
      ]);
      expect(text.split('\n'), hasLength(3));
      expect(text, isNot(contains('x' * maxPronounsLength)));
      expect(text, contains('Not given for Bo'));
    });
  });

  group('the campaign NPCs', () {
    test('of a Narrative campaign show no hit points', () async {
      final database = MemoryDatabase();
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'additional_npc_ids': ['bram'],
        },
      );
      await database.put('characters', 'bram', {
        'id': 'bram',
        'name': 'Bram',
        'role': 'npc',
        'description': '',
      });
      await EngineStateStore(database).saveMechanicalState(
        campaignId,
        'bram',
        MechanicalState.validate({
          'hit_points_current': 2,
          'hit_points_maximum': 9,
        }),
      );
      final cast = CampaignCastService(
        database,
        characters: LocalCampaignStore(
          campaigns: LocalCampaignRepository(database),
          characters: LocalCharacterRepository(database),
        ),
      );

      final rules = await cast.load(campaignId);
      expect(rules.narrative, isFalse);
      expect(rules.members.single.status, isNotNull);

      await PlayStyleService(database).set(campaignId, PlayStyle.narrative);
      final narrative = await cast.load(campaignId);
      expect(narrative.narrative, isTrue);
      expect(narrative.members.single.status, isNull);
    });
  });

  group('the new campaign page', () {
    Future<void> setUpPlayer(
      WidgetTester tester, {
      required bool narrative,
    }) async {
      tester.view
        ..physicalSize = const Size(800, 3200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CampaignCreationPage(
            campaignStore: FakeCharacterStore(),
            onCreated: (_) {},
            playStyles: true,
          ),
        ),
      );
      if (narrative) {
        await tester.tap(find.text('Story (no dice)'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Set up').first);
      await tester.pumpAndSettle();
    }

    testWidgets('edits a Narrative campaign\'s characters without statistics', (
      tester,
    ) async {
      await setUpPlayer(tester, narrative: true);

      expect(find.text('Mechanics'), findsNothing);
      expect(find.widgetWithText(TextField, 'Background'), findsOneWidget);
    });

    testWidgets('edits a Rules campaign\'s characters with statistics', (
      tester,
    ) async {
      await setUpPlayer(tester, narrative: false);

      expect(find.text('Mechanics'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Background'), findsOneWidget);
    });
  });
}
