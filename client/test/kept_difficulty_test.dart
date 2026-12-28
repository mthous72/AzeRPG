// An obstacle keeps the difficulty of its first roll until something about it
// changes, and a lock follows its box (step 5 of
// docs/plans/dice-and-story-lookup.md), alone and across played turns.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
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

const _id = 'c';

String _check(String difficulty, {Object? against, Object? changed}) =>
    jsonEncode({
      'check': {
        'kind': 'ability',
        'ability': 'dexterity',
        'skill': null,
        'difficulty': difficulty,
        'reason': 'It reaches for you.',
        'against': ?against,
        'changed': ?changed,
      },
    });

String _story(
  String narration, [
  List<Map<String, Object?>> updates = const [],
]) => jsonEncode({
  'narration': narration,
  'proposals': [
    for (final one in updates) {...one, 'reason': 'It fits.'},
  ],
});

Map<String, Object?> _place(String name) => {
  'type': 'location',
  'updates': {'name': name, 'description': 'A cold room of old stone.'},
};

Map<String, Object?> _move(String name) => {
  'type': 'move',
  'updates': {'name': name},
};

const _lock = {
  'type': 'feature',
  'updates': {
    'kind': 'lock',
    'name': 'Strongbox lock',
    'opens': 'a silver tongue',
    'difficulty': 'hard',
  },
};

String _standing(String where, {Object? feature}) => jsonEncode({
  'check': null,
  'standing': [
    {'name': 'strongbox', 'kind': 'thing', 'where': where, 'state': 'locked'},
  ],
  'feature': feature,
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('reading what a check is against', () {
    const known = [
      Obstacle('get past the stone man', 'moderate'),
      Obstacle('climb the wet cliff', 'hard'),
    ];
    Obstacle? read(String difficulty, {Object? against, Object? changed}) {
      final raw = _check(difficulty, against: against, changed: changed);
      return readObstacle(
        raw,
        decision: parseCheckDecision(raw).decision!,
        known: known,
      );
    }

    test('a new one takes the difficulty asked for', () {
      expect(read('hard', against: 'leap the gap')!.json, {
        'name': 'leap the gap',
        'difficulty': 'hard',
      });
    });

    test('one before keeps its own, by ID or by name', () {
      for (final against in [
        'O1',
        'o1: get past the stone man',
        '01',
        'Get past a stone man',
      ]) {
        expect(read('hard', against: against)!.json, {
          'name': 'get past the stone man',
          'difficulty': 'moderate',
        }, reason: against);
      }
    });

    test('unless the reply says what changed', () {
      expect(read('hard', against: 'O1', changed: 'it is awake now')!.json, {
        'name': 'get past the stone man',
        'difficulty': 'hard',
        'changed': 'it is awake now',
      });
      for (final nothing in ['', 'null', 'None', 'nothing', 3, false]) {
        expect(
          read('hard', against: 'O1', changed: nothing)!.difficulty,
          'moderate',
          reason: '$nothing',
        );
      }
    });

    test('a reply that names nothing, or an ID not listed, keeps nothing', () {
      for (final against in [null, '', ' ', 'None', 4, 'O3', 'O0']) {
        expect(read('hard', against: against), isNull, reason: '$against');
      }
    });

    test('is asked with those rolled against last', () {
      expect(obstacleRequest(const []), isNot(contains('before')));
      final text = obstacleRequest([
        for (var n = 0; n < 12; n++) Obstacle('cross ledge $n', 'easy'),
      ]);
      expect(text, contains('O1: cross ledge 4; easy\n'));
      expect(text, contains('O8: cross ledge 11; easy\n'));
      expect(text, isNot(contains('cross ledge 3;')));
    });
  });

  group('where a lock is', () {
    PlaceFeature lock({String name = 'Strongbox', int age = 9}) => PlaceFeature(
      id: 'F1',
      kind: FeatureKind.lock,
      name: name,
      opens: '',
      difficulty: 'hard',
      placeId: 'barracks',
      age: age,
    );
    Standing box(String where, {int age = 2, String? toldAt}) => Standing(
      name: 'iron-bound strongbox',
      kind: StandingKind.thing,
      where: where,
      age: age,
      toldAt: toldAt,
    );
    List<String> at(
      String? place,
      Standing? stands, {
      PlaceFeature? one,
      String said = '',
    }) => [
      for (final feature in featuresNow(
        [one ?? lock()],
        placeId: place,
        standing: [?stands],
        places: const {
          'barracks': ['The Barracks'],
          'cistern': ['Cistern', 'the well room'],
        },
        player: 'Ari',
        said: said,
      ))
        '${feature.id} ${feature.seen}'.trim(),
    ];

    test('is its own place, with no record or one of there', () {
      expect(at('barracks', null), ['F1']);
      expect(at('cistern', null), isEmpty);
      expect(at('barracks', box('the barracks, by the door')), ['F1']);
      expect(at('cistern', box('the barracks')), isEmpty);
    });

    test(
      'is also where its box was moved, and it is still told at its own',
      () {
        for (final where in [
          'Cistern',
          'lip of the cistern',
          'the well room',
        ]) {
          expect(at('cistern', box(where)), ['F1 $where']);
          expect(at('barracks', box(where)), ['F1 $where']);
        }
        expect(at('cistern', box("Ari's pack")), ["F1 Ari's pack"]);
        // Words that name no place: where the story was when it said them.
        expect(at('cistern', box('behind the oak door', toldAt: 'cistern')), [
          'F1 behind the oak door',
        ]);
        expect(at('cistern', box('behind the oak door')), isEmpty);
      },
    );

    test('is here too when the narration just before names its box', () {
      expect(at('cistern', box('the barracks'), said: 'The strongbox lands.'), [
        'F1 the barracks',
      ]);
      expect(at('cistern', box('the barracks'), said: 'A lid lands.'), isEmpty);
      expect(
        at(
          'cistern',
          box('the barracks'),
          said: 'The iron-bound strongbox lands.',
        ),
        ['F1 the barracks'],
      );
    });

    test('is not read from a record older than the lock, or of a secret', () {
      expect(at('cistern', box('Cistern', age: 9)), isEmpty);
      expect(
        at('cistern', box('Cistern'), one: lock(name: 'Oak door')),
        isEmpty,
      );
      for (final name in ['Strongbox lock', 'Lock on the strongbox']) {
        expect(at('cistern', box('Cistern'), one: lock(name: name)), [
          'F1 Cistern',
        ], reason: name);
      }
    });
  });

  group('across played turns', () {
    late MemoryDatabase database;
    late List<String> requests;
    var turn = 0;

    LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

    setUp(() async {
      database = MemoryDatabase();
      await saveCampaignRows(database, _id, campaign: {'play_style': 'rules'});
    });

    Future<({TurnTrace trace, String shown})> play(
      String check,
      String story,
    ) async {
      requests = [];
      final provider = DirectTurnProvider(
        store: store(),
        sx5: Sx5Loader(sourceUrl: ''),
        narrativeChecks: true,
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            final sent =
                jsonDecode(await utf8.decoder.bind(body).join()) as Map;
            requests.add(
              [
                for (final message in sent['messages'] as List)
                  messageText(message as Object),
              ].join('\n'),
            );
            return sseResponse([
              openRouterDelta(requests.length == 1 ? check : story),
              openRouterDone,
            ]);
          }),
        ),
      );
      final trace = TurnTrace('r');
      final shown = [
        await for (final event in provider.stream(
          trace,
          campaignId: _id,
          playerInput: 'I go on.',
          turnId: 'turn-${++turn}',
        ))
          if (event case TurnStateOutcome(:final summary)) summary,
      ];
      return (trace: trace, shown: shown.join('\n'));
    }

    test(
      'the stone man stays at 15 until it changes, and Undo forgets',
      () async {
        const quiet = '{"check": null}';
        final story = _story('A stone man stands in the water.');
        const man = 'get past the stone man';
        final first = await play(_check('moderate', against: man), story);
        expect(first.shown, contains('against 15'));
        expect(first.trace.obstacle, 'as asked');
        await play(quiet, story);

        final kept = await play(_check('hard', against: 'O1'), story);
        expect(
          requests.first,
          contains('O1: get past the stone man; moderate'),
        );
        expect(kept.shown, contains('against 15'));
        expect(kept.trace.obstacle, 'kept');

        final changed = await play(
          _check('hard', against: 'O1', changed: 'it is fully awake'),
          story,
        );
        expect(changed.shown, contains('against 20'));
        expect(changed.trace.obstacle, 'changed');
        await play(quiet, story);
        expect(requests.first, contains('O1: get past the stone man; hard'));

        await store().undoLastTurn(_id);
        await store().undoLastTurn(_id);
        await play(quiet, story);
        expect(
          requests.first,
          contains('O1: get past the stone man; moderate'),
        );
      },
    );

    test('a reply in the form before this is rolled as asked', () async {
      final story = _story('Rain falls.');
      final played = await play(_check('hard'), story);
      expect(played.shown, contains('against 20'));
      expect(played.trace.obstacle, '');
      await play(_check('easy'), story);
      expect(requests.first, isNot(contains('O1:')));
    });

    test('the box is moved, then opened: its lock is open', () async {
      await play(
        '{"check": null}',
        _story('The strongbox sits in the barracks.', [
          _place('Barracks'),
          _move('Barracks'),
          _lock,
        ]),
      );
      await play(
        _standing('the barracks'),
        _story('You climb down to the cistern.', [
          _place('Cistern'),
          _move('Cistern'),
        ]),
      );
      Future<PlaceFeature> lock() async => savedFeatures(
        await store().listTurns(_id),
        placeKey: placeKey,
      ).single;
      expect((await lock()).placeId, isNotNull);

      // Not here yet: nothing says it is.
      await play(
        '{"check": null}',
        _story('Grey hands drag the strongbox up to the oak door.', [_lock]),
      );
      expect(requests.first, isNot(contains('F1:')));
      // The lock is not set again under the same name where it lands.
      await lock();

      // The narration just told of it, so the action can try it.
      final opened = await play(
        _standing(
          'by the oak door',
          feature: {'id': 'F1', 'how': 'unlocks', 'with': 'Knock'},
        ),
        _story('The lid lifts.'),
      );
      expect(requests.first, contains('F1: Strongbox lock; locked'));
      expect(opened.trace.featureTried, 'unlocks: open');
      expect((await lock()).done, isTrue);
      expect(
        requests.last,
        contains(
          'F1: Strongbox lock; open; leads to or holds: a silver tongue; '
          'last seen: by the oak door',
        ),
      );

      await store().undoLastTurn(_id);
      expect((await lock()).done, isFalse);
    });
  });
}
