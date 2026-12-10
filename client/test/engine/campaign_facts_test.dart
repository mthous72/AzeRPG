// Turns propose memories, relationships and world facts that belong to the
// campaign (#241): the engine checks each one, keeps the good ones and
// leaves the rest out.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

final ari = Character.validate({
  'id': 'pc',
  'name': 'Ari',
  'role': 'user',
  'description': 'A courier.',
});

final edrin = Character.validate({
  'id': 'npc',
  'name': 'Edrin',
  'role': 'npc',
  'description': 'The harbour master.',
});

const names = {'pc': 'Ari', 'npc': 'Edrin'};

Map<String, dynamic> remember(Map<String, dynamic> updates) =>
    {'type': 'memory', 'updates': updates, 'reason': 'It happened.'};

Map<String, dynamic> relate(Map<String, dynamic> updates) =>
    {'type': 'relationship', 'updates': updates, 'reason': 'It happened.'};

Map<String, dynamic> establish(Map<String, dynamic> updates) =>
    {'type': 'world_fact', 'updates': updates, 'reason': 'It happened.'};

Turn turn(List<Map<String, dynamic>> proposals, {String id = 'turn-1'}) =>
    Turn.validate({
      'id': id,
      'campaign_id': 'c',
      'player_input': 'talk to Edrin',
      'narration': 'Edrin nods.',
      'proposed_updates': proposals,
    });

FactChanges apply(List<Map<String, dynamic>> proposals,
        {List<CampaignFact> existing = const [], EngineEnv? env}) =>
    applyFactProposals(turn(proposals),
        characters: [ari, edrin], existing: existing, env: env ?? TestEnv());

void main() {
  group('a memory', () {
    test('belongs to the character it names, by name or ID', () {
      final changes = apply([
        remember({
          'character': ' edrin ',
          'content': 'Ari paid the toll.',
          'visibility': 'player',
          'importance': 0.8,
        }),
        remember({'character': 'pc', 'content': 'The toll was high.'}),
      ]);

      expect(changes.rejected, isEmpty);
      expect(changes.appliedIds, hasLength(2));
      final [first, second] = changes.recorded;
      expect(first.kind, FactKind.memory);
      expect(first.ownerId, 'npc');
      expect(first.campaignId, 'c');
      final memory = first.record as Memory;
      expect(memory.content, 'Ari paid the toll.');
      expect(memory.importance, 0.8);
      expect(memory.sourceTurnId, 'turn-1');
      expect(memory.createdAt, '2001-01-01T00:00:00Z');
      expect(first.rowId, 'c:${memory.id}');
      expect(second.ownerId, 'pc');
      // A fact whose visibility is not given is the director's.
      expect(second.visibility, Visibility.director);
      expect(second.playerVisible, isFalse);
    });

    test('is refused when it is already recorded for the character', () {
      final first = apply([
        remember({'character': 'Edrin', 'content': 'Ari paid the toll.'}),
      ]).recorded;

      final changes = apply([
        remember({'character': 'Edrin', 'content': '  ari paid  THE toll. '}),
        remember({'character': 'Ari', 'content': 'Ari paid the toll.'}),
      ], existing: first);

      expect([for (final r in changes.rejected) r.problem],
          ['it is already recorded']);
      expect(changes.recorded.single.ownerId, 'pc');
    });
  });

  group('a relationship', () {
    test('belongs to its subject and is updated in place', () {
      final first = apply([
        relate({
          'from': 'Edrin',
          'to': 'Ari',
          'value': -0.3,
          'label': 'distrusts the courier',
          'visibility': 'player',
        }),
      ]);
      final relationship = first.recorded.single.record as Relationship;
      expect(first.recorded.single.ownerId, 'npc');
      expect(relationship.subjectId, 'npc');
      expect(relationship.objectId, 'pc');

      final later = applyFactProposals(
        turn([
          relate({'from': 'Edrin', 'to': 'Ari', 'value': 0.7}),
        ], id: 'turn-2'),
        characters: [ari, edrin],
        existing: first.recorded,
        env: TestEnv('b'),
      );

      final changed = later.recorded.single.record as Relationship;
      expect(changed.id, relationship.id);
      expect(changed.value, 0.7);
      expect(changed.updatedAt, '2002-02-02T00:00:00Z');
      expect(changed.sourceTurnId, 'turn-2');
    });

    test('in one turn, the last change to a pair is the one kept', () {
      final changes = apply([
        relate({'from': 'Ari', 'to': 'Edrin', 'value': 0.1}),
        relate({'from': 'Ari', 'to': 'Edrin', 'value': 0.5}),
      ]);

      expect(changes.appliedIds, hasLength(2));
      expect((changes.recorded.single.record as Relationship).value, 0.5);
    });

    test('is refused unless it names two characters and a value', () {
      final changes = apply([
        relate({'from': 'Ari', 'to': 'Ari', 'value': 0.1}),
        relate({'from': 'Ari', 'to': 'Mara', 'value': 0.1}),
        relate({'from': 'Ari', 'to': 'Edrin'}),
        relate({'from': 'Ari', 'to': 'Edrin', 'value': 3}),
        relate({'to': 'Edrin', 'value': 0.1}),
      ]);

      expect(changes.recorded, isEmpty);
      expect([
        for (final r in changes.rejected) r.problem
      ], [
        'a character cannot relate to itself',
        'its "to" is not a character of the campaign',
        'it has no value',
        'not a valid change',
        'it names no "from" character',
      ]);
    });
  });

  group('a world fact', () {
    test('belongs to no one, and is refused when already known', () {
      final first = apply([
        establish({
          'statement': 'The harbour closes at dusk.',
          'status': 'known',
          'visibility': 'player',
        }),
      ]);
      expect(first.recorded.single.ownerId, isNull);
      expect(first.recorded.single.kind, FactKind.worldFact);

      final again = apply([
        establish({'statement': 'the harbour closes at dusk.'}),
      ], existing: first.recorded);
      expect(again.recorded, isEmpty);
      expect(again.rejected.single.problem, 'it is already recorded');
    });

    test('that is private is never for the player to know', () {
      final fact = apply([
        establish({
          'statement': 'Edrin smuggles salt.',
          'status': 'private',
          'visibility': 'player',
        }),
      ]).recorded.single;

      expect(fact.playerVisible, isFalse);
    });
  });

  group('a proposal', () {
    test('with fields a fact does not have is refused', () {
      final changes = apply([
        remember({'character': 'Ari', 'content': 'x', 'secret': true}),
        establish({'statement': 'x', 'character': 'Ari'}),
      ]);

      expect(changes.recorded, isEmpty);
      expect([for (final r in changes.rejected) r.problem],
          everyElement('it has fields a fact does not'));
    });

    test('the model of the fact refuses is refused', () {
      final changes = apply([
        remember({'character': 'Ari', 'content': ''}),
        remember({'character': 'Ari', 'content': 'x', 'visibility': 'all'}),
        establish({'statement': 'x', 'status': 'rumoured'}),
        remember({'character': 'Ari', 'content': 'x', 'importance': 2}),
      ]);

      expect(changes.recorded, isEmpty);
      expect([for (final r in changes.rejected) r.problem],
          List.filled(4, 'not a valid change'));
    });

    test('beyond the limit of a turn is left out', () {
      final changes = apply([
        for (var i = 0; i < maxFactsPerTurn + 2; i++)
          establish({'statement': 'Fact $i.'}),
      ]);

      expect(changes.recorded, hasLength(maxFactsPerTurn));
      expect([for (final r in changes.rejected) r.problem],
          List.filled(2, 'more than $maxFactsPerTurn in a turn'));
    });

    test('of another type is ignored', () {
      final changes = apply([
        {
          'type': 'npc_state',
          'updates': {
            'goals': ['Wait']
          }
        },
        {
          'type': 'beat_transition',
          'updates': {'status': 'completed'}
        },
      ]);

      expect(changes.recorded, isEmpty);
      expect(changes.rejected, isEmpty);
    });

    test('never puts the model text in the reason it was refused', () {
      final changes = apply([
        remember({'character': 'Secret Name', 'content': 'Secret text'}),
      ]);

      expect(changes.rejected.single.problem, isNot(contains('Secret')));
    });
  });

  group('the summaries', () {
    test('say what the player may know in plain words', () {
      final changes = apply([
        remember({
          'character': 'Edrin',
          'content': 'Ari paid the toll.',
          'visibility': 'player',
        }),
        relate({
          'from': 'Edrin',
          'to': 'Ari',
          'value': 0.4,
          'label': 'owes a favour',
          'visibility': 'player',
        }),
        relate({
          'from': 'Ari',
          'to': 'Edrin',
          'value': -0.9,
          'visibility': 'player',
        }),
        establish({
          'statement': 'The harbour closes at dusk.',
          'visibility': 'player',
        }),
      ]);

      expect(changes.summaries(names), [
        'Edrin remembers: Ari paid the toll.',
        'Edrin toward Ari: friendly (owes a favour)',
        'Ari toward Edrin: hostile',
        'New fact: The harbour closes at dusk.',
      ]);
    });

    test('never mention what only the director may know', () {
      final changes = apply([
        remember({'character': 'Edrin', 'content': 'The key is hidden.'}),
        relate({
          'from': 'Edrin',
          'to': 'Ari',
          'value': -0.8,
          'visibility': 'director',
        }),
        establish({
          'statement': 'Edrin smuggles salt.',
          'status': 'private',
          'visibility': 'player',
        }),
      ]);

      expect(changes.recorded, hasLength(3));
      expect(changes.summaries(names), isEmpty);
    });

    test('cut long text short', () {
      final changes = apply([
        establish({'statement': 'A' * 400, 'visibility': 'player'}),
      ]);

      final summary = changes.summaries(names).single;
      expect(summary, startsWith('New fact: AAA'));
      expect(summary, endsWith('...'));
      expect(summary.length, 'New fact: '.length + 120);
    });

    test('word a relationship by its value', () {
      expect([
        for (final value in [-1.0, -0.6, -0.4, 0.0, 0.2, 0.3, 0.6, 1.0])
          relationshipWord(value)
      ], [
        'hostile',
        'hostile',
        'wary',
        'neutral',
        'neutral',
        'friendly',
        'close',
        'close',
      ]);
    });
  });

  group('the prompt', () {
    test('lists only what the player may know', () {
      final facts = apply([
        remember({
          'character': 'Edrin',
          'content': 'Ari paid the toll.',
          'visibility': 'player',
        }),
        remember({'character': 'Edrin', 'content': 'The key is hidden.'}),
        relate({
          'from': 'Edrin',
          'to': 'Ari',
          'value': 0.4,
          'visibility': 'player',
        }),
        establish({
          'statement': 'The harbour closes at dusk.',
          'visibility': 'player',
        }),
        establish({
          'statement': 'Edrin smuggles salt.',
          'status': 'private',
          'visibility': 'player',
        }),
      ]).recorded;

      expect(
          knownFactsText(facts, names),
          'Known memories:\n'
          '- Edrin remembers: Ari paid the toll.\n'
          'Known relationships:\n'
          '- Edrin toward Ari: friendly\n'
          'Known world facts:\n'
          '- The harbour closes at dusk.');
    });

    test('lists the latest of each kind, up to the limit', () {
      final env = _ClockEnv();
      final facts = [
        for (var i = 0; i < maxFactsInPrompt + 3; i++)
          ...applyFactProposals(
            turn([
              establish({'statement': 'Fact $i.', 'visibility': 'player'}),
            ]),
            characters: [ari, edrin],
            env: env,
          ).recorded,
      ].reversed.toList();

      final lines = knownFactsText(facts, names).split('\n');
      expect(lines.first, 'Known world facts:');
      expect(lines.skip(1), [
        for (var i = 3; i < maxFactsInPrompt + 3; i++) '- Fact $i.',
      ]);
    });

    test('leaves out a fact naming a character who is gone', () {
      final facts = apply([
        remember({
          'character': 'Edrin',
          'content': 'Ari paid the toll.',
          'visibility': 'player',
        }),
      ]).recorded;

      expect(knownFactsText(facts, const {'pc': 'Ari'}), '');
      expect(knownFactsText(const [], names), '');
    });

    test('is the backend prompt unless the device asks for facts', () {
      final campaign = Campaign.validate({
        'title': 'Ash Coast',
        'user_character_id': 'pc',
        'primary_npc_id': 'npc',
      });
      LoadedCampaignContext load({bool facts = false, String known = ''}) =>
          loadCampaignContext(
            campaign: campaign,
            user: ari,
            npc: edrin,
            sx5Instructions: 'SX-5',
            campaignFacts: facts,
            knownFacts: known,
          );

      final plain = load();
      expect(plain.assembly.protectedText, isNot(contains('world_fact')));

      final asked = load(facts: true, known: 'Known world facts:\n- Rain.');
      expect(asked.assembly.protectedText,
          contains('$engineInstructions\n\n$campaignFactsContract'));
      final scene = asked.assembly.layers
          .singleWhere((layer) => layer.name == PromptLayerName.scene);
      expect(scene.content, 'Known world facts:\n- Rain.');
      expect(scene.protected, isFalse);
    });
  });

  group('a stored fact', () {
    test('reads back as it was saved', () {
      for (final fact in apply([
        remember({'character': 'Edrin', 'content': 'x'}),
        relate({'from': 'Edrin', 'to': 'Ari', 'value': 0.1}),
        establish({'statement': 'y'}),
      ]).recorded) {
        expect(CampaignFact.read(fact.toJson()).toJson(), fact.toJson());
      }
    });

    test('that does not fit its kind is refused', () {
      final [memory, relationship, world] = apply([
        remember({'character': 'Edrin', 'content': 'x'}),
        relate({'from': 'Edrin', 'to': 'Ari', 'value': 0.1}),
        establish({'statement': 'y'}),
      ]).recorded;
      for (final row in [
        {...memory.toJson(), 'owner_id': null},
        {...memory.toJson(), 'kind': 'rumour'},
        {...memory.toJson(), 'campaign_id': ''},
        {...relationship.toJson(), 'owner_id': 'pc'},
        {...world.toJson(), 'owner_id': 'npc'},
        {...world.toJson(), 'record': 'y'},
      ]) {
        expect(() => CampaignFact.read(row), throwsA(isA<EngineValueError>()),
            reason: '$row');
      }
    });
  });
}

/// An environment whose clock moves one second at each reading.
class _ClockEnv extends EngineEnv {
  var _seconds = 0;
  var _ids = 0;

  @override
  String newId() =>
      'cccccccc-0000-4000-8000-${(++_ids).toString().padLeft(12, '0')}';

  @override
  String now() =>
      '2001-01-01T00:00:${(_seconds++).toString().padLeft(2, '0')}Z';
}
