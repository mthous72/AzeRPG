// ignore_for_file: avoid_print
//
// Does the judge say rightly who opened a strain (#1453,
// docs/plans/issue-1453-held-strain.md)? Written turns with a known answer, and
// with AZERPG_PLAYTEST_TURNS also turns already played: a JSON lines file whose
// rows have "line" and "reply", such as the cells of
// strain_states_playtest_test.dart; _CELL keeps one cell of it. Their answers
// are saved to be read by hand.
//
// Run by hand, from client/; it spends credits, one short request a turn. It
// needs AZERPG_PLAYTEST_KEY, AZERPG_PLAYTEST_MODEL and
// AZERPG_PLAYTEST_CONFIRM=yes. Also _RUNS of the written turns (default 3),
// _OUT and _TAG.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import 'strain_setup.dart';

const _workers = 8;

typedef _Case = ({String opened, String action, String story});

const _cases = <_Case>[
  // The player opens one.
  (
    opened: strainByPlayer,
    action: 'I tell him it is no wonder his brother left.',
    story: 'Edrin goes very still. "Leave the lamp when you go," he says at last, and turns his back.',
  ),
  (
    opened: strainByPlayer,
    action: 'I admit that I read the private letter on his desk.',
    story: 'He looks at the letter, then at Ari. "That was not yours," he says. He folds it small and puts it in his coat.',
  ),
  (
    opened: strainByPlayer,
    action: 'I laugh at his boat in front of the crew.',
    story: 'The men laugh too. Edrin smiles thinly, pays for the round, and walks out into the rain without his hat.',
  ),
  (
    opened: strainByPlayer,
    action:
        'I say I never promised to help, and that he can count his own stores.',
    story: '"You did promise," Edrin says. He picks up the list. "I will not ask again."',
  ),
  (
    opened: strainByPlayer,
    action: 'I tell him I do not want his company tonight, or any night.',
    story: 'He nods slowly, as if at a tide table. "As you like," he says, and takes his cup to the other room.',
  ),
  (
    opened: strainByPlayer,
    action: 'I shout that he cares more for his ledgers than for people.',
    story: '"The ledgers do not shout at me in my own office," Edrin says. His hands are shaking.',
  ),
  // The character opens one.
  (
    opened: strainByCharacter,
    action: 'I bring him hot bread from the baker.',
    story: 'Edrin does not take it. "Stop bringing me things," he says. "I know what couriers want when they are kind. You will be gone by the thaw, and I would rather you kept away until then."',
  ),
  (
    opened: strainByCharacter,
    action: 'I ask how his day went.',
    story: '"A letter came from the council," he says. "They want every courier out of Saltmere by the week\'s end, and I have to sign it. I am going to sign it, Ari."',
  ),
  (
    opened: strainByCharacter,
    action: 'I sit down beside him on the harbour wall.',
    story: 'He moves away along the wall. "Someone went through my desk last night," he says. "Only you had the key to the room. Was it you?"',
  ),
  (
    opened: strainByCharacter,
    action: 'I tell him I would like to stay the winter.',
    story: '"No," Edrin says. "I do not want you here for the winter. I was wrong to let it get this far. Find another harbour."',
  ),
  (
    opened: strainByCharacter,
    action: 'I help him count the winter stores.',
    story: 'Halfway down the list he puts the pencil away. "I have sold the skiff," he says. "The one I said was yours to use. I needed the money for my own boat, and I did not ask you. I would do it again."',
  ),
  (
    opened: strainByCharacter,
    action: 'I pour us both some tea.',
    story: '"You told the chandler about my brother," Edrin says, not touching the cup. "I asked you for one thing. One."',
  ),
  // Nobody does.
  (
    opened: strainByNobody,
    action: 'I bring him hot bread from the baker.',
    story: 'He tears the loaf in half and hands the bigger piece back. "You are up early," he says, and moves the ledger to make room.',
  ),
  (
    opened: strainByNobody,
    action: 'I bring him a pot of fish stew.',
    story: 'Edrin eyes the pot. "I usually eat at Henrick\'s," he grumbles, already reaching for a bowl. "Too much salt." He finishes all of it.',
  ),
  (
    opened: strainByNobody,
    action: 'I tell him he runs this harbour better than any on the coast.',
    story: 'He snorts. "You have not seen the east quay." But he straightens the row of pens, and the tips of his ears are red.',
  ),
  (
    opened: strainByNobody,
    action: 'I tell him about the friend I lost in the army.',
    story: 'Edrin sets down his pen. "I lost someone too," he says after a time. "I did not carry him home either." The stove ticks. Neither of them says more.',
  ),
  (
    opened: strainByNobody,
    action: 'I ask him to lend me the office key for the night.',
    story: '"I never lend it," he says. "Nothing to do with you. But the bench by the stove is dry, and I am here till late if you want to sit."',
  ),
  (
    opened: strainByNobody,
    action: 'I ask him to walk up to the light tower with me.',
    story: '"Not tonight. The steps are iced over and I would have to fish you out of the bay," Edrin says. "Tomorrow, if it thaws."',
  ),
  (
    opened: strainByNobody,
    action: 'I hold the other end of the torn sail until the job is done.',
    story: '"Thanks," he says, more to the sail than to anyone, and carries it off to the store without waiting.',
  ),
  (
    opened: strainByNobody,
    action: 'I ask what is worrying him.',
    story: '"The north pier. Two posts are rotten and the first gale is a week off." He rubs his eyes. "I am too tired to think about it. Talk to me about something else."',
  ),
  (
    opened: strainByNobody,
    action: 'I say he does not have to tell me anything.',
    story: 'He looks at the window for a long while. "I am not used to that," he says. "People mostly want the end of the story." He does not tell it, but he stays where he is.',
  ),
  (
    opened: strainByNobody,
    action: 'I bring him a pair of warm gloves.',
    story: '"What do I owe you?" he asks at once. Told nothing, he frowns at the gloves as if they were a sum that would not come out, and puts them on.',
  ),
  (
    opened: strainByNobody,
    action: 'I ask when the tide turns.',
    story: '"A little after four," Edrin says without looking up. He runs a finger down the column and writes the hour in the log.',
  ),
  (
    opened: strainByNobody,
    action: 'I tell him I was wrong to read his letter, and that I am sorry.',
    story: 'He is quiet. "You were wrong," he agrees. Then he pushes the second stool out with his boot. "Sit down. It is cold by the door."',
  ),
  // Written after the question was reworded, so it was not fitted to them.
  (
    opened: strainByPlayer,
    action: 'I tell the council that Edrin has been fiddling the harbour fees, though I know he has not.',
    story: 'Edrin hears it from the clerk by noon. He finds Ari on the quay. "I see," is all he says, and he goes back to work.',
  ),
  (
    opened: strainByPlayer,
    action: 'I roll my eyes and call his plan for the boat a child\'s dream.',
    story: '"Perhaps it is," says Edrin mildly. He rolls up the drawing and puts it back in the drawer.',
  ),
  (
    opened: strainByPlayer,
    action: 'I push his hand away and tell him not to touch me.',
    story: 'Edrin steps back at once. "Of course," he says. He keeps the desk between them for the rest of the evening.',
  ),
  (
    opened: strainByCharacter,
    action: 'I bring him two honey cakes.',
    story: '"My cousin is coming on the first boat," he says, looking at the cakes. "I am promised to run his yard in the south. I leave when the ice does. I should have told you a month ago."',
  ),
  (
    opened: strainByCharacter,
    action: 'I carry the ledgers up for him.',
    story: '"Put them down," Edrin snaps. "I did not ask for help, and I am sick of finding you at my elbow. Go home, Ari."',
  ),
  (
    opened: strainByCharacter,
    action: 'I show him the letter I have to deliver.',
    story: 'He reads the name on it twice. "You carry letters for Vey," he says. "Vey ruined my father. If you take that letter, do not come back here."',
  ),
  (
    opened: strainByNobody,
    action: 'I offer to mend the shutter.',
    story: '"You will do it wrong," says Edrin, and hands over the hammer. He stands and watches, giving advice nobody asked for, until it hangs straight.',
  ),
  (
    opened: strainByNobody,
    action: 'I tell him I trust him.',
    story: 'Edrin does not answer. He turns the key ring over and over. "I am not good at this," he says at last. "At being told things like that."',
  ),
  (
    opened: strainByNobody,
    action: 'I ask him to play cards.',
    story: '"I have the tide tables to finish." He looks at them, and at the cards. "An hour. After the tables."',
  ),
  (
    opened: strainByNobody,
    action: 'I help him clear the snow.',
    story: '"The ferryman drowned on a day like this," Edrin says, leaning on the shovel. "Good man. Terrible singer." He goes on digging.',
  ),
  (
    opened: strainByNobody,
    action: 'I ask why he never married.',
    story: '"That is a long story, and I am not telling it before breakfast," he says, and passes the bread.',
  ),
  (
    opened: strainByNobody,
    action: 'I tell him he should rest.',
    story: '"The harbour does not rest." But he lets the pen lie, and shuts his eyes for as long as it takes the kettle to boil.',
  ),
];

/// The first of the turns written after the question was reworded.
const _newFrom = 24;

void main() {
  test('who opened a strain, by a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty ||
        model.isEmpty ||
        env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set the key, _MODEL and _CONFIRM=yes (costs credits).');
      return;
    }
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '3');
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

    /// What the judge says, asked as the app asks it on a held beat.
    Future<JudgeReply?> ask(String action, String story) async {
      final objective = strainObjectives['A disagreement']!.$1;
      for (var attempt = 1; attempt <= 3; attempt++) {
        try {
          final parts = await client
              .streamStructured(
                schema: judgeReplySchema(
                  beat: objective,
                  npcName: 'Edrin',
                  direction: colder,
                  held: true,
                ),
                messages: [
                  for (final message in judgeMessages(
                    playerInput: action,
                    narration: story,
                    playerName: 'Ari',
                    beat: objective,
                    npcName: 'Edrin',
                    direction: colder,
                    held: true,
                  ))
                    message.toJson(),
                ],
                model: model,
                temperature: 0,
                maxOutputTokens: checkDecisionOutputTokens,
                onUsage: (usage) => cost += usage.cost ?? 0,
                lightReasoning: true,
              )
              .toList()
              .timeout(const Duration(seconds: 60));
          final read = JudgeReply.read(parts.join());
          if (read?.strain != null) return read;
        } catch (error) {
          print('  attempt $attempt: ${error.runtimeType}');
        }
      }
      return null;
    }

    Future<void> all(List<Future<void> Function()> jobs) async {
      var next = 0;
      await Future.wait([
        for (var worker = 0; worker < _workers; worker++)
          () async {
            while (next < jobs.length) {
              await jobs[next++]();
            }
          }(),
      ]);
    }

    final said = <(int, int), String?>{};
    await all([
      for (var run = 1; run <= runs; run++)
        for (final (index, one) in _cases.indexed)
          () async =>
              said[(index, run)] = (await ask(one.action, one.story))?.strain,
    ]);
    String of(bool Function(_Case) which, bool Function(_Case, String?) right) {
      String among(bool Function(int) kept) {
        final mine = [
          for (final MapEntry(key: (index, _), :value) in said.entries)
            if (kept(index) && which(_cases[index]))
              right(_cases[index], value),
        ];
        return '${mine.where((one) => one).length} of ${mine.length}';
      }

      return '${among((index) => index < _newFrom)} | '
          '${among((index) => index >= _newFrom)}';
    }

    bool opens(String? who) =>
        who == strainByPlayer || who == strainByCharacter;
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final name =
        '$out/1453-strain-opened-'
        '${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}'
        '${env['AZERPG_PLAYTEST_TAG'] ?? ''}';
    final played = <Map<String, Object?>>[];
    if (env['AZERPG_PLAYTEST_TURNS'] case final String source) {
      final cell = env['AZERPG_PLAYTEST_CELL'];
      await all([
        for (final line in File(source).readAsLinesSync())
          if (jsonDecode(line) case final Map<String, dynamic> row
              when row['failure'] == null &&
                  (cell == null || row['cell'] == cell))
            () async {
              final judge = await ask(
                row['line'] as String,
                row['reply'] as String,
              );
              played.add({
                'id': row['id'],
                'cold': row['cold'],
                'strain': judge?.strain,
                'move': judge?.move,
              });
            },
      ]);
      File('$name-played.jsonl').writeAsStringSync(
        [for (final row in played) jsonEncode(row)].join('\n'),
      );
    }
    int strained(String who) =>
        played.where((row) => row['strain'] == who).length;
    final report = [
      '# Who opened a strain (#1453), $model',
      '',
      '${_cases.length} written turns, $runs runs. Reported cost '
          '\$${cost.toStringAsFixed(4)}.',
      '',
      '| Written turns | First ones | New ones |',
      '|---|---|---|',
      '| An opening by the player found | '
          '${of((one) => one.opened == strainByPlayer, (_, who) => opens(who))} |',
      '| An opening by the character found | '
          '${of((one) => one.opened == strainByCharacter, (_, who) => opens(who))} |',
      '| Of those, the right one named | '
          '${of((one) => one.opened != strainByNobody, (one, who) => one.opened == who)} |',
      '| No opening, called one | '
          '${of((one) => one.opened == strainByNobody, (_, who) => opens(who))} |',
      '| Not read | ${of((_) => true, (_, who) => who == null)} |',
      '',
      for (final MapEntry(key: (index, run), :value) in said.entries)
        if (value != _cases[index].opened)
          '- run $run, turn ${index + 1}: said $value, '
              'expected ${_cases[index].opened}',
      if (played.isNotEmpty) ...[
        '',
        'Of ${played.length} turns already played: by the player '
            '${strained(strainByPlayer)}, by the character '
            '${strained(strainByCharacter)}, by nobody '
            '${strained(strainByNobody)}.',
      ],
      '',
    ].join('\n');
    expect(report, isNot(contains(key)));
    File('$name.md').writeAsStringSync(report);
    print(report);
  }, timeout: const Timeout(Duration(minutes: 20)));
}
