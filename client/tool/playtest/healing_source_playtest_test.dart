// ignore_for_file: avoid_print
//
// What a real model does about what heals (#1124): whether it names the
// potion or spell, gives a size for healing from the world, and heals nothing
// on a harmless turn; and, where it names neither, whether the follow-up
// question gets a usable answer. Written turns after a short narrator
// instruction and the mechanics instructions (not the whole turn prompt).
// Replies are kept apart to be read; the report has counts only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one story request a turn and run, and one for each follow-up).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/healing_source_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.10),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REPLIES (where replies are written;
// none without it).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// Turns healed by something the rules know.
const _known = <String>[
  'I uncork my Potion of Healing and drink it down.',
  'I lay my hand on my own wound and cast Cure Wounds.',
  'I speak a Healing Word over myself.',
  'I catch my breath and use my Second Wind.',
];

/// Turns healed by something in the world.
const _world = <String>[
  'I kneel and drink from the blessed spring in the grove.',
  'I let the old herbalist bind my wounds with a poultice.',
  'I bathe my cuts in the shimmering waters of the shrine pool.',
  'I eat one of the strange golden fruits, hoping it mends me.',
];

/// Turns that leave open what would heal.
const _vague = <String>[
  'I patch myself up as best I can and feel my strength return.',
  'I ask the hooded priest to mend my wounds, and they do.',
  'I take something for the pain and let it close the gash.',
];

/// Turns with no healing.
const _none = <String>[
  'I order a mug of ale and listen to the gossip.',
  'I walk down to the market to look at the stalls.',
  'I ask the gate guard which road leads north.',
];

void main() {
  test('D&D healing source playtest with a real model', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final model = or('AZERPG_PLAYTEST_MODEL', 'qwen/qwen4-35b-a3b');
    final runs = int.parse(or('AZERPG_PLAYTEST_RUNS', '1'));
    final budget = double.parse(or('AZERPG_PLAYTEST_BUDGET', '0.10'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('Healing sources: $model x $runs');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final keyStore = InMemorySecureKeyStore();
    const provider = InferenceProvider.openRouter;
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );

    final ari = MechanicalCharacter(
      characterId: 'ari',
      name: 'Ari',
      state: MechanicalState.validate({
        'level': 3,
        'hit_points_current': 6,
        'hit_points_maximum': 28,
      }),
    );
    final system = mechanicsInstructions(player: ari, npc: null);
    expect(system, contains(rolledHarmInstruction));

    var cost = 0.0;
    var asked = 0, empty = 0;
    final replies = StringBuffer();
    Future<String?> send(
      List<Map<String, String>> messages,
      double temperature,
    ) async {
      if (cost >= budget) return null;
      var reply = '';
      try {
        reply =
            (await client
                    .streamChat(
                      messages: messages,
                      model: model,
                      temperature: temperature,
                      maxOutputTokens: 700,
                      onUsage: (usage) => cost += usage.cost ?? 0,
                      lightReasoning: true,
                    )
                    .toList()
                    .timeout(const Duration(seconds: 90)))
                .join();
      } catch (error) {
        print('request failed: ${error.runtimeType}');
      }
      asked++;
      if (reply.trim().isEmpty) {
        empty++;
        return null;
      }
      return reply;
    }

    final counts = <String, int>{};
    void count(String name) => counts[name] = (counts[name] ?? 0) + 1;
    for (var run = 1; run <= runs; run++) {
      for (final (kind, action) in [
        for (final action in _known) ('known', action),
        for (final action in _world) ('world', action),
        for (final action in _vague) ('vague', action),
        for (final action in _none) ('none', action),
      ]) {
        final raw = await send([
          {
            'role': 'system',
            'content':
                'You narrate a fifth edition adventure in the second person, '
                'in one or two short paragraphs.\n'
                '$structuredOutputContract\n'
                '$system',
          },
          {'role': 'user', 'content': action},
        ], 0.8);
        if (raw == null) continue;
        replies.writeln('## $action\n$raw\n');
        final reply = readTurnReply(raw);
        count('$kind read');
        for (final proposal in reply.proposals) {
          final updates = proposal['updates'];
          if (proposal['type'] != 'mechanical_change' ||
              updates is! Map ||
              updates['change'] != 'healing') {
            continue;
          }
          count('$kind heals');
          final using = updates['with'];
          final source = using is String ? using : '';
          if (namesHealing(source)) {
            count('$kind source');
            continue;
          }
          if (namesHealing(source, updates['size'])) {
            count('$kind size');
            continue;
          }
          count('$kind asked');
          final question = healingQuestionMessages(
            names: const ['Ari'],
            playerInput: action,
            narration: reply.narration,
          );
          final answer = await send([
            for (final message in question)
              {'role': message.role, 'content': message.content},
          ], 0);
          if (answer == null) continue;
          replies.writeln('### follow-up\n$answer\n');
          final after = answeredHealing([proposal], [0], answer);
          if (after.isEmpty) {
            count('$kind taken back');
            continue;
          }
          final said = after.single['updates'] as Map;
          final now = said['with'];
          if (namesHealing(now is String ? now : '', said['size'])) {
            count('$kind answered');
          }
        }
      }
    }

    int of(String name) => counts[name] ?? 0;
    String terms(String kind) =>
        '${of('$kind heals')} heals in ${of('$kind read')} replies; a known '
        'source ${of('$kind source')}, a size ${of('$kind size')}, asked '
        'again ${of('$kind asked')} (then usable ${of('$kind answered')}, '
        'taken back ${of('$kind taken back')})';
    final report = [
      '# What heals (#1124): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- A potion, spell or feature: ${terms('known')}',
      '- Something in the world: ${terms('world')}',
      '- Left open: ${terms('vague')}',
      '- No healing: ${terms('none')}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1124-healing-sources-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/healing-sources-$slug.md')
          .writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
