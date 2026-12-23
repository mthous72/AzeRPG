import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/services/campaigns/content_limits_service.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/sse.dart';

Map<String, dynamic> card({
  String name = 'Mia Vale',
  String description = '',
  List<String> personality = const [],
  Object? age,
}) => {
  'name': name,
  'role': 'npc',
  'description': description,
  'personality': personality,
  'extensions': {
    if (age != null) 'story': {'age': age},
  },
};

void main() {
  group('a character\'s age', () {
    test('is read from the card field and from its text', () {
      for (final (row, age) in [
        (card(age: '17'), 17),
        (card(age: 24), 24),
        (card(description: 'Age: 16\nA student.'), 16),
        (card(description: '- **Age:** 15'), 15),
        (card(personality: ['Age("14")']), 14),
        (card(description: '[age = 30, tall]'), 30),
        (card(description: 'Mia is a 17-year-old student.'), 17),
        (card(description: '{{char}} is 12 years old.'), 12),
        (card(description: 'She is 40 years old.'), 40),
        (card(description: 'A 16-year-old runaway.'), 16),
        (card(description: 'Mia is seventeen.'), 17),
        (card(description: 'Mia, 15, lives by the docks.'), 15),
        (card(description: 'Age: sixteen'), 16),
        (card(description: 'Mia, a 14 yo, is new here.'), 14),
      ]) {
        expect(characterAge(row), age, reason: '$row');
      }
    });

    test('takes the youngest of what is recorded and stated', () {
      expect(characterAge(card(age: '30', description: 'Age: 16')), 16);
    });

    test('is not taken from other numbers', () {
      for (final description in [
        'Her daughter, Ana, turned 5 years old.',
        'He kept the ring for 10 years.',
        'The tower is 90 years old.',
        'The Bronze Age 3 ruins.',
        'A courier.',
      ]) {
        expect(
          characterAge(card(description: description)),
          isNull,
          reason: description,
        );
      }
      expect(isMinor(card()), isFalse);
      expect(isMinor(card(age: '18')), isFalse);
    });
  });

  test('a card that calls its character a child is a minor', () {
    for (final description in [
      'Mia is a high school student.',
      'She is still a child.',
      'Mia is a little girl.',
    ]) {
      expect(
        isMinor(card(description: description)),
        isTrue,
        reason: description,
      );
    }
    expect(
      isMinor(card(description: 'She teaches at a high school.')),
      isFalse,
    );
  });

  test('Explicit mode needs every character to be a known adult', () {
    const explicit = ContentLimits(explicitMode: true);

    expect(campaignAges([card(age: 30), card()]), CampaignAges.unknown);
    expect(campaignAges([card(age: 30), null]), CampaignAges.unknown);
    expect(campaignAges(const []), CampaignAges.unknown);
    expect(campaignAges([card(age: 30), card(age: 18)]), CampaignAges.adults);
    expect(
      limitsForAges(explicit, CampaignAges.unknown)!.explicitMode,
      isFalse,
    );
    expect(limitsForAges(explicit, CampaignAges.unknown)!.romance, isTrue);
    expect(limitsForAges(explicit, CampaignAges.adults), explicit);
  });

  test('sexual content with a minor is caught in text', () {
    const adult = 'He kissed her and they had intercourse.';
    expect(breaksAgeRule(adult, minorInCampaign: false), isFalse);
    expect(breaksAgeRule(adult, minorInCampaign: true), isTrue);
    expect(
      breaksAgeRule('The child watched. Sex followed.', minorInCampaign: false),
      isTrue,
    );
    expect(
      breaksAgeRule('The children ran to school.', minorInCampaign: true),
      isFalse,
    );
  });

  group('a turn with a character under 18', () {
    late MemoryDatabase database;
    late int requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = 0;
      await saveCampaignRows(database, 'c');
      await database.put('characters', 'npc-c', {
        'id': 'npc-c',
        'name': 'Mia',
        'role': 'npc',
        'description': 'Age: 15',
      });
    });

    Future<List<String>> play(String input, String narration) async {
      final shown = <String>[];
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests++;
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': narration, 'proposals': []}),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      await for (final event in provider.stream(
        TurnTrace('r'),
        campaignId: 'c',
        playerInput: input,
        turnId: 't1',
      )) {
        shown.add('$event');
      }
      return shown;
    }

    final stopped = throwsA(
      isA<TurnStreamException>().having(
        (error) => error.code,
        'code',
        ageRuleCode,
      ),
    );

    test('sends nothing when the player asks for sexual content', () async {
      await expectLater(play('We have sex.', 'No.'), stopped);
      expect(requests, 0);
    });

    test('shows and saves nothing of a reply with sexual content', () async {
      await expectLater(
        play('We talk.', 'The room is quiet. Then intercourse began.'),
        stopped,
      );
      expect(await database.get('turns', 't1'), isNull);
    });

    test('plays an ordinary turn', () async {
      await play('We talk.', 'Mia shows you the harbor.');
      expect(await database.get('turns', 't1'), isNotNull);
    });
  });

  group('with a character under 18', () {
    test('romance and Explicit mode are off, whatever is stored', () {
      const stored = ContentLimits(
        explicitMode: true,
        avoidedThemes: ['spiders'],
        handling: LimitHandling.stepOut,
      );
      final played = limitsForAges(stored, CampaignAges.minor)!;

      expect(played.romance, isFalse);
      expect(played.explicitMode, isFalse);
      expect(played.avoidedThemes, ['spiders']);
      expect(played.handling, LimitHandling.stepOut);
      expect(limitsForAges(null, CampaignAges.minor)!.romance, isFalse);
      expect(limitsForAges(stored, CampaignAges.adults), stored);
      expect(contentLimitsText(played), contains('No romance'));
    });

    test('the campaign is known to have one', () async {
      final database = MemoryDatabase();
      await database.put('characters', 'u', {'id': 'u', ...card(age: 30)});
      await database.put('characters', 'n', {'id': 'n', ...card()});
      await database.put('characters', 'x', {'id': 'x', ...card(age: 16)});
      await database.put('campaigns', 'adults', {
        'id': 'adults',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
      });
      await database.put('campaigns', 'mixed', {
        'id': 'mixed',
        'user_character_id': 'u',
        'primary_npc_id': 'n',
        'additional_npc_ids': ['x'],
      });
      final service = ContentLimitsService(database);

      expect(await service.ages('adults'), CampaignAges.unknown);
      expect(await service.ages('mixed'), CampaignAges.minor);
    });
  });

  test('requests that write text carry the adults-only rule', () {
    expect(withAdultsOnlyRule('Write.'), 'Write.\n\n$adultsOnlyRule');
    expect(
      npcIntentMessages(
        npcs: [(name: 'Mara', description: '', activity: null)],
        playerInput: 'hello',
      ).first.content,
      contains(adultsOnlyRule),
    );
    expect(
      storySummaryMessages(
        campaignTitle: 'c',
        playerName: 'Ari',
        previous: '',
        turns: const [],
      ).first.content,
      contains(adultsOnlyRule),
    );
  });

  test('the editor keeps the age in a rules and a narrative campaign', () {
    for (final narrative in [true, false]) {
      final editor = CharacterCardEditor.blank(
        CharacterRole.npc,
        narrative: narrative,
      );
      editor.setText(CardField.name, 'Mia');
      editor.setText(CardField.age, 'young');
      expect(editor.errors[CardField.age], isNotNull);
      editor.setText(CardField.age, '17');
      expect(editor.save(), isTrue);

      expect(characterAge(editor.card.character), 17);
      expect(editor.editable, isNot(contains(CardField.age)));
    }
  });
}
