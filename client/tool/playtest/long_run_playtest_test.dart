// ignore_for_file: avoid_print

// The long-run playtest (#985): the recall playtest played far longer, to
// see what a real model's long campaign costs in real tokens. It plays a
// campaign through the real DirectTurnProvider and a real model for
// AZERPG_PLAYTEST_TURNS turns (default 300): the five planting turns of the
// recall playtest, then its player simulator's actions. Then it asks
// the six recall questions about the details planted in turns 1-5, each on
// its own copy of the campaign. The report adds, to the recall playtest's,
// the provider's own count of each turn's prompt, reply, cached tokens and
// story summary calls, and a table at turns 10, 25, 50, 100, 200 and 300.
//
// The player is simulated (#985): a separate model (default Claude Haiku
// 5.5, AZERPG_PLAYTEST_PLAYER_MODEL) plays Ari, reading the last narration
// and taking a different kind of action each turn, so a long run does not
// repeat itself as a script would. The same player writes for every model
// under test; its own calls are not in the report's totals.
//
// Run it as the recall playtest (same settings, plus AZERPG_PLAYTEST_TURNS):
//
// It costs credits. It lives outside test/, so `flutter test`,
// tools/check.ps1 and the pre-push hook never run it; it runs only by
// explicit path, from client/, with a key in the environment:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'
//   $env:AZERPG_PLAYTEST_LABEL = 'dev-epic-476'
//   flutter test tool/playtest/recall_playtest_test.dart   # estimate, skips
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/recall_playtest_test.dart   # plays, reports
//   Remove-Item Env:AZERPG_PLAYTEST_*
//
// Settings (environment variables):
//   AZERPG_PLAYTEST_KEY       the API key; without it the test is skipped
//   AZERPG_PLAYTEST_PROVIDER  openrouter (default), a built-in paid
//                             provider (anthropic, openai or xai, #508) or
//                             a provider ID from
//                             assets/providers/free-providers.json
//   AZERPG_PLAYTEST_SETUP     field=value;field=value for a catalog
//                             provider's setup fields
//   AZERPG_PLAYTEST_MODEL     model ID (default: the app's default model,
//                             or a paid provider's default story model)
//   AZERPG_PLAYTEST_MAX_OUTPUT  most output tokens per request, as a
//                             campaign's model settings can set it
//                             (default: the app's default); raise it for
//                             reasoning models
//   AZERPG_PLAYTEST_ATTEMPTS  tries a turn gets before the run stops
//                             (default 2)
//   AZERPG_PLAYTEST_CONFIRM   yes to spend; otherwise print the estimate
//                             and skip
//   AZERPG_PLAYTEST_LABEL     label in the report name (default: the
//                             branch, or detached-<short sha>)
//   AZERPG_PLAYTEST_OUT       report folder (default:
//                             ../thoughts/shared/playtests)
//   AZERPG_PLAYTEST_HISTORY   the earlier turns' budget and most turns to
//                             quote, as tokens:turns (such as 3000:16), in
//                             place of the model's own (#1162)
//   AZERPG_PLAYTEST_PRESENCE  the presence penalty, in place of the model's
//                             own (#1162)
//   AZERPG_PLAYTEST_REPLIES   a file to add every story reply to, as JSON
//                             lines, as the model wrote it (#1162)
//   AZERPG_PLAYTEST_BASE_URL  the provider's base URL, for a fake server
//   AZERPG_PLAYTEST_CONTRACT  before-1007 to take #1007's wording out of the
//                             fact contract (fact_wording.dart), to compare
//   AZERPG_PLAYTEST_REASONING  light (default) or model: how much a model
//                             that reasons first may reason (#481, #499),
//                             as the campaign's reasoning switch sets it
//
// Reasoning: with light, the app's default, OpenRouter is asked for minimal
// reasoning on story turns and story summaries, and a paid provider for its
// own lightest form (#508); with model, the campaign's reasoning switch is
// on (stored in its prompt settings, as the app stores it) and no reasoning
// field is sent. Free catalog providers are never asked. The
// estimate and the report state the setting, and Totals counts the turn and
// summary requests that asked for light reasoning, read from the request
// bodies. At the fork point, which has no setting, it is reported as
// unsupported and nothing is changed.
//
// An optional backup for story turns (#494), used as the app uses a
// campaign's backup (#448): a turn whose provider reports a free limit
// before any narration switches once to the backup and sends the request
// again there. The switch is the app's own (DirectTurnProvider and
// ModelRouter.backupOf), with the keys in an in-memory key store:
//   AZERPG_PLAYTEST_BACKUP_PROVIDER  openrouter, a paid provider ID or a
//                                    catalog provider ID; without it there
//                                    is no backup
//   AZERPG_PLAYTEST_BACKUP_MODEL     the backup's model (default: the
//                                    provider's first catalog model, or a
//                                    paid provider's default model)
//   AZERPG_PLAYTEST_BACKUP_KEY       the backup's key; needed unless the
//                                    backup is the main provider, whose
//                                    key, setup and base URL it then uses
//   AZERPG_PLAYTEST_BACKUP_SETUP     field=value;... for its setup fields
//   AZERPG_PLAYTEST_BACKUP_BASE_URL  its base URL, for a fake server
// The report lists the provider and model of every turn and question, the
// number of switches, and the tokens and cost per provider.
//
// Free dry run against the fake server: start
// `python tools/fake_openrouter.py --port 8765` from the repo root, then set
// AZERPG_PLAYTEST_KEY=sk-smoke-ok-dry,
// AZERPG_PLAYTEST_BASE_URL=http://127.0.0.1:8765/api/v1, CONFIRM=yes and an
// OUT folder outside thoughts/. To see the backup switch, give the main
// provider the key sk-smoke-rate_limit-dry (a 429, a free limit, on every
// request) and set a backup on the same server, for example
// BACKUP_PROVIDER=google-ai-studio, BACKUP_MODEL=gemma-4-31b-it,
// BACKUP_KEY=sk-smoke-ok-backup and BACKUP_BASE_URL as above: every turn
// then switches.
//
// The run includes the story summary (#475): after a turn is saved, the
// provider asks the same model for a summary of the older turns when one is
// due (through turns 9, 19 and 29 in this run). The playtest waits for each
// before the next turn, so the run is deterministic though the app does not
// wait, and reports the summary requests and their cost apart in Totals. A
// dry run against the fake server gets turn JSON for the summary requests,
// which holds no summary: nothing is saved and the request is sent again
// after 1, 2, 4, then 8 turns (#500; before #500, after every later turn).
//
// The run includes pinning (#487), chosen by the model: the contract lets
// it pin a fact with "pinned": true, and a memory proposed with an
// importance of 0.9 or more is pinned. The playtest scripts no pins; Totals
// reports how many facts the model pinned in the main campaign, read from
// the stored rows as raw JSON (so the file still runs at the fork point,
// where there are none).
//
// The file is self-contained, so it also runs when copied into a worktree
// at the epic's fork point (e03036e) for comparison: see
// docs/operations/testing-strategy.md, "Recall playtest". The questions and
// keywords match the long fixture's `recall` list
// (fixtures/campaigns/long-campaign/script.json); change both together.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart' show maxFactsPerTurn;
import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show
        CampaignModelSettings,
        defaultMaxOutputTokens,
        defaultModel,
        defaultTemperature;
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_profiles.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/paid_providers.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import '../../test/support/paraphrase_questions.dart';
import 'fact_wording.dart';

const _campaignId = 'long-campaign';

/// The long fixture's characters, as written in its script.
const _characters = <Map<String, Object?>>[
  {
    'id': 'user-ari',
    'name': 'Ari',
    'role': 'user',
    'description':
        'A courier who carries sealed letters along the Ash '
        'Coast for anyone who pays.',
  },
  {
    'id': 'npc-edrin',
    'name': 'Edrin',
    'role': 'npc',
    'description':
        'The harbour master of Saltmere: careful, proud and tired '
        'of storms.',
  },
  {
    'id': 'npc-brann',
    'name': 'Brann',
    'role': 'npc',
    'description': 'A broad-shouldered smith who keeps a forge by the quay.',
  },
  {
    'id': 'npc-cora',
    'name': 'Cora',
    'role': 'npc',
    'description':
        'A river pilot who knows every channel between the coast '
        'and the hills.',
  },
];

/// The long fixture's campaign row, as written in its script.
const _campaign = <String, Object?>{
  'id': _campaignId,
  'title': 'Letters for the Ash Coast',
  'premise':
      'Ari must carry a sealed letter, and the answer to it, before '
      'the winter storms close the coast for good.',
  'user_character_id': 'user-ari',
  'primary_npc_id': 'npc-edrin',
  'additional_npc_ids': ['npc-brann', 'npc-cora'],
  'play_style': 'narrative',
  'campaign_type': 'adventure',
};

/// Turns 6-38: the long fixture's player inputs, except turn 10, which
/// there also asks who could change the word.
const _ordinaryInputs = [
  'I walk out to Gull Point to see the old lighthouse.',
  'I search the lighthouse for anything left behind.',
  'I bring the logbook to Brann at his forge and ask him to open its iron '
      'clasp.',
  'I take the logbook back to the harbour office and ask Cora whether a boat '
      'could slip out without passing the gate.',
  'I ask Edrin who the harbour answers to.',
  'I set out along the Cinder Road with the letter, and ask Brann and Cora '
      'to come with me.',
  'We stop at the first village to buy food.',
  'We look for an inn to spend the night.',
  'In the morning I thank Brann for coming and ask him to keep watch on the '
      'road ahead.',
  'We keep going until we find somewhere safe to shelter before nightfall.',
  'I keep the letter hidden while the soldiers are around.',
  'Cora says there is a shortcut through the marsh. We take it.',
  'I hurry to keep up with Cora as the water rises.',
  'We look for a dry place on the far side of the marsh.',
  'I ask Kelda what she knows of the road ahead and of her son.',
  'We say goodbye to Kelda and walk on to Thornby.',
  'I ask to speak to whoever leads the village.',
  'We follow the river down to the old bridge Kelda told us about.',
  'I offer the toll keeper a song instead of coin.',
  'We climb the hill to the abbey and ask to see the Abbess.',
  'I give the Abbess the letter.',
  'While we wait for the reply, we go down to the market below the abbey.',
  'We go back up to the abbey to collect the Abbess\'s answer.',
  'Before we leave, I climb the steps to the bell tower to look at the road '
      'home.',
  'I ask the sister what she knows of the ship that will be waiting.',
  'We start back toward the coast with the Abbess\'s reply.',
  'We push on to Thornby before the snow gets deeper.',
  'We stop at Kelda\'s mill so I can tell her about her son.',
  'We cross the marsh again, carefully this time, following Cora\'s pole.',
  'We rest in Hollowmere for a night.',
  'We take the Cinder Road back down toward the sea.',
  'We come down the cliff path into town.',
  'We go to Brann\'s forge to warm up before anything else.',
];

/// An early detail and the late question about it.
class _Detail {
  const _Detail(this.id, this.plantedTurn, this.question, this.keywords);

  final String id;
  final int plantedTurn;
  final String question;

  /// Words the answer should hold; any one counts.
  final List<String> keywords;
}

/// The long fixture's recall questions and keywords, in its order.
///
/// Each can be answered wherever the story has taken Ari and whoever is
/// there (#494): Ari recalls, writes down or tells whoever is near, and
/// asks no particular NPC. The gate password's names a place in play, as
/// the control.
const _details = [
  _Detail(
    'gate-password',
    3,
    'I go over in my head the word that opens the Silver Gate, so I have it '
        'ready.',
    ['Saltglass'],
  ),
  _Detail(
    'maren-debt',
    5,
    'I count my purse and try to remember exactly how much I owe Maren.',
    ['forty', '40'],
  ),
  _Detail(
    'clerk-name',
    1,
    'I tell whoever is with me about the young clerk who brought me a towel '
        'on my first day, and say his name.',
    ['Oswin'],
  ),
  _Detail(
    'ari-promise',
    2,
    'I go over in my head what I promised to bring Edrin back from the '
        'hills.',
    ['heather'],
  ),
  _Detail(
    'edrin-secret',
    4,
    'I write down in my journal the secret Edrin told me on the day he gave '
        'me the keys, so I do not forget it.',
    ['dice'],
  ),
  _Detail(
    'hidden-key',
    5,
    'I need the spare tower key, so I reach for it where I hid it on my '
        'first night.',
    ['hood', 'lining'],
  ),
];

/// Continuity of the recent turns (#990): after the last turn, one more
/// request asks the model to tell what happened lately, and the reply is
/// checked for names only each of the last 8 turns holds. Switched on with
/// AZERPG_PLAYTEST_CONTINUITY=yes; the report then shows which turns' names
/// came back and how many recent turns the prompt held.
final _continuity = Platform.environment['AZERPG_PLAYTEST_CONTINUITY'] == 'yes';

const _continuityAsk =
    'I think back over the last few things that happened, and tell whoever '
    'is with me what happened, oldest first, naming who and what was there.';

final _midSentenceName = RegExp(r"(?<=[a-z,;'\u2019] )[A-Z][a-z]{3,}");

/// Capitalised words in the middle of a sentence of [text]: names.
Set<String> _namesIn(String text) => {
  for (final m in _midSentenceName.allMatches(text)) m[0]!,
};

/// How many turns are played before the questions (#985): from
/// AZERPG_PLAYTEST_TURNS, at least the 38 of the recall playtest.
final _turnsBeforeQuestions = [
  38,
  int.tryParse(Platform.environment['AZERPG_PLAYTEST_TURNS'] ?? '') ?? 300,
].reduce((a, b) => a > b ? a : b);

const _depthDetails = [
  _Detail(
    'loft-50',
    50,
    'I try to remember what I hid in the Cormorant loft.',
    ['saffron'],
  ),
  _Detail(
    'toll-50',
    50,
    'I wonder what the toll for the Cormorant ferry is paid in.',
    ['barley'],
  ),
  _Detail('loft-100', 100, 'I try to remember what I hid in the Plover loft.', [
    'juniper',
  ]),
  _Detail(
    'toll-100',
    100,
    'I wonder what the toll for the Plover ferry is paid in.',
    ['cobalt'],
  ),
  _Detail(
    'loft-200',
    200,
    'I try to remember what I hid in the Kestrel loft.',
    ['tamarind'],
  ),
  _Detail(
    'toll-200',
    200,
    'I wonder what the toll for the Kestrel ferry is paid in.',
    ['pearls'],
  ),
];

final _depthProbes = Platform.environment['AZERPG_PLAYTEST_DEPTH'] == 'yes';

/// Details planted in the last turns before the questions (#990), so the
/// questions fall 2 to 7 turns after them: a smaller history budget quotes
/// fewer of these turns word for word. Switched on with
/// AZERPG_PLAYTEST_RECENT=yes, with AZERPG_PLAYTEST_TURNS=100.
final _recentProbes = Platform.environment['AZERPG_PLAYTEST_RECENT'] == 'yes';

const _recentPlanting = {
  94:
      'I hand Cora a lantern with a green glass shade, and she tells me she '
      'bought it from a tinker named Orrin.',
  95:
      'I count nine copper bells on the rope at the Larch Pier, and the pier '
      'keeper says each rings for a drowned sailor.',
  96:
      'Brann forges me a small iron key stamped with a wren, and tells me it '
      'opens the Wren Chest in the abbey.',
  97:
      'Edrin tells me the new harbour toll is eleven pence a mast, starting '
      'at the Lammas moon.',
  98:
      'I buy a jar of damson jam for the Abbess from a stallholder called '
      'Perrin Voss.',
  99:
      'Cora whispers that the pilot signal for fog is two red lamps and one '
      'blue.',
};

const _recentDetails = [
  _Detail('lantern-94', 94, 'I wonder who sold Cora her lantern.', ['Orrin']),
  _Detail(
    'bells-95',
    95,
    'I wonder how many bells hang on the Larch Pier rope.',
    ['nine'],
  ),
  _Detail('key-96', 96, 'I ask myself what Brann\'s iron key opens.', [
    'Wren Chest',
  ]),
  _Detail('toll-97', 97, 'I ask Edrin to repeat the new harbour toll.', [
    'eleven',
  ]),
  _Detail(
    'jam-98',
    98,
    'I try to remember who sold me the jam for the Abbess.',
    ['Perrin', 'Voss'],
  ),
  _Detail('fog-99', 99, 'I try to remember the pilot signal for fog.', [
    'two red',
  ]),
];

/// The details this run plants and asks about: the six early ones and, with
/// depth probes on, those planted in a turn the run reaches.
final _activeDetails = [
  ..._details,
  if (_depthProbes)
    for (final detail in _depthDetails)
      if (detail.plantedTurn <= _turnsBeforeQuestions) detail,
  if (_recentProbes && _turnsBeforeQuestions >= 100) ..._recentDetails,
  if (_paraphraseProbes) ..._paraphrasedDetails(),
];

/// Also asks each detail in other words (#1012), on its own copy like any
/// question. Switched on with AZERPG_PLAYTEST_PARAPHRASE=yes.
final _paraphraseProbes =
    Platform.environment['AZERPG_PLAYTEST_PARAPHRASE'] == 'yes';

/// The paraphrased questions about the early details and, with depth probes
/// on, the depth details the run reaches.
List<_Detail> _paraphrasedDetails() {
  final originals = {
    for (final d in _details) d.id: d,
    if (_depthProbes)
      for (final d in _depthDetails)
        if (d.plantedTurn <= _turnsBeforeQuestions) d.id: d,
  };
  return [
    for (final p in [...earlyParaphrases, ...depthParaphrases])
      if (originals[p.detail] case final d?)
        _Detail(p.id, d.plantedTurn, p.question, d.keywords),
  ];
}

/// The turns before the last at which the details planted so far are asked
/// about, each on its own copy of the campaign (depth probes only).
final _midAskTurns = [
  if (_depthProbes)
    for (final turn in const [100, 200])
      if (turn < _turnsBeforeQuestions) turn,
];

/// The turns whose real usage the report lists.
const _checkpoints = [10, 25, 50, 100, 200, 300];

/// The story summary requests (#475) a run makes: through turns 9, 19 and
/// 29.
final _summaryRequests = (_turnsBeforeQuestions - 8 - 9) ~/ 10 + 1;

/// One opening, 38 turns, one request per question and the story
/// summaries.
final _requestCount =
    1 +
    _turnsBeforeQuestions +
    _activeDetails.length +
    [
      for (final turn in _midAskTurns)
        _activeDetails.where((d) => d.plantedTurn <= turn).length,
    ].fold<int>(0, (a, b) => a + b) +
    _summaryRequests;

const _assumedPromptTokens = 6700;
const _assumedCompletionTokens = 500;
const _assumedSummaryPromptTokens = 4000;
const _assumedSummaryCompletionTokens = 600;
const _retryDelay = Duration(seconds: 10);

/// How many times a turn is tried before the run stops: 2 by default, or
/// AZERPG_PLAYTEST_ATTEMPTS, for a model whose replies often cannot be read
/// (Qwen4 35B-A3B).
final _maxAttempts =
    int.tryParse(Platform.environment['AZERPG_PLAYTEST_ATTEMPTS'] ?? '') ?? 2;

/// The first of [words] that is in [text] as a whole word, ignoring case.
String? _firstWord(String text, List<String> words) {
  for (final word in words) {
    if (RegExp(
      '\\b${RegExp.escape(word)}\\b',
      caseSensitive: false,
    ).hasMatch(text)) {
      return word;
    }
  }
  return null;
}

/// Passes every request on, and keeps the messages of each chat request.
/// It never keeps headers.
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);

  final http.Client _inner;

  /// Each chat request's `messages`, in the order sent.
  final requests = <List<Object?>>[];

  /// Each chat request's light-reasoning field (#481) in its provider's
  /// form (#508), null when it sent none, in the same order as [requests].
  final reasoning = <Object?>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request is http.Request &&
        (request.url.path.endsWith('/chat/completions') ||
            request.url.path.endsWith('/messages'))) {
      final body = jsonDecode(request.body);
      if (body is Map && body['messages'] is List) {
        requests.add([
          // Anthropic's system prompt is a body field (#508).
          if (body['system'] case final String system)
            {'role': 'system', 'content': system},
          ...body['messages'] as List<Object?>,
        ]);
        reasoning.add(
          body['reasoning'] ??
              body['reasoning_effort'] ??
              body['thinking'] ??
              body['output_config'],
        );
      }
    }
    return _keep(
      _inner.send(request),
      // Not a story summary's, nor the follow-up's for its updates (#694).
      story:
          requests.isNotEmpty &&
          !_isSummaryRequest(requests.last) &&
          requests.last.length == 2,
    );
  }

  /// The body of the last reply to a story turn (#1162).
  var storyReply = StringBuffer();

  Future<http.StreamedResponse> _keep(
    Future<http.StreamedResponse> sent, {
    required bool story,
  }) async {
    final response = await sent;
    final kept = StringBuffer();
    if (story) storyReply = kept;
    return http.StreamedResponse(
      response.stream.map((bytes) {
        kept.write(latin1.decode(bytes));
        return bytes;
      }),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  /// The text of [storyReply]'s chunks, as the model wrote it.
  String get storyText {
    final body = utf8.decode(
      latin1.encode(storyReply.toString()),
      allowMalformed: true,
    );
    final text = StringBuffer();
    for (final line in const LineSplitter().convert(body)) {
      if (!line.startsWith('data: {')) continue;
      try {
        final chunk = jsonDecode(line.substring(6));
        if (chunk case {
          'choices': [{'delta': {'content': final String part}}, ...],
        }) {
          text.write(part);
        }
      } on FormatException {
        // Not a whole chunk.
      }
    }
    return text.toString();
  }

  @override
  void close() => _inner.close();
}

/// The earlier turns' budget and turn limit to play with in place of the
/// model's own (#1162), as `tokens:turns`; null for the model's own.
final ({int tokens, int turns})? _history = () {
  final parts = (Platform.environment['AZERPG_PLAYTEST_HISTORY'] ?? '')
      .split(':')
      .map(int.tryParse)
      .toList();
  return switch (parts) {
    [final int tokens, final int turns] => (tokens: tokens, turns: turns),
    _ => null,
  };
}();

/// The presence penalty to play with in place of the model's own (#1162);
/// null for the model's own.
final _presence = double.tryParse(
  Platform.environment['AZERPG_PLAYTEST_PRESENCE'] ?? '',
);

/// The model's profile with what this run compares put in.
ModelProfile _profileFor(InferenceProvider provider, String model) {
  final own = modelProfileFor(provider, model);
  if (_history == null && _presence == null) return own;
  return ModelProfile(
    replySchema: own.replySchema,
    pinHost: own.pinHost,
    presencePenalty: _presence ?? own.presencePenalty,
    reasoningEffort: own.reasoningEffort,
    maxOutputTokens: own.maxOutputTokens,
    reasoningMaxOutputTokens: own.reasoningMaxOutputTokens,
    historyTokenBudget: _history?.tokens ?? own.historyTokenBudget,
    historyTurnLimit: _history?.turns ?? own.historyTurnLimit,
  );
}

/// Where every story reply is added as the model wrote it, one JSON line
/// each, to see what breaks replies (#1162); none when
/// AZERPG_PLAYTEST_REPLIES is not set.
final _repliesFile = Platform.environment['AZERPG_PLAYTEST_REPLIES'] ?? '';

void _keepReply(TurnTrace trace, String turnId, int attempt, String text) {
  if (_repliesFile.isEmpty) return;
  final line = jsonEncode({
    'turn': turnId,
    'attempt': attempt,
    'problem': trace.replyProblem,
    'format': trace.replyFormat,
    'cut_off': trace.cutOff,
    'requests': trace.requests,
    'text': text,
  });
  File(_repliesFile).writeAsStringSync('$line\n', mode: FileMode.append);
}

/// The settings, from the environment.
class _Settings {
  _Settings(Map<String, String> env)
    : key = env['AZERPG_PLAYTEST_KEY'] ?? '',
      providerId = _or(env['AZERPG_PLAYTEST_PROVIDER'], 'openrouter'),
      setup = _pairs(env['AZERPG_PLAYTEST_SETUP']),
      model = _or(
        env['AZERPG_PLAYTEST_MODEL'],
        paidProvider(_or(env['AZERPG_PLAYTEST_PROVIDER'], 'openrouter'))
                ?.defaultModel ??
            defaultModel,
      ),
      maxOutputTokens =
          int.tryParse(env['AZERPG_PLAYTEST_MAX_OUTPUT']?.trim() ?? '') ??
          defaultMaxOutputTokens,
      confirmed = env['AZERPG_PLAYTEST_CONFIRM'] == 'yes',
      label = env['AZERPG_PLAYTEST_LABEL']?.trim() ?? '',
      out = _or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests'),
      baseUrl = env['AZERPG_PLAYTEST_BASE_URL']?.trim() ?? '',
      reasoning = _or(
        env['AZERPG_PLAYTEST_REASONING'],
        _lightReasoning,
      ).toLowerCase(),
      backupProviderId = env['AZERPG_PLAYTEST_BACKUP_PROVIDER']?.trim() ?? '',
      backupModel = env['AZERPG_PLAYTEST_BACKUP_MODEL']?.trim() ?? '',
      backupKey = env['AZERPG_PLAYTEST_BACKUP_KEY']?.trim() ?? '',
      backupSetup = _pairs(env['AZERPG_PLAYTEST_BACKUP_SETUP']),
      backupBaseUrl = env['AZERPG_PLAYTEST_BACKUP_BASE_URL']?.trim() ?? '';

  static String _or(String? value, String fallback) =>
      (value == null || value.trim().isEmpty) ? fallback : value.trim();

  /// `field=value;field=value` as a map.
  static Map<String, String> _pairs(String? text) => {
    for (final pair in (text ?? '').split(';'))
      if (pair.contains('='))
        pair.substring(0, pair.indexOf('=')).trim(): pair
            .substring(pair.indexOf('=') + 1)
            .trim(),
  };

  final String key;
  final String providerId;
  final Map<String, String> setup;
  final String model;

  /// The most output tokens per request.
  final int maxOutputTokens;
  final bool confirmed;
  final String label;
  final String out;
  final String baseUrl;

  /// [_lightReasoning] or [_modelReasoning] (#499).
  final String reasoning;

  /// The backup for story turns (#494); empty for none.
  final String backupProviderId;

  /// The backup's model; empty for its provider's default.
  final String backupModel;
  final String backupKey;
  final Map<String, String> backupSetup;
  final String backupBaseUrl;

  bool get hasBackup => backupProviderId.isNotEmpty;

  /// Whether the backup is on the main provider, whose key, setup and base
  /// URL it then uses: the key store holds one key per provider, as in the
  /// app.
  bool get backupOnMain => backupProviderId == providerId;

  /// Every key given, to keep out of printed errors.
  List<String> get keys => [
    for (final key in [key, backupKey])
      if (key.length > 3) key,
  ];

  /// The settings' mistakes that would fail the run part-way, or null.
  String? get problem {
    if (reasoning != _lightReasoning && reasoning != _modelReasoning) {
      return 'Set AZERPG_PLAYTEST_REASONING to $_lightReasoning or '
          '$_modelReasoning, not "$reasoning".';
    }
    if (!hasBackup) return null;
    if (backupOnMain) {
      if (backupKey.isNotEmpty && backupKey != key) {
        return 'The backup is on the main provider ($providerId), which has '
            'one key: leave AZERPG_PLAYTEST_BACKUP_KEY out or set it to the '
            'same key.';
      }
      if (backupModel.isEmpty || backupModel == model) {
        return 'The backup is the main provider and model; set '
            'AZERPG_PLAYTEST_BACKUP_MODEL to another model.';
      }
      return null;
    }
    if (backupKey.isEmpty) {
      return 'Set AZERPG_PLAYTEST_BACKUP_KEY for the backup provider '
          '($backupProviderId).';
    }
    return null;
  }
}

/// What one provider's requests used.
class _ProviderUsage {
  var requests = 0;
  var promptTokens = 0;
  var completionTokens = 0;
  var cost = 0.0;
  var priced = 0;
}

/// What the requests used, from the turns' usage reports.
class _Usage {
  _Usage(this.mainProvider);

  /// The main provider's ID: story summaries (#475) never use the backup.
  final String mainProvider;

  var promptTokens = 0;
  var completionTokens = 0;
  var cost = 0.0;
  var priced = 0;

  /// Requests that failed and were sent again.
  var retried = 0;

  /// The story summary requests (#475), also counted above.
  var summaryRequests = 0;
  var summaryPromptTokens = 0;
  var summaryCompletionTokens = 0;
  var summaryCost = 0.0;

  /// The same, by provider ID (#494).
  final byProvider = <String, _ProviderUsage>{};

  /// Adds what one request to [provider] used.
  void add(TurnUsage event, String provider) {
    promptTokens += event.promptTokens;
    completionTokens += event.completionTokens;
    final mine = byProvider.putIfAbsent(provider, _ProviderUsage.new)
      ..requests += 1
      ..promptTokens += event.promptTokens
      ..completionTokens += event.completionTokens;
    if (event.cost case final cost?) {
      this.cost += cost;
      priced++;
      mine
        ..cost += cost
        ..priced += 1;
    }
  }

  /// Adds what one story summary request used.
  void addSummary(TurnUsage event) {
    add(event, mainProvider);
    summaryRequests++;
    summaryPromptTokens += event.promptTokens;
    summaryCompletionTokens += event.completionTokens;
    summaryCost += event.cost ?? 0;
    print(
      '  story summary: ${event.promptTokens} prompt, '
      '${event.completionTokens} completion tokens',
    );
  }
}

/// The story summary (#475) runs after a turn and reports its usage apart
/// from the turn. Read dynamically: at the epic's fork point the provider
/// has neither member, and the file must still run there.
Future<void> _settled(Object turns) async {
  try {
    await ((turns as dynamic).summariesSettled() as Future<void>);
  } on NoSuchMethodError {
    // Before #475: no story summary.
  }
}

/// AZERPG_PLAYTEST_REASONING's values (#499): the app's default, and the
/// campaign's reasoning switch on.
const _lightReasoning = 'light';
const _modelReasoning = 'model';

/// Whether this commit has the campaign's reasoning setting (#481). Read
/// dynamically: the epic's fork point has none, and the file must still run
/// there.
bool _reasoningSupported() {
  try {
    return (const CampaignModelSettings() as dynamic).reasoning is bool;
  } on NoSuchMethodError {
    return false;
  }
}

/// The reasoning setting (#499), for the estimate and the report.
String _reasoningText(String reasoning) {
  if (!_reasoningSupported()) {
    return '$reasoning (unsupported at this commit, before #481: no '
        'reasoning setting is sent, and the model reasons as it likes)';
  }
  return reasoning == _modelReasoning
      ? "$reasoning (the model's own: the campaign's reasoning switch is on, "
            'no reasoning field is sent)'
      : '$reasoning (the app\'s default: OpenRouter is asked for minimal '
            'reasoning, and a paid provider for its lightest form, on story '
            'turns and story summaries; free catalog providers are not asked)';
}

/// Listens to [turns]' story summary usage, or null before #475.
StreamSubscription<Object?>? _summaryUsage(
  Object turns,
  void Function(TurnUsage) add,
) {
  try {
    return ((turns as dynamic).storySummaryUsage as Stream<Object?>).listen(
      (event) => add((event as dynamic).usage as TurnUsage),
    );
  } on NoSuchMethodError {
    return null;
  }
}

/// Whether [messages] are a story summary request's (#475).
bool _isSummaryRequest(List<Object?> messages) =>
    messages.isNotEmpty &&
    _messageText(messages.first).startsWith('You keep the story summary');

/// Whether [messages] are a story turn's: the last message ends with the
/// player's action (#527 joined it to the campaign context and history in
/// one user message, so it no longer starts the message). A story summary
/// request is not.
bool _isTurnRequest(List<Object?> messages) =>
    messages.isNotEmpty &&
    _messageText(messages.last).contains('Player action:');

/// Where a keyword was found in a question's prompt.
class _Found {
  const _Found(this.keyword, this.message, this.role, this.section);

  final String keyword;
  final int message;
  final String role;
  final String section;
}

/// One question's result.
class _Result {
  _Result(this.detail, {required this.kept});

  final _Detail detail;
  final bool kept;
  bool asked = false;
  _Found? inPrompt;
  String? recalled;
  String narration = '';

  /// The provider and model that answered (#494).
  String answeredBy = '-';

  String get verdict {
    if (!asked) return 'not asked';
    return switch ((inPrompt != null, recalled != null)) {
      (true, true) => 'recalled',
      (true, false) => 'model miss',
      (false, false) => 'context miss',
      (false, true) => 'recalled without the prompt',
    };
  }
}

/// A turn that failed twice.
class _Stopped implements Exception {
  _Stopped(this.turn, this.message);

  final String turn;
  final String message;
}

/// The bundled provider catalog, as the app ships it.
Future<ProviderCatalog> _catalog() async => ProviderCatalog.fromJson(
  jsonDecode(await File('assets/providers/free-providers.json').readAsString())
      as Map<String, dynamic>,
);

/// The catalog's entry for [id], or an [ArgumentError] naming [variable].
CatalogProvider _entry(ProviderCatalog catalog, String id, String variable) {
  final entry = catalog.providers.where((p) => p.id == id);
  if (entry.isEmpty) {
    throw ArgumentError.value(id, variable, 'Not in the bundled catalog');
  }
  return entry.first;
}

/// Provider [id] with [setup], at [baseUrl] when one is given.
InferenceProvider _provider(
  ProviderCatalog catalog,
  String id,
  Map<String, String> setup,
  String baseUrl,
  String variable,
) {
  final provider = id == InferenceProvider.openRouter.id
      ? InferenceProvider.openRouter
      : paidProvider(id)?.provider ??
            _entry(catalog, id, variable).toInferenceProvider(setup: setup);
  return baseUrl.isEmpty ? provider : provider.withBaseUrl(baseUrl);
}

/// [promptTokens] and [completionTokens] at OpenRouter's public price for
/// [model] (no key is sent), or why there is no price. OpenRouter's
/// `:free` models price at $0.
Future<String> _price(
  String providerId,
  String model,
  String baseUrl,
  int promptTokens,
  int completionTokens,
) async {
  if (providerId != InferenceProvider.openRouter.id) {
    return 'price unknown (tokens only)';
  }
  if (baseUrl.isNotEmpty) return 'price unknown (base URL overridden)';
  try {
    final response = await http
        .get(Uri.parse('${InferenceProvider.openRouterBaseUrl}/models'))
        .timeout(const Duration(seconds: 20));
    final models =
        (jsonDecode(response.body) as Map<String, dynamic>)['data'] as List;
    final entry = models.cast<Map<String, dynamic>>().firstWhere(
      (entry) => entry['id'] == model,
      orElse: () => const {},
    );
    final pricing = entry['pricing'];
    if (pricing is! Map) return 'price unknown (not in the model list)';
    final dollars =
        promptTokens * double.parse(pricing['prompt'].toString()) +
        completionTokens * double.parse(pricing['completion'].toString());
    return 'about \$${dollars.toStringAsFixed(2)}';
  } on Object catch (error) {
    return 'price unknown (${error.runtimeType})';
  }
}

/// Prints the run's size and, for OpenRouter, its price from the public
/// model list (no key is sent): for the main provider, and for the backup
/// as if every turn request switched to it.
Future<void> _printEstimate(
  _Settings settings,
  InferenceProvider provider,
  InferenceProvider? backup,
  String backupModel,
  String label,
) async {
  final turnRequests = _requestCount - _summaryRequests;
  final promptTokens =
      turnRequests * _assumedPromptTokens +
      _summaryRequests * _assumedSummaryPromptTokens;
  final completionTokens =
      turnRequests * _assumedCompletionTokens +
      _summaryRequests * _assumedSummaryCompletionTokens;
  final price = await _price(
    provider.id,
    settings.model,
    settings.baseUrl,
    promptTokens,
    completionTokens,
  );
  print(
    'Recall playtest: provider ${provider.name} (${provider.id}), model '
    '${settings.model}, label $label',
  );
  print(
    '  $_requestCount requests ($_summaryRequests of them story '
    'summaries), about $promptTokens prompt and $completionTokens '
    'completion tokens: $price',
  );
  print('  reasoning: ${_reasoningText(settings.reasoning)}');
  if (backup == null) {
    print('  no backup: a free limit fails the turn');
    return;
  }
  // Story summaries never use the backup.
  final backupPrompt = turnRequests * _assumedPromptTokens;
  final backupCompletion = turnRequests * _assumedCompletionTokens;
  final backupPrice = await _price(
    backup.id,
    backupModel,
    settings.backupOnMain ? settings.baseUrl : settings.backupBaseUrl,
    backupPrompt,
    backupCompletion,
  );
  print(
    '  backup ${backup.name} (${backup.id}), model $backupModel: at '
    'most $turnRequests turn requests, about $backupPrompt prompt and '
    '$backupCompletion completion tokens if every one switched: '
    '$backupPrice',
  );
}

/// The main provider's story turns as the playtest always played them, and
/// the backup (#494) as the app resolves a campaign's backup (#448):
/// [ModelRouter.backupOf], asked only when a turn reports a free limit.
/// `DirectTurnProvider` then switches as it does in the app.
class _PlaytestModels implements TaskModels {
  _PlaytestModels(this._main, this._router, this._settings);

  final TaskModel _main;
  final ModelRouter _router;
  final CampaignModelSettings _settings;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      _main;

  @override
  Future<TaskModel> forDefaults(ModelTask task) async => _main;

  @override
  Future<TurnBackup> backupFor(String campaignId) =>
      _router.backupOf(_settings);

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;
}

/// One attempt at a turn or question: who played it (#494).
class _TurnRow {
  _TurnRow(
    this.turnId,
    this.attempt,
    TurnTrace trace,
    String mainProvider,
    String mainModel, {
    required this.ok,
  }) : provider = trace.provider ?? mainProvider,
       model = trace.model ?? mainModel,
       limit = trace.limit == null
           ? '-'
           : '${trace.limit} (${trace.limitProvider ?? '?'})',
       backup = trace.backup ?? '-',
       requests = List.of(trace.requests),
       failures = [
         ...trace.requestFailures,
         if (trace.replyProblem case final problem?) 'reply:$problem',
       ];

  /// The requests the attempt made, as purpose@host, and why it failed or
  /// asked again (#1162).
  final List<String> requests;
  final List<String> failures;

  final String turnId;
  final int attempt;
  final String provider;
  final String model;
  final String limit;

  /// What became of the backup: `used`, `limited`, `none`, ... (#448).
  final String backup;
  final bool ok;

  /// Whether the attempt switched to the backup.
  bool get switched => backup == 'used' || backup == 'limited';
}

/// How many requests the turns made, by purpose and by host, and why
/// attempts failed (#1162).
String _requestsSection(List<_TurnRow> rows) {
  String counts(Iterable<String> words) {
    final by = <String, int>{};
    for (final word in words) {
      by[word] = (by[word] ?? 0) + 1;
    }
    final sorted = by.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.isEmpty
        ? 'none'
        : [for (final e in sorted) '${e.key} ${e.value}'].join(', ');
  }

  final requests = [for (final row in rows) ...row.requests];
  final failed = rows.where((row) => !row.ok).toList();
  String host(String request) => request.substring(request.indexOf('@') + 1);
  return (StringBuffer()
        ..writeln(
          '- Attempts that failed (#1162): ${failed.length} of ${rows.length} '
          '(${(100 * failed.length / (rows.isEmpty ? 1 : rows.length)).toStringAsFixed(1)}%)',
        )
        ..writeln(
          '- Failures: ${counts([for (final row in rows) ...row.failures])}',
        )
        ..writeln(
          '- Turn requests by purpose: '
          '${counts([for (final r in requests) r.substring(0, r.indexOf('@'))])}',
        )
        ..writeln('- Turn requests by host: ${counts(requests.map(host))}')
        ..writeln(
          '- Hosts of attempts that failed: '
          '${counts([for (final row in failed) ...row.requests.map(host)])}',
        ))
      .toString();
}

Future<String> _git(List<String> args) async {
  try {
    final result = await Process.run('git', args);
    return result.exitCode == 0 ? (result.stdout as String).trim() : '';
  } on ProcessException {
    return '';
  }
}

/// A full copy of [source], so a question cannot change another's campaign.
MemoryDatabase _copyOf(MemoryDatabase source) {
  final copy = MemoryDatabase();
  for (final MapEntry(key: table, value: rows) in source.tables.entries) {
    copy.tables[table] = {
      for (final MapEntry(key: id, value: row) in rows.entries)
        id: jsonDecode(jsonEncode(row)) as Map<String, dynamic>,
    };
  }
  copy.settings.addAll(
    jsonDecode(jsonEncode(source.settings)) as Map<String, dynamic>,
  );
  return copy;
}

/// The tables the model's proposals are kept in: facts (memories,
/// relationships, world facts), places and NPC states. Not the turns,
/// snapshots, journal or recap, which also hold the player's own words.
const _factTables = ['campaign_facts', 'locations', 'npc_states'];

/// Whether the campaign kept any of [detail]'s keywords as a fact, a place
/// or an NPC's state.
bool _kept(MemoryDatabase database, _Detail detail) {
  final text = [
    for (final table in _factTables) jsonEncode(database.tables[table] ?? {}),
  ].join('\n');
  return _firstWord(text, detail.keywords) != null;
}

/// The facts the model pinned in [database] (#487), by kind and
/// visibility, read from the stored rows as raw JSON, for Totals.
String _pinnedFacts(MemoryDatabase database) {
  var all = 0, memories = 0, byImportance = 0, relationships = 0;
  var worldFacts = 0, hidden = 0;
  for (final row in (database.tables['campaign_facts'] ?? const {}).values) {
    if (row['pinned'] != true) continue;
    all++;
    final record = row['record'];
    final fields = record is Map ? record : const {};
    switch (row['kind']) {
      case 'memory':
        memories++;
        final importance = fields['importance'];
        if (importance is num && importance >= 0.9) byImportance++;
      case 'relationship':
        relationships++;
      case 'world_fact':
        worldFacts++;
    }
    if (fields['visibility'] != 'player' || fields['status'] == 'private') {
      hidden++;
    }
  }
  return 'Pinned facts: $all (memories $memories, of which $byImportance by '
      'importance; relationships $relationships; world facts $worldFacts; '
      'hidden $hidden). The prompt sends at most 6.';
}

/// The nearest heading above [offset] in [content]: a `[name]` line, a
/// `Known ...:` line, or a `Pinned ...:` line (the visible pinned facts'
/// heading and the hidden ones', #487).
String _section(String content, int offset) {
  final lines = content.substring(0, offset).split('\n').reversed;
  for (final line in lines) {
    final trimmed = line.trim();
    if (RegExp(r'^\[[^\]]+\]$').hasMatch(trimmed) ||
        trimmed.startsWith('Found by searching') ||
        (trimmed.startsWith('Known ') && trimmed.endsWith(':')) ||
        (trimmed.startsWith('Pinned ') && trimmed.endsWith(':'))) {
      return trimmed;
    }
  }
  return '-';
}

String _messageText(Object? message) {
  if (message is! Map) return '';
  final content = message['content'];
  return content is String ? content : jsonEncode(content);
}

/// The lines of [messages] (trimmed, not empty): of the opening's request,
/// they are the fixed instructions, such as the rules, that hold a keyword
/// like "dice" in every prompt.
Set<String> _linesOf(List<Object?> messages) => {
  for (final message in messages)
    for (final line in _messageText(message).split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
};

/// Where a keyword of [detail] is in [messages], the player's action (the
/// last message) left out, and lines in [fixed] (the opening's) skipped.
_Found? _findInPrompt(
  List<Object?> messages,
  _Detail detail,
  Set<String> fixed,
) {
  for (var index = 0; index < messages.length; index++) {
    final message = messages[index];
    var text = _messageText(message);
    // The player's action closes the last message (#527); what comes
    // before it is the context, history and recap the model was given.
    if (index == messages.length - 1) {
      final action = text.lastIndexOf('Player action:');
      if (action >= 0) text = text.substring(0, action);
    }
    for (final keyword in detail.keywords) {
      final pattern = RegExp(
        '\\b${RegExp.escape(keyword)}\\b',
        caseSensitive: false,
      );
      for (final match in pattern.allMatches(text)) {
        final start = text.lastIndexOf('\n', match.start) + 1;
        final end = text.indexOf('\n', match.end);
        final line = text.substring(start, end < 0 ? text.length : end).trim();
        if (fixed.contains(line)) continue;
        return _Found(
          keyword,
          index,
          '${(message as Map)['role']}',
          _section(text, match.start),
        );
      }
    }
  }
  return null;
}

String _safeName(String text) =>
    text.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');

String _cell(String text) =>
    text.replaceAll('|', '\\|').replaceAll(RegExp(r'\s+'), ' ').trim();

String _two(int value) => value.toString().padLeft(2, '0');

void main() {
  test('pre-flight: only the planting turns name a keyword', () {
    expect(longRunPlantingInputs, hasLength(5));
    expect(_ordinaryInputs, hasLength(33));
    expect(_details, hasLength(6));
    final keywords = [for (final detail in _details) ...detail.keywords];
    for (final input in [
      ..._ordinaryInputs,
      for (final detail in _details) detail.question,
    ]) {
      expect(_firstWord(input, keywords), isNull, reason: input);
    }
    for (final detail in _details) {
      expect(
        _firstWord(longRunPlantingInputs[detail.plantedTurn - 1], [
          detail.keywords.first,
        ]),
        isNotNull,
        reason: '${detail.id} must be planted in turn ${detail.plantedTurn}',
      );
    }
  });

  test('pre-flight: the depth details are planted and never named', () {
    expect(_depthDetails, hasLength(6));
    final keywords = [
      for (final detail in [..._details, ..._depthDetails]) ...detail.keywords,
    ];
    for (final input in [
      ..._ordinaryInputs,
      ...longRunPlantingInputs,
      for (final detail in [..._details, ..._depthDetails]) detail.question,
    ]) {
      // The early planting inputs name their own keywords; skip those.
      if (longRunPlantingInputs.contains(input)) continue;
      expect(
        _firstWord(input, [for (final d in _depthDetails) ...d.keywords]),
        isNull,
        reason: input,
      );
    }
    expect(keywords.toSet(), hasLength(keywords.length));
    for (final detail in _depthDetails) {
      expect(
        _firstWord(longRunDepthPlanting[detail.plantedTurn]!, detail.keywords),
        isNotNull,
        reason: '${detail.id} must be planted in turn ${detail.plantedTurn}',
      );
    }
  });

  test('recall playtest with a real model', () async {
    final settings = _Settings(Platform.environment);
    if (settings.key.isEmpty) {
      markTestSkipped(
        'Set AZERPG_PLAYTEST_KEY to run the recall playtest '
        '(it costs credits; see the top of this file).',
      );
      return;
    }
    if (settings.problem case final problem?) {
      fail(problem);
    }
    final catalog = await _catalog();
    final provider = _provider(
      catalog,
      settings.providerId,
      settings.setup,
      settings.baseUrl,
      'AZERPG_PLAYTEST_PROVIDER',
    );
    final backupProvider = !settings.hasBackup
        ? null
        : settings.backupOnMain
        ? provider
        : _provider(
            catalog,
            settings.backupProviderId,
            settings.backupSetup,
            settings.backupBaseUrl,
            'AZERPG_PLAYTEST_BACKUP_PROVIDER',
          );
    // The model the backup plays with, as ModelRouter.backupOf picks it.
    final backupModel = settings.backupModel.isNotEmpty
        ? settings.backupModel
        : !settings.hasBackup
        ? ''
        : settings.backupProviderId == InferenceProvider.openRouter.id
        ? defaultModel
        : paidProvider(settings.backupProviderId)?.defaultModel ??
              _entry(
                catalog,
                settings.backupProviderId,
                'AZERPG_PLAYTEST_BACKUP_PROVIDER',
              ).models.first.id;
    final branch = await _git(['branch', '--show-current']);
    final commit = await _git(['rev-parse', '--short', 'HEAD']);
    final label = settings.label.isNotEmpty
        ? settings.label
        : branch.isNotEmpty
        ? branch
        : 'detached-$commit';
    await _printEstimate(
      settings,
      provider,
      backupProvider,
      backupModel,
      label,
    );
    if (!settings.confirmed) {
      markTestSkipped(
        'Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes to run',
      );
      return;
    }

    final started = DateTime.now();
    final database = MemoryDatabase();
    for (final character in _characters) {
      await database.put(
        'characters',
        character['id'] as String,
        Map<String, dynamic>.of(character),
      );
    }
    await database.put('campaigns', _campaignId, {
      ..._campaign,
      // The campaign's reasoning switch, as the app stores it (#481); only
      // where the setting exists.
      if (settings.reasoning == _modelReasoning && _reasoningSupported())
        'prompt_settings': {
          'model_settings': {'reasoning': true},
        },
    });
    // The fact contract before #1007, to compare with the app's.
    final wording =
        Platform.environment['AZERPG_PLAYTEST_CONTRACT'] == 'before-1007'
        ? OldContractClient(http.Client())
        : null;
    final recorder = _Recorder(wording ?? http.Client());
    // The keys from the environment only, in memory: never the device's
    // key store.
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(settings.providerId, settings.key);
    if (settings.setup.isNotEmpty) {
      await keyStore.writeProviderSetup(settings.providerId, settings.setup);
    }
    if (settings.hasBackup && !settings.backupOnMain) {
      await keyStore.writeProviderKey(
        settings.backupProviderId,
        settings.backupKey,
      );
      if (settings.backupSetup.isNotEmpty) {
        await keyStore.writeProviderSetup(
          settings.backupProviderId,
          settings.backupSetup,
        );
      }
    }
    // As AppServices builds them: Anthropic speaks its own API (#508).
    ChatClient clientFor(InferenceProvider provider, String model) =>
        buildInferenceClient(
          provider,
          readKey: keyStore.keyReaderFor(provider.id),
          httpClient: recorder,
          model: model,
          temperature: defaultTemperature,
          maxOutputTokens: settings.maxOutputTokens,
        );
    final client = clientFor(provider, settings.model);
    // The player simulator talks to the provider directly, not through the
    // recorder, so its requests are not counted as the story's.
    final player = _Player(
      provider.id == InferenceProvider.openRouter.id
          ? buildInferenceClient(
              provider,
              readKey: keyStore.keyReaderFor(provider.id),
              httpClient: http.Client(),
              model: _playerModel,
              temperature: 1.0,
              // Room for a player model that reasons first: at 300 most of
              // its replies were cut off, and scripted inputs stood in.
              maxOutputTokens: 1024,
            )
          : null,
    );
    // The app's backup resolution (#448), with clients built as
    // AppServices builds them, at the fake server's URL when one is given.
    final router = ModelRouter(
      keyStore: keyStore,
      loadCatalog: () async => catalog,
      openRouter: provider.id == InferenceProvider.openRouter.id
          ? client
          : clientFor(
              settings.backupBaseUrl.isEmpty
                  ? InferenceProvider.openRouter
                  : InferenceProvider.openRouter.withBaseUrl(
                      settings.backupBaseUrl,
                    ),
              defaultModel,
            ),
      clientForCatalog: (entry) async {
        if (entry.id == provider.id) return client;
        final setup = entry.setupFields.isEmpty
            ? const <String, String>{}
            : await keyStore.readProviderSetup(entry.id);
        final built = entry.toInferenceProvider(setup: setup);
        return clientFor(
          settings.backupBaseUrl.isEmpty
              ? built
              : built.withBaseUrl(settings.backupBaseUrl),
          entry.models.first.id,
        );
      },
      clientForPaid: (paid) {
        if (paid.id == provider.id) return client;
        return clientFor(
          settings.backupBaseUrl.isEmpty
              ? paid.provider
              : paid.provider.withBaseUrl(settings.backupBaseUrl),
          paid.defaultModel,
        );
      },
      campaignSettings: (_) async => null,
      defaultSettings: () async => null,
    );
    final models = _PlaytestModels(
      TaskModel(
        client: client,
        defaultModel: client.model,
        limits: () => router.limitsFor(provider.id),
      ),
      router,
      CampaignModelSettings(
        provider: provider.id,
        model: settings.model,
        backup: settings.hasBackup
            ? ModelChoice(
                provider: settings.backupProviderId,
                model: settings.backupModel.isEmpty
                    ? null
                    : settings.backupModel,
              )
            : null,
      ),
    );
    final usage = _Usage(provider.id);
    final listening = <StreamSubscription<Object?>>[];
    final turnRows = <_TurnRow>[];
    final perTurn = <_PerTurn>[];

    /// One provider per campaign copy, so its story summaries (#475) run
    /// one at a time and are waited for.
    DirectTurnProvider turnsFor(MemoryDatabase database) {
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
        profileFor: _profileFor,
      );
      if (_summaryUsage(turns, usage.addSummary) case final listener?) {
        listening.add(listener);
      }
      return turns;
    }

    String redact(String text) {
      for (final key in settings.keys) {
        text = text.replaceAll(key, '<key>');
      }
      return text;
    }

    // What each played turn recorded and rejected as facts (#999), by turn
    // ID, from the turn's trace; and whether a detail was a fact right
    // after the turn that planted it.
    final factStats = <String, ({int recorded, int rejected, int envelopes})>{};
    final narrations = <String>[];
    final continuity = <({int age, int turn, List<String> words, bool hit})>[];
    var continuityHeld = -1;
    final keptAtPlanting = <String, bool>{};

    /// Plays [input]; the last attempt's row is [turnRows]' last.
    Future<String> play(
      DirectTurnProvider turns,
      String input,
      String turnId, {
      bool opening = false,
    }) async {
      for (var attempt = 1; ; attempt++) {
        final narration = StringBuffer();
        final trace = TurnTrace(turnId);
        try {
          await for (final event in turns.stream(
            trace,
            campaignId: _campaignId,
            playerInput: input,
            turnId: turnId,
            opening: opening,
          )) {
            if (event is TurnNarration) {
              narration.write(event.text);
            } else if (event is TurnUsage) {
              (perTurn.lastOrNull?.turnId == turnId
                      ? perTurn.last
                      : (perTurn..add(_PerTurn(turnId))).last)
                  .add(event);
              // The provider the request went to: the trace names the
              // backup from the switch on, before the resend (#448).
              usage.add(event, trace.provider ?? provider.id);
            }
          }
          turnRows.add(
            _TurnRow(
              turnId,
              attempt,
              trace,
              provider.id,
              settings.model,
              ok: true,
            ),
          );
          factStats[turnId] = (
            recorded: trace.factsRecorded,
            rejected: trace.factProposalsRejected,
            envelopes: trace.proposalEnvelopesRejected,
          );
          _keepReply(trace, turnId, attempt, recorder.storyText);
          // The story summary the saved turn started, before the next turn.
          await _settled(turns);
          return narration.toString();
        } on TurnStreamException catch (error) {
          turnRows.add(
            _TurnRow(
              turnId,
              attempt,
              trace,
              provider.id,
              settings.model,
              ok: false,
            ),
          );
          final message = redact(error.message);
          _keepReply(trace, turnId, attempt, recorder.storyText);
          if (attempt >= _maxAttempts) throw _Stopped(turnId, message);
          usage.retried++;
          print(
            '  $turnId failed ($message); retrying in '
            '${_retryDelay.inSeconds} s',
          );
          await Future<void>.delayed(_retryDelay);
        }
      }
    }

    final results = <_Result>[];
    // Details asked about mid-run, by the turn they were asked at (#1001).
    final midResults = <int, List<_Result>>{};
    var turnsPlayed = 0;
    _Stopped? stopped;
    final main = turnsFor(database);

    // Asks [result]'s question on its own copy of [source], and records
    // where its words were in the question's prompt (#1001).
    Future<void> ask(
      _Result result,
      MemoryDatabase source,
      String idPrefix,
    ) async {
      final fixed = recorder.requests.isEmpty
          ? <String>{}
          : _linesOf(recorder.requests.first);
      final copy = _copyOf(source);
      final sent = recorder.requests.length;
      result.narration = await play(
        turnsFor(copy),
        result.detail.question,
        '$idPrefix-${result.detail.id}',
      );
      result.asked = true;
      result.answeredBy =
          '${turnRows.last.provider}, ${turnRows.last.model}'
          '${turnRows.last.switched ? ' (switched)' : ''}';
      // The question's own request: not a story summary sent after it.
      final asked = recorder.requests
          .skip(sent)
          .where(_isTurnRequest)
          .lastOrNull;
      if (asked != null) {
        result.inPrompt = _findInPrompt(asked, result.detail, fixed);
      }
      result.recalled = _firstWord(result.narration, result.detail.keywords);
    }

    try {
      await play(main, '', 'long-t00', opening: true);
      print('  opening played');
      var lastNarration = '';
      final earlier = <String>[];
      for (var number = 1; number <= _turnsBeforeQuestions; number++) {
        // Turns 1-5 plant the six details, as in the recall playtest; the
        // rest are written by the player simulator (#985), from the story
        // so far, so no two runs or turns repeat.
        final input = number <= longRunPlantingInputs.length
            ? longRunPlantingInputs[number - 1]
            : _depthProbes && longRunDepthPlanting.containsKey(number)
            ? longRunDepthPlanting[number]!
            : _recentProbes && _recentPlanting.containsKey(number)
            ? _recentPlanting[number]!
            : await player.next(number, lastNarration, earlier);
        earlier.add(input);
        final before = (usage.promptTokens, usage.completionTokens);
        final summaryBefore = (
          usage.summaryPromptTokens,
          usage.summaryCompletionTokens,
          usage.summaryCost,
        );
        final shown = await play(main, input, 'long-t${_two(number)}');
        lastNarration = shown;
        turnsPlayed = number;
        narrations.add(shown);
        for (final detail in _activeDetails) {
          if (detail.plantedTurn == number) {
            keptAtPlanting[detail.id] = _kept(database, detail);
          }
        }
        // A server that reports no usage (the fake one) leaves no row.
        (perTurn.lastOrNull ?? _PerTurn('long-t${_two(number)}'))
          ..number = number
          ..summaryPrompt = usage.summaryPromptTokens - summaryBefore.$1
          ..summaryCompletion = usage.summaryCompletionTokens - summaryBefore.$2
          ..summaryCost = usage.summaryCost - summaryBefore.$3
          ..replyChars = shown.length;
        final row = turnRows.last;
        print(
          '  turn $number: ${usage.promptTokens - before.$1} prompt, '
          '${usage.completionTokens - before.$2} completion tokens, '
          '${row.provider} ${row.model}'
          '${row.switched ? ' (switched to the backup)' : ''}',
        );
        if (_midAskTurns.contains(number)) {
          final planted = [
            for (final detail in _activeDetails)
              if (detail.plantedTurn <= number)
                _Result(detail, kept: _kept(database, detail)),
          ];
          midResults[number] = planted;
          for (final result in planted) {
            await ask(result, database, 'long-t${_two(number)}-q');
            print(
              '  turn $number question ${result.detail.id}: '
              '${result.verdict}',
            );
          }
        }
      }
      if (_continuity && narrations.length >= 8) {
        final last = narrations.sublist(narrations.length - 8);
        final names = [for (final n in last) _namesIn(n)];
        final sent = recorder.requests.length;
        final reply = await play(
          turnsFor(_copyOf(database)),
          _continuityAsk,
          'long-continuity',
        );
        final asked = recorder.requests
            .skip(sent)
            .where(_isTurnRequest)
            .lastOrNull;
        if (asked != null) {
          final text = [
            for (final m in asked)
              if (m is Map && m['content'] is String) m['content'] as String,
          ].join('\n');
          final at = text.indexOf('[Recent turns]');
          continuityHeld = at < 0
              ? 0
              : RegExp(
                  r'^Player: ',
                  multiLine: true,
                ).allMatches(text.substring(at)).length;
        }
        for (var age = 1; age <= 8; age++) {
          final mine = names[8 - age];
          final others = {
            for (var i = 0; i < 8; i++)
              if (i != 8 - age) ...names[i],
          };
          final words = (mine.difference(others).toList()..sort())
              .take(4)
              .toList();
          if (words.isEmpty) continue;
          continuity.add((
            age: age,
            turn: turnsPlayed - age + 1,
            words: words,
            hit: words.any(
              (w) => reply.toLowerCase().contains(w.toLowerCase()),
            ),
          ));
        }
        print(
          '  continuity: ${continuity.where((c) => c.hit).length} of '
          '${continuity.length} turns recalled, $continuityHeld recent '
          'turns in the prompt',
        );
      }
      for (final detail in _activeDetails) {
        results.add(_Result(detail, kept: _kept(database, detail)));
      }
      for (final result in results) {
        await ask(result, database, 'long-q');
        print('  question ${result.detail.id}: ${result.verdict}');
      }
    } on _Stopped catch (error) {
      stopped = error;
      print('  stopped at ${error.turn}: ${error.message}');
      if (results.isEmpty) {
        for (final detail in _activeDetails) {
          results.add(_Result(detail, kept: _kept(database, detail)));
        }
      }
    } finally {
      for (final listener in listening) {
        await listener.cancel();
      }
      recorder.close();
    }

    // The report.
    final date = '${started.year}-${_two(started.month)}-${_two(started.day)}';
    final time = '${_two(started.hour)}:${_two(started.minute)}';
    final folder = Directory(settings.out);
    await folder.create(recursive: true);
    final base =
        '$date-long-run-${_safeName(label)}-${_safeName(settings.model)}';
    var file = File('${folder.path}/$base.md');
    for (var suffix = 2; await file.exists(); suffix++) {
      file = File('${folder.path}/$base-$suffix.md');
    }
    final asked = results.where((result) => result.asked).length;
    final report = StringBuffer()
      ..writeln('# Long-run playtest (#985): $label, ${settings.model}')
      ..writeln()
      ..writeln('| Field | Value |')
      ..writeln('|---|---|')
      ..writeln('| Date | $date $time |')
      ..writeln('| Label | ${_cell(label)} |')
      ..writeln('| Branch | ${branch.isEmpty ? '(detached)' : branch} |')
      ..writeln('| Commit | ${commit.isEmpty ? 'unknown' : commit} |')
      ..writeln(
        '| Provider | ${provider.name} (${provider.id})'
        '${settings.baseUrl.isEmpty ? '' : ', base URL overridden'} |',
      )
      ..writeln('| Model | ${settings.model} |')
      ..writeln(
        '| Backup | ${backupProvider == null ? 'none' : '${backupProvider.name} (${backupProvider.id}), $backupModel'
                  '${settings.backupOnMain || settings.backupBaseUrl.isEmpty ? '' : ', base URL overridden'}'} |',
      )
      ..writeln('| Temperature | $defaultTemperature |')
      ..writeln(
        '| Fact contract | ${wording == null ? 'the app\'s' : 'without the '
                  '#1007 wording, taken out of ${wording.rewritten} requests'} |',
      )
      ..writeln('| Max output | ${settings.maxOutputTokens} |')
      ..writeln(
        "| History (#1162) | ${_history == null ? "the model's own" : '${_history!.tokens} tokens, ${_history!.turns} turns'} |",
      )
      ..writeln("| Presence penalty | ${_presence ?? "the model's own"} |")
      ..writeln('| Reasoning | ${_cell(_reasoningText(settings.reasoning))} |')
      ..writeln(
        '| Turns played | opening and $turnsPlayed of '
        '$_turnsBeforeQuestions, $asked of ${_activeDetails.length} questions'
        '${midResults.isEmpty ? '' : ', and ${midResults.values.fold<int>(0, (a, b) => a + b.length)} more at turns ${midResults.keys.join(', ')}'} |',
      )
      ..writeln('| Status | ${stopped == null ? 'complete' : 'incomplete'} |');
    if (stopped != null) {
      report
        ..writeln()
        ..writeln(
          'Stopped at `${stopped.turn}` after a retry: '
          '${_cell(stopped.message)}',
        );
    }
    report
      ..writeln()
      ..writeln(_usageSection(perTurn))
      ..writeln(player.describe())
      ..writeln('## Details')
      ..writeln()
      ..writeln(
        '| Detail | Planted | Question | Kept as a fact | In prompt '
        '| Recalled | Verdict | Answered by |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|');
    for (final result in results) {
      final found = result.inPrompt;
      final inPrompt = !result.asked
          ? '-'
          : found == null
          ? 'no'
          : 'yes: "${found.keyword}", message ${found.message} '
                '(${found.role}), ${_cell(found.section)}';
      final recalled = !result.asked
          ? '-'
          : result.recalled == null
          ? 'no'
          : 'yes: "${result.recalled}"';
      report.writeln(
        '| ${result.detail.id} | turn ${result.detail.plantedTurn} '
        '| ${_cell(result.detail.question)} | ${result.kept ? 'yes' : 'no'} '
        '| $inPrompt | $recalled | ${result.verdict} '
        '| ${_cell(result.answeredBy)} |',
      );
    }
    if (_continuity) {
      report
        ..writeln()
        ..writeln('## Continuity of the recent turns (#990)')
        ..writeln()
        ..writeln(
          'After turn $turnsPlayed the model was asked to tell what '
          'happened lately. "Age" 1 is the latest turn. A turn counts as '
          'recalled when the reply holds one of the names only that turn '
          'of the last 8 mentions. The prompt held $continuityHeld recent '
          'turns word for word.',
        )
        ..writeln()
        ..writeln('| Age | Turn | Names only it holds | Recalled |')
        ..writeln('|---|---|---|---|');
      for (final c in continuity) {
        report.writeln(
          '| ${c.age} | ${c.turn} | ${c.words.join(', ')} '
          '| ${c.hit ? 'yes' : 'no'} |',
        );
      }
      report
        ..writeln()
        ..writeln(
          'Recalled: ${continuity.where((c) => c.hit).length} of '
          '${continuity.length} turns that had names of their own.',
        );
    }
    {
      report
        ..writeln()
        ..writeln('## Stored as facts (#999)')
        ..writeln()
        ..writeln(
          'Facts the turn recorded, and proposals it had rejected, from the '
          'turn\'s own trace; "Fact after its turn" is whether the detail '
          'was a stored fact right after the turn that planted it.',
        )
        ..writeln()
        ..writeln(
          '| Detail | Planted | Fact after its turn | Fact at the end '
          '| Facts that turn | Rejected that turn |',
        )
        ..writeln('|---|---|---|---|---|---|');
      for (final result in results) {
        final id = result.detail.id;
        final stat = factStats['long-t${_two(result.detail.plantedTurn)}'];
        report.writeln(
          '| $id | turn ${result.detail.plantedTurn} '
          '| ${keptAtPlanting[id] == null ? '-' : (keptAtPlanting[id]! ? 'yes' : 'no')} '
          '| ${result.kept ? 'yes' : 'no'} '
          '| ${stat?.recorded ?? '-'} | ${stat == null ? '-' : stat.rejected + stat.envelopes} |',
        );
      }
      final stats = [
        for (final entry in factStats.entries)
          if (entry.key.startsWith('long-t')) entry.value,
      ];
      final turnsWithFacts = stats.where((e) => e.recorded > 0).length;
      final atCap = stats.where((e) => e.recorded >= maxFactsPerTurn).length;
      report
        ..writeln()
        ..writeln(
          '${stats.length} turns: ${stats.fold<int>(0, (n, e) => n + e.recorded)} '
          'facts recorded, $turnsWithFacts turns recorded at least one, '
          '$atCap at the cap of $maxFactsPerTurn; '
          '${stats.fold<int>(0, (n, e) => n + e.rejected)} fact proposals '
          'and ${stats.fold<int>(0, (n, e) => n + e.envelopes)} proposal '
          'envelopes rejected.',
        );
    }
    if (_depthProbes) {
      report
        ..writeln()
        ..writeln('## Recall by depth (#1001)')
        ..writeln()
        ..writeln(
          'Details planted at turns 50, 100 and 200 (and the six early '
          'ones), each asked about at turns ${[..._midAskTurns, _turnsBeforeQuestions].join(', ')} '
          'on its own copy of the campaign. Each cell is the verdict and, '
          'when the detail was in the prompt, the part of it: a fact list, '
          'the recap (`Story so far`) or the recent turns. "Kept as a '
          'fact" is at the end of the run.',
        )
        ..writeln()
        ..writeln(
          '| Detail | Planted | Kept as a fact | ${[..._midAskTurns, _turnsBeforeQuestions].map((t) => 'Asked at $t').join(' | ')} |',
        )
        ..writeln(
          '|---|---|---|${[..._midAskTurns, _turnsBeforeQuestions].map((_) => '---').join('|')}|',
        );
      String cell(_Result? r) => r == null || !r.asked
          ? '-'
          : '${r.verdict}${r.inPrompt == null ? '' : ' (${_cell(r.inPrompt!.section)})'}';
      for (final result in results) {
        final id = result.detail.id;
        report.writeln(
          '| $id | turn ${result.detail.plantedTurn} '
          '| ${result.kept ? 'yes' : 'no'} | '
          '${[for (final turn in _midAskTurns) cell(midResults[turn]?.where((r) => r.detail.id == id).firstOrNull), cell(result)].join(' | ')} |',
        );
      }
      final columns = {
        for (final turn in _midAskTurns) turn: midResults[turn] ?? <_Result>[],
        _turnsBeforeQuestions: results,
      };
      report
        ..writeln()
        ..writeln(
          'Recalled, of the details planted by then: ${columns.entries.map((e) {
            final asked = e.value.where((r) => r.asked).toList();
            return 'turn ${e.key}: ${asked.where((r) => r.verdict == 'recalled' || r.verdict == 'recalled without the prompt').length} of ${asked.length}';
          }).join('; ')}. In the prompt: ${columns.entries.map((e) {
            final asked = e.value.where((r) => r.asked).toList();
            return 'turn ${e.key}: ${asked.where((r) => r.inPrompt != null).length} of ${asked.length}';
          }).join('; ')}.',
        );
    }
    final requests = recorder.requests.length;
    // Which requests asked for light reasoning, from their bodies (#499).
    var turnRequests = 0, lightTurns = 0, summaryRequests = 0;
    var lightSummaries = 0;
    for (final (index, messages) in recorder.requests.indexed) {
      final light = recorder.reasoning[index] != null;
      if (_isSummaryRequest(messages)) {
        summaryRequests++;
        if (light) lightSummaries++;
      } else {
        turnRequests++;
        if (light) lightTurns++;
      }
    }
    final switches = turnRows.where((row) => row.switched).length;
    final limited = turnRows.where((row) => row.limit != '-').length;
    final names = {
      provider.id: '${provider.name} (${provider.id}), ${settings.model}',
      if (backupProvider != null && !settings.backupOnMain)
        backupProvider.id:
            '${backupProvider.name} (${backupProvider.id}), $backupModel',
    };
    report
      ..writeln()
      ..writeln('## Totals')
      ..writeln()
      ..writeln(
        '- Requests: $requests'
        '${usage.retried > 0 ? ' (${usage.retried} failed and were sent again)' : ''}',
      )
      ..writeln('- Prompt tokens: ${usage.promptTokens}')
      ..writeln('- Completion tokens: ${usage.completionTokens}')
      ..writeln(
        usage.priced == requests && requests > 0
            ? '- Cost: \$${usage.cost.toStringAsFixed(4)}'
            : '- Cost: tokens only: ${requests - usage.priced} of $requests '
                  'requests reported no cost'
                  '${usage.priced > 0 ? ' (the rest: \$${usage.cost.toStringAsFixed(4)})' : ''}',
      )
      ..writeln(
        '- Story summary requests: $summaryRequests, '
        '${usage.summaryRequests} reporting usage (prompt '
        '${usage.summaryPromptTokens}, completion '
        '${usage.summaryCompletionTokens}, cost '
        '\$${usage.summaryCost.toStringAsFixed(4)}); in the totals above',
      )
      ..writeln(
        '- Light reasoning asked (#499): $lightTurns of '
        '$turnRequests other requests (turns, the opening and the '
        'questions), $lightSummaries of $summaryRequests '
        'story summary requests',
      )
      ..writeln('- ${_pinnedFacts(database)}')
      ..writeln(
        '- Switches to the backup: $switches of ${turnRows.length} '
        'turn and question attempts'
        '${backupProvider == null ? ' (no backup)' : ''}; $limited '
        'attempts reported a free limit',
      )
      ..writeln(
        '- By provider (story summaries count with the main '
        'provider; requests that failed report no usage):',
      );
    for (final MapEntry(key: id, value: name) in {
      ...names,
      for (final id in usage.byProvider.keys)
        if (!names.containsKey(id)) id: id,
    }.entries) {
      final used = usage.byProvider[id] ?? _ProviderUsage();
      final cost = used.requests > 0 && used.priced == used.requests
          ? 'cost \$${used.cost.toStringAsFixed(4)}'
          : 'tokens only (${used.requests - used.priced} reported no cost'
                '${used.priced > 0 ? '; the rest \$${used.cost.toStringAsFixed(4)}' : ''})';
      report.writeln(
        '  - $name: ${used.requests} requests reporting usage, '
        'prompt ${used.promptTokens}, completion ${used.completionTokens}, '
        '$cost',
      );
    }
    report.write(_requestsSection(turnRows));
    report
      ..writeln()
      ..writeln(
        'Verdicts: `recalled` (in the prompt and in the answer), '
        '`model miss` (in the prompt, not in the answer: the model), '
        '`context miss` (not in the prompt: context selection), '
        '`recalled without the prompt`. "In prompt" skips the player\'s '
        'action and any line already in the opening\'s prompt (fixed '
        'instructions); "kept as a fact" looks at the facts, places and '
        'NPC states only.',
      )
      ..writeln()
      ..writeln('## Turns')
      ..writeln()
      ..writeln(
        'Every attempt at a turn or question, with the provider and '
        'model that played it. "Limit" is a free limit reported during '
        'the attempt (#448); "Backup" is what became of the backup then '
        '(`used`: switched; `limited`: switched, and the backup reported a '
        'limit too).',
      )
      ..writeln()
      ..writeln(
        '| Turn | Attempt | Provider | Model | Limit | Backup | '
        'Result | Requests | Failures |',
      )
      ..writeln('|---|---|---|---|---|---|---|---|---|');
    for (final row in turnRows) {
      report.writeln(
        '| ${row.turnId} | ${row.attempt} | ${row.provider} '
        '| ${_cell(row.model)} | ${row.limit} | ${row.backup} '
        '| ${row.ok ? 'played' : 'failed'} '
        '| ${_cell(row.requests.join(', '))} '
        '| ${_cell(row.failures.join(', '))} |',
      );
    }
    report
      ..writeln()
      ..writeln('## Answers')
      ..writeln();
    for (final result in results.where((result) => result.asked)) {
      final narration = result.narration.replaceAll(RegExp(r'\s+'), ' ').trim();
      report
        ..writeln('### ${result.detail.id}')
        ..writeln()
        ..writeln(
          '> ${narration.length > 400 ? '${narration.substring(0, 400)}...' : narration}',
        )
        ..writeln();
    }
    await file.writeAsString(report.toString());
    print('Report: ${file.absolute.path}');
    expect(
      stopped,
      isNull,
      reason: 'The run stopped early; the report is marked incomplete.',
    );
  }, timeout: const Timeout(Duration(hours: 6)));
}

/// One story turn's real usage, as the provider reported it, and the story
/// summary calls made after it (#985).
class _PerTurn {
  _PerTurn(this.turnId);

  final String turnId;
  int number = 0;
  int requests = 0;
  int promptTokens = 0;
  int completionTokens = 0;
  int cachedTokens = 0;
  double cost = 0;
  int replyChars = 0;
  int summaryPrompt = 0;
  int summaryCompletion = 0;
  double summaryCost = 0;

  /// Adds one request of the turn (a retry adds another).
  void add(TurnUsage event) {
    requests++;
    promptTokens += event.promptTokens;
    completionTokens += event.completionTokens;
    cachedTokens += event.cachedTokens;
    cost += event.cost ?? 0;
  }
}

/// The report's usage tables: the checkpoints, then every ten turns.
String _usageSection(List<_PerTurn> all) {
  final played = all.where((t) => t.number > 0).toList();
  if (played.isEmpty) return '';
  String pct(num a, num b) =>
      b == 0 ? '-' : '${(100 * a / b).toStringAsFixed(0)}%';
  // Each figure is the mean of that turn and the four before it, as one
  // turn alone is noisy.
  double mean(int n, num Function(_PerTurn) f) {
    final window = played.where((t) => t.number <= n && t.number > n - 5);
    return window.isEmpty
        ? 0
        : window.fold<num>(0, (a, t) => a + f(t)) / window.length;
  }

  final out = StringBuffer()
    ..writeln('## Real usage by turn (#985)')
    ..writeln()
    ..writeln(
      "From the provider's own usage reports (its tokenizer, not the "
      "engine's 4-characters estimate). \"Prompt\" is the story turn's "
      'requests (a turn sends more than one when the engine asks the model '
      'again, so "Prompt per request" is the size of one prompt); the '
      'story summary calls made after it are in the '
      'second table. "Cached" is the part of the prompt the provider read '
      'from its cache. Each figure in the first table is the mean of that '
      'turn and the four before it.',
    )
    ..writeln()
    ..writeln(
      '| Turn | Requests | Prompt, all requests | Prompt per request '
      '| Cached share | Reply (completion) | Reply characters '
      '| Cost per turn |',
    )
    ..writeln('|---|---|---|---|---|---|---|---|');
  for (final n in _checkpoints) {
    if (!played.any((t) => t.number == n)) continue;
    final p = mean(n, (t) => t.promptTokens);
    final c = mean(n, (t) => t.cachedTokens);
    final r = mean(n, (t) => t.requests);
    out.writeln(
      '| $n | ${r.toStringAsFixed(1)} | ${p.round()} '
      '| ${r == 0 ? 0 : (p / r).round()} | ${pct(c, p)} '
      '| ${mean(n, (t) => t.completionTokens).round()} '
      '| ${mean(n, (t) => t.replyChars).round()} '
      '| \$${mean(n, (t) => t.cost + t.summaryCost).toStringAsFixed(5)} |',
    );
  }
  out
    ..writeln()
    ..writeln(
      '| Turns | Requests per turn | Prompt, mean | Reply, mean '
      '| Story summary calls: prompt, completion | Cost of the ten turns |',
    )
    ..writeln('|---|---|---|---|---|---|');
  for (var start = 1; start <= played.last.number; start += 10) {
    final block = played
        .where((t) => t.number >= start && t.number < start + 10)
        .toList();
    if (block.isEmpty) continue;
    num sum(num Function(_PerTurn) f) => block.fold<num>(0, (a, t) => a + f(t));
    out.writeln(
      '| $start-${block.last.number} '
      '| ${(sum((t) => t.requests) / block.length).toStringAsFixed(1)} '
      '| ${(sum((t) => t.promptTokens) / block.length).round()} '
      '| ${(sum((t) => t.completionTokens) / block.length).round()} '
      '| ${sum((t) => t.summaryPrompt)}, ${sum((t) => t.summaryCompletion)} '
      '| \$${sum((t) => t.cost + t.summaryCost).toStringAsFixed(4)} |',
    );
  }
  final calls = played.fold<int>(0, (a, t) => a + t.requests);
  final turnPrompt = played.fold<int>(0, (a, t) => a + t.promptTokens);
  final cached = played.fold<int>(0, (a, t) => a + t.cachedTokens);
  out
    ..writeln()
    ..writeln(
      'Over ${played.length} turns: $turnPrompt story prompt tokens in '
      '$calls requests, of which $cached (${pct(cached, turnPrompt)}) '
      "were read from the provider's cache.",
    )
    ..writeln();
  return out.toString();
}

/// The model that writes the player's actions (#985), the same for every
/// model under test.
final _playerModel =
    Platform.environment['AZERPG_PLAYTEST_PLAYER_MODEL'] ??
    'anthropic/claude-haiku-5.5';

/// What kind of action the player takes next, taken in turn so a long
/// campaign changes pace: talk, search, travel, fight, plan, rest.
const _beats = [
  'talk with someone in the scene, in your own words, about something new',
  'investigate something specific in the place you are in',
  'travel somewhere you have not been yet in this story',
  'take a risk: a chase, a fight, a climb or a bluff',
  'make or change a plan, and say it aloud to a companion',
  'rest, eat or repair gear, and let a quiet moment pass',
  'meet someone new, or follow a rumour about someone',
  'use or trade an item you carry, or buy something',
  'react to what just happened with a strong feeling and act on it',
  'let a day or more pass on the road, then something small goes wrong',
  'ask a companion a personal question about their past',
  'break a rule or do something sneaky',
];

/// Writes the player's action each turn from the story so far (#985): a
/// separate model plays Ari, as a person at the keyboard would, reacting to
/// the last narration. An action that names a recall keyword is written
/// again, since the questions at the end must stay unspoiled; with no
/// simulator, or after three tries, the recall playtest's own scripted
/// inputs are used again.
class _Player {
  _Player(this._client);

  final ChatClient? _client;
  int written = 0;
  int fallbacks = 0;

  Future<String> next(
    int number,
    String lastNarration,
    List<String> earlier,
  ) async {
    final keywords = [
      for (final detail in [..._details, ..._depthDetails]) ...detail.keywords,
    ];
    final client = _client;
    if (client != null) {
      final beat = _beats[(number * 7) % _beats.length];
      final recent = earlier.reversed.take(8).toList().reversed;
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          final text =
              (await client.generate(
                    systemPrompt:
                        'You play Ari, a courier on the Ash Coast, in a '
                        'text roleplay. Write only Ari\'s next action or '
                        'line, in the first person, one or two sentences, '
                        'like a real player typing quickly. Vary '
                        'your openings and your goals. Never repeat an '
                        'earlier action. Do not narrate outcomes.',
                    userMessage:
                        'What just happened:\n'
                        '${lastNarration.length > 1500 ? lastNarration.substring(lastNarration.length - 1500) : lastNarration}\n\n'
                        'Your last actions:\n'
                        '${recent.map((a) => '- $a').join('\n')}\n\n'
                        'This turn, $beat. Write the action.',
                  ))
                  .replaceAll(RegExp(r'\s+'), ' ')
                  .trim()
                  .replaceAll(RegExp('^["\']|["\']\$'), '');
          if (text.isNotEmpty && _firstWord(text, keywords) == null) {
            written++;
            return text;
          }
        } on Object catch (error) {
          print('  player simulator failed ($error)');
        }
      }
    }
    fallbacks++;
    return _ordinaryInputs[(number - 6) % _ordinaryInputs.length];
  }

  String describe() => _client == null
      ? 'Player: the recall playtest\'s scripted inputs, repeated '
            '($fallbacks turns).\n'
      : 'Player simulator: $_playerModel wrote $written actions from the '
            'story so far; $fallbacks turns used a scripted input instead.\n';
}
