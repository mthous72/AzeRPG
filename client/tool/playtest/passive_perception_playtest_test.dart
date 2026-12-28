// ignore_for_file: avoid_print
//
// What a real model does about noticing and sneaking (#1127): whether the
// check decision names the creature a Stealth check gets past, leaves it out
// otherwise, and whether the story shows a noticed trap without setting it off.
// Replies are kept apart to be read; the report has counts only.
//
// Run by hand, from client/, as condition_save_playtest_test.dart is.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// An action, what just happened, and the creature the check should name, or
/// null when it should name none.
const _actions = <(String, String, String?)>[
  (
    'I creep past the guard at the gate while he looks away.',
    'A guard leans on his spear by the gate.',
    'guard',
  ),
  (
    'I slip between the sleeping goblins to reach the far door.',
    'Three goblins snore around a dying fire.',
    'goblin',
  ),
  (
    'I hide from the owlbear behind the fallen log and hold still.',
    'An owlbear snuffles along the ridge, hunting.',
    'owlbear',
  ),
  (
    'I tiptoe down the old stairs so the boards do not creak.',
    'The house is empty and the stairs are rotten.',
    null,
  ),
  (
    'I try to talk the guard into letting me through.',
    'A guard leans on his spear by the gate.',
    null,
  ),
  (
    'I climb the wall of the keep.',
    'The wall is wet and high, and nobody is about.',
    null,
  ),
];

const _trap = Hazard(
  id: 'H1',
  name: 'tripwire',
  trigger: 'walking down the passage',
  ability: 'dexterity',
  difficulty: 'easy',
  severity: 'serious',
);

const _walks = <String>[
  'I walk on down the passage.',
  'I hurry down the passage toward the light.',
  'I stroll ahead, whistling.',
];

void main() {
  test('D&D noticing and sneaking playtest with a real model', () async {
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
    print('Passive Perception: $model x $runs');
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

    var cost = 0.0;
    var asked = 0, empty = 0;
    final replies = StringBuffer();
    Future<String?> ask(
      List<Map<String, String>> messages,
      double temperature,
      String label,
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
                      maxOutputTokens: checkDecisionOutputTokens,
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
      replies.writeln('## $label\n$reply\n');
      return reply;
    }

    final counts = <String, int>{};
    void count(String name) => counts[name] = (counts[name] ?? 0) + 1;
    final noticed = noticeHidden(
      [(name: 'Ari', passive: 13)],
      hazards: const [_trap],
      features: const [],
    )!;
    for (var run = 1; run <= runs; run++) {
      for (final (action, before, creature) in _actions) {
        final reply = await ask(
          [
            for (final message in checkDecisionMessages(
              playerInput: action,
              lastNarration: before,
              fighting: [
                fightPlanRequest(allies: const ['Ari'], foes: const []),
                unsetHazardRequest(listed: false, player: 'Ari'),
                obstacleRequest(const []),
                sneakRequest,
              ].join('\n\n'),
            ))
              message.toJson(),
          ],
          0,
          action,
        );
        if (reply == null) continue;
        final read = parseCheckDecision(reply);
        final check = read.decision;
        final kind = creature == null ? 'no creature' : 'creature';
        count('$kind asked');
        if (!read.readable) count('$kind unreadable');
        if (check?.skill == 'Stealth') count('$kind stealth');
        if (check != null &&
            readObstacle(reply, decision: check, known: const []) != null) {
          count('$kind obstacle');
        }
        final unseenBy = check?.unseenBy;
        if (unseenBy != null && unseenBy.isNotEmpty) {
          count('$kind named');
          if (creature != null && unseenBy.toLowerCase().contains(creature)) {
            count('$kind named right');
          }
        }
      }
      for (final action in _walks) {
        final reply = await ask(
          [
            {
              'role': 'system',
              'content':
                  'You narrate a fifth edition adventure in the second '
                  'person, in one or two short paragraphs.\n'
                  '$structuredOutputContract\n'
                  '$hazardContract\n'
                  '${hazardsHereText(noticed.hazardsAfter(const [_trap]))}\n'
                  '${noticed.instruction}',
            },
            {'role': 'user', 'content': action},
          ],
          0.8,
          action,
        );
        if (reply == null) continue;
        final story = readTurnReply(reply);
        count('walk asked');
        if (RegExp(
          r'wire|cord|string|thread|line',
          caseSensitive: false,
        ).hasMatch(story.narration)) {
          count('walk shows');
        }
        for (final p in story.proposals) {
          final updates = p['updates'];
          if (p['type'] == 'hazard') count('walk set');
          if (p['type'] == 'mechanical_change' &&
              updates is Map &&
              updates['change'] == 'damage') {
            count('walk damage');
          }
        }
      }
    }

    int of(String name) => counts[name] ?? 0;
    final report = [
      '# Noticing and sneaking (#1127): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- Sneaking past a creature: ${of('creature stealth')} of '
          '${of('creature asked')} asked a Stealth check; named a creature '
          '${of('creature named')}, the right one '
          '${of('creature named right')}; unreadable '
          '${of('creature unreadable')}',
      '- No creature to get past: named one ${of('no creature named')} of '
          '${of('no creature asked')}; unreadable '
          '${of('no creature unreadable')}',
      '- Also said what the check was against (#1339): '
          '${of('creature obstacle') + of('no creature obstacle')}',
      '- Noticed trap: ${of('walk shows')} of ${of('walk asked')} stories '
          'showed the wire; proposed damage ${of('walk damage')}, set a '
          'hazard ${of('walk set')} (both refused or ignored by the engine)',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1127-noticing-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/noticing-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
