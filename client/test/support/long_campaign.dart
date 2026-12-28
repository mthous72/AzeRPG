import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show additionalNpcIds;
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/places/card_places_copier.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/campaign_opening.dart';
import 'package:azerpg_client/services/turns/device_turn_engine.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/story_summarizer.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';

/// The long fixture campaign (#471): `fixtures/campaigns/long-campaign/`.
/// Replays its script through the engine's own save path with a fixed
/// clock and IDs, so the same script always gives the same campaign and the
/// same next prompt. No model is called.
///
/// Later issues of epic #476 extend the script as data: a lorebook review
/// on Edrin's row in `characters` (#474), whose lore is copied into the
/// campaign as it is created, with its own clock and IDs ([LoreFixtureEnv]),
/// recall questions (#488) and scripted story summary
/// replies (#475, [storySummaries]): after each saved turn the real
/// `StorySummarizer` runs, and a request it sends is answered with the
/// script's reply for its last turn. The turn IDs are [turnId], and the
/// clock and IDs come from [FixtureEnv].
class LongCampaign {
  LongCampaign._(this.script)
    : id = script['campaign_id'] as String,
      nextAction = script['next_action'] as String,
      probes = [
        for (final probe in script['probes'] as List)
          Probe.fromJson(probe as Map<String, dynamic>),
      ],
      recall = [
        for (final question in script['recall'] as List? ?? const [])
          RecallQuestion.fromJson(question as Map<String, dynamic>),
      ],
      storySummaries = {
        for (final entry in script['story_summaries'] as List? ?? const [])
          (entry as Map<String, dynamic>)['through_turn'] as int:
              entry['reply'] as String,
      };

  /// The fixture's folder, from `client/` where the tests run.
  static final directory = Directory('../fixtures/campaigns/long-campaign');

  /// Reads `script.json`.
  static LongCampaign load() => LongCampaign._(
    jsonDecode(File('${directory.path}/script.json').readAsStringSync())
        as Map<String, dynamic>,
  );

  /// A campaign from a script built in memory (#985): the same shape as
  /// `script.json`, for example with more turns, or the campaign row
  /// changed. Measurement tools use it; the fixture's own tests do not.
  factory LongCampaign.fromScript(Map<String, dynamic> script) =>
      LongCampaign._(script);

  /// The script as written.
  final Map<String, dynamic> script;

  /// The campaign's ID.
  final String id;

  /// The player's action on the turn after the last scripted one, which
  /// the next prompt is built for.
  final String nextAction;

  /// The early items whose place in the next prompt is measured.
  final List<Probe> probes;

  /// Late questions about early details, each asked as its own next action.
  final List<RecallQuestion> recall;

  /// The scripted reply to each story summary request (#475), by the
  /// number of the last turn the request covers.
  final Map<int, String> storySummaries;

  /// The scripted turns, played as turns 1 to [turns].length.
  List<Map<String, dynamic>> get turns =>
      (script['turns'] as List).cast<Map<String, dynamic>>();

  /// The ID of turn [number]; the opening is turn 0.
  String turnId(int number) => '$id-t${number.toString().padLeft(2, '0')}';

  /// Each database's replay: its engine, with the clock and IDs it used.
  final _replays = Expando<DeviceTurnEngine>();

  /// Each database's story summary requests, in the order they were sent.
  final _summaryRequests = Expando<List<SummaryRequest>>();

  /// The story summary requests the replay into [database] sent.
  List<SummaryRequest> summaryRequests(LocalDatabaseApi database) =>
      _summaryRequests[database] ?? const [];

  /// Saves the characters and the campaign as written, with the lore of the
  /// characters' lorebook reviews (#474), then plays the opening and every
  /// scripted turn into [database].
  ///
  /// Fails with the turn number when the engine refused any part of a
  /// reply, so a script change the engine silently drops cannot pass.
  ///
  /// With [engineFor], the replay's engine is built from the turn store, to
  /// change what the engine sends (#985); with [afterTurn], it is called
  /// after each turn and its story summary are saved (turn 0 is the
  /// opening), so a tool can measure the prompt as the campaign grows.
  Future<void> playInto(
    LocalDatabaseApi database, {
    DeviceTurnEngine Function(LocalTurnStore store)? engineFor,
    Future<void> Function(int turn)? afterTurn,
  }) async {
    for (final character in script['characters'] as List) {
      final row = character as Map<String, dynamic>;
      await database.put('characters', row['id'] as String, row);
    }
    final campaignRow = script['campaign'] as Map<String, dynamic>;
    await database.put('campaigns', id, campaignRow);
    // As a new campaign is created: the cards' places and lore (#474), with
    // their own clock and IDs, so the replay's are as they were before.
    final userId = campaignRow['user_character_id'] as String;
    final user = await database.get('characters', userId);
    final lorebook = await CardPlacesCopier(database, env: LoreFixtureEnv())
        .rowsFor(
          id,
          [
            userId,
            campaignRow['primary_npc_id'] as String,
            ...additionalNpcIds(campaignRow),
          ],
          userName: user?['name'] as String? ?? '',
          newCampaign: true,
        );
    if (lorebook.isNotEmpty) {
      await database.applyChanges(LocalChanges(rows: lorebook));
    }
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final engine =
        engineFor?.call(store) ??
        // The baseline is the default build's. A store build words the
        // content limits otherwise (#251).
        DeviceTurnEngine(store, env: FixtureEnv(), explicitModeAllowed: true);
    _replays[database] = engine;
    final requests = _summaryRequests[database] = <SummaryRequest>[];
    final opening =
        (script['opening'] as Map<String, dynamic>)['reply']
            as Map<String, dynamic>;
    await _save(
      engine,
      store,
      0,
      playerInput: '',
      reply: opening,
      opening: OpeningSource.generated,
    );
    await _summarize(engine, store, 0, requests);
    await afterTurn?.call(0);
    for (final (index, turn) in turns.indexed) {
      await _save(
        engine,
        store,
        index + 1,
        playerInput: turn['player_input'] as String,
        reply: turn['reply'] as Map<String, dynamic>,
      );
      await _summarize(engine, store, index + 1, requests);
      await afterTurn?.call(index + 1);
    }
    final unused = storySummaries.keys.toSet()
      ..removeAll([for (final request in requests) request.throughTurn]);
    if (unused.isNotEmpty) {
      throw StateError(
        'The long campaign never asked for its scripted story '
        'summaries through turns $unused',
      );
    }
  }

  /// After turn [number], brings the story summary up to date as a direct
  /// turn does, answering its request with the scripted reply. The
  /// summarizer has its own clock, so the replay's clock and IDs do not move.
  Future<void> _summarize(
    DeviceTurnEngine engine,
    LocalTurnStore store,
    int number,
    List<SummaryRequest> requests,
  ) async {
    final campaign = (await engine.loadTurn(id, TurnTrace('fixture'))).campaign;
    final result = await StorySummarizer(store).update(
      campaign,
      // The scripted replies are for a summary every ten turns, not for one
      // sooner when the prompt has no room.
      historyBudget: 0,
      complete: (request) async {
        final through = [
          for (var n = 0; n <= number; n++)
            if (turnId(n) == request.throughTurnId) n,
        ].single;
        final reply = storySummaries[through];
        if (reply == null) {
          throw StateError(
            'Turn $number needs a scripted story summary '
            'through turn $through',
          );
        }
        requests.add(
          SummaryRequest(
            afterTurn: number,
            throughTurn: through,
            turns: request.turns,
            requestTokens: [
              for (final message in request.messages)
                estimateTokens(message.content),
            ].fold(0, (sum, tokens) => sum + tokens),
          ),
        );
        return reply;
      },
    );
    switch (result.outcome) {
      case StorySummaryOutcome.notDue:
        return;
      case StorySummaryOutcome.saved:
        final saved = await store.engineState.storySummary(id);
        requests.last.summaryTokens = estimateTokens(saved!.summary);
      default:
        throw StateError(
          'The story summary after turn $number was not '
          'saved: ${result.outcome.name} ${result.error ?? ''}',
        );
    }
  }

  Future<void> _save(
    DeviceTurnEngine engine,
    LocalTurnStore store,
    int number, {
    required String playerInput,
    required Map<String, dynamic> reply,
    String? opening,
  }) async {
    final trace = TurnTrace('fixture');
    // Read again before each turn, as a direct turn does.
    final context = await engine.loadTurn(id, trace);
    await engine.save(
      context: context,
      existing: await store.listTurns(id),
      id: turnId(number),
      playerInput: playerInput,
      raw: jsonEncode(reply),
      shown: reply['narration'] as String,
      trace: trace,
      opening: opening,
    );
    final refused = {
      'fact proposals rejected': trace.factProposalsRejected,
      'location proposals rejected': trace.locationProposalsRejected,
      'location parts dropped': trace.locationPartsDropped,
      'move proposals rejected': trace.moveProposalsRejected,
      'beat proposals rejected': trace.beatProposalsRejected,
    }..removeWhere((_, count) => count == 0);
    if (refused.isNotEmpty || trace.replyProblem != null) {
      throw StateError(
        'Turn $number of the long campaign was not taken as '
        'written: $refused, reply problem ${trace.replyProblem}, '
        'location: ${trace.locationRejectionReasons ?? ''} '
        '${trace.locationDropReasons ?? ''}, '
        'move: ${trace.moveRejectionReasons ?? ''}',
      );
    }
  }

  /// The prompt the turn after the script would send, with [nextAction],
  /// built as a direct turn builds it, from what [playInto] saved in
  /// [database]; with [action] in place of [nextAction], for a recall
  /// question (#488).
  Future<DeviceTurnPrompt> nextPrompt(
    LocalDatabaseApi database, {
    String? action,
    int historyBudget = appHistoryTokenBudget,
  }) async {
    final engine = _replays[database];
    if (engine == null) {
      throw StateError('Play the long campaign into this database first.');
    }
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final trace = TurnTrace('fixture');
    return engine.prompt(
      context: await engine.loadTurn(id, trace),
      existing: await store.listTurns(id),
      playerInput: action ?? nextAction,
      historyBudget: historyBudget,
      sx5Instructions: Sx5Framework.builtIn.instructions,
      defaults: const ModelOverrides(
        model: defaultModel,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      ),
      trace: trace,
    );
  }
}

/// One story summary request of the replay (#475).
class SummaryRequest {
  SummaryRequest({
    required this.afterTurn,
    required this.throughTurn,
    required this.turns,
    required this.requestTokens,
  });

  /// The turn after which it was sent.
  final int afterTurn;

  /// The last turn it covers.
  final int throughTurn;

  /// How many turns it covers anew.
  final int turns;

  /// Its messages' size, estimated as the play screen does.
  final int requestTokens;

  /// The saved summary's size.
  int summaryTokens = 0;

  Map<String, Object?> toJson() => {
    'after_turn': afterTurn,
    'through_turn': throughTurn,
    'turns': turns,
    'request_tokens': requestTokens,
    'summary_tokens': summaryTokens,
  };
}

/// An early item of the long campaign whose place in the next prompt is
/// measured: found wherever its [needle] is.
class Probe {
  Probe.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      kind = json['kind'] as String,
      hidden = json['hidden'] as bool,
      needle = json['needle'] as String,
      introducedTurn = json['introduced_turn'] as int;

  final String id;

  /// What it is: `world_fact`, `memory`, `relationship`, `known_place`,
  /// `hidden_place` or `event` (narration).
  final String kind;

  /// Whether the player must never see it.
  final bool hidden;

  /// A short piece of its stored text, copied exactly.
  final String needle;

  /// The turn it is planted in; the opening is turn 0.
  final int introducedTurn;
}

/// A late question about an early detail (#488): asked as its own turn-41
/// action, it should find [probe]'s needle in the prompt.
class RecallQuestion {
  RecallQuestion.fromJson(Map<String, dynamic> json)
    : probe = json['probe'] as String,
      question = json['question'] as String,
      keywords = (json['keywords'] as List).cast<String>();

  /// The probe whose needle answers it.
  final String probe;

  /// The player's action that asks it.
  final String question;

  /// Words a model's answer should contain; the real-model playtest scores
  /// with these (`client/tool/playtest/`).
  final List<String> keywords;
}

/// A clock that moves on one minute each time it is read, from
/// 2026-01-01T00:00:00Z, and IDs counted from 1, shaped as UUIDs.
class FixtureEnv extends EngineEnv {
  FixtureEnv();

  static final _start = DateTime.utc(2026);
  var _ids = 0;
  var _reads = 0;

  @override
  String newId() =>
      '00000000-0000-4000-8000-${(++_ids).toString().padLeft(12, '0')}';

  @override
  String now() => formatTimestamp(_start.add(Duration(minutes: _reads++)));
}

/// The clock and IDs of the lore copied when the replay creates the
/// campaign (#474): IDs `00000000-0000-4000-9000-<n>`, apart from
/// [FixtureEnv]'s, and the fixed time 2026-01-01T00:00:00Z, so no other
/// row's ID or time changes.
class LoreFixtureEnv extends EngineEnv {
  LoreFixtureEnv();

  var _ids = 0;

  @override
  String newId() =>
      '00000000-0000-4000-9000-${(++_ids).toString().padLeft(12, '0')}';

  @override
  String now() => '2026-01-01T00:00:00Z';
}
