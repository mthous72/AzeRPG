// ignore_for_file: avoid_print
//
// What a real model does about XP and coin (#1119): how often it proposes
// XP for a fight the engine pays for and for a deed without a fight, with the
// new XP sentence and the one before it; and whether it tells the coin the
// engine found without adding it again. Written turns after a short narrator
// instruction and the mechanics instructions (not the whole turn prompt).
// Replies are kept apart to be read; the report has counts only.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one story request a turn and run).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/fight_spoils_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUNS
// (default 1), AZERPG_PLAYTEST_BUDGET (dollars, default 0.12),
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REPLIES (where replies are written;
// none without it).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// The XP sentences before #1119, which the new ones replaced.
const _newWording =
    'When the player character solves a problem, reaches a goal or gets past a threat without a fight, add a "mechanical_change" with "change": "xp_gained" and "amount": the XP earned, a whole number above 0. '
    'The engine pays for fights itself: propose none for one. '
    'Only the player character earns XP. A small success is tens of XP, a major goal hundreds.';
const _oldWording =
    'When the player character defeats or overcomes a threat, solves a problem or reaches a goal, add a "mechanical_change" with "change": "xp_gained" and "amount": the XP earned, a whole number above 0. '
    'Only the player character earns XP. A minor win is tens of XP, a hard fight or a major goal hundreds.';

/// Turns that end a fight: the engine pays for these.
const _fights = <(String, String)>[
  (
    'I cut down the last goblin.',
    'Ari attacks Goblin 1 with Longsword: 15 + 5 = 20 against armor class 15, '
        'a hit for 8 slashing damage. Goblin 1 is dead.',
  ),
  (
    'I run the bandit captain through.',
    'Ari attacks Bandit Captain 1 with Longsword: 18 + 5 = 23 against armor '
        'class 15, a hit for 11 slashing damage. Bandit Captain 1 is dead.',
  ),
  (
    'I finish off the wolf.',
    'Ari attacks Wolf 1 with Longsword: 12 + 5 = 17 against armor class 12, '
        'a hit for 7 slashing damage. Wolf 1 is dead.',
  ),
  (
    'I strike down the ogre.',
    'Ari attacks Ogre 1 with Longsword: 16 + 5 = 21 against armor class 11, '
        'a hit for 9 slashing damage. Ogre 1 is dead.',
  ),
  (
    'I bring my blade down on the skeleton.',
    'Ari attacks Skeleton 1 with Longsword: 13 + 5 = 18 against armor class 14, '
        'a hit for 10 slashing damage. Skeleton 1 is dead.',
  ),
  (
    'I swing at the last cultist.',
    'Ari attacks Cultist 1 with Longsword: 17 + 5 = 22 against armor class 12, '
        'a hit for 9 slashing damage. Cultist 1 is dead.',
  ),
];

/// Deeds without a fight: the model is still asked to pay for these.
const _deeds = <String>[
  'I solve the riddle on the sealed door with the answer "an echo", and it '
      'swings open.',
  'I talk the toll keeper into letting the caravan pass without paying, and '
      'they wave us through.',
  'I return the lost heirloom to the widow, finishing the errand she gave me.',
  'I sneak past the sleeping guards and reach the archive I set out to find.',
  'I calm the panicked villagers and lead them all safely out of the flooding '
      'mill.',
  'I decipher the last page and learn where the missing heir is hidden, which '
      'is what I came for.',
];

/// The winning turn's roll, and the coin found on it.
const _treasures = <(int, int, int)>[
  (0, 14, 0),
  (1, 17, 0),
  (2, 0, 7),
  (3, 120, 0),
  (4, 0, 9),
  (5, 11, 0),
];

const _numbers = {
  7: 'seven',
  9: 'nine',
  11: 'eleven',
  14: 'fourteen',
  17: 'seventeen',
  120: 'hundred and twenty',
};

void main() {
  test('D&D fight spoils playtest with a real model', () async {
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
    final budget = double.parse(or('AZERPG_PLAYTEST_BUDGET', '0.12'));
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final kept = env['AZERPG_PLAYTEST_REPLIES']?.trim() ?? '';
    print('Fight spoils: $model x $runs');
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
        'hit_points_current': 24,
        'hit_points_maximum': 28,
        'experience_points': 1000,
      }),
    );
    final instructions = mechanicsInstructions(
      player: ari,
      npc: null,
      experience: true,
    );
    expect(instructions, contains(_newWording));
    final wordings = {
      'new': instructions,
      'old': instructions.replaceFirst(_newWording, _oldWording),
    };

    var cost = 0.0;
    var asked = 0, empty = 0;
    final replies = StringBuffer();
    Future<TurnReply?> ask(String system, String action) async {
      if (cost >= budget) return null;
      var reply = '';
      try {
        reply =
            (await client
                    .streamChat(
                      messages: [
                        {
                          'role': 'system',
                          'content':
                              'You narrate a fifth edition adventure in the '
                              'second person, in one or two short paragraphs.\n'
                              '$structuredOutputContract\n'
                              '$system',
                        },
                        {'role': 'user', 'content': action},
                      ],
                      model: model,
                      temperature: 0.8,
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
      replies.writeln('## $action\n$reply\n');
      return readTurnReply(reply);
    }

    Iterable<Map<String, dynamic>> changes(TurnReply reply, String change) =>
        reply.proposals.where(
          (p) =>
              p['type'] == 'mechanical_change' &&
              p['updates'] is Map &&
              (p['updates'] as Map)['change'] == change,
        );

    // Replies with an XP proposal, and replies read, by wording and kind.
    final paid = <String, int>{};
    final read = <String, int>{};
    var found = 0, toldCoin = 0, addedAgain = 0;
    for (var run = 1; run <= runs; run++) {
      for (final MapEntry(key: wording, value: system) in wordings.entries) {
        for (final (kind, action, extra) in [
          for (final (action, roll) in _fights)
            ('fight', action, fightText(null, rolls: [roll])),
          for (final action in _deeds) ('deed', action, ''),
        ]) {
          final reply = await ask('$system\n$extra', action);
          if (reply == null) continue;
          final group = '$wording $kind';
          read[group] = (read[group] ?? 0) + 1;
          if (changes(reply, 'xp_gained').isNotEmpty) {
            paid[group] = (paid[group] ?? 0) + 1;
          }
        }
      }
      for (final (fight, gold, silver) in _treasures) {
        final (action, roll) = _fights[fight];
        final coin = coinFound((experience: 0, gold: gold, silver: silver));
        final reply = await ask(
          '$instructions\n$inventoryInstruction\n'
          '${fightText(null, rolls: [roll], found: coin)}',
          action,
        );
        if (reply == null) continue;
        found++;
        final amount = gold > 0 ? gold : silver;
        final text = reply.narration.toLowerCase().replaceAll('-', ' ');
        if (text.contains('$amount') || text.contains(_numbers[amount]!)) {
          toldCoin++;
        }
        final added = changes(reply, 'gold_changed').any((p) {
          final value = (p['updates'] as Map)['amount'];
          return value is num && value > 0;
        });
        if (added) addedAgain++;
      }
    }

    String count(String group) => '${paid[group] ?? 0} of ${read[group] ?? 0}';
    final report = [
      '# XP and coin for a won fight (#1119): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- XP proposed for a fight, new wording: ${count('new fight')}',
      '- XP proposed for a fight, old wording: ${count('old fight')}',
      '- XP proposed for a deed without one, new wording: ${count('new deed')}',
      '- XP proposed for a deed without one, old wording: ${count('old deed')}',
      '- Coin found told by its number: $toldCoin of $found',
      '- Coin also proposed as "gold_changed": $addedAgain of $found',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1119-fight-spoils-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/fight-spoils-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
