// A campaign's own copies of its characters (#515): the one campaign-aware
// card read, and saving an edit as the campaign's copy without ever writing
// the device's saved character.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const _id = 'c';
const _user = 'user-c';
const _npc = 'npc-c';

Map<String, dynamic> _sheetState({
  int current = 12,
  int maximum = 12,
  List<String> conditions = const [],
}) => {
  'hit_points_current': current,
  'hit_points_maximum': maximum,
  'armor_class': 13,
  'level': 3,
  'conditions': conditions,
};

Future<void> _putCopy(
  MemoryDatabase db,
  String characterId,
  Map<String, dynamic> copy,
) async {
  final row = (await db.get('campaigns', _id))!;
  final copies = Map<String, dynamic>.from(
    (row[characterCopiesKey] as Map?) ?? const <String, dynamic>{},
  );
  await db.put('campaigns', _id, {
    ...row,
    characterCopiesKey: {...copies, characterId: copy},
  });
}

Future<void> _saveStory(
  MemoryDatabase db,
  String characterId,
  Map<String, dynamic> state,
) =>
    EngineStateStore(db)
        .saveMechanicalState(_id, characterId, MechanicalState.validate(state));

String _json(Object? value) => jsonEncode(value);

void main() {
  late MemoryDatabase db;
  late CampaignCards cards;

  setUp(() async {
    db = MemoryDatabase();
    cards = CampaignCards(db);
    await saveCampaignRows(db, _id);
  });

  group('read (#515)', () {
    test('campaignCardCopy is null without the key, a map entry or the ID', () {
      expect(campaignCardCopy(null, 'a'), isNull);
      expect(campaignCardCopy({'id': _id}, 'a'), isNull);
      expect(
        campaignCardCopy({
          characterCopiesKey: {'a': 'not a card'},
        }, 'a'),
        isNull,
      );
      expect(
        campaignCardCopy({
          characterCopiesKey: {
            'b': {'name': 'Bram'},
          },
        }, 'a'),
        isNull,
      );
      expect(campaignCardCopy({characterCopiesKey: 'nope'}, 'a'), isNull);
    });

    test('campaignCardCopy sets the ID on the copy', () {
      final copy = campaignCardCopy({
        characterCopiesKey: {
          'a': {'id': 'other', 'name': 'Ari'},
        },
      }, 'a');
      expect(copy, {'id': 'a', 'name': 'Ari'});
    });

    test(
      'card prefers the copy and falls back to the saved character',
      () async {
        await _putCopy(db, _user, {'name': 'Ari the Bold', 'role': 'user'});

        expect((await cards.card(_id, _user))?['name'], 'Ari the Bold');
        expect((await cards.card(_id, _user))?['id'], _user);
        expect((await cards.card(_id, _npc))?['name'], 'Edrin');
        expect((await db.get('characters', _user))?['name'], 'Ari');
      },
    );

    test('card is null for a missing row or a non-String ID', () async {
      expect(await cards.card(_id, 'gone'), isNull);
      expect(await cards.card(_id, null), isNull);
      expect(await cards.card(_id, 3), isNull);
    });

    test('a campaign that is not stored reads the saved character', () async {
      expect((await cards.card('nowhere', _user))?['name'], 'Ari');
      expect((await cards.cardIn(null, _npc))?['name'], 'Edrin');
    });
  });

  group('save (#515)', () {
    Future<Map<String, dynamic>> user() async =>
        (await db.get('characters', _user))!;

    test('writes only the campaign row, never the saved character', () async {
      final before = _json(db.tables['characters']);

      final saved = await cards.save(_id, _user, {
        ...await user(),
        'description': 'A sailor.',
      }, expectedRole: 'user');

      expect(saved.json['description'], 'A sailor.');
      expect(_json(db.tables['characters']), before);
      final row = (await db.get('campaigns', _id))!;
      expect(row[characterCopiesKey][_user]['description'], 'A sailor.');
      expect(db.tables[EngineTables.mechanicalStates], isNull);
      expect((await cards.card(_id, _user))?['description'], 'A sailor.');
    });

    test('keeps the other campaign fields and copies', () async {
      await _putCopy(db, _npc, {'name': 'Edrin Vale', 'role': 'npc'});

      await cards.save(_id, _user, {
        ...await user(),
        'name': 'Ari Swift',
      }, expectedRole: 'user');

      final row = (await db.get('campaigns', _id))!;
      expect(row['title'], 'Ash Coast');
      expect(row[characterCopiesKey][_npc]['name'], 'Edrin Vale');
      expect(row[characterCopiesKey][_user]['name'], 'Ari Swift');
    });

    test('forces the ID', () async {
      final draft = {...await user()}..remove('id');
      final saved = await cards.save(_id, _user, draft, expectedRole: 'user');
      expect(saved.json['id'], _user);

      final other = await cards.save(_id, _user, {
        ...await user(),
        'id': 'new-one',
      }, expectedRole: 'user');
      expect(other.json['id'], _user);
      expect(await db.get('characters', 'new-one'), isNull);
    });

    test('refuses a wrong slot, role or unknown character', () async {
      final before = _json(db.tables);
      await expectLater(
        cards.save(_id, _user, {...await user()}, expectedRole: 'npc'),
        throwsA(isA<CampaignApiException>()),
      );
      await expectLater(
        cards.save(_id, _npc, {...await user()}, expectedRole: 'user'),
        throwsA(isA<CampaignApiException>()),
      );
      await expectLater(
        cards.save(_id, 'stranger', {
          ...await user(),
          'id': 'stranger',
        }, expectedRole: 'user'),
        throwsA(
          isA<CampaignApiException>().having(
            (e) => e.message,
            'message',
            'This character is not in this campaign.',
          ),
        ),
      );
      await expectLater(
        cards.save('nowhere', _user, {...await user()}, expectedRole: 'user'),
        throwsA(isA<CampaignApiException>()),
      );
      await expectLater(
        cards.save(_id, _user, {
          ...await user(),
          'name': '  ',
        }, expectedRole: 'user'),
        throwsA(isA<CampaignApiException>()),
      );
      expect(_json(db.tables), before);
    });

    test(
      'refuses a name another character has, without regard to case',
      () async {
        final before = _json(db.tables);
        await expectLater(
          cards.save(_id, _user, {
            ...await user(),
            'name': ' edrin ',
          }, expectedRole: 'user'),
          throwsA(
            isA<CampaignApiException>().having(
              (e) => e.message,
              'message',
              'Another character in this campaign is already called edrin. '
                  'Rename one so the story can tell them apart.',
            ),
          ),
        );
        final edrin = (await db.get('characters', _npc))!;
        await expectLater(
          cards.save(_id, _npc, {...edrin, 'name': 'ARI'}, expectedRole: 'npc'),
          throwsA(isA<CampaignApiException>()),
        );
        expect(_json(db.tables), before);
      },
    );

    test('checks names against the campaign copies', () async {
      await _putCopy(db, _npc, {'name': 'Mara', 'role': 'npc'});
      await expectLater(
        cards.save(_id, _user, {
          ...await user(),
          'name': 'Mara',
        }, expectedRole: 'user'),
        throwsA(isA<CampaignApiException>()),
      );
      // Edrin is no longer a name in this campaign.
      await cards.save(_id, _user, {
        ...await user(),
        'name': 'Edrin',
      }, expectedRole: 'user');
    });

    test('keeping the character\'s own name is fine', () async {
      await cards.save(_id, _user, {
        ...await user(),
        'name': 'ARI',
      }, expectedRole: 'user');
      expect((await cards.card(_id, _user))?['name'], 'ARI');
    });

    test('an other NPC is saved in the npc slot', () async {
      await db.put('characters', 'bram', {
        'id': 'bram',
        'name': 'Bram',
        'role': 'npc',
        'description': '',
      });
      final row = (await db.get('campaigns', _id))!;
      await db.put('campaigns', _id, {
        ...row,
        additionalNpcIdsKey: ['bram'],
      });
      final bram = (await db.get('characters', 'bram'))!;
      await cards.save(_id, 'bram', {
        ...bram,
        'description': 'A fisher.',
      }, expectedRole: 'npc');
      expect((await cards.card(_id, 'bram'))?['description'], 'A fisher.');
      expect((await db.get('characters', 'bram'))?['description'], '');
    });

    group('hit points', () {
      setUp(() async {
        await db.put('characters', _user, {
          ...(await db.get('characters', _user))!,
          'mechanical': _sheetState(),
        });
      });

      test('editable seeds current hit points from the story', () async {
        await _saveStory(
          db,
          _user,
          _sheetState(current: 7, conditions: ['poisoned']),
        );

        final card = await cards.editable(_id, _user);

        expect(card['mechanical']['hit_points_current'], 7);
        expect(card['mechanical']['hit_points_maximum'], 12);
        expect(
          (await db.get(
            'characters',
            _user,
          ))!['mechanical']['hit_points_current'],
          12,
        );
      });

      test('editable leaves them alone without a story row', () async {
        final card = await cards.editable(_id, _user);
        expect(card['mechanical']['hit_points_current'], 12);
      });

      test('editable leaves them alone in a narrative campaign', () async {
        final row = (await db.get('campaigns', _id))!;
        await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});
        await _saveStory(db, _user, _sheetState(current: 7));

        final card = await cards.editable(_id, _user);
        expect(card['mechanical']['hit_points_current'], 12);
      });

      test(
        'editable refuses a character that is not in the campaign',
        () async {
          await expectLater(
            cards.editable(_id, 'stranger'),
            throwsA(isA<CastException>()),
          );
          await expectLater(
            cards.editable('nowhere', _user),
            throwsA(isA<CastException>()),
          );
        },
      );

      test(
        'a changed current HP writes the story row, keeping the rest',
        () async {
          await _saveStory(
            db,
            _user,
            _sheetState(current: 7, conditions: ['poisoned']),
          );
          final hurt = MechanicalStateEngine().damage(
            (await EngineStateStore(db).mechanicalState(_id, _user))!,
            1,
            source: 'test',
            reason: 'a cut',
          );
          await EngineStateStore(db).saveMechanicalState(_id, _user, hurt);
          final card = await cards.editable(_id, _user);
          expect(card['mechanical']['hit_points_current'], 6);

          await cards.save(_id, _user, {
            ...card,
            'mechanical': {...card['mechanical'], 'hit_points_current': 10},
          }, expectedRole: 'user');

          final story = (await EngineStateStore(db)
              .mechanicalState(_id, _user))!;
          expect(story.hitPointsCurrent, 10);
          expect(story.conditions, ['poisoned']);
          expect(story.auditHistory, hasLength(1));
          expect(
            (await db.get(
              'characters',
              _user,
            ))!['mechanical']['hit_points_current'],
            12,
          );
        },
      );

      test('an unchanged current HP writes no story row', () async {
        await _saveStory(db, _user, _sheetState(current: 7));
        final before = _json(db.tables[EngineTables.mechanicalStates]);
        final card = await cards.editable(_id, _user);

        await cards.save(_id, _user, {
          ...card,
          'description': 'Tired.',
        }, expectedRole: 'user');

        expect(_json(db.tables[EngineTables.mechanicalStates]), before);
      });

      test(
        'a lower maximum with current above it writes the clamped value',
        () async {
          await _saveStory(db, _user, _sheetState(current: 11));
          final card = await cards.editable(_id, _user);

          // The editor clamps the field before saving; a value above the new
          // maximum is clamped here too.
          await cards.save(_id, _user, {
            ...card,
            'mechanical': {
              ...card['mechanical'],
              'hit_points_maximum': 8,
              'hit_points_current': 9,
            },
          }, expectedRole: 'user');

          final story = (await EngineStateStore(db)
              .mechanicalState(_id, _user))!;
          expect(story.hitPointsCurrent, 8);
          expect(story.hitPointsMaximum, 8);
          expect(
            (await cards.card(_id, _user))!['mechanical']['hit_points_current'],
            8,
          );
        },
      );

      test('a narrative campaign never writes the story row', () async {
        final row = (await db.get('campaigns', _id))!;
        await db.put('campaigns', _id, {...row, 'play_style': 'narrative'});
        await _saveStory(db, _user, _sheetState(current: 7));
        final before = _json(db.tables[EngineTables.mechanicalStates]);

        await cards.save(_id, _user, {
          ...await user(),
          'mechanical': _sheetState(current: 3),
        }, expectedRole: 'user');

        expect(_json(db.tables[EngineTables.mechanicalStates]), before);
      });
    });

    test('copyLorebook reads the copy\'s review', () async {
      final edrin = (await db.get('characters', _npc))!;
      await _putCopy(db, _npc, {
        ...edrin,
        'extensions': {
          lorebookReviewKey: const StoredLorebookReview(
            reviewedAt: '2026-12-12T10:00:00Z',
            showAll: true,
            places: [CardPlace(name: 'Copy Harbor')],
          ).toJson(),
        },
      });

      await cards.copyLorebook(_id, _npc);

      final places = await EngineStateStore(db).locations(_id);
      expect([for (final place in places) place.name], ['Copy Harbor']);
      expect(_json(await db.get('characters', _npc)), _json(edrin));
    });

    test('CampaignCopyStore saves the copy and passes the rest on', () async {
      final store = CampaignCopyStore(_NoStore(), cards, _id, _user);
      final draft = {...await user(), 'name': 'Ari Swift'}..remove('id');

      final saved = await store.saveCharacter(
        character: draft,
        expectedRole: 'user',
      );

      expect(saved.json['id'], _user);
      expect((await db.get('characters', _user))?['name'], 'Ari');
      expect((await cards.card(_id, _user))?['name'], 'Ari Swift');
      expect(() => store.listCampaigns(), throwsUnimplementedError);
    });
  });
}

class _NoStore implements CampaignStore {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
