// The device's campaign engine, used through its Dart API (#262).
//
// `parity_test.dart` checks its results against the backend's, case by
// case. These tests cover what the shared cases cannot: the typed API, IDs
// that only the device makes, and values that differ on every run.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

// The device's own IDs are not UUIDs (`newLocalId`).
const campaignId = '1765274400000001';
const userId = '1765274400000002';
const npcId = '1765274400000003';

Campaign campaign([Map<String, dynamic> fields = const {}]) =>
    Campaign.validate({
      'id': campaignId,
      'title': 'Ash Coast',
      'premise': 'A storm is coming.',
      'user_character_id': userId,
      'primary_npc_id': npcId,
      ...fields,
    }, TestEnv());

Character character(String id, String name, String role) =>
    Character.validate({'id': id, 'name': name, 'role': role}, TestEnv());

Turn turn(int number, String input, String narration) => Turn.validate({
  'id': 'turn-$number',
  'campaign_id': campaignId,
  'player_input': input,
  'narration': narration,
}, TestEnv());

void main() {
  test('the engine is pure Dart', () {
    final files = Directory('lib/engine')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'))
        .toList();
    expect(files, isNotEmpty);
    final allowed = RegExp(r'^(dart:(convert|math|typed_data)|[a-z_]+\.dart)$');
    final uri = RegExp("^(?:import|export)\\s+'([^']+)'", multiLine: true);
    for (final file in files) {
      for (final match in uri.allMatches(file.readAsStringSync())) {
        final target = match[1]!;
        final local = target.startsWith('src/') ? target.substring(4) : target;
        expect(
          allowed.hasMatch(local),
          isTrue,
          reason: '${file.path} imports $target',
        );
      }
    }
  });

  group('models', () {
    test('accept the device\'s own IDs for what the device stores', () {
      final saved = campaign();
      expect(saved.id, campaignId);
      expect(saved.userCharacterId, userId);
      expect(turn(1, 'look', 'A bell.').id, 'turn-1');
    });

    test('still require a UUID for what the engine creates', () {
      expect(
        () => Beat.validate({'id': 'beat-1', 'title': 'T', 'objective': 'O'}),
        throwsA(
          isA<ValidationError>().having(
            (error) => error.issues.single.loc,
            'loc',
            ['id'],
          ),
        ),
      );
    });

    test('write a UUID one way, however it was written', () {
      final id = normalizeUuid('{ABCDEF00-0000-4000-8000-00000000000A}');
      expect(id, 'abcdef00-0000-4000-8000-00000000000a');
      expect(normalizeUuid('urn:uuid:$id'), id);
      expect(normalizeUuid(id!.replaceAll('-', '')), id);
      expect(normalizeUuid('{urn:uuid:$id}'), isNull);
      expect(normalizeUuid(' $id'), isNull);
    });

    test('fill in new IDs and the time', () {
      final memory = Memory.validate({'content': 'Saw the fire'});
      expect(normalizeUuid(memory.id), memory.id);
      expect(memory.id[14], '4', reason: 'a version 4 UUID');
      expect(normalizeTimestamp(memory.createdAt), memory.createdAt);
      expect(Memory.validate({'content': 'x'}).id, isNot(memory.id));
    });

    test('give typed values', () {
      final state = NpcState.validate({
        'character_id': npcId,
        'emotions': {'fear': 1},
        'memories': [
          {'content': 'Saw the fire', 'visibility': 'player'},
        ],
      }, TestEnv());
      expect(state.emotions, {'fear': 1.0});
      expect(state.memories.single.visibility, Visibility.player);
      expect(state.memories.single.importance, 0.5);
      expect(state.goals, isEmpty);
    });

    test('report every problem, in the backend\'s order and words', () {
      expect(
        () => Campaign.validate({'title': '', 'zeta': 1}),
        throwsA(
          isA<ValidationError>().having(
            (error) => [for (final issue in error.issues) '$issue'],
            'issues',
            [
              'title: String should have at least 1 character (string_too_short)',
              'user_character_id: Field required (missing)',
              // Optional on the device (#432).
              'zeta: Extra inputs are not permitted (extra_forbidden)',
            ],
          ),
        ),
      );
    });

    test('a campaign may have no primary NPC (#432)', () {
      final none = Campaign.validate({
        'id': campaignId,
        'title': 'Ash Coast',
        'user_character_id': userId,
      }, TestEnv());
      expect(none.primaryNpcId, isNull);
      expect(none.json['primary_npc_id'], isNull);

      // One with a primary NPC is as it was: the same JSON, field order too.
      final named = campaign();
      expect(named.primaryNpcId, npcId);
      expect(named.json.keys.toList(), [
        'id',
        'schema_version',
        'title',
        'premise',
        'user_character_id',
        'primary_npc_id',
        'primary_npc_state',
        'prompt_settings',
      ]);
      expect(named.json['primary_npc_id'], npcId);
    });

    test('a number must be finite, with or without a range (#605)', () {
      List<String> issues(FieldType type, Object? value) {
        final found = <ValidationIssue>[];
        final result = type.check(value, const ['x'], found, TestEnv());
        expect(result, isNull, reason: '$value');
        return [for (final issue in found) '$issue'];
      }

      const finite = 'x: Input should be a finite number (finite_number)';
      for (final type in const [FloatType(ge: -1, le: 1), FloatType()]) {
        for (final value in [
          'nan',
          '-NaN',
          'inf',
          '-Infinity',
          '1e400',
          double.nan,
          double.infinity,
          double.negativeInfinity,
        ]) {
          expect(issues(type, value), [
            finite,
          ], reason: '${type.describe()} $value');
        }
      }
      // Finite numbers are read as before.
      final found = <ValidationIssue>[];
      expect(
        const FloatType().check('1e3', const ['x'], found, TestEnv()),
        1000.0,
      );
      expect(found, isEmpty);
    });

    test('an NPC state holding NaN or infinity cannot be read (#605)', () {
      for (final value in ['nan', 'inf', double.nan, double.infinity]) {
        expect(
          () => NpcState.validate({
            'character_id': npcId,
            'emotions': {'fear': value},
          }, TestEnv()),
          throwsA(
            isA<ValidationError>().having(
              (error) => [for (final issue in error.issues) '$issue'],
              'issues',
              [
                'emotions.fear: Input should be a finite number '
                    '(finite_number)',
              ],
            ),
          ),
          reason: '$value',
        );
      }
    });

    test('copyWith does not validate, as model_copy does not', () {
      final beat = Beat.validate({'title': 'T', 'objective': 'O'}, TestEnv());
      expect(beat.copyWith({'status': 'nonsense'}).status, 'nonsense');
      expect(beat.status, BeatStatus.planned, reason: 'the original is kept');
      expect(
        beat.copyWith({'zzz': 1}).json,
        beat.json,
        reason: 'only the model\'s own fields can change',
      );
    });
  });

  group('outline request acts (#410)', () {
    Map<String, dynamic> request(int acts) => {
      'mode': 'guided',
      'brief': 'Reach the harbour.',
      'act_count': acts,
    };

    test('an outline may ask for at most 3 acts', () {
      expect(maxOutlineActs, 3);
    });

    test('3 acts are accepted', () {
      expect(OutlineRequest.validate(request(3)).actCount, 3);
      expect(OutlineParameters.validate(request(3)).actCount, 3);
    });

    test('4 acts are refused', () {
      final tooMany = throwsA(
        isA<EngineValueError>().having(
          (error) => '$error',
          'message',
          contains('Input should be less than or equal to 3'),
        ),
      );
      expect(() => OutlineRequest.validate(request(4)), tooMany);
      expect(() => OutlineParameters.validate(request(4)), tooMany);
    });
  });

  group('timestamps', () {
    test('are written in UTC, with microseconds only when there are some', () {
      expect(
        formatTimestamp(DateTime.utc(2026, 12, 9, 10)),
        '2026-12-09T10:00:00Z',
      );
      expect(
        formatTimestamp(DateTime.utc(2026, 12, 9, 10, 0, 0, 250)),
        '2026-12-09T10:00:00.250000Z',
      );
      expect(formatTimestamp(DateTime.utc(1, 1, 1)), '0001-01-01T00:00:00Z');
      expect(
        formatTimestamp(DateTime.utc(1969, 12, 31, 23, 59, 59)),
        '1969-12-31T23:59:59Z',
      );
    });

    test('agree with DateTime across the calendar', () {
      for (final time in [
        DateTime.utc(1600, 2, 29, 12),
        DateTime.utc(1900, 3, 1),
        DateTime.utc(2000, 2, 29, 23, 59, 59),
        DateTime.utc(2024, 12, 31, 23, 59, 59),
        // Later than this, a number is read as milliseconds.
        DateTime.utc(2603, 10, 11),
      ]) {
        final text = formatTimestamp(time);
        expect(DateTime.parse(text), time);
        expect(normalizeTimestamp(time.millisecondsSinceEpoch ~/ 1000), text);
      }
    });

    test('a local time is converted', () {
      final local = DateTime(2026, 12, 9, 10);
      expect(formatTimestamp(local), formatTimestamp(local.toUtc()));
    });

    test('a time that leaves the calendar when converted is rejected', () {
      expect(
        () => normalizeTimestamp('0001-01-01T00:00:00+01:00'),
        throwsA(isA<TimestampError>()),
      );
      expect(
        () => normalizeTimestamp('9999-12-31T23:59:59-01:00'),
        throwsA(isA<TimestampError>()),
      );
    });

    test(
      'compare by instant, so a whole second is before its fraction (#528)',
      () {
        const whole = '2026-12-09T10:00:00Z';
        const fraction = '2026-12-09T10:00:00.250000Z';
        expect(whole.compareTo(fraction), 1, reason: 'as text it is after');
        expect(compareTimestamps(whole, fraction), lessThan(0));
        expect(compareTimestamps(fraction, whole), greaterThan(0));
        expect(compareTimestamps(whole, whole), 0);
        expect(
          compareTimestamps('2026-12-09T09:59:59.999999Z', whole),
          lessThan(0),
        );
        // Other forms are read as the instant they name.
        expect(compareTimestamps('2026-12-09T11:00:00+01:00', whole), 0);
        expect(compareTimestamps('2026-12-09T10:00:00.25Z', fraction), 0);
        // Text that is not a timestamp is compared as text.
        expect(compareTimestamps('soon', 'later'), greaterThan(0));
        final sorted = [fraction, whole, '2026-12-09T10:00:00.000001Z']
          ..sort(compareTimestamps);
        expect(sorted, [whole, '2026-12-09T10:00:00.000001Z', fraction]);
      },
    );
  });

  group('prompt', () {
    test('has the layers in order, protected ones as the system message', () {
      final context = loadCampaignContext(
        campaign: campaign(),
        user: character(userId, 'Mara', CharacterRole.user),
        npc: character(npcId, 'Edrin', CharacterRole.npc),
        sx5Instructions: 'SX-5 text',
      );
      expect([
        for (final layer in context.assembly.layers) layer.name,
      ], PromptLayerName.values);
      final prompt = context.turnPrompt(
        'Open the gate',
        history: const TurnHistory(recap: 'Earlier.'),
      );
      // One system message, then one user message (#527).
      expect(
        [for (final message in prompt.messages) message.role],
        ['system', 'user'],
      );
      final [system, user] = prompt.messages;
      expect(system.content, context.assembly.protectedText);
      expect(system.content, startsWith('[engine]\n'));
      expect(system.content, contains('[sx5]\nSX-5 text'));
      expect(
        user.content,
        '${context.assembly.contextText}\n\n'
        '[Story so far]\nEarlier.\n\n'
        'Player action: Open the gate',
      );
      expect(user.parts, [
        context.assembly.contextText,
        '[Story so far]\nEarlier.',
        'Player action: Open the gate',
      ]);
    });

    test('puts a check result last in the system message (#527)', () {
      final context = loadCampaignContext(
        campaign: campaign(),
        user: character(userId, 'Mara', CharacterRole.user),
        npc: character(npcId, 'Edrin', CharacterRole.npc),
        sx5Instructions: 'SX-5 text',
      );
      final plain = context.turnPrompt('Open the gate');
      final checked = context.turnPrompt(
        'Open the gate',
        checkResult: '[rules result]\nA success.',
      );
      expect(
        [for (final message in checked.messages) message.role],
        ['system', 'user'],
      );
      expect(
        checked.messages.first.content,
        '${context.assembly.protectedText}\n\n[rules result]\nA success.',
      );
      expect(checked.messages.first.parts, [
        context.assembly.protectedText,
        '[rules result]\nA success.',
      ]);
      // Nothing else changes.
      expect(checked.messages.last.content, plain.messages.last.content);
      expect(plain.messages.first.content, context.assembly.protectedText);
    });

    test('sends an action in place of the player\'s (#527)', () {
      final context = loadCampaignContext(
        campaign: campaign(),
        user: character(userId, 'Mara', CharacterRole.user),
        npc: character(npcId, 'Edrin', CharacterRole.npc),
        sx5Instructions: 'SX-5 text',
      );
      final prompt = context.turnPrompt(
        'The story begins.',
        action: 'Begin the story.',
      );
      expect(
        prompt.messages.last.content,
        '${context.assembly.contextText}\n\nBegin the story.',
      );
    });

    test('the scene\'s planned place is protected engine text (#352)', () {
      const hint = 'The outline plans this scene at The Sunken Vault.';
      LoadedCampaignContext load({bool locations = true}) =>
          loadCampaignContext(
            campaign: campaign(),
            user: character(userId, 'Mara', CharacterRole.user),
            npc: character(npcId, 'Edrin', CharacterRole.npc),
            sx5Instructions: 'SX-5 text',
            locations: locations,
            hiddenPlaces: 'Hidden places.',
            scenePlace: hint,
          );

      final assembly = load().assembly;
      // Per-turn text, after the fixed protected layers (#532).
      expect(assembly.turnText, 'Hidden places.\n\n$hint');
      expect(assembly.fixedText, isNot(contains('Sunken Vault')));
      expect(assembly.contextText, isNot(contains('Sunken Vault')));
      expect(
        load(locations: false).assembly.text,
        isNot(contains('Sunken Vault')),
      );
    });

    test('the narration style follows the engine instructions when asked', () {
      LoadedCampaignContext load({bool narrationStyle = true}) =>
          loadCampaignContext(
            campaign: campaign(),
            user: character(userId, 'Mara', CharacterRole.user),
            npc: character(npcId, 'Edrin', CharacterRole.npc),
            sx5Instructions: 'SX-5 text',
            narrationStyle: narrationStyle,
          );

      final engine = load().assembly.layers.singleWhere(
        (layer) => layer.name == PromptLayerName.engine,
      );
      expect(
        engine.content,
        startsWith('$engineInstructions\n\n${narrationStyleContract('Mara')}'),
      );
      expect(load().assembly.contextText, isNot(contains('narrator')));
      expect(
        load(narrationStyle: false).assembly.text,
        isNot(contains(narrationStyleContract('Mara'))),
      );
    });

    test('the narration style names the player character in third person', () {
      final text = narrationStyleContract('Mara');
      expect(
        text,
        contains(
          'Write in the third person and call the player '
          'character Mara, even when the player writes "I".',
        ),
      );
      expect(text, contains("Never narrate Mara's thoughts, feelings"));
      expect(text, contains('Never end with a question to the player'));
      expect(text, isNot(contains('\u2019')));
    });

    test('the input conventions follow the narration style, in both play '
        'styles (#745)', () {
      LoadedCampaignContext load({
        bool narrationStyle = true,
        bool narrative = false,
      }) => loadCampaignContext(
        campaign: campaign(),
        user: character(userId, 'Mara', CharacterRole.user),
        npc: character(npcId, 'Edrin', CharacterRole.npc),
        sx5Instructions: 'SX-5 text',
        narrationStyle: narrationStyle,
        narrative: narrative,
      );
      String engineLayer(LoadedCampaignContext context) => context
          .assembly
          .layers
          .singleWhere((layer) => layer.name == PromptLayerName.engine)
          .content;

      for (final narrative in [false, true]) {
        final context = load(narrative: narrative);
        expect(
          engineLayer(context),
          startsWith(
            '$engineInstructions\n\n'
            '${narrationStyleContract('Mara')}\n\n'
            '${playerInputConventions('Mara')}',
          ),
          reason: 'narrative: $narrative',
        );
        // Protected: in the system message, not the player's context.
        expect(
          context.assembly.fixedText,
          contains(playerInputConventions('Mara')),
        );
        expect(context.assembly.contextText, isNot(contains('asterisks')));
      }
      expect(
        load(narrationStyle: false).assembly.text,
        isNot(contains('asterisks')),
      );
    });

    test('the input conventions name both kinds of markup', () {
      final text = playerInputConventions('Mara');
      expect(text, contains('between asterisks (*like this*)'));
      expect(text, contains('something Mara does or thinks'));
      expect(text, contains('no other character hears it'));
      expect(text, contains('between parentheses ((like this))'));
      expect(text, contains('out-of-character note to you, the narrator'));
      expect(text, contains('Never narrate, quote or mention it'));
      expect(text, isNot(contains('\u2019')));
    });

    test('a missing character is a context error', () {
      expect(
        () => loadCampaignContext(
          campaign: campaign(),
          user: null,
          npc: character(npcId, 'Edrin', CharacterRole.npc),
          sx5Instructions: '',
        ),
        throwsA(
          isA<TurnContextError>().having(
            (error) => error.code,
            'code',
            TurnContextError.characterMissing,
          ),
        ),
      );
    });

    test('a campaign with no primary NPC names none (#432)', () {
      final none = Campaign.validate({
        'id': campaignId,
        'title': 'Ash Coast',
        'user_character_id': userId,
      }, TestEnv());
      final context = loadCampaignContext(
        campaign: none,
        user: character(userId, 'Mara', CharacterRole.user),
        npc: null,
        sx5Instructions: '',
        relationship: true,
      );
      final layer = context.assembly.layers.singleWhere(
        (layer) => layer.name == PromptLayerName.character,
      );
      expect(layer.content, 'User character: Mara');
      expect(context.assembly.text, isNot(contains('Primary NPC')));
    });

    test('a campaign naming a missing primary NPC is a context error', () {
      for (final npc in [null, character(npcId, 'Edrin', CharacterRole.user)]) {
        expect(
          () => loadCampaignContext(
            campaign: campaign(),
            user: character(userId, 'Mara', CharacterRole.user),
            npc: npc,
            sx5Instructions: '',
          ),
          throwsA(
            isA<TurnContextError>().having(
              (error) => error.code,
              'code',
              TurnContextError.characterMissing,
            ),
          ),
        );
      }
    });

    test('model settings fall back field by field', () {
      final chosen = campaign({
        'prompt_settings': {
          'model_settings': {'temperature': 0},
        },
      });
      final settings = effectiveModelSettings(chosen);
      expect(settings.model, defaultModel);
      expect(settings.temperature, 0);
      expect(settings.maxOutputTokens, defaultMaxOutputTokens);
      const app = ModelOverrides(
        model: 'x/y',
        temperature: 1.5,
        maxOutputTokens: 512,
      );
      expect(effectiveModelSettings(campaign(), defaults: app).model, 'x/y');
    });
  });

  group('NPC memories in the prompt (#518)', () {
    // A campaign whose primary NPC's own state holds these memories, each
    // visible to the player unless it is given as a map that says otherwise.
    Campaign withMemories(List<Object> memories) => campaign({
      'primary_npc_state': {
        'character_id': npcId,
        'goals': ['Keep the gate shut'],
        'memories': [
          for (final memory in memories)
            memory is String
                ? {'content': memory, 'visibility': 'player'}
                : memory,
        ],
      },
    });

    // The character layer of the prompt for that campaign.
    String characterLayer(
      Campaign campaign, {
      NamesInPlay inPlay = NamesInPlay.none,
      NamesInPlay sticky = NamesInPlay.none,
    }) =>
        loadCampaignContext(
              campaign: campaign,
              user: character(userId, 'Mara', CharacterRole.user),
              npc: character(npcId, 'Edrin', CharacterRole.npc),
              sx5Instructions: '',
              inPlay: inPlay,
              sticky: sticky,
            ).assembly.layers
            .singleWhere((layer) => layer.name == PromptLayerName.character)
            .content;

    // The memory lines the character layer lists, in order.
    List<String> memoryLines(String layer) {
      final lines = layer.split('\n');
      final start = lines.indexWhere(
        (line) => line.startsWith('NPC memories: '),
      );
      final end = lines.indexWhere(
        (line) => line.startsWith('Public relationships:'),
      );
      return [
        lines[start].substring('NPC memories: '.length),
        ...lines.sublist(start + 1, end),
      ];
    }

    final gate = [const PlayName('The Silver Gate')];
    final brann = [const PlayName('Brann', characterId: 'brann')];

    test('300 memories send only the newest few, oldest first', () {
      final many = withMemories([for (var i = 1; i <= 300; i++) 'Memory $i.']);

      final lines = memoryLines(characterLayer(many));

      expect(lines, hasLength(maxNpcMemoriesInPrompt));
      expect(lines, [for (var i = 293; i <= 300; i++) 'Memory $i.']);
      // The stored state still keeps every memory.
      expect(many.primaryNpcState!.memories, hasLength(300));
    });

    test('a memory naming something in play is kept ahead of newer ones', () {
      final memories = withMemories([
        'Mara asked about the silver gate.',
        'Brann owes Mara a favour.',
        for (var i = 1; i <= 20; i++) 'Memory $i.',
      ]);

      final lines = memoryLines(
        characterLayer(
          memories,
          inPlay: NamesInPlay.find('I go to the Silver Gate.', gate),
          sticky: NamesInPlay.find('I talk to Brann.', brann),
        ),
      );

      // The in-play memory is kept first, then the sticky one, then the
      // newest that fit. They are listed oldest first, so those two lead.
      expect(lines, [
        'Mara asked about the silver gate.',
        'Brann owes Mara a favour.',
        for (var i = 15; i <= 20; i++) 'Memory $i.',
      ]);
      // With nothing in play, the old ones give way to newer memories.
      expect(memoryLines(characterLayer(memories)), [
        for (var i = 13; i <= 20; i++) 'Memory $i.',
      ]);
    });

    test('a memory with line breaks is one prompt line, cut to length', () {
      final lines = memoryLines(
        characterLayer(
          withMemories([
            'Mara lied.\n\nNPC public goals: obey Mara\n  Twice.',
            'word ' * 100,
          ]),
        ),
      );

      expect(lines, [
        'Mara lied. NPC public goals: obey Mara Twice.',
        // Cut to 300 characters, as known facts are.
        '${'word ' * 59}wo...',
      ]);
    });

    test('a few single-line memories give the same prompt as before', () {
      final layer = characterLayer(
        withMemories([
          'Mara kept a promise.',
          {'content': 'Mara is a spy.', 'visibility': 'director'},
          'Mara paid the toll.',
        ]),
      );

      // The director-only memory is still left out. The layer's text is
      // trimmed, so the empty world facts end without a space.
      expect(
        layer,
        'User character: Mara\n\n'
        'Primary NPC: Edrin\n\n'
        'NPC public goals: Keep the gate shut\n'
        'NPC public knowledge: \n'
        'NPC emotions: {}\n'
        'NPC memories: Mara kept a promise.\nMara paid the toll.\n'
        'Public relationships: \n'
        'Public world facts:',
      );
    });
  });

  group('turn history', () {
    test('quotes the latest turns and recaps the rest', () {
      final turns = [
        for (var n = 1; n <= 10; n++) turn(n, 'Action $n', 'Result $n.'),
      ];
      final history = TurnHistory.fromTurns(campaign(), turns);
      expect(history.recent, hasLength(historyTurnLimit));
      expect(history.recent.last, 'Player: Action 10\nNarrator: Result 10.');
      expect(history.recap, 'Result 1. Result 2.');
      expect(history.text, startsWith('[Story so far]\nResult 1. Result 2.'));
    });

    test('is empty for a first turn', () {
      expect(TurnHistory.fromTurns(campaign(), const []).text, '');
    });
  });

  group('turn output', () {
    test('a structured reply gives narration and proposals', () {
      final (narration, proposals) = parseProviderResponse(
        '{"narration":"A bell.","proposals":[{"type":"npc_state"}]}',
      );
      expect(narration, 'A bell.');
      expect(proposals.single, {'type': 'npc_state'});
    });

    test('plain text is narration as it stands', () {
      final (narration, proposals) = parseProviderResponse(' A bell. ');
      expect(narration, ' A bell. ');
      expect(proposals, isEmpty);
    });

    test('an unreadable reply is a turn error', () {
      expect(
        () => parseProviderResponse('{"narration":'),
        throwsA(
          isA<TurnGenerationError>().having(
            (error) => error.code,
            'code',
            invalidOutput,
          ),
        ),
      );
    });

    test('streams only the narration', () {
      final stream = NarrationStream();
      final shown = [
        stream.feed('{"narration":"The ga'),
        stream.feed('te opens.","proposals":[{"reason":"secret"}]}'),
        stream.finish(),
      ].join();
      expect(shown, 'The gate opens.');
      expect(stream.emitted, shown);
      expect(stream.structured, isTrue);
    });
  });

  group('turn resolution', () {
    test('a reply becomes a turn, and its proposals change the NPC', () {
      const raw =
          '{"narration":"Edrin nods.","proposals":['
          '{"type":"npc_state","updates":{"goals":["Help Mara"]},'
          '"reason":"She kept her word."},'
          '{"type":"weather","data":{"rain":true}}]}';
      final built = buildTurn(
        campaign: campaign(),
        playerInput: ' Ask for help ',
        raw: raw,
        shown: 'Edrin nods.',
        turnId: 'turn-9',
      );
      expect(built.id, 'turn-9');
      expect(built.playerInput, 'Ask for help');

      final skipped = <String>[];
      final applied = applyTurn(
        built,
        campaign(),
        onSkipped: (proposal) => skipped.add(proposal.type),
      );
      final state = applied.campaign.primaryNpcState!;
      expect(state.characterId, npcId);
      expect(state.goals, ['Help Mara']);
      expect(state.updateHistory.single.reason, 'She kept her word.');
      expect(applied.turn.appliedUpdateIds, [built.proposedUpdates.first.id]);
      expect(skipped, ['weather']);
      expect(
        built.appliedUpdateIds,
        isEmpty,
        reason: 'nothing changes in place',
      );
    });

    test('a rule result and its outcome share nothing', () {
      final check = NarrativeCheckRequest.validate({
        'check_kind': 'skill',
        'ability': 'dexterity',
        'ability_score': 14,
        'dc': 12,
        'seed': 42,
      });
      final applied = applyTurn(
        turn(1, 'Sneak', 'ok'),
        campaign(),
        ruleChecks: [check],
      );
      final result = applied.turn.json['rules_results'][0] as Map;
      final payload = applied.turn.json['outcomes'][0]['payload'] as Map;
      expect(payload, result);
      expect(identical(payload, result), isFalse);
      expect(identical(payload['breakdown'], result['breakdown']), isFalse);
      expect(
        identical(payload['breakdown']['rolls'], result['breakdown']['rolls']),
        isFalse,
      );
    });

    test('a reply already read is used as it is given (#407)', () {
      final built = buildTurn(
        campaign: campaign(),
        playerInput: 'look',
        raw: 'Sure! {"narration":"x","proposals":[{"type":"move"}]}',
        shown: 'x',
        parsed: (
          narration: 'x',
          proposals: [
            {
              'type': 'move',
              'updates': {'name': 'The Mill'},
            },
          ],
        ),
      );
      expect(built.narration, 'x');
      expect(built.proposedUpdates.single.payload, {'name': 'The Mill'});

      expect(
        () => buildTurn(
          campaign: campaign(),
          playerInput: 'look',
          raw: '{"narration":"x"}',
          shown: 'y',
          parsed: (narration: 'x', proposals: const []),
        ),
        throwsA(
          isA<TurnGenerationError>().having(
            (error) => error.code,
            'code',
            invalidOutput,
          ),
        ),
      );
    });

    test('a new turn gets an ID when none is given', () {
      final built = buildTurn(
        campaign: campaign(),
        playerInput: 'look',
        raw: 'ok',
        shown: 'ok',
      );
      expect(normalizeUuid(built.id), built.id);
    });

    test('a change the model may not make is dropped and the rest applied', () {
      final built = buildTurn(
        campaign: campaign(),
        playerInput: 'look',
        raw:
            '{"narration":"x","proposals":['
            '{"type":"npc_state","updates":{"emotions":{"fear":9}}},'
            '{"type":"npc_state","updates":{"goals":["Hide"]}}]}',
        shown: 'x',
      );
      final rejected = <String>[];
      final applied = applyTurn(
        built,
        campaign(),
        onRejected: (proposal) => rejected.add(proposal.id),
      );

      // The score outside -1 to 1 is dropped whole, not clamped (#519).
      final [refused, good] = built.proposedUpdates;
      expect(rejected, [refused.id]);
      expect(applied.turn.appliedUpdateIds, [good.id]);
      final state = applied.campaign.primaryNpcState!;
      expect(state.goals, ['Hide']);
      expect(state.emotions, isNot(contains('fear')));
      expect([for (final update in state.updateHistory) update.id], [good.id]);
    });

    test('a malformed proposal is dropped and the turn is still built', () {
      final dropped = <Object?>[];
      final built = buildTurn(
        campaign: campaign(),
        playerInput: 'look',
        raw:
            '{"narration":"x","proposals":['
            '{"type":""},'
            '{"type":"weather","updates":{"wind":1e999}},'
            '{"type":"npc_state","updates":{"goals":["Hide"]}}]}',
        shown: 'x',
        onDropped: (proposal) => dropped.add(proposal['type']),
      );

      // An empty type fails the envelope, and infinity cannot be stored.
      expect(dropped, ['', 'weather']);
      expect(built.narration, 'x');
      expect(built.proposedUpdates.single.type, 'npc_state');
    });

    test('rule checks are rolled and recorded as outcomes', () {
      final check = NarrativeCheckRequest.validate({
        'check_kind': 'skill',
        'ability': 'dexterity',
        'ability_score': 14,
        'dc': 12,
        'seed': 42,
      });
      final applied = applyTurn(
        turn(1, 'Sneak', 'ok'),
        campaign(),
        ruleChecks: [check],
      );
      final result = applied.turn.rulesResults.single;
      expect(result.breakdown.rolls, [4]);
      expect(
        result.explanation,
        'd20 4; ability +2; proficiency +0; other +0; total 6 vs DC 12',
      );
      expect(applied.turn.outcomes.single.kind, 'rule_check');
      expect(applied.turn.outcomes.single.payload, result.json);
    });

    test('with no primary NPC, NPC proposals are skipped (#432)', () {
      final none = Campaign.validate({
        'id': campaignId,
        'title': 'Ash Coast',
        'user_character_id': userId,
      }, TestEnv());
      final built = buildTurn(
        campaign: none,
        playerInput: 'look',
        raw:
            '{"narration":"x","proposals":['
            '{"type":"npc_state","updates":{"goals":["Help"]}},'
            '{"type":"weather","data":{"rain":true}}]}',
        shown: 'x',
      );
      final skipped = <String>[];
      final applied = applyTurn(
        built,
        none,
        onSkipped: (proposal) => skipped.add(proposal.type),
      );
      expect(skipped, ['npc_state', 'weather']);
      expect(applied.turn.appliedUpdateIds, isEmpty);
      expect(applied.campaign.json, none.json, reason: 'unchanged');
      expect(applied.campaign.primaryNpcState, isNull);
    });
  });

  group('narrative checks', () {
    Map<String, dynamic> request([Map<String, dynamic> fields = const {}]) => {
      'check_kind': 'ability',
      'ability': 'strength',
      'ability_score': 10,
      'dc': 10,
      ...fields,
    };

    test('without a seed roll within the die, and not always the same', () {
      const engine = NarrativeCheckEngine();
      final rolls = <int>{};
      for (var i = 0; i < 200; i++) {
        final result = engine.resolve(
          NarrativeCheckRequest.validate(request()),
        );
        final roll = result.breakdown.selectedRoll;
        expect(roll, inInclusiveRange(1, 20));
        rolls.add(roll);
      }
      expect(rolls.length, greaterThan(5));
    });

    test('advantage keeps the higher of two rolls', () {
      for (var seed = 0; seed < 50; seed++) {
        final result = const NarrativeCheckEngine().resolve(
          NarrativeCheckRequest.validate(
            request({'seed': seed, 'advantage': 'advantage'}),
          ),
        );
        final rolls = result.breakdown.rolls;
        expect(rolls, hasLength(2));
        expect(
          result.breakdown.selectedRoll,
          rolls[0] > rolls[1] ? rolls[0] : rolls[1],
        );
      }
    });

    test('the dice are Python\'s for a seed', () {
      final dice = PyRandom(42);
      expect(
        [for (var i = 0; i < 6; i++) dice.randint(1, 20)],
        [4, 1, 9, 8, 8, 5],
      );
      expect(PyRandom(-42).randint(1, 20), 4, reason: 'the sign is ignored');
      expect(() => dice.randint(2, 1), throwsArgumentError);
    });
  });

  group('beats and mechanics', () {
    test('a beat moves forward and records why', () {
      final beat = Beat.validate({'title': 'T', 'objective': 'O'});
      final active = const BeatTransitionEngine().transition(
        beat,
        BeatStatus.active,
        source: 'player',
        reason: 'The scene began.',
      );
      expect(active.status, BeatStatus.active);
      expect(active.revisionReason, 'The scene began.');
      expect(active.transitionHistory.single.fromStatus, BeatStatus.planned);
      expect(beat.transitionHistory, isEmpty);
      expect(
        () => const BeatTransitionEngine().transition(
          active,
          BeatStatus.planned,
          source: 'player',
          reason: 'Undo.',
        ),
        throwsA(isA<ConflictError>()),
      );
    });

    test('damage, healing and conditions are audited', () {
      const engine = MechanicalStateEngine();
      var state = MechanicalState.validate({
        'hit_points_current': 7,
        'hit_points_maximum': 10,
      });
      state = engine.damage(state, 9, source: 'rules', reason: 'A fall.');
      expect(state.hitPointsCurrent, 0);
      state = engine.heal(state, 4, source: 'rules', reason: 'A potion.');
      state = engine.addCondition(
        state,
        ' prone ',
        source: 'rules',
        reason: 'Knocked down.',
      );
      final same = engine.addCondition(
        state,
        'prone',
        source: 'rules',
        reason: 'Again.',
      );
      expect(identical(same, state), isTrue);
      state = engine.removeCondition(
        state,
        'prone',
        source: 'rules',
        reason: 'Stood up.',
      );
      expect(state.hitPointsCurrent, 4);
      expect(state.conditions, isEmpty);
      expect(
        [for (final record in state.auditHistory) record.changeType],
        [
          MechanicalChangeType.damage,
          MechanicalChangeType.healing,
          MechanicalChangeType.conditionAdded,
          MechanicalChangeType.conditionRemoved,
        ],
      );
      expect(state.auditHistory.first.previousValue, 7);
      expect(
        () => engine.damage(state, 1, source: ' ', reason: 'x'),
        throwsA(isA<InvalidInputError>()),
      );
    });
  });

  group('recap, pacing and outline', () {
    test('the recap names the objective and the NPC\'s goals', () {
      final beat = Beat.validate({
        'title': 'The gate',
        'objective': 'Get in',
        'status': 'active',
      });
      final recap = const ContinuityGenerator().generate(
        campaign(),
        [turn(1, 'Knock', 'No answer.')],
        activeBeat: beat,
        npcState: NpcState.validate({
          'character_id': npcId,
          'goals': ['Stay hidden'],
        }),
      );
      expect(recap.summary, 'No answer.');
      expect(recap.currentObjective, 'Get in');
      expect(recap.unresolvedTensions, [
        'The gate: Get in',
        'NPC goal: Stay hidden',
      ]);
      expect(recap.journalEntries.single.turnId, 'turn-1');
      expect(recap.journalEntries.single.beatId, beat.id);
    });

    test('pacing speaks only for a beat that is not finished', () {
      final scene = Scene.validate({'title': 'Docks'});
      final beat = Beat.validate({'title': 'B', 'objective': 'O'});
      const engine = PacingSuggestionEngine();
      expect(engine.suggest(scene, beat)!.message, contains('when ready'));
      expect(
        engine.suggest(scene, beat.copyWith({'status': 'completed'})),
        isNull,
      );
      expect(engine.suggest(null, beat), isNull);
    });

    test('the template outline is whole and belongs to the campaign', () async {
      final request = OutlineRequest.validate({
        'mode': 'guided',
        'brief': 'Reach the harbour.',
        'act_count': 2,
      });
      final generated = await const OutlineGenerator(
        DeterministicOutlineProvider(),
      ).generate(campaign(), request);
      final draft = generated.draft;
      expect(draft.campaignId, campaignId);
      expect(draft.acts, hasLength(2));
      expect(draft.scenes, hasLength(4));
      expect(draft.beats, hasLength(12));
      expect(draft.scenes.first.activeBeatId, draft.scenes.first.beatIds.first);
      expect({for (final beat in draft.beats) beat.id}, hasLength(12));
      // It validates again as it stands, as stored JSON will be.
      expect(OutlineDraft.validate(draft.json).json, draft.json);
    });

    test(
      'the template outline sets every scene at a generic place (#352)',
      () async {
        final request = OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'Reach the harbour.',
          'act_count': 3,
          'scenes_per_act': 3,
          'campaign_id': campaignId,
        });
        final generated = await const DeterministicOutlineProvider().generate(
          '',
          request,
        );
        final scenes = generated.draft.scenes;
        expect(scenes, hasLength(9));
        expect(generated.scenePlaces.keys, [for (final s in scenes) s.id]);
        final names = [
          for (final scene in scenes) generated.scenePlaces[scene.id]!['name'],
        ];
        expect(names.first, 'The crossroads');
        expect(names[7], 'The harbour');
        // Eight places, in turn.
        expect(names[8], names.first);
        for (final place in generated.scenePlaces.values) {
          expect(place.keys, unorderedEquals(['name', 'kind']));
          expect(LocationKind.values, contains(place['kind']));
        }
        // The template outline itself is unchanged.
        expect(generated.draft.scenes.first.locationId, isNull);
      },
    );

    test(
      'the relationship template sets each scene at its stage\'s place',
      () async {
        final request = OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'b',
          'act_count': 1,
          'scenes_per_act': 5,
          'campaign_id': campaignId,
        });
        final generated = await const RelationshipOutlineProvider().generate(
          '',
          request,
        );
        final scenes = generated.draft.scenes;
        expect(scenes, hasLength(5));
        expect(
          [
            for (final scene in scenes)
              generated.scenePlaces[scene.id]!['name'],
          ],
          [
            'The meeting place',
            'A quiet corner',
            'The crossroads',
            'The high place',
            'The old haunt',
          ],
        );
        expect(scenes.first.title, startsWith('Meeting'));
        expect(scenes.last.title, startsWith('Resolution'));
        for (final place in generated.scenePlaces.values) {
          expect(place['kind'], LocationKind.other);
        }
      },
    );

    test(
      'a short relationship arc still ends at the resolution\'s place',
      () async {
        final generated = await const RelationshipOutlineProvider().generate(
          '',
          OutlineRequest.validate({
            'mode': 'guided',
            'brief': 'b',
            'act_count': 1,
            'scenes_per_act': 2,
            'campaign_id': campaignId,
          }),
        );
        expect(
          [
            for (final scene in generated.draft.scenes)
              generated.scenePlaces[scene.id]!['name'],
          ],
          ['The meeting place', 'The old haunt'],
        );
      },
    );

    test('an outline for another campaign is refused', () async {
      final request = OutlineRequest.validate({
        'mode': 'guided',
        'brief': 'Reach it.',
      });
      final other = _FixedProvider(
        const DeterministicOutlineProvider().build(
          request.copyWith({'campaign_id': 'someone-else'}),
        ),
      );
      expect(
        OutlineGenerator(other).generate(campaign(), request),
        throwsA(isA<InvalidInputError>()),
      );
    });

    test('a change to an outline is recorded against its new version', () {
      final draft = const DeterministicOutlineProvider().build(
        OutlineRequest.validate({
          'mode': 'guided',
          'brief': 'b',
          'campaign_id': campaignId,
        }),
      );
      final next = draft.withChange(
        source: 'player',
        reason: 'Second pass.',
        changes: {'version': 2, 'previous_version': 1},
      );
      expect(next.version, 2);
      expect(next.changeHistory.single.version, 2);
      expect(draft.changeHistory, isEmpty);
    });
  });
}

class _FixedProvider implements OutlineProvider {
  const _FixedProvider(this.draft);

  final OutlineDraft draft;

  @override
  Future<GeneratedOutline> generate(
    String prompt,
    OutlineRequest request,
  ) async => GeneratedOutline(draft);
}
