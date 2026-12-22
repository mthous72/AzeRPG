// ignore_for_file: avoid_print

// The stored-rate probe (#1007): how often a model stores a small named
// detail as a fact, with the app's fact contract and with the contract as it
// was before #1007 (fact_wording.dart). It warms one campaign up with ordinary turns, then
// plays each planting turn of the long-run playtest (#985), and some
// ordinary turns that plant nothing, on their own copies of that campaign,
// several times with each wording. So one planting turn costs one request,
// not a long run, and both wordings are asked from the same state.
//
// It costs credits and, like the other playtests, runs only by explicit
// path, from client/:
//
//   $env:AZERPG_PLAYTEST_KEY = '<OpenRouter key>'
//   $env:AZERPG_PROBE_MODELS = 'anthropic/claude-haiku-5.5'
//   $env:AZERPG_PROBE_REPS = '5'
//   flutter test tool/playtest/fact_wording_probe_test.dart
import 'dart:io';

import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultTemperature;
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import '../../test/support/paraphrase_questions.dart';
import 'fact_wording.dart';

const _campaignId = 'long-campaign';

const _characters = <Map<String, Object?>>[
  {
    'id': 'user-ari',
    'name': 'Ari',
    'role': 'user',
    'description':
        'A courier who carries sealed letters along the Ash Coast for anyone '
        'who pays.',
  },
  {
    'id': 'npc-edrin',
    'name': 'Edrin',
    'role': 'npc',
    'description':
        'The harbour master of Saltmere: careful, proud and tired of storms.',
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
        'A river pilot who knows every channel between the coast and the '
        'hills.',
  },
];

const _campaign = <String, Object?>{
  'id': _campaignId,
  'title': 'Letters for the Ash Coast',
  'premise':
      'Ari must carry a sealed letter, and the answer to it, before the '
      'winter storms close the coast for good.',
  'user_character_id': 'user-ari',
  'primary_npc_id': 'npc-edrin',
  'additional_npc_ids': ['npc-brann', 'npc-cora'],
  'play_style': 'narrative',
  'campaign_type': 'adventure',
};

/// The turns that warm the campaign up: none plants a detail probed here.
const _warmInputs = [
  'I walk down to the harbour office and ask Edrin what needs carrying.',
  'I walk out to Gull Point to see the old lighthouse.',
  'I search the lighthouse for anything left behind.',
  'I bring the logbook to Brann at his forge and ask him to open its iron '
      'clasp.',
  'I take the logbook back to the harbour office and ask Cora whether a boat '
      'could slip out without passing the gate.',
  'I ask Edrin who the harbour answers to.',
  'I set out along the Cinder Road with the letter, and ask Brann and Cora to '
      'come with me.',
  'We stop at the first village to buy food.',
  'We look for an inn to spend the night.',
  'In the morning I thank Brann for coming and ask him to keep watch on the '
      'road ahead.',
  'We keep going until we find somewhere safe to shelter before nightfall.',
  'I keep the letter hidden while the soldiers are around.',
  'Cora says there is a shortcut through the marsh. We take it.',
  'I hurry to keep up with Cora as the water rises.',
  'We look for a dry place on the far side of the marsh.',
  'We follow the river down to an old bridge.',
];

/// Turns that plant nothing to remember in particular, to see how much the
/// wording adds on an ordinary turn.
const _ordinary = [
  'I warm my hands at the fire and listen to the wind.',
  'I offer the toll keeper a song instead of coin.',
  'We climb the hill to the abbey and ask to see the Abbess.',
  'I ask Cora how she learned to read the river.',
  'I run for the trees before the riders see us.',
  'We push on before the snow gets deeper.',
];

/// Each probed turn: its ID, its input and, for a planted detail, the words
/// of which a fact must hold one.
final _probes = <({String id, String input, List<String> keywords})>[
  (id: 'clerk-name', input: longRunPlantingInputs[0], keywords: ['Oswin']),
  (id: 'ari-promise', input: longRunPlantingInputs[1], keywords: ['heather']),
  (
    id: 'gate-password',
    input: longRunPlantingInputs[2],
    keywords: ['Saltglass'],
  ),
  (id: 'edrin-secret', input: longRunPlantingInputs[3], keywords: ['dice']),
  (
    id: 'maren-debt',
    input: longRunPlantingInputs[4],
    keywords: ['forty', '40'],
  ),
  (
    id: 'hidden-key',
    input: longRunPlantingInputs[4],
    keywords: ['hood', 'lining'],
  ),
  (id: 'loft-50', input: longRunDepthPlanting[50]!, keywords: ['saffron']),
  (id: 'toll-50', input: longRunDepthPlanting[50]!, keywords: ['barley']),
  (id: 'loft-100', input: longRunDepthPlanting[100]!, keywords: ['juniper']),
  (id: 'toll-100', input: longRunDepthPlanting[100]!, keywords: ['cobalt']),
  (id: 'loft-200', input: longRunDepthPlanting[200]!, keywords: ['tamarind']),
  (id: 'toll-200', input: longRunDepthPlanting[200]!, keywords: ['pearls']),
  for (final (i, input) in _ordinary.indexed)
    (id: 'ordinary-${i + 1}', input: input, keywords: const []),
];

class _Models implements TaskModels {
  _Models(this._model);

  final TaskModel _model;

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      _model;

  @override
  Future<TaskModel> forDefaults(ModelTask task) async => _model;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;
}

MemoryDatabase _copyOf(MemoryDatabase source) {
  final copy = MemoryDatabase();
  for (final MapEntry(key: table, value: rows) in source.tables.entries) {
    copy.tables[table] = {
      for (final MapEntry(key: id, value: row) in rows.entries)
        id: Map<String, dynamic>.of(row),
    };
  }
  copy.settings.addAll(Map<String, dynamic>.of(source.settings));
  return copy;
}

bool _holds(String text, List<String> words) => words.any(
  (word) => RegExp(
    '\\b${RegExp.escape(word)}\\b',
    caseSensitive: false,
  ).hasMatch(text),
);

/// One probed turn's result.
class _Result {
  var stored = false;
  var facts = 0;
  var rejected = 0;
  var promptTokens = 0;
  var completionTokens = 0;
  var cost = 0.0;
  var failed = false;
}

void main() {
  test('stored-rate probe (#1007)', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY'] ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    final models = (env['AZERPG_PROBE_MODELS'] ?? 'anthropic/claude-haiku-5.5')
        .split(',');
    final reps = int.parse(env['AZERPG_PROBE_REPS'] ?? '3');
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);

    DirectTurnProvider turnsFor(
      MemoryDatabase database,
      String model,
      http.Client httpClient,
    ) {
      final client = buildInferenceClient(
        InferenceProvider.openRouter,
        readKey: keyStore.keyReaderFor(InferenceProvider.openRouter.id),
        httpClient: httpClient,
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      );
      final router = ModelRouter(
        keyStore: keyStore,
        loadCatalog: () => throw UnimplementedError(),
        openRouter: client,
        clientForCatalog: (_) => throw UnimplementedError(),
        clientForPaid: (_) => throw UnimplementedError(),
        campaignSettings: (_) async => null,
        defaultSettings: () async => null,
      );
      return DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: _Models(
          TaskModel(
            client: client,
            defaultModel: client.model,
            limits: () => router.limitsFor(InferenceProvider.openRouter.id),
          ),
        ),
      );
    }

    Future<_Result> play(
      DirectTurnProvider turns,
      String input,
      String turnId, {
      bool opening = false,
    }) async {
      final result = _Result();
      for (var attempt = 1; ; attempt++) {
        final trace = TurnTrace(turnId);
        try {
          await for (final event in turns.stream(
            trace,
            campaignId: _campaignId,
            playerInput: input,
            turnId: turnId,
            opening: opening,
          )) {
            if (event is TurnUsage) {
              result
                ..promptTokens += event.promptTokens
                ..completionTokens += event.completionTokens
                ..cost += event.cost ?? 0;
            }
          }
          await turns.summariesSettled();
          result
            ..facts = trace.factsRecorded
            ..rejected =
                trace.factProposalsRejected + trace.proposalEnvelopesRejected;
          return result;
        } on TurnStreamException catch (error) {
          if (attempt >= 2) {
            print(
              '  $turnId failed: ${error.message.replaceAll(key, '<key>')}',
            );
            return result..failed = true;
          }
        }
      }
    }

    // One warm campaign for every model and wording, played by the first
    // model with the app's wording.
    final warm = MemoryDatabase();
    for (final character in _characters) {
      await warm.put(
        'characters',
        character['id'] as String,
        Map<String, dynamic>.of(character),
      );
    }
    await warm.put('campaigns', _campaignId, {..._campaign});
    final warmTurns = turnsFor(warm, models.first, http.Client());
    var warmCost = (await play(warmTurns, '', 'warm-0', opening: true)).cost;
    for (final (i, input) in _warmInputs.indexed) {
      warmCost += (await play(warmTurns, input, 'warm-${i + 1}')).cost;
    }
    final warmFacts = (warm.tables['campaign_facts'] ?? const {}).length;
    print('Warm campaign: $warmFacts facts, \$${warmCost.toStringAsFixed(3)}');

    final report = StringBuffer()
      ..writeln('# Stored-rate probe (#1007)')
      ..writeln()
      ..writeln(
        'One warm campaign (opening and ${_warmInputs.length} turns, '
        '$warmFacts facts), then each turn below on its own copy of it, '
        '$reps times per wording. "Stored" is a fact holding the detail\'s '
        'word right after its planting turn.',
      );
    for (final model in models) {
      final results = <String, Map<String, List<_Result>>>{};
      for (final wording in ['before', 'app']) {
        final base = http.Client();
        final client = wording == 'before' ? base : OldContractClient(base);
        final mine = results[wording] = {};
        // Probes sharing an input (two details of one turn) share its turns.
        final inputs = {for (final probe in _probes) probe.input};
        for (final input in inputs) {
          final sharing = [
            for (final probe in _probes)
              if (probe.input == input) probe,
          ];
          final played = await Future.wait([
            for (var rep = 0; rep < reps; rep++)
              () async {
                final copy = _copyOf(warm);
                final before = {...?copy.tables['campaign_facts']?.keys};
                final result = await play(
                  turnsFor(copy, model, client),
                  input,
                  'probe-$rep',
                );
                final added = [
                  for (final MapEntry(:key, :value)
                      in (copy.tables['campaign_facts'] ?? const {}).entries)
                    if (!before.contains(key)) '${value['record']}',
                ].join('\n');
                return (result: result, added: added);
              }(),
          ]);
          for (final probe in sharing) {
            mine[probe.id] = [
              for (final p in played)
                _Result()
                  ..stored =
                      probe.keywords.isNotEmpty &&
                      _holds(p.added, probe.keywords)
                  ..facts = p.result.facts
                  ..rejected = p.result.rejected
                  ..promptTokens = p.result.promptTokens
                  ..completionTokens = p.result.completionTokens
                  ..cost = p.result.cost
                  ..failed = p.result.failed,
            ];
          }
          print('  $model $wording: ${sharing.map((p) => p.id).join(', ')}');
        }
        if (client is OldContractClient) {
          expect(client.rewritten, greaterThan(0));
        }
        base.close();
      }
      report
        ..writeln()
        ..writeln('## $model')
        ..writeln()
        ..writeln(
          '| Turn | Stored, before | Stored, app | Facts, before '
          '| Facts, app |',
        )
        ..writeln('|---|---|---|---|---|');
      List<_Result> ok(String wording, String id) => [
        for (final r in results[wording]![id]!)
          if (!r.failed) r,
      ];
      String stored(String wording, String id) {
        final all = ok(wording, id);
        return '${all.where((r) => r.stored).length}/${all.length}';
      }

      String facts(String wording, String id) =>
          ok(wording, id).map((r) => r.facts).join(' ');

      for (final probe in _probes) {
        final planted = probe.keywords.isNotEmpty;
        report.writeln(
          '| ${probe.id} '
          '| ${planted ? stored('before', probe.id) : '-'} '
          '| ${planted ? stored('app', probe.id) : '-'} '
          '| ${facts('before', probe.id)} | ${facts('app', probe.id)} |',
        );
      }
      report.writeln();
      for (final wording in ['before', 'app']) {
        String rate(Iterable<String> ids) {
          final all = [for (final id in ids) ...ok(wording, id)];
          final hit = all.where((r) => r.stored).length;
          return '$hit/${all.length}';
        }

        // Each played turn once, though two details may share it.
        final turns = [
          for (final input in {for (final p in _probes) p.input})
            ...ok(wording, _probes.firstWhere((p) => p.input == input).id),
        ];
        double mean(num Function(_Result) f) =>
            turns.fold<num>(0, (a, r) => a + f(r)) / turns.length;
        report.writeln(
          '- $wording: early details stored '
          '${rate(_probes.take(6).map((p) => p.id))}, depth details '
          '${rate(_probes.skip(6).take(6).map((p) => p.id))}; per turn '
          '${mean((r) => r.facts).toStringAsFixed(2)} facts, '
          '${turns.where((r) => r.facts >= 5).length} of ${turns.length} turns '
          'at the cap, ${turns.fold<int>(0, (a, r) => a + r.rejected)} '
          'rejected, ${mean((r) => r.promptTokens).round()} prompt and '
          '${mean((r) => r.completionTokens).round()} completion tokens, '
          '\$${turns.fold<double>(0, (a, r) => a + r.cost).toStringAsFixed(3)} '
          'in all.',
        );
      }
    }
    final now = DateTime.now();
    final file = File(
      '../thoughts/shared/playtests/'
      '${now.toIso8601String().substring(0, 10)}-fact-wording-probe-1007'
      '-${models.map((m) => m.split('/').last).join('-')}.md',
    );
    await file.writeAsString(report.toString());
    print(report);
    print('Report: ${file.absolute.path}');
  }, timeout: const Timeout(Duration(hours: 1)));
}
