// Supporting NPCs the player or the last turns name are described in full,
// with or without an outline (#1405).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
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
import 'support/message_text.dart';
import 'support/sse.dart';

CastMember _npc(
  String name, {
  List<String> aliases = const [],
  bool dead = false,
}) => CastMember(
  characterId: name.split(' ').first.toLowerCase(),
  name: name,
  aliases: aliases,
  personality: const ['Gruff'],
  goals: const ['Mend the nets'],
  dead: dead,
);

const _full = ' Personality: Gruff. Goals: Mend the nets.';

var _turns = 0;

/// What one turn of the campaign in [database] sends.
Future<String> _play(
  MemoryDatabase database,
  String input, {
  String narration = 'Rain falls.',
}) async {
  final requests = <Map<String, dynamic>>[];
  await DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        storySummaries: false,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': narration, 'proposals': []}),
              ),
              openRouterDone,
            ]);
          }),
        ),
      )
      .stream(
        TurnTrace('r'),
        campaignId: 'c',
        playerInput: input,
        turnId: 't${++_turns}',
      )
      .drain<void>();
  return messageText((requests.first['messages'] as List).last);
}

/// Gives campaign `c` an approved outline whose active beat is to [objective].
Future<void> _beat(MemoryDatabase database, String objective) async {
  final outline = const DeterministicOutlineProvider().build(
    OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Reach the light.',
      'campaign_id': 'c',
      'act_count': 1,
    }),
  );
  final first = outlineStoryOrder(outline).first.beat.id;
  await EngineStateStore(database).saveOutline(
    outline.copyWith({
      'review_status': OutlineReviewStatus.accepted,
      'beats': [
        for (final beat in outline.beats)
          {
            ...beat.json,
            if (beat.id == first) ...{
              'status': BeatStatus.active,
              'objective': objective,
            },
          },
      ],
    }),
  );
}

/// A campaign with two supporting NPCs, Hesper Gale and Bram Tull.
Future<MemoryDatabase> _campaign() async {
  final database = MemoryDatabase();
  await saveCampaignRows(
    database,
    'c',
    campaign: {
      'additional_npc_ids': ['hesper', 'bram'],
    },
  );
  for (final (id, name) in [('hesper', 'Hesper Gale'), ('bram', 'Bram Tull')]) {
    await database.put('characters', id, {
      'id': id,
      'name': name,
      'role': 'npc',
      'description': '',
      'personality': ['Gruff'],
      'goals': ['Mend the nets'],
      'extensions': {
        'story': {
          'age': 60,
          coreTraitsKey: [
            {'name': 'Laconic', 'shows': 'says little'},
          ],
        },
      },
    });
  }
  return database;
}

void main() {
  group('who is named', () {
    final hesper = _npc('Hesper Gale', aliases: ['the Shark']);
    final will = _npc('Will Brand');
    List<String> inText(
      String text,
      List<CastMember> cast, {
      bool typed = true,
      Iterable<String> others = const [],
    }) => castNamedIn([(text: text, typed: typed)], cast, others: others);

    test('a full name, an alias or a first name, as whole words', () {
      for (final text in [
        'I ask hesper gale.',
        'I look for THE SHARK.',
        'i ask hesper for help',
        "Hesper's boat",
      ]) {
        expect(inText(text, [hesper]), ['hesper'], reason: text);
      }
      for (final text in ['', 'The Hespers left.', 'A gale blows.']) {
        expect(inText(text, [hesper]), isEmpty, reason: text);
      }
    });

    test('a first name in narration counts only as a name is written', () {
      expect(inText('It will rain.', [will], typed: false), isEmpty);
      expect(inText('Then Will nods.', [will], typed: false), ['will']);
    });

    test('a first name two characters share counts for neither', () {
      final other = CastMember(characterId: 'h2', name: 'Hesper Vane');
      expect(inText('I ask Hesper.', [hesper, other]), isEmpty);
      expect(inText('I ask Hesper Vane.', [hesper, other]), ['h2']);
      expect(inText('I ask Hesper.', [hesper], others: ['Hesper']), isEmpty);
    });

    test('a title is not a first name', () {
      final captain = _npc('Captain Brand');
      expect(inText('I ask the captain.', [captain]), isEmpty);
      expect(inText('I ask Captain Brand.', [captain]), ['captain']);
    });

    test('the newest first, and the last named in a text', () {
      final cast = [hesper, will, _npc('Cora Dunn')];
      expect(
        castNamedIn([
          (text: 'Hesper, then Will Brand', typed: true),
          (text: 'Cora and Hesper', typed: false),
        ], cast),
        ['will', 'hesper', 'cora'],
      );
    });
  });

  group('the section', () {
    final cast = [
      for (final name in ['Ada', 'Ben', 'Cora', 'Dov', 'Eli']) _npc(name),
    ];

    test('gives one named lately in full, and does not say they are there', () {
      expect(
        castText([_npc('Ada'), _npc('Ben')], named: ['ben']),
        'Other NPCs in this campaign, besides the primary NPC:\n'
        '- Ben (named lately):$_full\n'
        '- Ada:\n'
        'Bring them in when the story calls for them, and voice each in '
        'character. Proposals of type "npc_state" change only the primary '
        'NPC.\n'
        '$namedCastInstruction\n'
        '$castActivityContract',
      );
    });

    test('caps those in full, the newest named first', () {
      final text = castText(cast, named: ['eli', 'dov', 'ada', 'ben']);
      expect('Personality:'.allMatches(text), hasLength(maxCastInFull));
      expect(
        [for (final m in RegExp(r'- (\w+) \(named').allMatches(text)) m[1]],
        ['Eli', 'Dov', 'Ada'],
      );
      expect(text, contains('- Ben:\n'));
    });

    test('those the scene names come first, all of them as before', () {
      final scene = Scene.validate({
        'title': 'Ada, Ben, Cora and Dov',
        'objective': 'Talk.',
      });
      expect(
        castText(cast, scene: scene, named: ['eli', 'ada']),
        castText(cast, scene: scene),
      );
      final alone = Scene.validate({'title': 'Ada', 'objective': 'Talk.'});
      final text = castText(cast, scene: alone, named: ['ada', 'eli']);
      expect(text, contains('- Ada (in this scene):$_full\n'));
      expect(text, contains('- Eli (named lately):$_full\n'));
    });

    test('a dead one stays marked dead', () {
      final text = castText([_npc('Ada', dead: true)], named: ['ada']);
      expect(text, contains('- Ada (dead):\n'));
      expect(text, isNot(contains(namedCastInstruction)));
    });

    test('is unchanged when nobody is named', () {
      expect(castText(cast, named: const []), castText(cast));
      expect(castText(cast), isNot(contains('named lately')));
    });
  });

  group('a turn with no outline', () {
    test(
      'gives one the action names in full, and keeps them a while',
      () async {
        final database = await _campaign();
        expect(await _play(database, 'I wait.'), contains('- Hesper Gale:'));

        final asked = await _play(database, 'I ask hesper about the tide.');
        expect(asked, contains('- Hesper Gale (named lately):$_full'));
        expect(asked, contains('- Bram Tull:'));
        expect(asked, isNot(contains('in this scene')));
        expect(asked, contains('- Hesper Gale: Laconic: says little\n'));
        expect(asked, isNot(contains('- Bram Tull: Laconic')));

        for (var turn = 0; turn < factWindowTurns; turn++) {
          expect(
            await _play(database, 'I listen.'),
            contains('- Hesper Gale (named lately):'),
          );
        }
        final later = await _play(database, 'I listen.');
        expect(later, contains('- Hesper Gale:'));
        expect(later, isNot(contains('named lately')));
        expect(later, isNot(contains('Laconic')));
      },
    );

    test('counts a name in the narration', () async {
      final database = await _campaign();
      await _play(database, 'I wait.', narration: 'Bram waves.');
      expect(
        await _play(database, 'I wave back.'),
        contains('- Bram Tull (named lately):$_full'),
      );
    });
  });

  test(
    'with an outline, the scene marks only those it names in full',
    () async {
      final database = await _campaign();
      await _beat(database, 'Bram Tull waits at the quay. Find Hesper.');
      final sent = await _play(database, 'I wait.');
      expect(sent, contains('- Bram Tull (in this scene):$_full'));
      expect(sent, contains('- Hesper Gale (named lately):$_full'));
    },
  );

  test("a dead NPC's core traits are not sent", () async {
    final database = await _campaign();
    await _beat(database, 'Bram Tull waits at the quay.');
    await EngineStateStore(database).saveMechanicalState(
      'c',
      'bram',
      MechanicalState.validate({
        'hit_points_current': 0,
        'hit_points_maximum': 8,
        'conditions': ['dead'],
      }),
    );
    final sent = await _play(database, 'I ask Bram.');
    expect(sent, contains('- Bram Tull (dead):'));
    expect(sent, isNot(contains('Laconic')));
  });
}
