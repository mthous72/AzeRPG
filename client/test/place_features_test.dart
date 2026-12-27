// The locks and secrets of a place (#1128): what a proposal may hold, how the
// turns are read back, and what a check decision may say of one.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

const env = EngineEnv();

const gate = PlaceFeature(
  id: 'F1',
  kind: FeatureKind.lock,
  name: 'Iron Gate',
  opens: 'the crypt',
  difficulty: 'hard',
  placeId: 'yard',
);
const panel = PlaceFeature(
  id: 'F2',
  kind: FeatureKind.secret,
  name: 'Sliding Panel',
  opens: '',
  difficulty: 'moderate',
  placeId: 'yard',
);

Map<String, dynamic> lock(
  String name, [
  Map<String, Object?> extra = const {},
]) => {'kind': 'lock', 'name': name, 'difficulty': 'easy', ...extra};

FeatureChanges propose(
  List<Map<String, dynamic>> updates, {
  List<PlaceFeature> known = const [],
  String? from = 'yard',
  String? at = 'yard',
  String? tried,
  bool succeeded = false,
}) => setFeatures(
  Turn.validate({
    'campaign_id': 'c',
    'player_input': '-',
    'narration': '-',
    'proposed_updates': [
      for (final one in updates)
        {'type': 'feature', 'updates': one, 'reason': 'It fits.'},
    ],
  }, env),
  known: known,
  fromId: from,
  placeId: at,
  tried: tried,
  succeeded: succeeded,
);

Map<String, dynamic> turn(Object? payload, {String? at = 'yard'}) => {
  'location_id': ?at,
  'outcomes': [
    {'kind': featureOutcomeKind, 'payload': payload},
  ],
};

List<PlaceFeature> read(List<Map<String, dynamic>> turns) =>
    savedFeatures(turns, placeKey: 'location_id');

void main() {
  test('one is set, kept, and read back at its place as it was left', () {
    final changes = propose([
      lock(' Iron\n Gate ', {
        'kind': 'Lock',
        'difficulty': 'Very hard',
        'opens': 'the crypt',
        // The engine gives these; the model cannot.
        'id': 'F9',
        'done': true,
      }),
      {'kind': 'secret', 'name': 'Panel', 'difficulty': 'easy'},
    ]);
    expect(changes.rejected, isEmpty);
    expect(changes.appliedIds, hasLength(2));
    final saved = jsonDecode(jsonEncode(changes.payload));
    final both = read([turn(saved)]);
    expect([for (final one in both) one.id], ['F1', 'F2']);
    expect(both.first.name, 'Iron Gate');
    expect(both.first.difficulty, 'very_hard');
    expect(both.first.state, 'locked');
    expect(both.last.state, 'hidden');
    expect(featuresAt(both, 'yard'), hasLength(2));
    expect(featuresAt(both, null), isEmpty);

    final later = read([
      turn(saved),
      turn({
        'done': ['F1', 'F2', 'F7', 3],
      }, at: 'crypt'),
    ]);
    expect([for (final one in later) one.state], ['open', 'found']);
    expect(later.first.placeId, 'yard');
  });

  test('what cannot be read is passed over', () {
    expect(
      read([
        {'outcomes': 'x'},
        turn('x'),
        turn({'set': 'x', 'done': 'x'}),
        turn({
          'set': [
            7,
            {...gate.json, 'id': 'H1'},
            {...gate.json, 'kind': 'trap'},
            gate.json,
            {...panel.json, 'id': 'F1'},
          ],
        }),
      ]).single.name,
      'Iron Gate',
    );
  });

  test('a bad one is refused, in fixed words', () {
    for (final (bad, why) in [
      (lock(' '), 'a lock or secret has no name'),
      (lock('Gate', {'kind': 'trap'}), 'it is neither a lock nor a secret'),
      (
        lock('Gate', {'difficulty': '25'}),
        'a lock or secret\'s difficulty is not one the engine knows',
      ),
    ]) {
      final changes = propose([bad]);
      expect(changes.isEmpty, isTrue);
      expect(changes.rejected, [why]);
    }
  });

  test('one said again is passed over, open or not', () {
    for (final known in [gate, gate.finished]) {
      final changes = propose([lock('iron gate')], known: [known]);
      expect(changes.isEmpty, isTrue);
      expect(changes.rejected, isEmpty);
    }
    // Elsewhere it is another gate, with an ID never used.
    expect(
      propose([lock('Iron Gate')], known: [gate], at: 'mill').set.single.id,
      'F2',
    );
  });

  test('there is a limit to a turn and to a place, open ones apart', () {
    expect(propose([lock('a'), lock('b'), lock('c')]).set, hasLength(2));
    final full = [
      for (var n = 1; n <= maxFeaturesHere; n++)
        PlaceFeature(
          id: 'F$n',
          kind: FeatureKind.lock,
          name: 'Door $n',
          opens: '',
          difficulty: 'easy',
          placeId: 'yard',
        ),
    ];
    expect(propose([lock('a')], known: full).rejected, [
      'too many locks and secrets here',
    ]);
    expect(
      propose([lock('a')], known: [full.first.finished, ...full.skip(1)]).set,
      hasLength(1),
    );
  });

  group('the story opens a lock', () {
    test('by ID or name, at the place the turn began or ended', () {
      for (final by in [
        {'id': 'f1', 'state': 'Open'},
        {'name': 'iron gate', 'state': 'open'},
      ]) {
        for (final at in ['yard', 'crypt']) {
          final changes = propose([by], known: [gate, panel], at: at);
          expect(changes.done, {'F1'});
          expect(changes.openedByStory, 1);
          expect(changes.set, isEmpty);
        }
      }
    });

    test('but not one tried this turn, a secret, or one elsewhere', () {
      final tried = propose(
        [
          {'id': 'F1', 'state': 'open'},
          lock('Other Gate'),
        ],
        known: [gate],
        tried: 'F1',
      );
      expect(tried.isEmpty, isTrue);
      expect(tried.rejected, [
        'the lock was tried this turn',
        'a lock or secret was tried this turn',
      ]);
      for (final (id, from) in [('F2', 'yard'), ('F9', 'yard'), ('F1', 'x')]) {
        final changes = propose(
          [
            {'id': id, 'state': 'open'},
          ],
          known: [gate, panel],
          from: from,
          at: from,
        );
        expect(changes.isEmpty, isTrue);
        expect(changes.rejected, ['it opens no lock that is here']);
      }
    });

    test('and one the action opened is kept as open', () {
      final changes = propose([], known: [gate], tried: 'F1', succeeded: true);
      expect(changes.done, {'F1'});
      expect(changes.openedByStory, 0);
    });
  });

  test('the narrator is told how each stands, and few of those over', () {
    expect(featuresHereText(const []), '');
    final text = featuresHereText([gate, panel]);
    expect(
      text,
      contains('- F1: Iron Gate; locked; leads to or holds: the crypt'),
    );
    expect(text, contains('- F2: Sliding Panel; hidden\n'));
    final many = featuresHereText([
      for (var n = 1; n <= 9; n++)
        PlaceFeature(
          id: 'F$n',
          kind: FeatureKind.lock,
          name: 'Door $n',
          opens: '',
          difficulty: 'easy',
          done: true,
        ),
      gate,
    ]);
    expect('; open\n'.allMatches(many), hasLength(maxFeaturesDoneShown));
    expect(many, contains('Door 9; open'));
    expect(many, isNot(contains('Door 3; open')));
    expect(many, contains('Iron Gate; locked'));
  });

  group('a check decision', () {
    FeatureAnswer? told(Object? answer, {void Function()? ignored}) =>
        FeatureAnswer.read(jsonEncode({'check': null, 'feature': answer}), [
          gate,
          panel,
          gate.finished,
        ], ignored: ignored);

    test('names one here and a way to try it', () {
      expect(told({'id': 'f1', 'how': 'Opens'})!.feature.id, 'F1');
      expect(told({'id': 'F1', 'how': 'unlocks'})!.how, FeatureTry.unlocks);
      expect(
        told(jsonEncode({'id': 'F2', 'how': 'searches the wall'}))!.how,
        FeatureTry.searches,
      );
      expect(told(null), isNull);
      var ignored = 0;
      final bad = [
        {'id': 'F9', 'how': 'opens'},
        {'id': 'F1', 'how': 'searches'},
        {'id': 'F2', 'how': 'opens'},
        {'id': 'F2', 'how': 'unlocks'},
        {'id': 'F1', 'how': 'kisses'},
        'F1',
        7,
      ];
      for (final one in bad) {
        expect(told(one, ignored: () => ignored++), isNull, reason: '$one');
      }
      expect(ignored, bad.length);
      expect(
        FeatureAnswer.read('{"feature": {"id": "F1", "how": "opens"}}', [
          gate.finished,
        ]),
        isNull,
      );
    });

    test('the difficulty is the lock\'s, and the skill the model\'s', () {
      CheckDecision asked(String kind, String ability, String? skill) =>
          CheckDecision(
            kind: kind,
            ability: ability,
            skill: skill,
            difficulty: 'easy',
          );
      final picks = told({'id': 'F1', 'how': 'opens'})!;
      expect(picks.decision(null).difficulty, 'hard');
      expect(picks.decision(null).skill, 'Sleight of Hand');
      final forced = picks.decision(
        asked(CheckKind.ability, 'strength', null),
        character: 'Brann',
      );
      expect(forced.ability, 'strength');
      expect(forced.skill, isNull);
      expect(forced.difficulty, 'hard');
      expect(forced.character, 'Brann');
      expect(
        picks.decision(asked(CheckKind.savingThrow, 'strength', null)).skill,
        'Sleight of Hand',
      );
      final searches = told({'id': 'F2', 'how': 'searches'})!;
      expect(
        searches.decision(asked(CheckKind.ability, 'strength', null)).skill,
        'Perception',
      );
      expect(
        searches
            .decision(asked(CheckKind.skill, 'intelligence', 'Investigation'))
            .skill,
        'Investigation',
      );
    });
  });
}
