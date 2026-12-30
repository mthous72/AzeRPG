// Narration variety in a played turn: on by default, also without Advanced
// features. An opening is drawn first; later turns are told what the last
// replies overused, with no request of their own. Nothing it does can fail
// the turn.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/settings/narration_variety_store.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const campaignId = 'c';

final _ideas = jsonEncode({
  'openings': [
    for (final thing in ['rope', 'bell', 'crate', 'gull', 'coin'])
      'A $thing falls on the quay.',
  ],
});

String _reply(String narration) =>
    jsonEncode({'narration': narration, 'proposals': <Object>[]});

void main() {
  late MemoryDatabase database;
  late List<Map<String, dynamic>> requests;

  /// Replies in order; a reply of `null` is a refused request.
  DirectTurnProvider provider(List<String?> replies) => DirectTurnProvider(
    store: LocalTurnStore(database, recapLabel: 'Recap'),
    sx5: Sx5Loader(sourceUrl: ''),
    openRouter: OpenRouterClient(
      keyStore: FakeKeyStore(key: 'sk-test'),
      httpClient: MockClient.streaming((request, body) async {
        requests.add(
          jsonDecode(await utf8.decoder.bind(body).join())
              as Map<String, dynamic>,
        );
        final reply = replies[requests.length - 1];
        if (reply == null) {
          return http.StreamedResponse(
            Stream.value(utf8.encode('{"error":{"message":"no"}}')),
            400,
          );
        }
        return sseResponse([
          openRouterDelta(reply),
          openRouterUsage(promptTokens: 10, completionTokens: 5, cost: 0.001),
          openRouterDone,
        ]);
      }),
    ),
  );

  Future<TurnTrace> play(
    DirectTurnProvider turns,
    String turnId, {
    bool opening = false,
  }) async {
    final trace = TurnTrace('r');
    await for (final _ in turns.stream(
      trace,
      campaignId: campaignId,
      playerInput: opening ? '' : 'Ari walks on.',
      turnId: turnId,
      opening: opening,
    )) {}
    return trace;
  }

  String system(int request) =>
      messageText((requests[request]['messages'] as List).first as Object);

  String user(int request) =>
      messageText((requests[request]['messages'] as List).last as Object);

  setUp(() async {
    database = MemoryDatabase();
    requests = [];
    await saveCampaignRows(database, campaignId, draws: true);
  });

  const told = 'How the story opens, chosen by the engine';
  const overused = 'Note to the narrator about wording';

  test('an opening is drawn, and only the drawn one is sent', () async {
    final trace = await play(
      provider([_ideas, _reply('It begins.')]),
      'o1',
      opening: true,
    );
    expect(requests, hasLength(2));
    final drawn = drawOpeningIdea(readOpeningIdeas(_ideas), 'o1')!;
    expect(system(1), contains('$told:\n- $drawn'));
    for (final other in readOpeningIdeas(_ideas)) {
      if (other != drawn) expect(system(1), isNot(contains(other)));
    }
    expect(trace.openingDrawn, isTrue);
    expect(trace.openingIdeaFailed, isFalse);
  });

  for (final (name, first) in [
    ('unreadable', 'I would rather not.'),
    ('refused', null),
  ]) {
    test('an $name reply: the story opens without a draw', () async {
      final trace = await play(
        provider([first, _reply('It begins.')]),
        'o1',
        opening: true,
      );
      expect(requests, hasLength(2));
      expect(system(1), isNot(contains(told)));
      expect(trace.openingDrawn, isFalse);
      expect(trace.openingIdeaFailed, isTrue);
      expect(
        await database.listCampaignItems('turns', campaignId),
        hasLength(1),
      );
    });
  }

  test("the player's opening hook is not drawn over", () async {
    await saveCampaignRows(
      database,
      campaignId,
      draws: true,
      campaign: {
        'prompt_settings': {'story_tone': 'Grim.\nOpening hook: A bell rings.'},
      },
    );
    await play(provider([_reply('It begins.')]), 'o1', opening: true);
    expect(requests, hasLength(1));
    expect(system(0), isNot(contains(told)));
    // An opening has no player action to say back (#1241).
    expect(user(0), isNot(contains('Do not echo')));
  });

  test('overused wording is named from the third reply on, for free', () async {
    const line = 'He taps the brass rail with one boot.';
    final turns = provider([
      for (var i = 0; i < 4; i++) _reply('Scene $i. $line'),
    ]);
    for (var i = 0; i < 3; i++) {
      final trace = await play(turns, 't$i');
      expect(trace.overusedWordings, 0);
      expect(user(i), isNot(contains(overused)));
    }
    final trace = await play(turns, 't3');
    expect(requests, hasLength(4));
    expect(trace.overusedWordings, greaterThan(0));
    // Last of all, after the player's action and the rule that follows it
    // on every turn (#1241), and the note on names (#1442).
    final directive = RegExp.escape(
      '${echoDirective('Ari')}\n\n${stockNameNote()}',
    );
    expect(
      user(3),
      matches(
        RegExp('Player action: Ari walks on.\\n+$directive\\n+$overused'),
      ),
    );
    expect(user(0), endsWith('${echoDirective('Ari')}\n\n${stockNameNote()}'));
    expect(user(3), contains('"taps the brass rail with one'));
  });

  test('turned off: nothing is drawn or named', () async {
    await NarrationVarietyStore(database).set(campaignId, on: false);
    final turns = provider([
      for (var i = 0; i < 5; i++)
        _reply('He taps the brass rail with one boot.'),
    ]);
    await play(turns, 'o1', opening: true);
    for (var i = 0; i < 4; i++) {
      await play(turns, 't$i');
    }
    expect(requests, hasLength(5));
    expect(user(4), isNot(contains(overused)));
  });
}
