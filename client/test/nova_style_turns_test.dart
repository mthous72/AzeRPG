// Turn replies shaped the way less exact models, such as Amazon Nova Lite,
// may write them (#407), streamed through the direct provider: their places
// and moves are saved, the player never sees the JSON or a lead-in, and the
// trace says what the reply needed. The replies are made up, as no real
// Nova Lite turn reply was captured.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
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
import 'support/sse.dart';
import 'support/turn_replies.dart';

const campaignId = 'c';

class Played {
  final narration = StringBuffer();
  final outcomes = <String>[];
  final trace = TurnTrace('r');
}

/// A reply and what playing it should give.
typedef Case = ({
  String name,
  String raw,
  String format,
  String? repairs,
  bool shown,
  bool moves,
});

final cases = <Case>[
  (
    name: 'a lead-in',
    raw: novaLeadInReply(),
    format: TurnReplyFormat.afterText,
    repairs: TurnReplyRepair.textBeforeRemoved,
    shown: true,
    moves: true,
  ),
  (
    name: 'trailing text',
    raw: novaTrailingTextReply(),
    format: TurnReplyFormat.structured,
    repairs: TurnReplyRepair.textAfterRemoved,
    shown: true,
    moves: true,
  ),
  (
    name: 'loose fields',
    raw: novaLooseFieldsReply(),
    format: TurnReplyFormat.structured,
    repairs: TurnReplyRepair.proposalTypeNormalized,
    shown: true,
    moves: true,
  ),
  (
    name: 'placeholders',
    raw: novaPlaceholderReply(),
    format: TurnReplyFormat.structured,
    repairs: null,
    // Hidden until the move reveals it.
    shown: false,
    moves: true,
  ),
  (
    name: 'flat proposals',
    raw: novaFlatReply(),
    format: TurnReplyFormat.structured,
    repairs: 'proposal_fields_moved,proposal_type_normalized',
    shown: true,
    moves: true,
  ),
  (
    name: 'a single proposal object',
    raw: novaSingleProposalReply(),
    format: TurnReplyFormat.structured,
    repairs: TurnReplyRepair.proposalsWrapped,
    shown: true,
    moves: false,
  ),
  (
    name: 'the literal template',
    raw: literalTemplateReply(),
    format: TurnReplyFormat.structured,
    repairs: null,
    shown: true,
    moves: true,
  ),
];

void main() {
  late MemoryDatabase database;
  late LocalTurnStore store;
  late EngineStateStore state;
  late Location saltmarsh;

  setUp(() async {
    database = MemoryDatabase();
    store = LocalTurnStore(database, recapLabel: 'Recap');
    state = EngineStateStore(database);
    await saveCampaignRows(database, campaignId);
    saltmarsh = Location.validate({
      'name': 'Saltmarsh',
      'kind': LocationKind.settlement,
      'source': LocationSource.card,
      'visibility': Visibility.player,
    });
    await state.saveLocation(campaignId, saltmarsh);
  });

  /// A direct provider whose model streams [raw] in the chunks
  /// [replyChunks] cuts.
  DirectTurnProvider direct(String raw) => DirectTurnProvider(
    store: store,
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        await body.drain<void>();
        return sseResponse([
          for (final chunk in replyChunks(raw)) openRouterDelta(chunk),
          openRouterDone,
        ]);
      }),
    ),
  );

  Future<Played> play(String raw) async {
    final played = Played();
    await for (final event in direct(
      raw,
    ).stream(played.trace, campaignId: campaignId, playerInput: 'go inside')) {
      switch (event) {
        case TurnNarration(:final text):
          played.narration.write(text);
        case TurnStateOutcome(:final summary):
          played.outcomes.add(summary);
        case TurnUsage():
        case TurnPromptSent():
        case TurnActivity():
        case TurnRestart():
          break;
      }
    }
    return played;
  }

  Map<String, dynamic> savedTurn() =>
      (database.tables['turns'] ?? const {}).values.single;

  Future<Map<String, Location>> places() async => {
    for (final place in await state.locations(campaignId)) place.name: place,
  };

  group('places are saved', () {
    for (final reply in cases) {
      test('from ${reply.name}', () async {
        final played = await play(reply.raw);

        final anchor = (await places())[rustyAnchor];
        expect(anchor, isNotNull);
        expect(savedTurn()[placeKey], reply.moves ? anchor!.id : isNull);
        if (reply.moves) {
          expect(anchor!.playerVisible, isTrue);
          expect(anchor.discovery, LocationDiscovery.visited);
        }
        if (reply.shown) {
          expect(played.outcomes, contains('New place: $rustyAnchor'));
        } else {
          expect(played.outcomes, isNot(contains('New place: $rustyAnchor')));
          expect(played.outcomes, contains('Now at: $rustyAnchor'));
        }
        expect(played.trace.replyFormat, reply.format);
        expect(played.trace.replyRepairs, reply.repairs);
        expect(played.trace.replyProblem, isNull);
        expect(played.trace.placesCreated, 1);
        expect(played.trace.locationProposalsRejected, 0);
        expect(played.trace.moveProposalsRejected, 0);
        expect(savedTurn()['narration'], novaNarration);
        expect(played.narration.toString(), novaNarration);
      });
    }

    test('with the loose values read', () async {
      final played = await play(novaLooseFieldsReply());

      final anchor = (await places())[rustyAnchor]!;
      expect(anchor.kind, LocationKind.building);
      expect(anchor.buildingType, BuildingType.tavern);
      expect(anchor.aliases, ['the tavern']);
      expect(anchor.parentId, isNull);
      final route = (LocationMap((await places()).values.toList()))
          .routeBetween(anchor.id, saltmarsh.id)!;
      expect(route.distance, LinkDistance.near);
      expect(played.trace.locationPartsDropped, 0);
      expect(
        played.trace.locationRepairs,
        TurnTrace.joinedWords(
          locationRepairs.difference({
            LocationRepair.keyFixed,
            LocationRepair.kindFromBuildingType,
          }),
        ),
      );
    });

    test('from flat proposals, with the move read from its place', () async {
      final played = await play(novaFlatReply());

      expect(played.trace.moveRepairs, MoveRepair.nameKeyFixed);
      expect(played.trace.moveProposalsRead, 1);
      expect(played.trace.locationProposalsRead, 1);
    });
  });

  group('the player never sees the JSON or the lead-in', () {
    for (final (name, raw) in [
      ('a lead-in', novaLeadInReply()),
      ('trailing text', novaTrailingTextReply()),
    ]) {
      test('for $name', () async {
        final played = await play(raw);

        final shown = played.narration.toString();
        expect(shown, savedTurn()['narration']);
        expect(shown, isNot(contains('{')));
        expect(shown, isNot(contains('"proposals"')));
        expect(shown, isNot(contains('Here is the response')));
        expect(shown, isNot(contains('Let me know')));
      });
    }
  });

  test('long text before the reply is the narration, and the JSON is '
      'never shown (#653)', () async {
    expect(novaLateText.length, greaterThan(leadInLimit * 2));
    final played = await play(novaLateObjectReply());

    final shown = played.narration.toString();
    expect(shown, novaLateText);
    expect(savedTurn()['narration'], novaLateText);
    expect(shown, isNot(contains('{')));
    expect(shown, isNot(contains('"proposals"')));
    final anchor = (await places())[rustyAnchor]!;
    expect(savedTurn()[placeKey], anchor.id);
    expect(played.outcomes, contains('New place: $rustyAnchor'));
    expect(played.trace.replyFormat, TurnReplyFormat.textThenObject);
    expect(played.trace.replyRepairs, TurnReplyRepair.lateObjectRead);
    expect(played.trace.replyProblem, isNull);
    expect(played.trace.proposalsRead, 2);
  });

  test('the literal template is kept safe', () async {
    final played = await play(literalTemplateReply());

    expect((await places())[rustyAnchor]!.kind, LocationKind.other);
    expect(played.trace.locationPartsDropped, 1);
    expect(
      played.trace.locationDropReasons,
      'kind is not one the engine knows',
    );
  });

  test('plain prose is unchanged', () async {
    final played = await play(plainProseReply());

    expect(savedTurn()['narration'], plainProseReply());
    expect(played.narration.toString(), plainProseReply());
    expect((await places()).keys, ['Saltmarsh']);
    expect(played.trace.replyFormat, TurnReplyFormat.plain);
    expect(played.trace.proposalsRead, 0);
  });

  group('nothing is invented', () {
    test('a move to a place no proposal created is refused', () async {
      final played = await play(novaLooseFieldsReply(moveTo: 'Nowhere Keep'));

      expect(savedTurn()[placeKey], isNull);
      expect(played.trace.moved, isFalse);
      expect(played.trace.moveRejectionReasons, 'no known place has that name');
      expect((await places()).keys, isNot(contains('Nowhere Keep')));
    });

    test('a proposal with no name creates nothing', () async {
      final played = await play(
        jsonEncode({
          'narration': novaNarration,
          'proposals': [
            {
              'type': 'Location',
              'updates': {'name': '', 'kind': 'Building'},
            },
          ],
        }),
      );

      expect((await places()).keys, ['Saltmarsh']);
      expect(played.trace.locationRejectionReasons, 'it names no place');
    });
  });

  test('a hidden place stays hidden', () async {
    final played = await play(
      novaLooseFieldsReply(visibility: 'Director', moveTo: 'Saltmarsh'),
    );

    final anchor = (await places())[rustyAnchor]!;
    expect(anchor.playerVisible, isFalse);
    expect(played.outcomes, isNot(contains('New place: $rustyAnchor')));
    for (final outcome in played.outcomes) {
      expect(outcome, isNot(contains(rustyAnchor)));
    }
    expect(savedTurn()[placeKey], saltmarsh.id);
  });
}
