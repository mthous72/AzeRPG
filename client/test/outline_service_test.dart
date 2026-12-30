// Generating a campaign's outline on the device (#232): a model writes it
// in direct mode, the template is used offline, and each is saved as the
// campaign's next outline version.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/crash/turn_events.dart';
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/outline_replies.dart';
import 'support/sse.dart';

const campaignId = 'c';

const parameters = <String, dynamic>{
  'mode': 'guided',
  'brief': 'Reach the harbour before the storm.',
  'act_count': 1,
  'scenes_per_act': 1,
  'beats_per_scene': 2,
};

/// A reply in the contract's shape: one act, one scene, [beats] beats.
String reply({int beats = 2, String title = 'The Harbour Gate'}) => jsonEncode({
  'acts': [
    {
      'title': 'The Storm Road',
      'purpose': 'Get to the harbour.',
      'scenes': [
        {
          'title': title,
          'objective': 'Get past the gate.',
          'director_notes': 'The gate closes at dusk.',
          'beats': [
            for (var b = 1; b <= beats; b++)
              {
                'title': 'Offer $b',
                'objective': 'Decide whether to trust Edrin.',
                'player_summary': 'Edrin offers a way through.',
                'director_notes': 'Edrin is paid by the smugglers.',
              },
          ],
        },
      ],
    },
  ],
});

/// A reply with one act and a scene for each of [locations], each scene's
/// `location` set to it (left out for `#none`).
String placedReply(List<Object?> locations) => jsonEncode({
  'acts': [
    {
      'title': 'The Storm Road',
      'purpose': 'Get to the harbour.',
      'scenes': [
        for (final (i, location) in locations.indexed)
          {
            'title': 'Scene ${i + 1}',
            'objective': 'Get past the gate.',
            'director_notes': 'The gate closes at dusk.',
            if (location != #none) 'location': location,
            'beats': [
              {
                'title': 'Offer',
                'objective': 'Decide whether to trust Edrin.',
                'player_summary': 'Edrin offers a way through.',
                'director_notes': 'Edrin is paid by the smugglers.',
              },
            ],
          },
      ],
    },
  ],
});

/// A one-act reply titled `Act [act] title`, with a scene for each of
/// [locations] (its `location` left out for `#none`) and one beat each
/// (#412).
String actReply(int act, {List<Object?> locations = const [#none]}) =>
    jsonEncode({
      'acts': [
        {
          'title': 'Act $act title',
          'purpose': 'Part $act of the journey.',
          'scenes': [
            for (final (i, location) in locations.indexed)
              {
                'title': 'Scene $act.${i + 1}',
                'objective': 'Get past the gate.',
                'director_notes': 'The gate closes at dusk.',
                if (location != #none) 'location': location,
                'beats': [
                  {
                    'title': 'Offer $act.${i + 1}',
                    'objective': 'Decide whether to trust Edrin.',
                    'player_summary': 'Edrin offers a way through.',
                    'director_notes': 'Edrin is paid by the smugglers.',
                  },
                ],
              },
          ],
        },
      ],
      'generation_notes': ['Act $act written.'],
    });

/// Three acts of one scene of one beat each (#412).
final threeActs = <String, dynamic>{
  ...parameters,
  'act_count': 3,
  'scenes_per_act': 1,
  'beats_per_scene': 1,
};

Map<String, dynamic> placedParameters(int scenes) => {
  ...parameters,
  'scenes_per_act': scenes,
  'beats_per_scene': 1,
};

void main() {
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;

  setUp(() async {
    database = MemoryDatabase();
    requests = [];
    await saveCampaignRows(database, campaignId);
  });

  /// A direct-mode service whose model answers with each of [replies] in
  /// turn, or with [respond].
  OutlineService direct(
    List<String> replies, {
    Future<http.StreamedResponse> Function()? respond,
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) {
    var next = 0;
    return OutlineService(
      database: database,
      mode: ProviderMode.direct,
      logger: logger,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          requests.add(
            jsonDecode(await utf8.decoder.bind(body).join())
                as Map<String, dynamic>,
          );
          if (respond != null) return respond();
          final text = replies[next++];
          return sseResponse([
            for (var start = 0; start < text.length; start += 40)
              openRouterDelta(
                text.substring(
                  start,
                  start + 40 < text.length ? start + 40 : text.length,
                ),
              ),
            openRouterDone,
          ]);
        }),
      ),
    );
  }

  OutlineService offline({
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) => OutlineService(
    database: database,
    mode: ProviderMode.offline,
    logger: logger,
  );

  Matcher failsWith(String code) => throwsA(
    isA<OutlineException>().having((error) => error.code, 'code', code),
  );

  Future<List<OutlineDraft>> stored() =>
      EngineStateStore(database).outlines(campaignId);

  group('direct mode', () {
    test('the model writes the outline, which is saved as a draft', () async {
      final draft = await direct([reply()]).generate(campaignId, parameters);

      expect(draft.campaignId, campaignId);
      expect(draft.version, 1);
      expect(draft.previousVersion, isNull);
      expect(draft.reviewStatus, OutlineReviewStatus.draft);
      expect(draft.scenes.single.title, 'The Harbour Gate');
      expect(draft.beats, hasLength(2));
      expect(draft.changeHistory.single.reason, OutlineService.generatedReason);
      expect(draft.changeHistory.single.version, 1);
      expect((await stored()).single.json, draft.json);
    });

    test('the protected text is the system message; the brief is user text', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          'prompt_settings': {
            'content_boundaries': 'No gore.',
            'custom_instructions': 'Rhyme everything.',
            'model_settings': {'model': 'test/model', 'temperature': 0.3},
          },
        },
      );

      await direct([reply()]).generate(campaignId, {
        ...parameters,
        'constraints': ['Edrin survives'],
      });

      final messages = requests.single['messages'] as List<dynamic>;
      expect(
        [for (final message in messages) message['role']],
        ['system', 'user'],
      );
      final system = messages.first['content'] as String;
      expect(system, startsWith(outlineInstructions));
      // The safety layer: the boundaries, then the always-on content limits.
      expect(
        system,
        endsWith(
          '[safety]\nNo gore.\n\n${contentLimitsText(campaignContentLimits(null))}',
        ),
      );
      expect(system, isNot(contains('Reach the harbour')));
      final user = messages.last['content'] as String;
      expect(
        user,
        contains('Campaign: Ash Coast\nPremise: A storm is coming.'),
      );
      expect(user, contains('Brief: Reach the harbour before the storm.'));
      expect(user, contains('- Edrin survives'));
      expect(user, contains('Follow the requested structure closely.'));
      expect(requests.single['model'], 'test/model');
      expect(requests.single['temperature'], 0.3);
      expect(requests.single['stream'], isTrue);
    });

    test(
      'each act gets 10,000 output tokens, whatever the turn limit (#412)',
      () async {
        await direct([reply()]).generate(campaignId, parameters);
        expect(
          requests.single['max_tokens'],
          outlineActOutputTokens,
          reason: 'the default limit for a turn is 2048',
        );

        await direct([actReply(1), actReply(2), actReply(3)])
            .generate(campaignId, threeActs);
        expect(requests, hasLength(4));
        for (final request in requests) {
          expect(request['max_tokens'], outlineActOutputTokens);
        }

        requests.clear();
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            'prompt_settings': {
              'model_settings': {'max_output_tokens': 16000},
            },
          },
        );
        await direct([reply()]).generate(campaignId, parameters);
        expect(outlineActOutputTokens, 10000);
        expect(requests.single['max_tokens'], 10000);
      },
    );

    test('each mode tells the model how to treat the brief', () async {
      final expected = {
        'guided': 'Follow the requested structure closely.',
        'freeform': 'Use the brief as the primary creative constraint.',
        'surprise_me': 'Introduce surprising but campaign-consistent turns.',
      };
      for (final entry in expected.entries) {
        final draft = await direct([reply()])
            .generate(campaignId, {...parameters, 'mode': entry.key});

        expect(draft.mode, entry.key);
        final user = (requests.last['messages'] as List).last['content'];
        expect(user, contains('Mode: ${entry.key}'));
        expect(user, contains(entry.value));
      }
      expect([for (final draft in await stored()) draft.version], [1, 2, 3]);
    });

    test('a new outline is the next version and links to the last', () async {
      final service = direct([reply(), reply(title: 'The Sea Wall')]);
      await service.generate(campaignId, parameters);

      final second = await service.generate(campaignId, parameters);

      expect(second.version, 2);
      expect(second.previousVersion, 1);
      expect(second.changeHistory.single.version, 2);
      final versions = await stored();
      expect(
        [for (final draft in versions) draft.scenes.single.title],
        ['The Harbour Gate', 'The Sea Wall'],
      );
    });

    test('a reply that is not a usable outline saves nothing', () async {
      final service = direct(['Sorry, I cannot do that.', reply(beats: 1)]);

      await expectLater(
        service.generate(campaignId, parameters),
        failsWith(outlineInvalidReply),
      );
      await expectLater(
        service.generate(campaignId, parameters),
        failsWith(outlineInvalidReply),
      );

      expect(await stored(), isEmpty);
    });

    test('asking again after a bad reply can succeed', () async {
      final service = direct(['{"acts": []}', reply()]);
      await expectLater(
        service.generate(campaignId, parameters),
        failsWith(outlineInvalidReply),
      );

      final draft = await service.generate(campaignId, parameters);

      expect(draft.version, 1);
      expect(await stored(), hasLength(1));
    });

    test('the error shown for a bad reply does not quote it', () async {
      try {
        await direct(['SECRET PLOT']).generate(campaignId, parameters);
        fail('not refused');
      } on OutlineException catch (error) {
        expect(error.message, isNot(contains('SECRET')));
        expect(error.message, contains('Try again'));
      }
    });

    test('a cut-off reply is reported and saves nothing', () async {
      final service = direct(
        [],
        respond: () async => sseResponse([
          openRouterDelta('{"acts": [', finishReason: 'length'),
        ]),
      );

      await expectLater(
        service.generate(campaignId, parameters),
        failsWith('provider_truncated'),
      );
      expect(await stored(), isEmpty);
    });

    test('a rejected key is reported with its status', () async {
      final service = direct(
        [],
        respond: () async => sseResponse([], status: 401),
      );

      await expectLater(
        service.generate(campaignId, parameters),
        throwsA(
          isA<OutlineException>().having(
            (error) => error.httpStatus,
            'httpStatus',
            401,
          ),
        ),
      );
      expect(await stored(), isEmpty);
    });

    group('the campaign\'s characters (#411)', () {
      String system() =>
          (requests.single['messages'] as List).first['content'] as String;

      /// The JSON of the line for [role] whose card is named [name].
      Map<String, dynamic> line(String role, String name) {
        final prefix = '- $role: {"name":"$name"';
        final found = system()
            .split('\n')
            .singleWhere((line) => line.startsWith(prefix));
        return jsonDecode(found.substring('- $role: '.length))
            as Map<String, dynamic>;
      }

      test('the system message holds their cards, pruned', () async {
        await database.put('characters', 'npc-bram', {
          'id': 'npc-bram',
          'name': 'Bram',
          'role': 'npc',
          'description': 'A smuggler.',
          'extensions': {
            'avatar': 'data:image/png;base64,AAAA',
            'character_book': {
              'entries': [
                {'content': 'Lore.'},
              ],
            },
            'mes_example': 'x' * 5000,
          },
        });
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            'prompt_settings': {'content_boundaries': 'No gore.'},
            additionalNpcIdsKey: ['npc-bram'],
          },
        );

        await direct([reply()]).generate(campaignId, parameters);

        final text = system();
        expect(text, contains(outlineCastHeading));
        expect(
          text,
          contains(
            '- player character: '
            '{"name":"Ari","role":"user","description":"A courier.",'
            '"extensions":{"story":{"age":30}}}',
          ),
        );
        expect(
          text,
          contains(
            '- primary NPC: '
            '{"name":"Edrin","role":"npc","description":"The harbor master.",'
            '"extensions":{"story":{"age":45}}}',
          ),
        );
        expect(line(OutlineCastRole.otherNpc, 'Bram'), {
          'name': 'Bram',
          'role': 'npc',
          'description': 'A smuggler.',
        });
        expect(text, isNot(contains('data:image')));
        expect(text, isNot(contains('character_book')));
        expect(text, isNot(contains('mes_example')));
        expect(
          text.indexOf(outlineCastHeading),
          greaterThan(outlineInstructions.length),
        );
        expect(
          text.indexOf(outlineCastHeading),
          lessThan(text.indexOf('[safety]')),
        );
        final user =
            (requests.single['messages'] as List).last['content'] as String;
        expect(user, isNot(contains(outlineCastHeading)));
        expect(user, isNot(contains('A smuggler.')));
      });

      test('a card over the size limit is cut to fit', () async {
        await database.put('characters', 'npc-vast', {
          'id': 'npc-vast',
          'name': 'Vast',
          'role': 'npc',
          'description': 'd' * 2000,
          'extensions': {
            for (var i = 0; i < 8; i++) 'note_$i': 'z' * (700 + i),
          },
        });
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            additionalNpcIdsKey: ['npc-vast'],
          },
        );

        await direct([reply()]).generate(campaignId, parameters);

        final card = line(OutlineCastRole.otherNpc, 'Vast');
        expect(
          jsonEncode(card).length,
          lessThanOrEqualTo(maxOutlineCardLength),
        );
        expect(card['description'], endsWith('...'));
      });

      test('duplicates, missing rows and non-NPCs are skipped', () async {
        await database.put('characters', 'user-two', {
          'id': 'user-two',
          'name': 'Cass',
          'role': 'user',
        });
        await database.put('characters', 'npc-echo', {
          'id': 'npc-echo',
          'name': 'edrin',
          'role': 'npc',
        });
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {
            additionalNpcIdsKey: [
              'user-$campaignId',
              'npc-$campaignId',
              'gone',
              'user-two',
              'npc-echo',
            ],
          },
        );

        await direct([reply()]).generate(campaignId, parameters);

        final lines = system()
            .split('\n')
            .where((line) => line.startsWith('- ') && line.contains('{"name"'))
            .toList();
        expect(lines, hasLength(2));
        expect(system(), isNot(contains('Cass')));
        expect(system(), isNot(contains('- other NPC:')));
      });

      test('with no readable character, the prompt is as before', () async {
        await saveCampaignRows(
          database,
          campaignId,
          campaign: {'user_character_id': 'gone-u', 'primary_npc_id': 'gone-n'},
        );

        final draft = await direct([reply()]).generate(campaignId, parameters);

        final campaign = await loadEngineCampaign(database, campaignId);
        expect(system(), isNot(contains(outlineCastHeading)));
        expect(
          system(),
          outlineSystemPrompt(
            campaign!,
            contentLimits: contentLimitsText(campaignContentLimits(null)),
            naming: stockNameRule(),
          ),
        );
        expect((await stored()).single.json, draft.json);
      });
    });

    test(
      'stock names are swapped, the same way in every act (#1442)',
      () async {
        String act(int n) =>
            actReply(n).replaceAll('Edrin', 'Maren').replaceAll('gate', 'Bram');
        final draft = await direct([act(1), act(2), act(3)])
            .generate(campaignId, {...threeActs, 'brief': 'Find Bram.'});

        // Bram is the player's own.
        expect(inventedStockNames(draft.json), {'bram'});
        final spares = RegExp(r'whether to trust (\w+)\.')
            .allMatches(jsonEncode(draft.json))
            .map((match) => match[1]!)
            .toSet();
        expect(spares, hasLength(1));
        expect(spareFirstNames, contains(spares.single));
        String sent(int request) => [
          for (final message in requests[request]['messages'] as List)
            messageText(message),
        ].join('\n');
        expect(sent(0), contains(stockNameRule(inUse: {'bram'})));
        // The next act is written from the swapped one.
        expect(sent(1), contains(spares.single));
      },
    );

    group('act by act (#412)', () {
      String userText(int i) =>
          (requests[i]['messages'] as List).last['content'] as String;
      String systemText(int i) =>
          (requests[i]['messages'] as List).first['content'] as String;
      Future<List<Location>> places() =>
          EngineStateStore(database).locations(campaignId);

      test('a three-act outline is written from three replies', () async {
        final draft = await direct([actReply(1), actReply(2), actReply(3)])
            .generate(campaignId, threeActs);

        expect(requests, hasLength(3));
        expect(
          [for (final act in draft.acts) act.title],
          ['Act 1 title', 'Act 2 title', 'Act 3 title'],
        );
        expect(draft.scenes, hasLength(3));
        expect(draft.beats, hasLength(3));
        expect(draft.version, 1);
        expect(draft.generationNotes, [
          'Act 1 written.',
          'Act 2 written.',
          'Act 3 written.',
        ]);
        expect((await stored()).single.json, draft.json);
      });

      test('each later request holds the acts already written', () async {
        await direct([actReply(1), actReply(2), actReply(3)])
            .generate(campaignId, threeActs);

        expect(userText(0), contains('Write act 1 of 3'));
        expect(userText(0), isNot(contains('already written')));
        expect(userText(1), contains('Write act 2 of 3'));
        expect(userText(1), contains('Act 1 title'));
        expect(userText(2), contains('Act 1 title'));
        expect(userText(2), contains('Act 2 title'));
        expect(userText(2), contains('This is the last act'));
        // The system message is the same for every act and keeps the cast.
        expect(systemText(1), systemText(0));
        expect(systemText(2), systemText(0));
        expect(systemText(0), contains(outlineCastHeading));
        expect(systemText(0), contains('"name":"Ari"'));
      });

      test('a bad reply for act 2 saves nothing', () async {
        await expectLater(
          direct([
            actReply(1, locations: ['The Old Mill']),
            'Sorry, I cannot do that.',
          ]).generate(campaignId, threeActs),
          failsWith(outlineInvalidReply),
        );

        expect(requests, hasLength(2));
        expect(await stored(), isEmpty);
        expect(await places(), isEmpty);
      });

      test('a cut-off reply for act 2 saves nothing', () async {
        var calls = 0;
        final service = direct(
          [],
          respond: () async {
            calls++;
            if (calls == 1) {
              return sseResponse([
                openRouterDelta(actReply(1)),
                openRouterDone,
              ]);
            }
            return sseResponse([
              openRouterDelta('{"acts": [', finishReason: 'length'),
            ]);
          },
        );

        await expectLater(
          service.generate(campaignId, threeActs),
          failsWith('provider_truncated'),
        );

        expect(calls, 2);
        expect(await stored(), isEmpty);
      });

      test('a place named in act 1 is reused by act 3 (#352)', () async {
        final known = Location.validate({
          'name': 'Saltmarsh',
          'source': LocationSource.player,
          'visibility': 'player',
          'position': {'x': 0.0, 'y': 0.0},
        });
        await EngineStateStore(database).saveLocation(campaignId, known);

        final draft = await direct([
          actReply(
            1,
            locations: [
              {'name': 'The Old Mill', 'kind': 'building'},
            ],
          ),
          actReply(2, locations: ['saltmarsh']),
          actReply(3, locations: ['the old mill']),
        ]).generate(campaignId, threeActs);

        final saved = await places();
        expect(saved, hasLength(2));
        final mill = saved.singleWhere((place) => place.name == 'The Old Mill');
        expect(
          [for (final scene in draft.scenes) scene.locationId],
          [mill.id, known.id, mill.id],
        );
        expect(userText(1), contains('The Old Mill'));
        expect(userText(2), contains('The Old Mill'));
      });

      test('progress is reported before each act', () async {
        final progress = <(int, int)>[];
        void record(int act, int total) => progress.add((act, total));

        await direct([actReply(1), actReply(2), actReply(3)])
            .generate(campaignId, threeActs, onProgress: record);
        expect(progress, [(1, 3), (2, 3), (3, 3)]);

        progress.clear();
        await expectLater(
          direct([actReply(1), 'Sorry, I cannot do that.'])
              .generate(campaignId, threeActs, onProgress: record),
          failsWith(outlineInvalidReply),
        );
        expect(progress, [(1, 3), (2, 3)]);

        progress.clear();
        await offline().generate(campaignId, threeActs, onProgress: record);
        expect(progress, isEmpty);
      });
    });

    test('without an OpenRouter client it fails clearly', () async {
      final service = OutlineService(
        database: database,
        mode: ProviderMode.direct,
      );

      await expectLater(
        service.generate(campaignId, parameters),
        failsWith(OutlineException.directNotConfigured),
      );
    });
  });

  group('offline mode', () {
    test('the template outline is saved, with no request', () async {
      final draft = await offline().generate(campaignId, parameters);

      expect(draft.version, 1);
      expect(draft.brief, 'Reach the harbour before the storm.');
      expect(draft.beats, hasLength(2));
      expect(draft.generationNotes, [
        'Generated by deterministic fixture provider.',
      ]);
      expect((await stored()).single.json, draft.json);
      expect(requests, isEmpty);
    });

    test('unset sizes use the engine defaults', () async {
      final draft = await offline().generate(campaignId, {
        'mode': 'freeform',
        'brief': 'Reach it.',
      });

      expect(draft.acts, hasLength(1));
      expect(draft.scenes, hasLength(2));
      expect(draft.beats, hasLength(6));
    });

    test('the characters do not change the outline (#411)', () async {
      final plain = await offline().generate(campaignId, parameters);
      await database.put('characters', 'npc-bram', {
        'id': 'npc-bram',
        'name': 'Bram',
        'role': 'npc',
        'description': 'A smuggler.',
      });
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          additionalNpcIdsKey: ['npc-bram'],
        },
      );

      final withCast = await offline().generate(campaignId, parameters);

      List<Object?> text(OutlineDraft draft) => [
        for (final act in draft.acts) [act.title, act.purpose],
        for (final scene in draft.scenes)
          [scene.title, scene.objective, scene.directorNotes],
        for (final beat in draft.beats)
          [beat.title, beat.objective, beat.playerSummary],
      ];
      expect(text(withCast), text(plain));
      expect(requests, isEmpty);
    });

    test('three acts are generated (#410)', () async {
      final draft = await offline().generate(campaignId, {
        ...parameters,
        'act_count': 3,
      });

      expect(draft.acts, hasLength(3));
      expect((await stored()).single.json, draft.json);
    });
  });

  group('scene places (#352)', () {
    EngineStateStore state() => EngineStateStore(database);
    Future<Map<String, Location>> placesById() async => {
      for (final place in await state().locations(campaignId)) place.id: place,
    };

    test(
      'direct: the outline and its new hidden places are saved together',
      () async {
        final draft = await direct([
          placedReply([
            {'name': 'The Rusty Anchor', 'kind': 'building'},
            'The harbour gate',
            {'name': 'the rusty anchor'},
          ]),
        ]).generate(campaignId, placedParameters(3));

        final places = await placesById();
        expect(places, hasLength(2));
        for (final place in places.values) {
          expect(place.source, LocationSource.play);
          expect(place.sourceTurnId, isNull);
          expect(place.playerVisible, isFalse);
          expect(place.discovery, LocationDiscovery.heardOf);
        }
        final ids = [for (final scene in draft.scenes) scene.locationId];
        expect(places.keys, unorderedEquals(ids.toSet()));
        expect(ids[0], ids[2]);
        expect(places[ids[0]]!.name, 'The Rusty Anchor');
        expect(places[ids[1]]!.name, 'The harbour gate');
        expect((await stored()).single.json, draft.json);
      },
    );

    test(
      'the outline and its places are one write: a failed one saves none',
      () async {
        database.failNextChanges = true;

        await expectLater(
          offline().generate(campaignId, placedParameters(2)),
          throwsStateError,
        );

        expect(await stored(), isEmpty);
        expect(await placesById(), isEmpty);
      },
    );

    test(
      'direct: a known place named in the reply is reused, unchanged',
      () async {
        final known = Location.validate({
          'name': 'Saltmarsh',
          'source': LocationSource.player,
          'visibility': 'player',
          'description': 'A fishing town.',
          'position': {'x': 0.0, 'y': 0.0},
        });
        await state().saveLocation(campaignId, known);

        final draft = await direct([
          placedReply([
            {'name': 'saltmarsh', 'description': 'Changed.', 'kind': 'region'},
          ]),
        ]).generate(campaignId, placedParameters(1));

        expect(draft.scenes.single.locationId, known.id);
        final places = await placesById();
        expect(places, hasLength(1));
        expect(places[known.id]!.json, known.json);
      },
    );

    test('direct: the model is told the campaign\'s places', () async {
      await state().saveLocation(
        campaignId,
        Location.validate({
          'name': 'Vault of Ashes',
          'source': LocationSource.card,
          'visibility': 'director',
        }),
      );

      await direct([reply()]).generate(campaignId, parameters);

      final system =
          (requests.single['messages'] as List).first['content'] as String;
      expect(system, contains(outlinePlacesHeading));
      expect(system, contains('- Vault of Ashes'));
      expect(
        system.indexOf(outlinePlacesHeading),
        lessThan(system.indexOf('[safety]')),
      );
    });

    test(
      'direct: a place that cannot be used leaves its scene with none',
      () async {
        final draft = await direct([
          placedReply([
            {'name': 'Nowhere', 'kind': 'castle'},
            #none,
            7,
          ]),
        ]).generate(campaignId, placedParameters(3));

        expect(
          [for (final scene in draft.scenes) scene.locationId],
          [null, null, null],
        );
        expect(await placesById(), isEmpty);
        expect((await stored()).single.json, draft.json);
      },
    );

    test('offline: every scene is at a hidden template place', () async {
      final draft = await offline().generate(campaignId, placedParameters(3));

      final places = await placesById();
      expect(places, hasLength(3));
      for (final scene in draft.scenes) {
        expect(places[scene.locationId]!.playerVisible, isFalse);
      }
      expect(
        [for (final p in places.values) p.name],
        unorderedEquals([
          'The crossroads',
          'The market square',
          'The old mill',
        ]),
      );
    });

    test('load returns the campaign\'s places, hidden ones included', () async {
      final service = offline();
      await service.generate(campaignId, placedParameters(2));

      final loaded = await service.load(campaignId);

      expect(loaded.places, hasLength(2));
      expect(loaded.places.every((place) => !place.playerVisible), isTrue);
    });

    group('setScenePlace', () {
      test('sets, then clears, a scene\'s place in the same version', () async {
        final service = offline();
        final draft = await service.generate(campaignId, placedParameters(2));
        final first = draft.scenes.first;
        final other = draft.scenes.last.locationId!;

        final moved = await service.setScenePlace(
          campaignId,
          1,
          first.id,
          other,
        );

        expect(moved.version, 1);
        expect(moved.scenes.first.locationId, other);
        expect(
          moved.changeHistory.last.reason,
          OutlineService.scenePlaceChangedReason,
        );
        expect(moved.changeHistory, hasLength(2));
        expect((await stored()).single.json, moved.json);

        final cleared = await service.setScenePlace(
          campaignId,
          1,
          first.id,
          null,
        );

        expect(cleared.scenes.first.locationId, isNull);
        expect(cleared.scenes.last.locationId, other);
        expect((await stored()).single.json, cleared.json);
      });

      test(
        'refuses a place that is not stored, or a scene that is gone',
        () async {
          final service = offline();
          final draft = await service.generate(campaignId, placedParameters(1));
          final scene = draft.scenes.single;

          await expectLater(
            service.setScenePlace(campaignId, 1, scene.id, 'missing'),
            failsWith(OutlineException.requestInvalid),
          );
          await expectLater(
            service.setScenePlace(campaignId, 1, 'gone', scene.locationId),
            failsWith(OutlineException.outlineNotFound),
          );
          await expectLater(
            service.setScenePlace(campaignId, 2, scene.id, null),
            failsWith(OutlineException.outlineNotFound),
          );
          expect((await stored()).single.json, draft.json);
        },
      );
    });
  });

  group('a request that cannot start', () {
    test('a campaign that is not stored', () async {
      await expectLater(
        offline().generate('missing', parameters),
        failsWith(OutlineException.campaignNotFound),
      );
      await expectLater(
        direct([reply()]).generate('missing', parameters),
        failsWith(OutlineException.campaignNotFound),
      );
      expect(requests, isEmpty);
    });

    test('a campaign the engine cannot read', () async {
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {'primary_npc_id': 7},
      );

      await expectLater(
        offline().generate(campaignId, parameters),
        failsWith(OutlineException.campaignInvalid),
      );
    });

    test('parameters the engine refuses send nothing', () async {
      for (final bad in [
        {...parameters, 'brief': ''},
        {...parameters, 'mode': 'random'},
        // More than 3 acts (#410).
        {...parameters, 'act_count': 4},
        {...parameters, 'surprise': true},
      ]) {
        await expectLater(
          direct([reply()]).generate(campaignId, bad),
          failsWith(OutlineException.requestInvalid),
        );
      }
      expect(requests, isEmpty);
      expect(await stored(), isEmpty);
    });

    test('the campaign asked for is the one outlined', () async {
      final draft = await offline().generate(campaignId, {
        ...parameters,
        'campaign_id': 'other',
      });

      expect(draft.campaignId, campaignId);
    });
  });

  group('diagnostics (#408)', () {
    late List<DiagnosticRecord> records;
    late DiagnosticLogger logger;

    setUp(() {
      records = [];
      logger = DiagnosticLogger(sink: records.add);
    });

    Map<String, Object?> logged() {
      final events = [
        for (final record in records)
          if (record.fields['event'] == outlineGeneratedEvent) record.fields,
      ];
      expect(events, hasLength(1));
      return events.single;
    }

    test('an outline logs its outcome, model and sizes', () async {
      await direct([reply()], logger: logger).generate(campaignId, parameters);

      final event = logged();
      expect(event['outcome'], 'ok');
      expect(event['category'], isNull);
      expect(event['provider_mode'], 'direct');
      expect(event['model'], isNotNull);
      expect(event['model'], requests.single['model']);
      expect(event['act_count'], 1);
      expect(event['scenes_per_act'], 1);
      expect(event['beats_per_scene'], 2);
      expect(event['places_named'], 0);
      expect(event['cast_cards'], 2);
      expect(event['repairs'], isNull);
      expect(event['problem'], isNull);
      expect(event['duration_ms'], isA<int>());
      expect(records.single.level, 'info');
    });

    test('a reply with prose logs its repair', () async {
      await direct([
        'Here is your outline:\n${reply()}',
      ], logger: logger).generate(campaignId, parameters);

      expect(logged()['repairs'], contains('surrounding_text_removed'));
    });

    test('an unusable reply logs its category and problem', () async {
      await expectLater(
        direct([
          '{"acts": []}',
        ], logger: logger).generate(campaignId, parameters),
        failsWith(outlineInvalidReply),
      );

      final event = logged();
      expect(event['outcome'], 'error');
      expect(event['category'], outlineInvalidReply);
      expect(event['problem'], contains('not the 1 asked for'));
      expect(records.single.level, 'warning');
    });

    test('the event never holds the reply or the brief', () async {
      final leaky = jsonDecode(reply()) as Map<String, dynamic>;
      final beat = leaky['acts'][0]['scenes'][0]['beats'][0] as Map;
      beat['title'] = 'SECRET title';
      beat['director_notes'] = 'SECRET plan';
      beat['player_summary'] = 'Everyone knows the SECRET plan.';

      await expectLater(
        direct([
          jsonEncode(leaky),
        ], logger: logger).generate(campaignId, parameters),
        failsWith(outlineInvalidReply),
      );

      final text = records.single.toJson();
      expect(text, isNot(contains('SECRET')));
      expect(text, isNot(contains('harbour before the storm')));
      expect(logged()['problem'], contains('repeats its director notes'));
    });

    test(
      'a cut-off reply logs provider_truncated, handled as before',
      () async {
        final service = direct(
          [],
          logger: logger,
          respond: () async => sseResponse([
            openRouterDelta('{"acts": [', finishReason: 'length'),
          ]),
        );

        await expectLater(
          service.generate(campaignId, parameters),
          failsWith('provider_truncated'),
        );

        expect(logged()['category'], 'provider_truncated');
        expect(await stored(), isEmpty);
      },
    );

    test('a rejected key logs its status', () async {
      final service = direct(
        [],
        logger: logger,
        respond: () async => sseResponse([], status: 401),
      );

      await expectLater(
        service.generate(campaignId, parameters),
        throwsA(isA<OutlineException>()),
      );

      expect(logged()['http_status'], 401);
      expect(logged()['outcome'], 'error');
    });

    test('offline mode logs no model', () async {
      await offline(logger: logger).generate(campaignId, parameters);

      final event = logged();
      expect(event['provider_mode'], 'offline');
      expect(event['outcome'], 'ok');
      expect(event['model'], isNull);
      expect(event['repairs'], isNull);
      expect(event['cast_cards'], isNull);
      expect(event['acts_written'], isNull);
    });

    test('direct mode logs how many acts were written (#412)', () async {
      await direct([
        actReply(1),
        actReply(2),
        actReply(3),
      ], logger: logger).generate(campaignId, threeActs);

      expect(logged()['outcome'], 'ok');
      expect(logged()['acts_written'], 3);
    });

    test('a failure in act 2 logs one act written (#412)', () async {
      await expectLater(
        direct([
          actReply(1),
          'Sorry, I cannot do that.',
        ], logger: logger).generate(campaignId, threeActs),
        failsWith(outlineInvalidReply),
      );

      expect(logged()['category'], outlineInvalidReply);
      expect(logged()['acts_written'], 1);
    });

    test('direct mode logs how many cards it sent (#411)', () async {
      await database.put('characters', 'npc-bram', {
        'id': 'npc-bram',
        'name': 'Bram',
        'role': 'npc',
      });
      await saveCampaignRows(
        database,
        campaignId,
        campaign: {
          additionalNpcIdsKey: ['npc-bram'],
        },
      );

      await direct([reply()], logger: logger).generate(campaignId, parameters);

      expect(logged()['cast_cards'], 3);
      expect(records.single.toJson(), isNot(contains('Bram')));
    });
  });

  group('less exact models (#408)', () {
    late List<DiagnosticRecord> records;
    late DiagnosticLogger logger;
    final size = {...parameters, ...defaultOutlineSize};

    setUp(() {
      records = [];
      logger = DiagnosticLogger(sink: records.add);
    });

    Map<String, Object?> logged() => records.single.fields;

    Future<List<Location>> places() =>
        EngineStateStore(database).locations(campaignId);

    for (final (name, build, repair) in [
      ('indented JSON after prose', novaStyleReply, 'surrounding_text_removed'),
      (
        'a fence followed by prose',
        fencedWithTrailingProse,
        'surrounding_text_removed',
      ),
      (
        'placeholder director notes',
        placeholderNotesReply,
        'placeholder_notes_cleared',
      ),
      ('an extra beat', extraBeatReply, 'extra_items_trimmed'),
      ('a beat with no objective', noObjectiveReply, 'objective_from_title'),
      ('a wrapper object', wrappedReply, 'wrapper_removed'),
    ]) {
      test('$name is saved', () async {
        final draft = await direct([
          build(),
        ], logger: logger).generate(campaignId, size);

        expect(draft.scenes, hasLength(2));
        expect(draft.beats, hasLength(6));
        expect(await stored(), hasLength(1));
        expect(logged()['outcome'], 'ok');
        expect('${logged()['repairs']}'.split(','), contains(repair));
        expect(logged()['places_named'], 2);
        expect([
          for (final place in await places()) place.name,
        ], containsAll(outlineReplyPlaces));
      });
    }

    test(
      'placeholder kinds copied literally never refuse the outline',
      () async {
        final draft = await direct([
          literalKindReply(),
        ], logger: logger).generate(campaignId, size);

        expect(draft.beats, hasLength(6));
        expect(await stored(), hasLength(1));
        expect(logged()['outcome'], 'ok');
        // Each scene has a stored place, or none: the bad kind is dropped.
        final ids = {for (final place in await places()) place.id};
        for (final scene in draft.scenes) {
          final id = scene.locationId;
          if (id != null) expect(ids, contains(id));
        }
      },
    );

    group('still refused, nothing saved, problem logged', () {
      for (final (name, raw, problem) in [
        (
          'a reply with only prose',
          'I could not write an outline this time.',
          'not JSON',
        ),
        (
          'a scene with 1 beat where 3 were asked for',
          jsonEncode(outlineReply(beatsInFirstScene: 1)),
          'a scene has 1 beats, not the 3 asked for',
        ),
        (
          'real director notes in a player summary',
          jsonEncode(outlineReply(notes: 'A nervous dockhand offers to talk')),
          'the player summary of a beat repeats its director notes',
        ),
      ]) {
        test(name, () async {
          await expectLater(
            direct([raw], logger: logger).generate(campaignId, size),
            failsWith(outlineInvalidReply),
          );

          expect(await stored(), isEmpty);
          expect(logged()['category'], outlineInvalidReply);
          expect(logged()['problem'], contains(problem));
        });
      }
    });
  });
}
