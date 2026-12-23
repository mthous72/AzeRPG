// Reading a model's outline reply into an OutlineDraft (#232).
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const campaignId = 'c';

OutlineRequest request({
  String mode = 'guided',
  int acts = 1,
  int scenes = 2,
  int beats = 2,
}) => OutlineRequest.validate({
  'mode': mode,
  'brief': 'Reach the harbour before the storm.',
  'campaign_id': campaignId,
  'act_count': acts,
  'scenes_per_act': scenes,
  'beats_per_scene': beats,
});

Map<String, dynamic> beat(String title) => {
  'title': title,
  'objective': 'Decide whether to trust Edrin.',
  'player_summary': 'Edrin offers a way through the gate.',
  'director_notes': 'Edrin is paid by the smugglers.',
  'possible_outcomes': [
    {
      'label': 'Trust',
      'player_summary': 'The gate opens.',
      'director_notes': 'The smugglers learn of it.',
    },
  ],
};

/// A reply in the contract's shape with the counts given.
Map<String, dynamic> outline({int acts = 1, int scenes = 2, int beats = 2}) => {
  'acts': [
    for (var a = 1; a <= acts; a++)
      {
        'title': 'The Storm Road $a',
        'purpose': 'Get to the harbour.',
        'scenes': [
          for (var s = 1; s <= scenes; s++)
            {
              'title': 'The Gate $a.$s',
              'objective': 'Get past the harbour gate.',
              'director_notes': 'The gate closes at dusk.',
              'beats': [
                for (var b = 1; b <= beats; b++) beat('Offer $a.$s.$b'),
              ],
            },
        ],
      },
  ],
  'generation_notes': ['Kept to one act.', '  ', 7],
};

Matcher refused(String problem) => throwsA(
  isA<OutlineReplyError>()
      .having((error) => error.problem, 'problem', contains(problem))
      .having((error) => error.code, 'code', outlineInvalidReply),
);

void main() {
  test('a reply in the contract becomes a draft outline', () {
    final draft = parseOutlineReply(jsonEncode(outline()), request());

    expect(draft.campaignId, campaignId);
    expect(draft.version, 1);
    expect(draft.mode, 'guided');
    expect(draft.brief, 'Reach the harbour before the storm.');
    expect(draft.reviewStatus, OutlineReviewStatus.draft);
    expect(draft.acts.single.title, 'The Storm Road 1');
    expect(
      [for (final scene in draft.scenes) scene.title],
      ['The Gate 1.1', 'The Gate 1.2'],
    );
    expect(draft.beats, hasLength(4));
    expect(draft.beats.first.objective, 'Decide whether to trust Edrin.');
    expect(draft.beats.first.possibleOutcomes.single.label, 'Trust');
    expect(draft.generationNotes, ['Kept to one act.']);
    expect(OutlineDraft.validate(draft.json).json, draft.json);
  });

  test('the engine builds the structure: links, IDs and statuses', () {
    final reply = outline();
    final first =
        (reply['acts'] as List).first['scenes'][0]['beats'][0]
            as Map<String, dynamic>;
    // What a model might add is not carried over.
    first['id'] = 'not-an-id';
    first['status'] = 'completed';
    first['transition_history'] = ['x'];

    final draft = parseOutlineReply(jsonEncode(reply), request());

    final sceneIds = [for (final scene in draft.scenes) scene.id];
    expect(draft.acts.single.sceneIds, sceneIds);
    final beatIds = [for (final item in draft.beats) item.id];
    expect(beatIds.toSet(), hasLength(4));
    expect([for (final scene in draft.scenes) ...scene.beatIds], beatIds);
    for (final scene in draft.scenes) {
      expect(scene.activeBeatId, scene.beatIds.first);
    }
    for (final item in draft.beats) {
      expect(item.status, BeatStatus.planned);
      expect(item.transitionHistory, isEmpty);
    }
  });

  test('a reply wrapped in a code fence is read', () {
    final draft = parseOutlineReply(
      '```json\n${jsonEncode(outline())}\n```\n',
      request(),
    );

    expect(draft.beats, hasLength(4));
  });

  test('optional text may be left out', () {
    final reply = {
      'acts': [
        {
          'title': 'One',
          'scenes': [
            {
              'title': 'Gate',
              'beats': [
                {'title': 'Offer', 'objective': 'Choose.'},
              ],
            },
          ],
        },
      ],
    };

    final draft = parseOutlineReply(
      jsonEncode(reply),
      request(scenes: 1, beats: 1),
    );

    expect(draft.acts.single.purpose, '');
    expect(draft.beats.single.playerSummary, '');
    expect(draft.beats.single.possibleOutcomes, isEmpty);
    expect(draft.generationNotes, isEmpty);
  });

  test('every mode keeps its mode and brief', () {
    for (final mode in OutlineMode.values) {
      final draft = parseOutlineReply(
        jsonEncode(outline()),
        request(mode: mode),
      );
      expect(draft.mode, mode);
    }
  });

  group('a reply that is refused', () {
    test('text that is not JSON', () {
      expect(
        () => parseOutlineReply('Here is your outline!', request()),
        refused('not JSON'),
      );
      expect(
        () => parseOutlineReply('{"acts": [', request()),
        refused('not JSON'),
      );
    });

    test('JSON that is not an object, or has no acts', () {
      expect(() => parseOutlineReply('[1]', request()), refused('not JSON'));
      expect(
        () => parseOutlineReply('{}', request()),
        refused('acts of the reply is not a list'),
      );
      expect(
        () => parseOutlineReply('{"acts": "x"}', request()),
        refused('acts of the reply is not a list'),
      );
      expect(
        () => parseOutlineReply('{"acts": ["x"]}', request()),
        refused('the reply has 0 acts, not the 1 asked for'),
      );
    });

    test('fewer acts, scenes or beats than asked for', () {
      expect(
        () => parseOutlineReply(jsonEncode(outline(acts: 1)), request(acts: 2)),
        refused('the reply has 1 acts, not the 2 asked for'),
      );
      expect(
        () => parseOutlineReply(jsonEncode(outline(scenes: 1)), request()),
        refused('an act has 1 scenes, not the 2 asked for'),
      );
      expect(
        () => parseOutlineReply(jsonEncode(outline(beats: 1)), request()),
        refused('a scene has 1 beats, not the 2 asked for'),
      );
    });

    test('a missing title', () {
      for (final path in ['act', 'scene', 'beat']) {
        final reply = outline();
        final act = (reply['acts'] as List).first as Map;
        final scene = (act['scenes'] as List).first as Map;
        final item = switch (path) {
          'act' => act,
          'scene' => scene,
          _ => (scene['beats'] as List).first as Map,
        };
        item.remove('title');

        expect(
          () => parseOutlineReply(jsonEncode(reply), request()),
          refused('has a field that is missing or not acceptable'),
          reason: path,
        );
      }
    });

    test('an object or list where text belongs', () {
      final reply = outline();
      (reply['acts'] as List).first['scenes'][0]['objective'] = {'a': 1};
      expect(
        () => parseOutlineReply(jsonEncode(reply), request()),
        refused('Scene has a field'),
      );

      final listed = outline();
      (listed['acts'] as List).first['title'] = ['One'];
      expect(
        () => parseOutlineReply(jsonEncode(listed), request()),
        refused('Act has a field'),
      );
    });

    test('director notes repeated in a beat\'s player summary', () {
      final reply = outline();
      (reply['acts'] as List).first['scenes'][0]['beats'][1]['player_summary'] =
          'Edrin smiles. edrin is paid by the SMUGGLERS. He waves you on.';

      expect(
        () => parseOutlineReply(jsonEncode(reply), request()),
        refused('the player summary of a beat repeats its director notes'),
      );
    });

    test('director notes repeated in an outcome\'s player summary', () {
      final reply = outline();
      final outcome =
          (reply['acts'] as List)
                  .first['scenes'][0]['beats'][0]['possible_outcomes'][0]
              as Map<String, dynamic>;
      outcome['player_summary'] = 'The smugglers learn of it.';

      expect(
        () => parseOutlineReply(jsonEncode(reply), request()),
        refused(
          'the player summary of a possible outcome repeats its '
          'director notes',
        ),
      );
    });

    test('the error never quotes the reply', () {
      // A title that is not text is refused (#408 shortens long ones).
      final reply = outline();
      (reply['acts'] as List).first['title'] = {'SECRET': 'T' * 300};

      try {
        parseOutlineReply(jsonEncode(reply), request());
        fail('not refused');
      } on OutlineReplyError catch (error) {
        expect(error.message, isNot(contains('SECRET')));
        expect(error.problem, isNot(contains('SECRET')));
        expect(error.toString(), isNot(contains('SECRET')));
      }
    });
  });

  group('what a less exact model writes is repaired (#408)', () {
    Map<String, dynamic> firstBeat(Map<String, dynamic> reply) =>
        (reply['acts'] as List).first['scenes'][0]['beats'][0]
            as Map<String, dynamic>;

    void expectRepairs(GeneratedOutline generated, Set<String> repairs) {
      expect(generated.repairs, repairs);
      expect(outlineReplyRepairs.containsAll(generated.repairs), isTrue);
    }

    test('a clean reply records no repairs', () {
      final generated = readOutlineReply(jsonEncode(outline()), request());

      expect(generated.repairs, isEmpty);
    });

    test('prose before or after the JSON, or after a fence, is ignored', () {
      final json = jsonEncode(outline());
      for (final raw in [
        'Here is the campaign outline you requested:\n\n$json',
        '$json\n\nI hope this helps!',
        '```json\n$json\n```\nLet me know if you would like any changes!',
      ]) {
        final generated = readOutlineReply(raw, request());
        expect(generated.draft.beats, hasLength(4), reason: raw);
        expectRepairs(generated, {'surrounding_text_removed'});
      }
    });

    test('one wrapper object around the outline is removed', () {
      final generated = readOutlineReply(
        jsonEncode({'outline': outline()}),
        request(),
      );

      expect(generated.draft.beats, hasLength(4));
      expect(generated.draft.generationNotes, ['Kept to one act.']);
      expectRepairs(generated, {'wrapper_removed'});
    });

    test('more acts, scenes or beats than asked for are trimmed', () {
      final generated = readOutlineReply(
        jsonEncode(outline(acts: 2, scenes: 3, beats: 4)),
        request(),
      );
      final draft = generated.draft;

      expect([for (final act in draft.acts) act.title], ['The Storm Road 1']);
      expect(
        [for (final scene in draft.scenes) scene.title],
        ['The Gate 1.1', 'The Gate 1.2'],
      );
      expect(
        [for (final item in draft.beats) item.title],
        ['Offer 1.1.1', 'Offer 1.1.2', 'Offer 1.2.1', 'Offer 1.2.2'],
      );
      expect(draft.acts.single.sceneIds, [
        for (final scene in draft.scenes) scene.id,
      ]);
      expect(
        [for (final scene in draft.scenes) ...scene.beatIds],
        [for (final item in draft.beats) item.id],
      );
      expectRepairs(generated, {'extra_items_trimmed'});
    });

    test('items that are not objects are dropped', () {
      final reply = jsonDecode(jsonEncode(outline())) as Map<String, dynamic>;
      final beats = (reply['acts'] as List).first['scenes'][0]['beats'] as List;
      beats.insert(1, 'a stray note');
      beats.add(7);

      final generated = readOutlineReply(jsonEncode(reply), request());

      expect(generated.draft.beats, hasLength(4));
      expectRepairs(generated, {'non_object_items_dropped'});
    });

    test('a number or boolean in text is read as text', () {
      final reply = outline();
      (reply['acts'] as List).first['scenes'][0]['objective'] = 12;
      firstBeat(reply)['title'] = 1999;
      firstBeat(reply)['player_summary'] = true;

      final generated = readOutlineReply(jsonEncode(reply), request());

      expect(generated.draft.scenes.first.objective, '12');
      expect(generated.draft.beats.first.title, '1999');
      expect(generated.draft.beats.first.playerSummary, 'true');
      expectRepairs(generated, {'text_coerced'});
    });

    test('a missing or empty beat objective becomes the beat title', () {
      final reply = outline();
      firstBeat(reply).remove('objective');
      ((reply['acts'] as List).first['scenes'][1]['beats'][0]
              as Map)['objective'] =
          '  ';

      final generated = readOutlineReply(jsonEncode(reply), request());

      expect(generated.draft.beats[0].objective, 'Offer 1.1.1');
      expect(generated.draft.beats[2].objective, 'Offer 1.2.1');
      expectRepairs(generated, {'objective_from_title'});
    });

    test('a title over 200 characters is shortened', () {
      final reply = outline();
      (reply['acts'] as List).first['title'] = 'T' * 300;
      firstBeat(reply)['possible_outcomes'][0]['label'] = '  ${'L' * 250}  ';

      final generated = readOutlineReply(jsonEncode(reply), request());

      final title = generated.draft.acts.single.title;
      expect(title, hasLength(200));
      expect(title, '${'T' * 199}…');
      final label = generated.draft.beats.first.possibleOutcomes.single.label;
      expect(label, '${'L' * 199}…');
      expectRepairs(generated, {'title_shortened'});
    });

    test('placeholder director notes are cleared, so "none" may be said', () {
      final reply = outline();
      final beat = firstBeat(reply);
      beat['director_notes'] = 'None.';
      beat['player_summary'] = 'There is none left to trust.';
      final outcome = beat['possible_outcomes'][0] as Map<String, dynamic>;
      outcome['director_notes'] = 'N/A';
      outcome['player_summary'] = 'The gate opens; n/a fees.';
      (reply['acts'] as List).first['scenes'][0]['director_notes'] = ' - ';

      final generated = readOutlineReply(jsonEncode(reply), request());

      final first = generated.draft.beats.first;
      expect(first.directorNotes, '');
      expect(first.possibleOutcomes.single.directorNotes, '');
      expect(generated.draft.scenes.first.directorNotes, '');
      expectRepairs(generated, {'placeholder_notes_cleared'});
    });

    test('real director notes are still never repeated', () {
      final reply = outline();
      final beat = firstBeat(reply);
      beat['director_notes'] = 'None of the guards can be bribed.';
      beat['player_summary'] = 'Rumour says none of the guards can be bribed.';

      expect(
        () => readOutlineReply(jsonEncode(reply), request()),
        refused('the player summary of a beat repeats its director notes'),
      );
    });

    test('outcomes as text become labels; other shapes are repaired', () {
      final listed = outline();
      firstBeat(listed)['possible_outcomes'] = ['win', 3, null];
      final fromList = readOutlineReply(jsonEncode(listed), request());
      expect(
        [
          for (final outcome in fromList.draft.beats.first.possibleOutcomes)
            outcome.label,
        ],
        ['win'],
      );
      expectRepairs(fromList, {'outcomes_repaired'});

      final text = outline();
      firstBeat(text)['possible_outcomes'] = 'win';
      final fromText = readOutlineReply(jsonEncode(text), request());
      expect(fromText.draft.beats.first.possibleOutcomes, isEmpty);
      expectRepairs(fromText, {'outcomes_repaired'});

      final single = outline();
      firstBeat(single)['possible_outcomes'] = {
        'label': 'Trust',
        'player_summary': 'The gate opens.',
      };
      final fromObject = readOutlineReply(jsonEncode(single), request());
      expect(
        fromObject.draft.beats.first.possibleOutcomes.single.label,
        'Trust',
      );
      expectRepairs(fromObject, {'outcomes_repaired'});
    });

    test('the leak check runs on an outcome given as one object', () {
      final reply = outline();
      firstBeat(reply)['possible_outcomes'] = {
        'label': 'Trust',
        'player_summary': 'The smugglers learn of it.',
        'director_notes': 'The smugglers learn of it.',
      };

      expect(
        () => readOutlineReply(jsonEncode(reply), request()),
        refused(
          'the player summary of a possible outcome repeats its '
          'director notes',
        ),
      );
    });
  });

  group('the place each scene names (#352)', () {
    Map<String, dynamic> withPlaces(List<Object?> places) {
      // Read back as JSON, so its maps take any value.
      final reply = jsonDecode(
        jsonEncode(outline(scenes: places.length)),
      ) as Map<String, dynamic>;
      final scenes = (reply['acts'] as List).first['scenes'] as List;
      for (final (i, place) in places.indexed) {
        if (place != #none) (scenes[i] as Map)['location'] = place;
      }
      return reply;
    }

    test('a location object gives the scene its place, four fields only', () {
      final generated = readOutlineReply(
        jsonEncode(
          withPlaces([
            {
              'name': 'The Rusty Anchor',
              'kind': 'building',
              'building_type': 'tavern',
              'description': 'A smoky tavern.',
              'visibility': 'player',
              'parent': 'Saltmarsh',
            },
            {'name': 'The harbour gate'},
          ]),
        ),
        request(),
      );
      final scenes = generated.draft.scenes;
      expect(generated.scenePlaces[scenes[0].id], {
        'name': 'The Rusty Anchor',
        'kind': 'building',
        'building_type': 'tavern',
        'description': 'A smoky tavern.',
      });
      expect(generated.scenePlaces[scenes[1].id], {'name': 'The harbour gate'});
      // The scene itself has no place until the engine stores one.
      expect(scenes[0].locationId, isNull);
    });

    test('a location given as text is its name', () {
      final generated = readOutlineReply(
        jsonEncode(withPlaces(['The Rusty Anchor', #none])),
        request(),
      );
      expect(generated.scenePlaces, {
        generated.draft.scenes.first.id: {'name': 'The Rusty Anchor'},
      });
    });

    test(
      'a missing or unusable location gives no place and keeps the outline',
      () {
        for (final bad in <Object?>[
          #none,
          '   ',
          7,
          ['The Rusty Anchor'],
          null,
          {'name': '  '},
          {'name': 7},
          {'kind': 'building'},
        ]) {
          final generated = readOutlineReply(
            jsonEncode(withPlaces([bad, #none])),
            request(),
          );
          expect(generated.scenePlaces, isEmpty, reason: '$bad');
          expect(generated.draft.scenes, hasLength(2));
        }
      },
    );

    test('parseOutlineReply gives the same outline', () {
      final raw = jsonEncode(withPlaces(['The Rusty Anchor', #none]));
      expect(parseOutlineReply(raw, request()).scenes, hasLength(2));
    });
  });

  test('a request without a campaign is a caller error', () {
    final noCampaign = OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Reach it.',
    });

    expect(
      () => parseOutlineReply(jsonEncode(outline()), noCampaign),
      throwsA(isA<InvalidInputError>()),
    );
  });

  test('the generator accepts what the model provider returns', () async {
    final campaign = Campaign.validate({
      'id': campaignId,
      'title': 'Ash Coast',
      'user_character_id': 'u',
      'primary_npc_id': 'n',
    });
    String? sent;
    final provider = ModelOutlineProvider((prompt, _) async {
      sent = prompt;
      return jsonEncode(outline());
    });

    final generated = await OutlineGenerator(provider).generate(
      campaign,
      OutlineRequest.validate({
        'mode': 'surprise_me',
        'brief': 'Reach the harbour before the storm.',
        'scenes_per_act': 2,
        'beats_per_scene': 2,
      }),
    );
    final draft = generated.draft;

    expect(draft.campaignId, campaignId);
    expect(draft.mode, 'surprise_me');
    expect(sent, contains('Brief: Reach the harbour before the storm.'));
    expect(sent, contains('Acts: 1; scenes per act: 2; beats per scene: 2'));
  });

  group('what the model is asked for', () {
    final campaign = Campaign.validate({
      'id': campaignId,
      'title': 'Ash Coast',
      'user_character_id': 'u',
      'primary_npc_id': 'n',
    });

    test('the system prompt holds the contract', () {
      expect(outlineSystemPrompt(campaign), outlineInstructions);
      expect(outlineInstructions, contains(outlineOutputContract));
      expect(outlineOutputContract, contains('"director_notes"'));
      expect(outlineOutputContract, contains('"location": {"name"'));
      expect(
        outlineOutputContract,
        contains('Never put secrets in a place\'s name or description.'),
      );
    });

    test('the contract\'s example is valid JSON (#408)', () {
      final example = outlineOutputContract.substring(
        outlineOutputContract.indexOf('{'),
        outlineOutputContract.lastIndexOf('}') + 1,
      );
      final filled = example.replaceAll(RegExp(r'"<[^>]*>"'), '"x"');

      final decoded = jsonDecode(filled) as Map<String, dynamic>;

      final scene = decoded['acts'][0]['scenes'][0] as Map<String, dynamic>;
      expect(scene['location'], containsPair('kind', 'x'));
      expect(scene['location'], containsPair('building_type', 'x'));
    });

    test('the campaign\'s places come before the safety part', () {
      final bounded = campaign.copyWith({
        'prompt_settings': {'content_boundaries': 'No gore.'},
      });
      const places = '$outlinePlacesHeading\n- Saltmarsh (settlement)';

      final prompt = outlineSystemPrompt(bounded, places: places);

      expect(prompt, startsWith(outlineInstructions));
      expect(prompt.indexOf(places), greaterThan(0));
      expect(prompt.indexOf(places), lessThan(prompt.indexOf('[safety]')));
      expect(outlineSystemPrompt(campaign, places: ''), outlineInstructions);
    });

    test('the campaign\'s characters come after the places, before safety', () {
      final bounded = campaign.copyWith({
        'prompt_settings': {'content_boundaries': 'No gore.'},
      });
      const places = '$outlinePlacesHeading\n- Saltmarsh (settlement)';
      final cast = outlineCastText([
        (castRole: OutlineCastRole.player, card: {'name': 'Ari'}),
      ]);

      final prompt = outlineSystemPrompt(bounded, places: places, cast: cast);

      expect(prompt, startsWith(outlineInstructions));
      expect(prompt.indexOf(cast), greaterThan(prompt.indexOf(places)));
      expect(prompt.indexOf(cast), lessThan(prompt.indexOf('[safety]')));
      expect(outlineSystemPrompt(campaign, cast: ''), outlineInstructions);
    });

    test('content boundaries are part of the system prompt', () {
      final bounded = campaign.copyWith({
        'prompt_settings': {'content_boundaries': 'No gore.'},
      });

      expect(outlineSystemPrompt(bounded), endsWith('[safety]\nNo gore.'));
    });

    test('each act of an outline gets 10,000 output tokens (#412)', () {
      expect(outlineActOutputTokens, 10000);
    });
  });

  group('an outline is written one act at a time (#412)', () {
    final campaign = Campaign.validate({
      'id': campaignId,
      'title': 'Ash Coast',
      'user_character_id': 'u',
      'primary_npc_id': 'n',
    });

    /// A one-act reply whose titles name [act], its scenes at [place].
    Map<String, dynamic> actReply(
      int act, {
      int scenes = 2,
      int beats = 2,
      Object? place,
      String? note,
    }) {
      final reply = jsonDecode(
        jsonEncode(outline(scenes: scenes, beats: beats)),
      ) as Map<String, dynamic>;
      final only = (reply['acts'] as List).single as Map<String, dynamic>;
      only['title'] = 'Act $act title';
      for (final (s, scene) in (only['scenes'] as List).indexed) {
        (scene as Map)['title'] = 'Scene $act.${s + 1}';
        if (place != null) scene['location'] = place;
      }
      reply['generation_notes'] = [note ?? 'Note $act.'];
      return reply;
    }

    ({
      List<String> prompts,
      List<OutlineRequest> requests,
      List<(int, int)> progress,
      ModelOutlineProvider provider,
    })
    recording(List<String> replies) {
      final prompts = <String>[];
      final requests = <OutlineRequest>[];
      final progress = <(int, int)>[];
      final provider = ModelOutlineProvider((prompt, asked) async {
        prompts.add(prompt);
        requests.add(asked);
        return replies[prompts.length - 1];
      }, onAct: (act, total) => progress.add((act, total)));
      return (
        prompts: prompts,
        requests: requests,
        progress: progress,
        provider: provider,
      );
    }

    OutlineRequest threeActs() => request(acts: 3);

    test(
      'three acts are asked for in turn and merged into one outline',
      () async {
        final run = recording([
          jsonEncode(
            actReply(
              1,
              place: {
                'name': 'The Old Mill',
                'kind': 'building',
                'description': 'A mill with a secret cellar.',
              },
            ),
          ),
          'Here is act 2:\n${jsonEncode(actReply(2, place: 'Saltmarsh'))}',
          jsonEncode(actReply(3)),
        ]);

        final generated = await OutlineGenerator(run.provider)
            .generate(campaign, threeActs());
        final draft = generated.draft;

        expect(run.requests, hasLength(3));
        for (final asked in run.requests) {
          expect(asked.actCount, 1);
          expect(asked.scenesPerAct, 2);
          expect(asked.beatsPerScene, 2);
        }
        expect(run.progress, [(1, 3), (2, 3), (3, 3)]);
        expect(
          [for (final act in draft.acts) act.title],
          ['Act 1 title', 'Act 2 title', 'Act 3 title'],
        );
        expect(draft.scenes, hasLength(6));
        expect(draft.beats, hasLength(12));
        final ids = [
          for (final act in draft.acts) act.id,
          for (final scene in draft.scenes) scene.id,
          for (final beat in draft.beats) beat.id,
        ];
        expect(ids.toSet(), hasLength(ids.length));
        for (final (i, act) in draft.acts.indexed) {
          expect(
            [
              for (final id in act.sceneIds)
                draft.scenes.firstWhere((scene) => scene.id == id).title,
            ],
            ['Scene ${i + 1}.1', 'Scene ${i + 1}.2'],
          );
        }
        expect(draft.generationNotes, ['Note 1.', 'Note 2.', 'Note 3.']);
        expect(generated.repairs, {'surrounding_text_removed'});
        expect(generated.scenePlaces, hasLength(4));
        expect(
          generated.scenePlaces[draft.scenes[0].id]?['name'],
          'The Old Mill',
        );
        expect(generated.scenePlaces[draft.scenes[2].id], {
          'name': 'Saltmarsh',
        });
        expect(OutlineDraft.validate(draft.json).json, draft.json);
      },
    );

    test('each later act is shown the acts already written', () async {
      final run = recording([
        jsonEncode(
          actReply(
            1,
            place: {
              'name': 'The Old Mill',
              'kind': 'building',
              'description': 'A mill with a secret cellar.',
            },
          ),
        ),
        jsonEncode(actReply(2)),
        jsonEncode(actReply(3)),
      ]);

      final generated = await OutlineGenerator(run.provider)
          .generate(campaign, threeActs());

      final [first, second, third] = run.prompts;
      expect(first, contains('Write act 1 of 3'));
      expect(first, contains('Acts: 3; scenes per act: 2'));
      expect(first, isNot(contains('already written')));
      expect(first, isNot(contains('This is the last act')));
      expect(second, contains('Write act 2 of 3'));
      expect(second, contains('already written'));
      expect(second, contains('Act 1 title'));
      expect(second, contains('The Old Mill'));
      expect(second, isNot(contains('This is the last act')));
      expect(third, contains('Act 1 title'));
      expect(third, contains('Act 2 title'));
      expect(third, contains('This is the last act'));
      final draft = generated.draft;
      for (final prompt in run.prompts) {
        for (final id in [
          for (final act in draft.acts) act.id,
          for (final scene in draft.scenes) scene.id,
          for (final beat in draft.beats) beat.id,
        ]) {
          expect(prompt, isNot(contains(id)));
        }
      }
    });

    test('a bad reply for a later act fails the outline', () async {
      final run = recording([
        jsonEncode(actReply(1)),
        'Sorry, I cannot do that.',
        jsonEncode(actReply(3)),
      ]);

      await expectLater(
        OutlineGenerator(run.provider).generate(campaign, threeActs()),
        throwsA(isA<OutlineReplyError>()),
      );
      expect(run.prompts, hasLength(2));
      expect(run.progress, [(1, 3), (2, 3)]);
    });

    test(
      'the acts already written leave out outcomes, IDs and descriptions',
      () {
        final part = readOutlineReply(
          jsonEncode(
            actReply(
              1,
              place: {
                'name': 'The Old Mill',
                'kind': 'building',
                'description': 'A mill with a secret cellar.',
              },
            ),
          ),
          request(),
        );

        final text = outlineActsText([part]);
        final decoded = jsonDecode(text) as Map<String, dynamic>;

        expect(text, isNot(contains('possible_outcomes')));
        expect(text, isNot(contains('The smugglers learn of it.')));
        expect(text, isNot(contains('secret cellar')));
        expect(text, isNot(contains('"id"')));
        expect(text, isNot(contains('_ids')));
        expect(text, isNot(contains('status')));
        for (final id in [
          part.draft.acts.single.id,
          for (final scene in part.draft.scenes) scene.id,
          for (final beat in part.draft.beats) beat.id,
        ]) {
          expect(text, isNot(contains(id)));
        }
        final act = (decoded['acts'] as List).single as Map<String, dynamic>;
        expect(act['title'], 'Act 1 title');
        expect(act['purpose'], 'Get to the harbour.');
        final scene = (act['scenes'] as List).first as Map<String, dynamic>;
        expect(scene['title'], 'Scene 1.1');
        expect(scene['director_notes'], 'The gate closes at dusk.');
        expect(scene['location'], {'name': 'The Old Mill', 'kind': 'building'});
        final beat = (scene['beats'] as List).first as Map<String, dynamic>;
        expect(beat.keys, [
          'title',
          'objective',
          'player_summary',
          'director_notes',
        ]);
        expect(beat['director_notes'], 'Edrin is paid by the smugglers.');
      },
    );

    test('a one-act outline is one request with no last-act line', () async {
      final run = recording([jsonEncode(actReply(1))]);

      final generated = await OutlineGenerator(run.provider)
          .generate(campaign, request());

      expect(run.prompts, hasLength(1));
      expect(run.prompts.single, contains('Write act 1 of 1'));
      expect(run.prompts.single, isNot(contains('This is the last act')));
      expect(run.prompts.single, isNot(contains('already written')));
      expect(run.progress, [(1, 1)]);
      expect(generated.draft.acts.single.title, 'Act 1 title');
    });

    test(
      'merging keeps the request and refuses a request with no campaign',
      () {
        final parts = [
          readOutlineReply(jsonEncode(actReply(1)), request()),
          readOutlineReply(jsonEncode(actReply(2)), request()),
        ];

        final merged = mergeOutlineActs(parts, request(acts: 2));

        expect(merged.draft.campaignId, campaignId);
        expect(merged.draft.version, 1);
        expect(merged.draft.brief, 'Reach the harbour before the storm.');
        expect(merged.draft.acts, hasLength(2));
        expect(
          () => mergeOutlineActs(
            parts,
            OutlineRequest.validate({'mode': 'guided', 'brief': 'Reach it.'}),
          ),
          throwsA(isA<InvalidInputError>()),
        );
      },
    );
  });

  group('the reply template copied back (#1038)', () {
    Map<String, dynamic> sceneOf(Map<String, dynamic> reply) =>
        (reply['acts'] as List).first['scenes'][0] as Map<String, dynamic>;
    Map<String, dynamic> beatOf(Map<String, dynamic> reply) =>
        sceneOf(reply)['beats'][0] as Map<String, dynamic>;

    test('a reply that is only the template is refused', () {
      // The structure as the model is shown it, with one scene and one beat.
      final template = outlineOutputContract.substring(
        outlineOutputContract.indexOf('{"acts"'),
        outlineOutputContract.indexOf('\nGive exactly'),
      );

      expect(
        () => readOutlineReply(template, request(scenes: 1, beats: 1)),
        refused('copies the reply template'),
      );
    });

    test('one placeholder title, objective or label refuses the outline', () {
      final edits = <String, void Function(Map<String, dynamic>)>{
        'an act': (reply) =>
            (reply['acts'] as List).first['title'] = '<act title>',
        'a scene': (reply) =>
            sceneOf(reply)['objective'] = '<what the scene should achieve>.',
        'a beat': (reply) => beatOf(reply)['title'] = ' <Beat Title> ',
        'a possible outcome': (reply) =>
            beatOf(reply)['possible_outcomes'][0]['label'] = '<short name>',
      };
      for (final MapEntry(key: where, value: edit) in edits.entries) {
        final reply = outline();
        edit(reply);

        expect(
          () => readOutlineReply(jsonEncode(reply), request()),
          refused('$where copies the reply template'),
          reason: where,
        );
      }
    });

    test('placeholders in optional text and places are cleared', () {
      final reply = outline();
      (reply['acts'] as List).first['purpose'] = '<what the act is for>';
      sceneOf(reply)['location'] = {
        'name': 'The Gate',
        'description':
            '<what the player may read about the place once they find it>',
      };
      (reply['acts'] as List).first['scenes'][1]['location'] = {
        'name': '<the place where the scene happens>',
      };
      beatOf(reply)
        ..['player_summary'] = '<what the player may be told>'
        ..['director_notes'] = '<director-only guidance>';
      reply['generation_notes'] = ['<optional note about the outline>'];

      final generated = readOutlineReply(jsonEncode(reply), request());

      final draft = generated.draft;
      expect(draft.acts.single.purpose, '');
      expect(draft.beats.first.playerSummary, '');
      expect(draft.beats.first.directorNotes, '');
      expect(draft.generationNotes, isEmpty);
      expect(generated.scenePlaces.values, [
        {'name': 'The Gate'},
      ]);
      expect(generated.repairs, {'placeholder_text_cleared'});
      expect(outlineReplyRepairs.containsAll(generated.repairs), isTrue);
    });

    test('real text with angle brackets is kept', () {
      final reply = outline();
      beatOf(reply)
        ..['title'] = 'The <Black> Gate'
        ..['objective'] = 'Keep the guard count < 3 and > 0.';

      final generated = readOutlineReply(jsonEncode(reply), request());

      expect(generated.draft.beats.first.title, 'The <Black> Gate');
      expect(generated.repairs, isEmpty);
    });
  });
}
