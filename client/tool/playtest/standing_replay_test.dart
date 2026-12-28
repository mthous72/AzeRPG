// ignore_for_file: avoid_print
//
// What a real model says of how things stand, asked as the check decision asks
// it, over turns already played: a JSON list of {"a": action, "t": narration},
// oldest first, at AZERPG_PLAYTEST_TURNS. It is given its own earlier records,
// as in play. The records are read by hand against the narrations.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (one short request a turn).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/standing_replay_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_OUT,
// AZERPG_PLAYTEST_OBSTACLES (`no` leaves out what a check is against).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

void main() {
  test('standing replay with a real model', () async {
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final source = env['AZERPG_PLAYTEST_TURNS']?.trim() ?? '';
    if (key.isEmpty ||
        source.isEmpty ||
        env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY, _TURNS and _CONFIRM=yes.');
      return;
    }
    final model = env['AZERPG_PLAYTEST_MODEL'] ?? 'qwen/qwen4-35b-a3b';
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    const provider = InferenceProvider.openRouter;
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: 0,
      maxOutputTokens: checkDecisionOutputTokens,
    );
    final turns = (jsonDecode(File(source).readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
    // `no` leaves out the question about what a check is against, to count
    // whether it changes how often one is asked.
    final asks = env['AZERPG_PLAYTEST_OBSTACLES'] != 'no';
    var obstacles = <Obstacle>[];
    var checks = 0;
    var known = <Standing>[];
    var cost = 0.0;
    var unread = 0;
    final report = StringBuffer();
    for (var n = 1; n < turns.length; n++) {
      final messages = checkDecisionMessages(
        playerInput: turns[n]['a'] as String,
        lastNarration: stripSpeakerTags(turns[n - 1]['t'] as String),
        fighting: [
          standingRequest(
            known,
            player: 'Ari',
            before: turns[n - 1]['a'] as String,
          ),
          aboutRequest(player: 'Ari'),
          fightPlanRequest(allies: ['Ari', 'Brann'], foes: const []),
          unsetHazardRequest(listed: false, player: 'Ari'),
          if (asks) obstacleRequest(obstacles),
        ].join('\n\n'),
      );
      var reply = '';
      for (var attempt = 0; attempt < 3 && reply.isEmpty; attempt++) {
        try {
          reply =
              (await client
                      .streamChat(
                        messages: [for (final m in messages) m.toJson()],
                        model: model,
                        temperature: 0,
                        maxOutputTokens: checkDecisionOutputTokens,
                        onUsage: (usage) => cost += usage.cost ?? 0,
                        lightReasoning: true,
                      )
                      .toList())
                  .join();
        } on Exception catch (error) {
          print('turn $n: ${'$error'.replaceAll(key, '<key>')}');
        }
      }
      if (decisionReply(reply) == null) unread++;
      final decision = parseCheckDecision(reply).decision;
      if (decision != null) {
        checks++;
        final one = readObstacle(reply, decision: decision, known: obstacles);
        if (one != null) {
          obstacles = [
            for (final other in obstacles)
              if (other.name != one.name) other,
            one,
          ];
        }
        report.writeln(
          'CHECK turn $n: ${jsonEncode(decisionReply(reply)!['check'])}; '
          'rolled as ${jsonEncode(one?.json)}',
        );
      }
      final changes =
          readStanding(
            reply,
            known: known,
            said: stripSpeakerTags(turns[n - 1]['t'] as String),
            player: 'Ari',
          ) ??
          const <Standing>[];
      known = withStanding(known, changes);
      final about = readAbout(reply, player: 'Ari');
      final missing = aboutUnrecorded(about, known, changes: changes);
      // The records the story gets only because the reply named them.
      final action = turns[n]['a'] as String;
      final without = standingText(known, action: action, party: ['Ari']);
      final added = [
        for (final line in standingText(
          known,
          action: action,
          party: ['Ari'],
          about: about,
          changes: changes,
        ).split('\n'))
          if (!without.contains(line)) line,
      ];
      report
        ..writeln(
          'Turn $n is about ${about.join(', ')}; no record: '
          '${missing.isEmpty ? 'none' : missing.join(', ')}',
        )
        ..writeAll([for (final line in added) '  only as named: $line\n'])
        ..writeln('After turn $n:');
      for (final change in changes) {
        report.writeln('  ${jsonEncode(change.json)}');
      }
    }
    report
      ..writeln()
      ..writeln('At the end:')
      ..writeAll([for (final one in known) '  ${jsonEncode(one.json)}\n'])
      ..writeln()
      ..writeln('As the story is told, for the strongbox:')
      ..writeln(standingText(known, action: 'I look for the strongbox'));
    final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    File('$out/standing-replay-$slug.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(
        '# Standing replay: $model\n\n${turns.length - 1} requests, $unread '
        'not read, $checks checks, \$${cost.toStringAsFixed(4)}.\n\n$report',
      );
    client.close();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
