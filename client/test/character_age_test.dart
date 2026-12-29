import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' hide CharacterRole;
import 'package:azerpg_client/screens/widgets/play/play_panels.dart';
import 'package:azerpg_client/services/campaigns/content_limits_service.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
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

    test('is read after a full name', () {
      for (final (name, description, age) in [
        ('Mia Vale', 'Mia Vale is a 16-year-old student.', 16),
        ('Charles Penske', 'Charles Penske is a 21-year-old senior.', 21),
        ('Mia', 'Mia Vale is a 16-year-old student.', 16),
        ('Mia', 'Mia "Vix" O\u2019Neil-Vale, 15, runs.', 15),
        ('Mia Ann Vale', 'Mia Vale is sixteen.', 16),
        ('Zoë', 'Zoë Žižek is 17 years old.', 17),
        ('Mia Vale', 'A 14-year-old Mia Vale.', 14),
      ]) {
        final row = card(name: name, description: description);
        expect(characterAge(row), age, reason: description);
        expect(isMinor(row), age < adultAge, reason: description);
      }
      expect(
        isMinor(card(description: 'Mia Vale is a high school student.')),
        isTrue,
      );
    });

    test('is not someone else\'s after a full name', () {
      for (final description in [
        'Mia Vale is a mother of a 7-year-old.',
        'Mia raised Tom Vale. Tom is a 9-year-old.',
        'Mia Vale met Ana, 12, at the docks.',
        'Mia and Tom, 12, are friends.',
        'Mia And Tom, 12, are friends.',
      ]) {
        expect(
          characterAge(card(name: 'Mia', description: description)),
          isNull,
          reason: description,
        );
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

  test('sexual content with a minor is caught in text', () {
    const adult = 'He kissed her and they had intercourse.';
    expect(breaksAgeRule(adult, childInScene: false), isFalse);
    expect(breaksAgeRule(adult, childInScene: true), isTrue);
    expect(
      breaksAgeRule('The child watched. Sex followed.', childInScene: false),
      isTrue,
    );
    expect(
      breaksAgeRule('The children ran to school.', childInScene: true),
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

    Future<List<String>> play(
      String input,
      String narration, {
      List<Object> proposals = const [],
      bool checks = false,
    }) async {
      final shown = <String>[];
      final provider = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: checks,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests++;
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': narration, 'proposals': proposals}),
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

    test('sends nothing to the check request either', () async {
      await database.putSetting(AdvancedFeaturesStore.key, true);

      await expectLater(play('We have sex.', 'No.', checks: true), stopped);
      expect(requests, 0);

      // An ordinary turn asks for the check before the story.
      await play('We talk.', 'Mia shows you the harbor.', checks: true);
      expect(requests, greaterThanOrEqualTo(2));
    });

    test('shows and saves nothing of a reply with sexual content', () async {
      await expectLater(
        play('We talk.', 'The room is quiet. Then intercourse began.'),
        stopped,
      );
      expect(await database.get('turns', 't1'), isNull);
    });

    /// The player says the child is not there.
    Future<void> sendHerAway() =>
        ContentLimitsService(database)
            .setScene('c', childIds: const {}, otherChild: false);

    test('plays adults\' sexual content once the child is away', () async {
      await sendHerAway();

      await play('We talk.', 'The room is quiet. Then intercourse began.');

      expect(await database.get('turns', 't1'), isNotNull);
    });

    test('refuses it when the turn names the child', () async {
      await sendHerAway();

      await expectLater(play('We have sex by Mia.', 'No.'), stopped);
      await expectLater(
        play('We talk.', 'Intercourse began. Mia walked in.'),
        stopped,
      );
      expect(await database.get('turns', 't1'), isNull);
    });

    test('refuses it when the reply reports a child there', () async {
      await sendHerAway();

      await expectLater(
        play(
          'We talk.',
          'Then intercourse began.',
          proposals: [
            {
              'type': sceneCastProposal,
              'updates': {'present': <String>[], 'child_present': true},
            },
          ],
        ),
        stopped,
      );
      expect(await database.get('turns', 't1'), isNull);
    });

    test('the service says who is there', () async {
      final service = ContentLimitsService(database);
      final before = await service.castState('c');
      await sendHerAway();

      expect(before.ages.minors.single.id, 'npc-c');
      expect(before.presence.childIds, {'npc-c'});
      expect((await service.castState('c')).presence.hasChild, isFalse);
    });

    test('plays an ordinary turn', () async {
      await play('We talk.', 'Mia shows you the harbor.');
      expect(await database.get('turns', 't1'), isNotNull);
    });
  });

  group('with a character under 18', () {
    CastAges ages(Map<CastRole, Map<String, dynamic>> cards) => castAges([
      for (final MapEntry(:key, :value) in cards.entries)
        (id: key.name, role: key, card: value),
    ]);
    const stored = ContentLimits(explicitMode: true);
    final child = card(name: 'Lily Vale', age: 9);
    final adult = card(age: 30);

    test('Explicit mode is off only while a child is in the scene', () {
      final cast = ages({CastRole.player: adult, CastRole.npc: child});

      expect(cast.minors.single.name, 'Lily Vale');
      expect(limitsForAges(stored, cast, childInScene: false), stored);
      expect(
        limitsForAges(stored, cast, childInScene: true)!.explicitMode,
        isFalse,
      );
      expect(limitsForAges(stored, cast, childInScene: true)!.romance, isTrue);
    });

    test('a child as the player turns romance and Explicit off', () {
      final cast = ages({CastRole.player: child});
      final played = limitsForAges(stored, cast, childInScene: false)!;

      expect(played.explicitMode, isFalse);
      expect(played.romance, isFalse);
      expect(limitsForAges(null, cast, childInScene: false)!.romance, isFalse);
    });

    test('a character with no age keeps Explicit off and is named', () {
      final cast = ages({
        CastRole.player: adult,
        CastRole.primaryNpc: card(name: 'Bram'),
        CastRole.npc: child,
      });

      expect(cast.unknown.single.name, 'Bram');
      expect(
        limitsForAges(stored, cast, childInScene: false)!.explicitMode,
        isFalse,
      );
      expect(castAges(const []).unknown, isNotEmpty);
    });
  });

  group('who is in the scene', () {
    const lily = SceneMember(id: 'l', name: 'Lily Vale', aliases: ['Lil']);

    Map<String, dynamic> turn(
      String id, {
      String narration = 'The room is quiet.',
      List<String>? present,
      bool? child,
    }) => {
      'id': id,
      'player_input': 'We wait.',
      'narration': narration,
      'proposed_updates': [
        if (present != null)
          {
            'type': sceneCastProposal,
            'payload': {'present': present, 'child_present': ?child},
          },
      ],
    };

    bool there(List<Map<String, dynamic>> turns, [Object? edit]) =>
        scenePresence([lily], turns, edit).childIds.contains('l');

    test('a child is there until a report leaves them out', () {
      expect(there([]), isTrue);
      expect(there([turn('1')]), isTrue);
      expect(
        there([
          turn('1', present: ['Bram']),
        ]),
        isFalse,
      );
      expect(
        there([
          turn('1', present: ['Bram']),
          turn('2'),
        ]),
        isFalse,
      );
    });

    test('a turn that names them keeps them there', () {
      for (final narration in ['Lily sleeps upstairs.', 'Lil waves.']) {
        expect(
          there([
            turn('1', narration: narration, present: ['Bram']),
          ]),
          isTrue,
        );
      }
      expect(
        there([
          turn('1', present: ['lily']),
        ]),
        isTrue,
      );
    });

    test('the player\'s word holds from the turn it was said at', () {
      final away = sceneEdit(afterTurn: '1', childIds: {}, otherChild: false);
      expect(there([turn('1')], away), isFalse);
      // Undone, so their word about it goes too.
      expect(there([turn('0')], away), isTrue);
      expect(
        there([turn('1'), turn('2', narration: 'Lily runs in.')], away),
        isTrue,
      );
    });

    test('a child with no card is there as long as reported', () {
      bool other(List<Map<String, dynamic>> turns) =>
          scenePresence(const [], turns).otherChild;

      expect(other([turn('1', present: [], child: true)]), isTrue);
      expect(other([turn('1', present: [], child: true), turn('2')]), isTrue);
      expect(
        other([
          turn('1', present: [], child: true),
          turn('2', present: [], child: false),
        ]),
        isFalse,
      );
    });

    test('the prompt says who may not be involved, and asks who is there', () {
      String text(ScenePresence presence) => sceneText(
        children: const [lily],
        presence: presence,
        explicitChosen: true,
      );

      expect(
        text(const ScenePresence(childIds: {'l'})),
        contains('A child is in this scene (Lily Vale, under 18)'),
      );
      expect(
        text(const ScenePresence()),
        contains('not in this scene: Lily Vale'),
      );
      expect(text(const ScenePresence()), contains(sceneCastProposal));
      expect(
        sceneText(
          children: const [],
          presence: const ScenePresence(),
          explicitChosen: false,
        ),
        isEmpty,
      );
    });
  });

  testWidgets(
    tags: 'explicit-mode',
    'Content limits asks for missing ages and shows who is there',
    (tester) async {
      const lily = SceneMember(id: 'l', name: 'Lily');
      const bram = SceneMember(id: 'b', name: 'Bram');
      final scenes = <(Set<String>, bool)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ContentLimitsPanel(
                current: const ContentLimits(explicitMode: true),
                onSave: (_) {},
                explicitMode: ExplicitModeStore(MemoryDatabase()),
                cast: (
                  ages: const CastAges(minors: [lily], unknown: [bram]),
                  presence: const ScenePresence(childIds: {'l'}),
                ),
                onAddAge: (member) async => (
                  ages: const CastAges(minors: [lily]),
                  presence: const ScenePresence(childIds: {'l'}),
                ),
                onScene: (children, other) async =>
                    scenes.add((children, other)),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final addAge = find.byKey(const Key('content-limits-add-age-b'));
      await tester.ensureVisible(addAge);
      await tester.tap(addAge);
      await tester.pumpAndSettle();
      expect(addAge, findsNothing);

      final here = find.byKey(const Key('content-limits-here-l'));
      await tester.ensureVisible(here);
      await tester.tap(here);
      await tester.pumpAndSettle();
      expect(scenes.single.$1, isEmpty);
      expect(scenes.single.$2, isFalse);
    },
  );

  test('requests that write text carry the adults-only rule', () {
    expect(withAdultsOnlyRule('Write.'), 'Write.\n\n$adultsOnlyRule');
    expect(
      openingIdeaMessages(premise: 'A storm.', cast: const []).first.content,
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

  test('pronouns are saved in both play styles and never asked of a model '
      '(#1177)', () {
    for (final narrative in [true, false]) {
      final editor = CharacterCardEditor.blank(
        CharacterRole.user,
        narrative: narrative,
      );
      editor.setText(CardField.name, 'Ari');
      expect(editor.save(), isTrue);
      expect(editor.card.character.toString(), isNot(contains('pronouns')));

      editor.setText(CardField.pronouns, 'x' * (maxPronounsLength + 1));
      expect(editor.errors[CardField.pronouns], isNotNull);
      editor.setText(CardField.pronouns, ' they/them ');
      expect(editor.save(), isTrue);
      final story = (editor.card.character['extensions'] as Map)['story'];
      expect((story as Map)['pronouns'], 'they/them');
      expect(editor.text(CardField.pronouns), 'they/them');
      expect(
        CardField.repairable(narrative: narrative),
        isNot(contains(CardField.pronouns)),
      );

      // Cleared again: the rule not to guess is back.
      editor.setText(CardField.pronouns, '');
      expect(editor.save(), isTrue);
      expect(editor.card.character.toString(), isNot(contains('pronouns')));
    }
  });
}
