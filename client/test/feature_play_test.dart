// A lock or secret in play (#1128): what the models are told of it, which one
// an action tries, and what the engine's roll does.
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

const campaignId = 'c';

Map<String, dynamic> sets(String kind, {String difficulty = 'moderate'}) => {
  'type': 'feature',
  'updates': {
    'kind': kind,
    'name': kind == 'lock' ? 'Iron Gate' : 'Sliding Panel',
    'opens': 'the old crypt',
    'difficulty': difficulty,
  },
  'reason': 'It fits.',
};

const opensIt = {
  'type': 'feature',
  'updates': {'id': 'F1', 'state': 'open'},
  'reason': 'A guard.',
};

String story([List<Map<String, dynamic>> proposals = const []]) =>
    jsonEncode({'narration': 'Dust falls.', 'proposals': proposals});

String tries(
  String how, {
  Object? character,
  Object? hazard,
  Object? using = 'Knock',
}) => jsonEncode({
  'check': null,
  'hazard': hazard,
  'feature': {
    'id': 'F1',
    'how': how,
    'character': character,
    if (how == 'unlocks') 'with': using,
  },
});

void main() {
  late MemoryDatabase database;
  late List<List<String>> requests;

  LocalTurnStore store() => LocalTurnStore(database, recapLabel: 'Recap');

  Future<({TurnTrace trace, List<String> shown})> play(
    List<String> replies, {
    required String id,
    bool checks = true,
    String input = 'Ari walks on.',
  }) async {
    requests = [];
    final provider = DirectTurnProvider(
      store: store(),
      sx5: Sx5Loader(sourceUrl: ''),
      narrativeChecks: checks,
      openRouter: OpenRouterClient(
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient.streaming((request, body) async {
          final sent = jsonDecode(await utf8.decoder.bind(body).join()) as Map;
          requests.add([
            for (final message in sent['messages'] as List)
              messageText(message as Object),
          ]);
          return sseResponse([
            openRouterDelta(replies[requests.length - 1]),
            openRouterUsage(promptTokens: 1, completionTokens: 1, cost: 0),
            openRouterDone,
          ]);
        }),
      ),
    );
    final trace = TurnTrace('r');
    final shown = <String>[];
    await for (final event in provider.stream(
      trace,
      campaignId: campaignId,
      playerInput: input,
      turnId: id,
    )) {
      if (event case TurnStateOutcome(:final summary)) shown.add(summary);
    }
    return (trace: trace, shown: shown);
  }

  Future<PlaceFeature> feature() async => savedFeatures(
    await store().listTurns(campaignId),
    placeKey: placeKey,
  ).first;

  Future<void> start(
    String kind, {
    String difficulty = 'moderate',
    String style = 'rules',
    String premise = 'A storm is coming.',
  }) async {
    database = MemoryDatabase();
    await saveCampaignRows(
      database,
      campaignId,
      campaign: {'play_style': style, 'premise': premise},
    );
    final set = await play(
      [
        story([sets(kind, difficulty: difficulty)]),
      ],
      id: 'set',
      checks: false,
    );
    expect(set.trace.featuresSet, style == 'rules' ? 1 : 0);
    expect(set.shown.join(), isNot(contains('Panel')));
  }

  /// Plays [reply] on fresh campaigns until the roll comes out [success].
  Future<({TurnTrace trace, List<String> shown})> until(
    String kind,
    bool success,
    String reply, [
    List<Map<String, dynamic>> proposals = const [],
  ]) async {
    for (var n = 0; n < 60; n++) {
      await start(kind);
      final played = await play([reply, story(proposals)], id: 'try$n');
      if ((await feature()).done == success) return played;
    }
    fail('never $success');
  }

  test('a lock picked is open for good, until Undo', () async {
    final played = await until('lock', true, tries('opens'));
    expect(played.trace.featureTried, 'opens: open');
    expect(played.shown.single, contains('Sleight of Hand'));
    expect(played.shown.single, contains('against 15'));
    expect(
      requests.first.first,
      contains('F1: Iron Gate; locked; leads to or holds: the old crypt'),
    );
    expect(requests[1].first, contains('Ari gets the Iron Gate open.'));
    expect(requests[1].first, contains('- F1: Iron Gate; open'));

    // A later turn is told so, and the check is no longer asked of it. The
    // story cannot lock it again by saying it again.
    await play([
      '{"check": null}',
      story([sets('lock')]),
    ], id: 'later');
    expect(requests.first.join(), isNot(contains('Locks and secrets')));
    expect(requests[1].first, contains('- F1: Iron Gate; open'));
    expect((await feature()).done, isTrue);

    await store().undoLastTurn(campaignId);
    await store().undoLastTurn(campaignId);
    expect((await feature()).done, isFalse);
  });

  test('a failed try leaves it locked, whatever the story says, and it may '
      'be tried again', () async {
    final played = await until('lock', false, tries('opens'), [
      opensIt,
      sets('lock'),
    ]);
    expect(played.trace.featureTried, 'opens: unchanged');
    expect(
      played.trace.featureRejectionReasons,
      contains('the lock was tried this turn'),
    );
    expect(requests[1].first, contains('Ari fails to open the Iron Gate.'));
    expect(requests[1].first, contains('- F1: Iron Gate; locked'));
    await play([tries('opens'), story()], id: 'again');
    expect(requests.first.first, contains(featureRequest(const [_shut])));
  });

  test('its key opens it with no roll', () async {
    await start('lock', difficulty: 'very_hard');
    final played = await play([tries('unlocks'), story()], id: 't2');
    expect(played.trace.featureTried, 'unlocks: open');
    expect(played.trace.checkRolled, isFalse);
    expect(played.shown, isEmpty);
    expect(requests[1].first, contains('Ari unlocks the Iron Gate.'));
    expect((await feature()).done, isTrue);
  });

  test('a key the story never gave leaves it locked, and the story cannot '
      'open it that turn', () async {
    for (final (using, opens) in [
      (null, false),
      ('', false),
      ('the key from my belt', false),
      ('key', false),
      ('K2', false),
      ('K1', true),
      ('K1: Ari carries the key', true),
      ('the key to the gate', true),
      ('Knock', true),
    ]) {
      await start('lock', premise: 'Ari carries the key to the gate.');
      final played = await play([
        tries('unlocks', using: using),
        story([opensIt]),
      ], id: 't2');
      expect(
        played.trace.featureTried,
        opens ? 'unlocks: open' : 'unlocks: no key',
        reason: '$using',
      );
      expect((await feature()).done, opens, reason: '$using');
      expect(played.trace.featuresOpened, 0);
      expect(
        requests[1].first,
        opens
            ? contains('Ari unlocks the Iron Gate.')
            : contains('Ari has no key that fits the Iron Gate.'),
      );
    }
  });

  test('the check is told of the keys the story has shown, and not of one the '
      'player claims', () async {
    await start('lock');
    await play(
      ['{"check": null}', story()],
      id: 't2',
      input: 'I have the brass key to the iron gate.',
    );
    await play([
      '{"check": null}',
      jsonEncode({
        'narration': 'Rain falls. Edrin hands Ari an iron key. They wait.',
        'proposals': <Object>[],
      }),
    ], id: 't3');
    expect(requests.first.first, contains('The story has shown no key.'));
    expect(requests.first.first, isNot(contains('brass key')));
    await play(['{"check": null}', story()], id: 't4');
    expect(
      requests.first.first,
      contains(
        'Keys the story has shown:\n- K1: Edrin hands Ari an iron key.\nFor "unlocks"',
      ),
    );

    await start('lock', premise: 'Ari carries the key to the gate.');
    await play(['{"check": null}', story()], id: 't2');
    expect(
      requests.first.first,
      contains('- K1: Ari carries the key to the gate.'),
    );

    // Nothing is said of keys when only a secret is here.
    await start('secret');
    await play(['{"check": null}', story()], id: 't2');
    expect(requests.first.first, isNot(contains('has shown')));
  });

  test('the key lines take turns between the sources, those that name the lock '
      'first', () {
    expect(
      keyLines(
        [
          ['Ari: rusty key', 'Ari: rope'],
          [
            for (var n = 0; n < 9; n++) 'A key $n. The monkey sat.',
            '“Take the gate key.” They left.',
          ],
          ['No such thing.'],
          ['The keys are lost!'],
        ],
        locks: const [_shut],
      ),
      [
        'Ari: rusty key',
        '“Take the gate key.”',
        'The keys are lost!',
        'A key 0.',
        'A key 1.',
        'A key 2.',
      ],
    );
  });

  test('someone else in the story may open it', () async {
    await start('lock');
    final played = await play([
      '{"check": null}',
      story([opensIt]),
    ], id: 't2');
    expect(played.trace.featuresOpened, 1);
    expect((await feature()).done, isTrue);
  });

  test('a secret is found by a search alone, and a miss hints at '
      'nothing', () async {
    final missed = await until('secret', false, tries('searches'));
    expect(missed.trace.featureTried, 'searches: unchanged');
    expect(missed.shown.single, contains('Perception'));
    expect(missed.shown.single, isNot(contains('Panel')));
    expect(requests[1].first, contains('Ari finds nothing.'));
    // The narrator is not told what was missed, until the next turn.
    expect(requests[1].join(), isNot(contains('Panel')));
    await play(['{"check": null}', story()], id: 'next');
    expect(requests[1].first, contains('- F1: Sliding Panel; hidden'));

    final found = await until('secret', true, tries('searches'));
    expect(found.trace.featureTried, 'searches: found');
    expect(requests[1].first, contains('Ari finds the Sliding Panel.'));
    expect(requests[1].first, contains('- F1: Sliding Panel; found'));

    await start('secret');
    final bad = await play([
      tries('unlocks'),
      story([opensIt]),
    ], id: 't2');
    expect(bad.trace.featureTried, 'ignored');
    expect((await feature()).done, isFalse);
  });

  test('a trap comes first, and an invented character does '
      'nothing', () async {
    await start('lock');
    final trapped = await play([
      tries(
        'unlocks',
        hazard: {
          'name': 'Needle',
          'how': 'triggers',
          'ability': 'dexterity',
          'difficulty': 'moderate',
          'severity': 'minor',
        },
      ),
      story(),
    ], id: 't2');
    expect(trapped.trace.hazardMet, 'unset: sprung');
    expect(trapped.trace.featureTried, '');
    expect((await feature()).done, isFalse);

    final nobody = await play([
      tries('unlocks', character: 'Zorblax'),
      story(),
    ], id: 't3');
    expect(nobody.trace.featureTried, 'ignored');
    expect((await feature()).done, isFalse);
  });

  test('with none here the check is not asked of any, and a Story campaign '
      'keeps none', () async {
    await start('lock', difficulty: 'moderate', style: 'narrative');
    await play([story()], id: 't2');
    expect(requests.single.join(), isNot(contains('Locks and secrets')));

    database = MemoryDatabase();
    await saveCampaignRows(database, campaignId);
    await play(['{"check": null}', story()], id: 't1');
    expect(requests.first.join(), isNot(contains('"feature"')));
    expect(requests[1].join(), contains(featureContract));
    expect(requests[1].join(), isNot(contains('Locks and secrets here')));
  });
}

const _shut = PlaceFeature(
  id: 'F1',
  kind: FeatureKind.lock,
  name: 'Iron Gate',
  opens: 'the old crypt',
  difficulty: 'moderate',
);
