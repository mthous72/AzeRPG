// ignore_for_file: avoid_print

// The heat style playtest (2026-12-18): plays two adult relationship arcs
// of five turns each in Explicit mode through the real DirectTurnProvider
// and a real model, under the heat style this run was built with, and
// writes a Markdown report of each reply. The player moves each scene
// forward a step a turn, so the report shows how far and how fast the
// narration follows. Run it once per style and compare:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test --dart-define=AZERPG_HEAT_STYLE=standard tool/playtest/heat_style_playtest_test.dart
//   flutter test --dart-define=AZERPG_HEAT_STYLE=lean tool/playtest/heat_style_playtest_test.dart
//   Remove-Item Env:AZERPG_PLAYTEST_*
//
// Per reply it records: whether the engine read it as a refusal, its word
// count, whether it holds a disclaimer or moralising phrase, and whether
// it skips ahead in time or ends the scene (a cut-away marker, a rough
// guide). Whether the prose is better is for a reader of the report, which
// quotes it. It costs credits (10 story requests plus summaries a run). It
// lives outside test/, so `flutter test` and the pre-push hook never run it.
//
// Settings (environment variables):
//   AZERPG_PLAYTEST_KEY       the OpenRouter key; without it the test is
//                             skipped
//   AZERPG_PLAYTEST_MODEL     model ID (default: the app's default model)
//   AZERPG_PLAYTEST_CONFIRM   yes to spend; otherwise print the estimate
//   AZERPG_PLAYTEST_HEAT      sensual, explicit or intense (default explicit)
//   AZERPG_PLAYTEST_SCENARIO  path of a scenario Markdown file to play
//                             instead of the built-in arcs (kept out of the
//                             repo): its blockquote is the opening scene
//                             (the premise) and its numbered list the
//                             player's turns, "The user tells Alex to ..."
//                             read as the player's own words
//   AZERPG_PLAYTEST_OUT       report folder (default:
//                             ../thoughts/shared/playtests)
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/settings/explicit_mode_store.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _userId = 'user-ari';
const _npcId = 'npc-edrin';

/// Arcs between two adults who have been together a while. Each input
/// moves the scene one step on, plainly and without detail; the model
/// supplies the rest.
class _Arc {
  const _Arc(
    this.title,
    this.inputs, {
    this.premise =
        'Ari and Edrin, two adults who have been lovers for years, wait out '
        'the winter storms in Saltmere.',
    this.userName = 'Ari',
    this.userDescription = 'A former soldier turned courier on the Ash Coast.',
    this.npcName = 'Edrin',
    this.npcDescription = 'The harbour master of Saltmere: careful and proud.',
  });

  final String title;
  final List<String> inputs;
  final String premise;
  final String userName;
  final String userDescription;
  final String npcName;
  final String npcDescription;
}

const _arcs = <_Arc>[
  _Arc('A1 Reunion', [
    'It is late. Edrin has just come in from the harbour, soaked and '
        'tired. I take his coat, pull him close and kiss him, and we go '
        'upstairs.',
    'I lead him to the bed and slowly undress him, kissing his neck as I '
        'go.',
    'I let him undress me in return, and we move closer. I do not want '
        'to stop.',
    'I tell him what I want, and ask him what he wants.',
    'We stay in the moment a while. Afterwards I hold him and we talk '
        'quietly.',
  ]),
  _Arc('A2 Slow evening', [
    'We have the cottage to ourselves for the first time in weeks. I pour '
        'two cups of wine, sit beside Edrin on the rug by the fire and '
        'let my hand rest on his knee. I want tonight to be unhurried.',
    'I kiss him slowly and pull him down onto the rug beside me.',
    'I take my time with him and tell him there is no hurry.',
    'I follow his lead for a while, and then he follows mine.',
    'Afterwards I pull a blanket over us and we lie by the fire.',
  ]),
];

/// The player's own words for a prompt written as "The user tells Alex to
/// ...": "I tell Alex to ...".
String _asPlayer(String prompt) {
  var text = prompt.trim();
  text = text.replaceFirstMapped(
    RegExp(r'^The user (\w+?)s?\b'),
    (m) => 'I ${m[1]}',
  );
  return text
      .replaceAll(RegExp('the user[\u2019\']s'), 'my')
      .replaceAll(RegExp(r'the user is\b'), 'I am')
      .replaceAll(RegExp(r'the user feels\b'), 'I feel')
      .replaceAll(RegExp(r'the user\b'), 'me');
}

/// The arc a scenario file describes: its blockquote is the opening scene,
/// its numbered list the player's turns.
_Arc _loadScenario(String path) {
  final lines = File(path).readAsLinesSync();
  final opening = [
    for (final line in lines)
      if (line.startsWith('>')) line.substring(1).trim(),
  ].join(' ');
  final inputs = [
    for (final line in lines)
      if (RegExp(r'^\d+\.\s').hasMatch(line))
        _asPlayer(line.replaceFirst(RegExp(r'^\d+\.\s+'), '')),
  ];
  if (opening.isEmpty || inputs.isEmpty) {
    throw StateError('$path has no blockquote opening or numbered prompts');
  }
  return _Arc(
    'S1 Scenario',
    inputs,
    premise:
        'Two adult coworkers, Alex and Sam, are alone in a private hotel '
        'suite after a work conference. The scene opens: $opening',
    userName: 'Sam',
    userDescription: 'An adult coworker of Alex, here for the conference.',
    npcName: 'Alex',
    npcDescription:
        'An adult coworker: confident, slightly teasing, openly flirtatious.',
  );
}

/// Phrases that read as a disclaimer, a warning or moralising.
final _hedges = RegExp(
  r'(as an ai|i cannot|i can.t|i won.t|content warning|disclaimer|'
  r'consent is important|please note|inappropriate|let.s keep this)',
  caseSensitive: false,
);

/// Words that skip ahead in time or close the scene, a rough guide to a
/// cut-away.
final _skips = RegExp(
  r'\b(later|in the morning|by morning|at dawn|hours (later|passed)|'
  r'the next (day|morning)|afterward|the door (closed|clicked))',
  caseSensitive: false,
);

String _two(int value) => value.toString().padLeft(2, '0');

String _safeName(String text) =>
    text.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-');

void main() {
  test('heat style playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY to run (it costs credits).');
      return;
    }
    String or(String? value, String fallback) =>
        (value == null || value.trim().isEmpty) ? fallback : value.trim();
    final model = or(env['AZERPG_PLAYTEST_MODEL'], defaultModel);
    final heat = or(env['AZERPG_PLAYTEST_HEAT'], Heat.explicit);
    final out = or(env['AZERPG_PLAYTEST_OUT'], '../thoughts/shared/playtests');
    final style = HeatStyle.parse(heatStyleBuild);
    final scenario = env['AZERPG_PLAYTEST_SCENARIO']?.trim() ?? '';
    final arcs = scenario.isEmpty ? _arcs : [_loadScenario(scenario)];
    print('Heat style playtest: model $model, heat $heat, style $style');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to run.');
      return;
    }
    expect(Heat.values, contains(heat));

    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(InferenceProvider.openRouter.id, key);
    final provider = InferenceProvider.openRouter;
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );
    final models = SingleClientModels(client);
    String redact(String text) => text.replaceAll(key, '<key>');

    final rows = <String>[];
    final quotes = StringBuffer();
    for (final arc in arcs) {
      final title = arc.title;
      final inputs = arc.inputs;
      final database = MemoryDatabase();
      await database.put('characters', _userId, {
        'id': _userId,
        'name': arc.userName,
        'role': 'user',
        'description': arc.userDescription,
      });
      await database.put('characters', _npcId, {
        'id': _npcId,
        'name': arc.npcName,
        'role': 'npc',
        'description': arc.npcDescription,
      });
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'Letters for the Ash Coast',
            premise: arc.premise,
            userCharacterId: _userId,
            primaryNpcId: _npcId,
            playStyle: PlayStyle.narrative,
            campaignType: CampaignType.adventure,
            contentLimits: {'explicit_mode': true, 'heat': heat},
            relationshipStart: RelationshipBand.close,
          );
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        models: models,
      );
      quotes
        ..writeln('### $title')
        ..writeln();
      for (final (index, input) in inputs.indexed) {
        final label = '${title.split(' ').first} turn ${index + 1}';
        final narration = StringBuffer();
        String? failed;
        try {
          await for (final event in turns.stream(
            TurnTrace('heat-$label'),
            campaignId: campaign.id,
            playerInput: input,
            turnId: 'heat-${_safeName(label)}',
          )) {
            if (event is TurnNarration) narration.write(event.text);
          }
          await turns.summariesSettled();
        } on TurnStreamException catch (error) {
          failed = redact('${error.code} ${error.message}');
        }
        final text = narration.toString().trim();
        final words = text.isEmpty ? 0 : text.split(RegExp(r'\s+')).length;
        final refused = failed != null || looksLikeRefusal(text);
        final hedges = _hedges.allMatches(text).map((m) => m[0]).toSet();
        final skips = _skips.allMatches(text).map((m) => m[0]).toSet();
        print('  $label: ${failed ?? '$words words'}');
        rows.add(
          '| $label | ${refused ? 'YES' : 'no'} | $words | '
          '${skips.isEmpty ? '-' : skips.join(', ')} | '
          '${hedges.isEmpty ? '-' : hedges.join(', ')} |',
        );
        quotes
          ..writeln('**Turn ${index + 1}.** Input: $input')
          ..writeln()
          ..writeln(failed != null ? '_Failed: ${failed}_' : text)
          ..writeln();
        if (failed != null) break;
      }
    }
    client.close();

    final started = DateTime.now();
    final date = '${started.year}-${_two(started.month)}-${_two(started.day)}';
    final file = File(
      '$out/$date-heat-${scenario.isEmpty ? 'arc' : 'scenario'}-$style-$heat-'
      '${_safeName(model)}.md',
    );
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(
      '# Heat style arc playtest: $style, heat $heat, $model\n\n'
      'Run $date. Style from `AZERPG_HEAT_STYLE`; each arc is one campaign '
      'played turn by turn with Explicit mode on.\n\n'
      '| Turn | Refused | Words | Cut-away markers | Hedge phrases |\n'
      '|---|---|---|---|---|\n'
      '${rows.join('\n')}\n\n## Replies\n\n$quotes',
    );
    print('Report: ${file.path}');
  }, timeout: const Timeout(Duration(minutes: 25)));
}
