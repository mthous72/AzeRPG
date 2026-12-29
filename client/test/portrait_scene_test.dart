// What a created portrait shows, read from the last two turns (#1395). No
// test calls a paid model.
import 'dart:convert';

import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portraits/portrait_prompt.dart';
import 'package:azerpg_client/services/portraits/scene_writer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';

const _mara = {
  'name': 'Mara Vale',
  'role': 'user',
  'description': 'A tall sailor with red hair.',
};

void main() {
  late List<Map<String, dynamic>> sent;
  late String reply;

  Future<SceneWriter> writer(int turns) async {
    sent = [];
    reply = 'She hauls a rope on a storm-tossed deck.';
    final repository = LocalTurnRepository(MemoryDatabase());
    for (var i = 1; i <= turns; i++) {
      await repository.save({
        'id': 't$i',
        'campaign_id': 'c',
        'sequence': i,
        'player_input': 'input $i',
        'narration': 'story $i',
      });
    }
    return SceneWriter(
      repository,
      SingleClientModels(
        OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-or-v1-test'),
          baseUrl: 'https://example.test/api/v1',
          httpClient: MockClient((request) async {
            sent.add(jsonDecode(request.body) as Map<String, dynamic>);
            final chunk = {
              'choices': [
                {
                  'delta': {'content': reply},
                  'finish_reason': 'stop',
                },
              ],
            };
            return http.Response(
              'data: ${jsonEncode(chunk)}\n\ndata: [DONE]\n\n',
              200,
            );
          }),
        ),
      ),
    );
  }

  test('sends only the last two turns, as data', () async {
    final scene = await (await writer(4)).write('c', _mara);
    expect(scene, 'She hauls a rope on a storm-tossed deck.');
    final body = jsonEncode(sent.single);
    for (final (text, there) in [
      ('story 2', false),
      ('story 3', true),
      ('input 4', true),
      ('story 4', true),
    ]) {
      expect(body.contains(text), there, reason: text);
    }
    final message = sceneMessage(_mara, const []);
    expect(jsonDecode(message), {
      'character': 'Mara Vale',
      'is_player': true,
      'turns': <Object>[],
    });
  });

  test('one turn is enough, and with none nothing is sent', () async {
    expect(await (await writer(1)).write('c', _mara), isNotNull);
    expect(await (await writer(0)).write('c', _mara), isNull);
    expect(sent, isEmpty);
  });

  test('a character the turns do not name is not put in them', () async {
    final scenes = await writer(2);
    expect(await scenes.write('c', {..._mara, 'role': 'npc'}), isNull);
    expect(sent, isEmpty);
    bool named(String name, String text, {List<String> aliases = const []}) =>
        isInTurns(
          {'name': name, 'role': 'npc', 'aliases': aliases},
          [
            {'player_input': '', 'narration': text},
          ],
        );
    expect(named('Mara Vale', "Mara's boots slip."), isTrue);
    expect(named('Mara Vale', 'MARA!'), isTrue);
    expect(named('Mara Vale', 'The marathon goes on.'), isFalse);
    expect(named('Éowyn', 'You see Éowyn.'), isTrue);
    expect(named('Captain of the Guard', 'The captain nods.'), isFalse);
    expect(named('Captain of the Guard', 'A guard nods.'), isTrue);
    expect(named('The Captain', 'Ask the captain.'), isTrue);
    expect(named('Mara', 'Red waves.', aliases: ['Red']), isTrue);
  });

  test('a long turn keeps its end', () {
    final message = sceneMessage(_mara, [
      {'player_input': '', 'narration': '${'x' * 9000} the end'},
    ]);
    expect(message.length, lessThan(5000));
    expect(message, contains('the end'));
  });

  test('reads the reply', () {
    expect(parseScene('NONE'), isNull);
    expect(parseScene('"NONE."'), isNull);
    expect(parseScene('Nonetheless she\n runs.'), 'Nonetheless she runs.');
    expect(() => parseScene('  '), throwsFormatException);
    final long = parseScene('She runs through the rain. ' * 60)!;
    expect(long.length, lessThanOrEqualTo(maxSceneLength));
    expect(long, endsWith('rain.'));
  });

  test('the scene takes the place of the framing, and goes again', () {
    final plain = portraitPrompt(_mara);
    final edited = '$plain\n\nShe has a scar.';
    final scene = withScene(edited, _mara, from: null, to: 'She climbs.');
    expect(scene, startsWith('Scene: She climbs. The main figure is Mara'));
    expect(scene, isNot(contains('head and shoulders')));
    expect(scene, isNot(contains('One character only')));
    expect(scene, contains('She has a scar.'));
    expect(withScene(scene, _mara, from: 'She climbs.', to: null), edited);
    // The player deleted the framing.
    expect(
      withScene('A sailor.', _mara, from: null, to: 'She climbs.'),
      endsWith('\n\nA sailor.'),
    );
  });
}
