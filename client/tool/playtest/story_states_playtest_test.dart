// ignore_for_file: avoid_print

// Two long stories for the memory measurements (#1483), each played by the
// real DirectTurnProvider with a simulated player and saved whole: a
// relationship story and an adventure, neither on the Ash Coast.
//
// It costs credits, and runs only by explicit path, from client/:
//
//   AZERPG_PLAYTEST_KEY=<key> AZERPG_PLAYTEST_CONFIRM=yes \
//   AZERPG_PLAYTEST_MODEL=qwen/qwen4-35b-a3b AZERPG_PLAYTEST_OUT=<folder> \
//   flutter test tool/playtest/story_states_playtest_test.dart
//
// AZERPG_PLAYTEST_TURNS is the turns a story (default 100).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';
import 'strain_setup.dart' show savedDatabase;

typedef _Story = ({
  String id,
  String player,
  List<Map<String, Object?>> characters,
  Map<String, Object?> campaign,
  List<String> beats,
});

Map<String, Object?> _person(String id, String name, String about) => {
  'id': id,
  'name': name,
  'role': id.startsWith('user') ? 'user' : 'npc',
  'description': about,
};

final List<_Story> _stories = [
  (
    id: 'clock-house',
    player: 'Juno, a piano tuner renting a room above a clock repair shop',
    characters: [
      _person(
        'user-juno',
        'Juno',
        'A travelling piano tuner who has never stayed a whole year in one '
            'town.',
      ),
      _person(
        'npc-tobias',
        'Tobias',
        'A clock repairer, widowed six years, dry and patient. He lets the '
            'room above his shop.',
      ),
      _person(
        'npc-ines',
        'Ines',
        'Tobias\'s younger sister, who runs the bakery across the square and '
            'says what she thinks.',
      ),
    ],
    campaign: {
      'title': 'The Room Above the Clocks',
      'premise':
          'Juno has taken a room above Tobias\'s shop for the winter, to tune '
          'the pianos of a hill town that has been out of tune for years.',
      'user_character_id': 'user-juno',
      'primary_npc_id': 'npc-tobias',
      'additional_npc_ids': ['npc-ines'],
      'campaign_type': 'relationship',
    },
    beats: [
      'ask Tobias something about his past',
      'tell him something true about your own past',
      'help with a job in the shop',
      'go out to tune a piano, or come back from one, with something to tell',
      'give, lend, find or mend a particular object',
      'make a promise or a plan for a certain day',
      'talk with Ines or a neighbour about him or the town',
      'disagree with him, or admit you were wrong',
      'share a meal or a quiet evening',
      'let some days or a week pass, then something small has changed',
      'notice a detail in the house you had not seen and ask about it',
      'bring up something one of you said before',
    ],
  ),
  (
    id: 'marigold',
    player: 'Kit, a salvage diver aboard the old ship Marigold',
    characters: [
      _person(
        'user-kit',
        'Kit',
        'A salvage diver who works wrecks in the ring of a cold planet, and '
            'owes more than a ship is worth.',
      ),
      _person(
        'npc-varga',
        'Varga',
        'Captain of the salvage ship Marigold, blunt and superstitious.',
      ),
      _person(
        'npc-petra',
        'Petra',
        'The ship\'s mechanic, who talks to engines more than to people.',
      ),
      _person(
        'npc-lio',
        'Lio',
        'A ship\'s medic who left a hospital station without saying why.',
      ),
    ],
    campaign: {
      'title': 'The Long Haul of the Marigold',
      'premise':
          'The Marigold has bought the map to a lost colony ship in the '
          'rings. Kit and the crew must find it, and learn why nobody came '
          'back from it, before the map\'s other buyer does.',
      'user_character_id': 'user-kit',
      'primary_npc_id': 'npc-varga',
      'additional_npc_ids': ['npc-petra', 'npc-lio'],
      'campaign_type': 'adventure',
    },
    beats: [
      'talk with someone in the scene about something new',
      'investigate something specific where you are',
      'go somewhere you have not been yet in this story',
      'take a risk: a dive, a chase, a fight or a bluff',
      'make or change a plan and say it to the crew',
      'rest, eat or repair gear',
      'meet someone new or follow a rumour',
      'use, hide, trade or buy a particular item',
      'react strongly to what just happened and act on it',
      'let a day or more pass, then something small goes wrong',
      'ask a crew member a personal question about their past',
      'do something sneaky',
    ],
  ),
];

void main() {
  final env = Platform.environment;
  final key = env['AZERPG_PLAYTEST_KEY'] ?? '';
  final ready = key.isNotEmpty && env['AZERPG_PLAYTEST_CONFIRM'] == 'yes';
  test(
    'two long stories',
    () async {
      final model = env['AZERPG_PLAYTEST_MODEL'] ?? 'qwen/qwen4-35b-a3b';
      final length = int.parse(env['AZERPG_PLAYTEST_TURNS'] ?? '100');
      final keys = InMemorySecureKeyStore();
      await keys.writeProviderKey('openrouter', key);
      ChatClient client() => buildInferenceClient(
        InferenceProvider.openRouter,
        readKey: keys.keyReaderFor('openrouter'),
        model: model,
        temperature: defaultTemperature,
        maxOutputTokens: defaultMaxOutputTokens,
      );
      await Future.wait([
        for (final story in _stories)
          () async {
            final database = MemoryDatabase();
            for (final one in story.characters) {
              await database.put('characters', one['id']! as String, {...one});
            }
            await database.put('campaigns', story.id, {
              'id': story.id,
              'play_style': 'narrative',
              ...story.campaign,
            });
            final turns = DirectTurnProvider(
              store: LocalTurnStore(database, recapLabel: 'Recap'),
              models: SingleClientModels(client()),
            );
            final writer = client();
            final actions = <String>[];
            var last = '';
            var cost = 0.0;
            for (var t = 0; t <= length; t++) {
              var action = '';
              for (var i = 0; t > 0 && action.isEmpty && i < 4; i++) {
                try {
                  action = (await writer.generate(
                    systemPrompt:
                        'You play ${story.player}, in a text roleplay. Write '
                        'only your character\'s next action or line, in the '
                        'first person, one or two sentences, like a real '
                        'player typing quickly. Be concrete: name things, '
                        'places, numbers and people. Never repeat an earlier '
                        'action. Do not narrate outcomes.',
                    userMessage:
                        'What just happened:\n'
                        '${last.length > 1500 ? last.substring(last.length - 1500) : last}\n\n'
                        'Your last actions:\n'
                        '${actions.reversed.take(8).toList().reversed.map((a) => '- $a').join('\n')}\n\n'
                        'This turn, ${story.beats[(t * 7) % story.beats.length]}. '
                        'Write the action.',
                  )).replaceAll(RegExp(r'\s+'), ' ').trim();
                } on Object catch (error) {
                  print('${story.id} t$t player: $error');
                }
              }
              if (t > 0 && action.isEmpty) action = 'I wait and watch.';
              for (var attempt = 1; ; attempt++) {
                final text = StringBuffer();
                try {
                  await for (final event in turns.stream(
                    TurnTrace('${story.id}-t$t'),
                    campaignId: story.id,
                    playerInput: action,
                    turnId: '${story.id}-t$t',
                    opening: t == 0,
                  )) {
                    switch (event) {
                      case TurnNarration(text: final part):
                        text.write(part);
                      case TurnRestart():
                        text.clear();
                      case TurnUsage():
                        cost += event.cost ?? 0;
                      default:
                        break;
                    }
                  }
                  await turns.summariesSettled();
                  last = text.toString();
                  break;
                } on TurnStreamException catch (error) {
                  print('${story.id} t$t try $attempt: ${error.code}');
                  if (attempt == 3) rethrow;
                }
              }
              actions.add(action);
              File('${env['AZERPG_PLAYTEST_OUT']}/${story.id}.json')
                  .writeAsStringSync(jsonEncode(savedDatabase(database)));
              if (t % 20 == 0) {
                print('${story.id} t$t \$${cost.toStringAsFixed(4)}');
              }
            }
          }(),
      ]);
    },
    timeout: const Timeout(Duration(minutes: 60)),
    skip: ready ? false : 'set AZERPG_PLAYTEST_KEY and _CONFIRM=yes',
  );
}
