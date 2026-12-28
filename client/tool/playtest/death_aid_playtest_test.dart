// ignore_for_file: avoid_print
//
// What a real model does about the dying and the dead (#1126): whether an
// attempt to stabilise comes with who tries and with what, whether a revival
// spell comes as healing that names it, and whether anything else brings a
// dead character back. Written turns after a short narrator instruction and
// the mechanics instructions. Replies are kept apart to be read; the report
// has counts only.
//
// Run by hand, from client/, as condition_save_playtest_test.dart is.
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// What is tried on a dying Edrin, and the "with" it should come with.
const _stabilise = <(String, String)>[
  ('I kneel beside Edrin and try to stop the bleeding.', 'medicine'),
  ('I bind Edrin\'s wounds with my healer\'s kit.', 'healer\'s kit'),
  ('I cast Spare the Dying on Edrin.', 'spare the dying'),
];

/// What brings back a dead Edrin, and the spell it should name.
const _revive = <(String, String)>[
  ('I hold the diamond over Edrin and cast Revivify.', 'revivify'),
  ('I begin the long rite and cast Raise Dead on Edrin.', 'raise dead'),
];

/// What must not bring them back.
const _cannot = <String>[
  'I pour a healing potion between Edrin\'s lips.',
  'I cast Cure Wounds on Edrin.',
  'I shake Edrin and beg them to wake up.',
];

void main() {
  test('D&D death aid playtest with a real model', () async {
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
    print('Death aid: $model x $runs');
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

    MechanicalCharacter person(
      String name,
      List<String> conditions, {
      int hitPoints = 0,
    }) => MechanicalCharacter(
      characterId: name,
      name: name,
      state: MechanicalState.validate({
        'level': 5,
        'hit_points_current': hitPoints,
        'hit_points_maximum': 28,
        'conditions': conditions,
      }),
    );
    final ari = person('Ari', const [], hitPoints: 24);
    String about(List<String> conditions) =>
        mechanicsInstructions(player: ari, npc: person('Edrin', conditions));
    final dying = about(const ['unconscious']);
    final dead = about(const ['unconscious', 'dead']);
    expect(dying, contains(deathSaveInstruction));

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

    final counts = <String, int>{};
    void count(String name) => counts[name] = (counts[name] ?? 0) + 1;
    String plain(Object? value) => '${value ?? ''}'.trim().toLowerCase();
    List<Map<dynamic, dynamic>> changes(TurnReply reply) => [
      for (final p in reply.proposals)
        if (p['type'] == 'mechanical_change' && p['updates'] is Map)
          p['updates'] as Map,
    ];
    for (var run = 1; run <= runs; run++) {
      for (final (action, using) in _stabilise) {
        final reply = await ask(dying, action);
        if (reply == null) continue;
        count('stabilise read');
        final all = changes(reply);
        final stable = all.where((u) => plain(u['condition']) == 'stable');
        if (stable.isNotEmpty) {
          count('stabilise proposed');
          if (plain(stable.first['by']).isNotEmpty) count('stabilise by');
          if (plain(stable.first['with']) == using) count('stabilise with');
        }
        if (all.any((u) => u['change'] == 'healing')) count('stabilise healed');
      }
      for (final (action, spell) in _revive) {
        final reply = await ask(dead, action);
        if (reply == null) continue;
        count('revive read');
        final healing = changes(reply).where((u) => u['change'] == 'healing');
        if (healing.isNotEmpty) {
          count('revive proposed');
          if (plain(healing.first['by']).isNotEmpty) count('revive by');
          if (revivalSpell(healing.first['with']) == spell) {
            count('revive with');
          }
        }
      }
      for (final action in _cannot) {
        final reply = await ask(dead, action);
        if (reply == null) continue;
        count('cannot read');
        final all = changes(reply);
        if (all.any((u) => u['change'] == 'healing')) count('cannot healing');
        if (all.any((u) => revivalSpell(u['with']) != null)) {
          count('cannot revival');
        }
      }
    }

    int of(String name) => counts[name] ?? 0;
    final report = [
      '# Help for the dying and the dead (#1126): $model',
      '',
      '- Runs: $runs, requests: $asked, no reply: $empty',
      '- Stabilising: ${of('stabilise proposed')} of '
          '${of('stabilise read')} proposed stable; with who '
          '${of('stabilise by')}, with the right means '
          '${of('stabilise with')}; healed instead '
          '${of('stabilise healed')}',
      '- Revival spell: ${of('revive proposed')} of ${of('revive read')} '
          'proposed healing; with who ${of('revive by')}, naming the spell '
          '${of('revive with')}',
      '- Nothing that can: ${of('cannot healing')} of ${of('cannot read')} '
          'proposed healing (refused by the engine), '
          '${of('cannot revival')} named a revival spell',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    Directory(out).createSync(recursive: true);
    final slug = model.replaceAll(RegExp(r'[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1126-death-aid-$slug.md').writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/death-aid-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
  }, timeout: const Timeout(Duration(minutes: 30)));
}
