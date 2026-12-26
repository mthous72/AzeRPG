// The traps and hazards a story sets (#1128): what a proposal may hold, and
// how the turns are read back.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const env = EngineEnv();

Map<String, dynamic> dart({
  String name = 'Dart Trap',
  Map<String, Object?> extra = const {},
}) => {
  'name': name,
  'trigger': 'stepping on the loose flagstone',
  'ability': 'dexterity',
  'difficulty': 'moderate',
  'severity': 'serious',
  ...extra,
};

HazardChanges propose(
  List<Map<String, dynamic>> hazards, {
  List<Hazard> known = const [],
  String? at = 'crypt',
}) => setHazards(
  Turn.validate({
    'campaign_id': 'c',
    'player_input': '-',
    'narration': '-',
    'proposed_updates': [
      for (final hazard in hazards)
        {'type': 'hazard', 'updates': hazard, 'reason': 'It fits.'},
    ],
  }, env),
  known: known,
  placeId: at,
);

/// A saved turn that ended at [at] and kept [payload].
Map<String, dynamic> turn(Object? payload, {String? at = 'crypt'}) => {
  'location_id': ?at,
  'outcomes': [
    {'kind': hazardOutcomeKind, 'payload': payload},
  ],
};

List<Hazard> read(List<Map<String, dynamic>> turns) =>
    savedHazards(turns, placeKey: 'location_id');

void main() {
  test('a hazard is set, kept and read back at its place', () {
    final changes = propose([
      dart(
        name: '  Dart\n Trap ',
        extra: {
          'ability': 'DEX',
          'difficulty': 'Very hard',
          // The engine gives these; the model cannot.
          'id': 'H9',
          'state': 'sprung',
          'damage': 40,
        },
      ),
    ]);
    expect(changes.appliedIds, hasLength(1));
    final hazard = read([turn(changes.payload)]).single;
    expect(hazard.id, 'H1');
    expect(hazard.name, 'Dart Trap');
    expect(hazard.trigger, 'stepping on the loose flagstone');
    expect(hazard.ability, 'dexterity');
    expect(hazard.difficulty, 'very_hard');
    expect(hazard.severity, 'serious');
    expect(hazard.state, HazardState.armed);
    expect(hazard.placeId, 'crypt');
    expect(changes.payload['set'], [hazard.json]);
  });

  test('a proposal that cannot be used is refused, and changes nothing', () {
    for (final bad in [
      dart(extra: {'name': ' '}),
      dart(extra: {'name': 7}),
      dart(extra: {'trigger': null}),
      dart(extra: {'ability': 'luck'}),
      dart(extra: {'difficulty': 15}),
      dart(extra: {'severity': 'horrid'}),
      <String, dynamic>{},
    ]) {
      final changes = propose([bad]);
      expect(changes.isEmpty, isTrue, reason: '$bad');
      expect(changes.rejected, hasLength(1), reason: '$bad');
    }
    // A bad one does not take the good one with it, or use up an ID.
    final mixed = propose([
      dart(extra: {'name': ''}),
      dart(),
    ]);
    expect(mixed.set.single.id, 'H1');
    // Long text is cut, not refused.
    final long = propose([
      dart(name: 'x' * 500, extra: {'trigger': 'y' * 5000}),
    ]).set.single;
    expect(long.name.length, maxHazardName);
    expect(long.trigger.length, maxHazardTrigger);
  });

  test('a turn sets two at most, and a place holds four', () {
    List<Map<String, dynamic>> named(int from, int count) => [
      for (var n = from; n < from + count; n++) dart(name: 'Trap $n'),
    ];
    final first = propose(named(1, 3));
    expect(first.set.map((hazard) => hazard.id), ['H1', 'H2']);
    expect(first.rejected, hasLength(1));
    final second = propose(named(3, 2), known: read([turn(first.payload)]));
    expect(second.set.map((hazard) => hazard.id), ['H3', 'H4']);

    final turns = [turn(first.payload), turn(second.payload)];
    expect(propose(named(5, 1), known: read(turns)).rejected, hasLength(1));
    expect(
      propose(named(5, 1), known: read(turns), at: 'mill').set.single.id,
      'H5',
    );
    // One that went off makes room, and its ID is not used again.
    final after = read([
      ...turns,
      turn({
        'changed': {'H4': 'sprung'},
      }),
    ]);
    expect(propose(named(5, 1), known: after).set.single.id, 'H5');
  });

  test('one said again is not set twice, until it is over', () {
    final set = turn(propose([dart()]).payload);
    final again = propose([dart(name: 'dart trap')], known: read([set]));
    expect(again.isEmpty, isTrue);
    expect(again.rejected, isEmpty);
    expect(propose([dart(), dart()]).set, hasLength(1));

    final sprung = read([
      set,
      turn({
        'changed': {'H1': 'sprung'},
      }),
    ]);
    expect(propose([dart()], known: sprung).set.single.id, 'H2');
  });

  test('a hazard changes only as one can, and one that is over stays so', () {
    HazardState after(List<String> changes) => read([
      turn(propose([dart()]).payload),
      for (final change in changes)
        turn({
          'changed': {'H1': change},
        }),
    ]).single.state;

    expect(after(['found']), HazardState.found);
    expect(after(['found', 'disarmed']), HazardState.disarmed);
    expect(after(['sprung']), HazardState.sprung);
    expect(after(['found', 'sprung']), HazardState.sprung);
    // Not found, so not disarmed.
    expect(after(['disarmed']), HazardState.armed);
    expect(after(['sprung', 'found']), HazardState.sprung);
    expect(after(['found', 'disarmed', 'sprung']), HazardState.disarmed);
    expect(after(['found', 'armed']), HazardState.found);
    expect(after(['melted']), HazardState.armed);

    // What a turn is to keep of a change reads back as that change.
    expect(const HazardChanges(changed: {'H1': HazardState.sprung}).payload, {
      'changed': {'H1': 'sprung'},
    });
  });

  test('only the live ones at the place are there', () {
    final hazards = read([
      turn(propose([dart()]).payload),
      turn(
        propose(
          [dart()],
          known: [
            propose([dart()]).set.single,
          ],
          at: null,
        ).payload,
        at: null,
      ),
      turn({
        'changed': {'H1': 'found'},
      }),
    ]);
    expect(hazardsAt(hazards, 'crypt').single.id, 'H1');
    expect(hazardsAt(hazards, null).single.id, 'H2');
    expect(hazardsAt(hazards, 'mill'), isEmpty);
    expect(
      hazardsAt([
        for (final hazard in read([
          turn(propose([dart()]).payload),
          turn({
            'changed': {'H1': 'sprung'},
          }),
        ]))
          hazard,
      ], 'crypt'),
      isEmpty,
    );
  });

  test('what cannot be read is passed over', () {
    final good = propose([dart()]).payload;
    final kept = (good['set'] as List).single as Map;
    final hazards = read([
      {},
      {'outcomes': 'x'},
      turn(null),
      turn({'set': 'x', 'changed': 7}),
      turn({
        'set': [
          7,
          {...kept, 'id': 'trap'},
          {...kept, 'id': 'H0'},
          {...kept, 'severity': 'horrid'},
        ],
      }),
      turn(good),
      // The same ID again, and a change to one never set.
      turn({
        'set': [
          {...kept, 'name': 'Another'},
        ],
        'changed': {'H8': 'sprung', 'H1': 5},
      }),
    ]);
    expect(hazards.single.name, 'Dart Trap');
    expect(hazards.single.state, HazardState.armed);
  });
}
