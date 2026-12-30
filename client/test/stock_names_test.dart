// The names a model must not invent (#1442): the list, how a name is found,
// how a draft's names are swapped, and what a turn is told.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/sx5/sx5_loader.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/message_text.dart';
import 'support/sse.dart';

const _asked = [
  'Marta', 'Corvin', 'Corbin', 'Mara', 'Caelum', 'Corvus', 'Lysandra', //
  'Nyx', 'Isolde', 'Kaela', 'Kael', 'Sylas', 'Silas', 'Bram', 'Borin',
  'Lyra', 'Lysa', 'Hemlock', 'Vorlag', 'Elara', 'Heston', 'Thalric',
  'Vaelen', 'Valerius', 'Alaric', 'Lissa', 'Voss', 'Theron', 'Nyxara',
  'Kaelen', 'Caelen', 'Aldric', 'Vance', 'Maren',
];

void main() {
  group('the list', () {
    test('holds every name asked for, once', () {
      expect(stockNames, containsAll(_asked));
      expect(stockNames.toSet(), hasLength(stockNames.length));
    });

    test('no spare is on it, or given twice', () {
      final spares = [...spareFirstNames, ...spareSurnames];
      expect(stockNamesIn(spares), isEmpty);
      expect(spares.toSet(), hasLength(spares.length));
    });
  });

  test("the app's own characters and quests have none", () {
    final files = [
      for (final folder in ['starter_characters', 'starter_quests'])
        ...Directory('assets/$folder').listSync().whereType<File>(),
    ].where((file) => file.path.endsWith('.json'));
    expect(files, isNotEmpty);
    for (final file in files) {
      expect(
        inventedStockNames(jsonDecode(file.readAsStringSync())),
        // Short for her own name, Amara.
        file.path.endsWith('amara-okafor.json') ? {'mara'} : isEmpty,
        reason: file.path,
      );
    }
  });

  test('an opening is asked for without them', () {
    String system(String premise) =>
        openingIdeaMessages(premise: premise, cast: const []).first.content;
    expect(system('A storm.'), contains(stockNameRule()));
    expect(system('Find Voss.'), contains(stockNameRule(inUse: {'voss'})));
  });

  group('finding a name', () {
    for (final (text, found) in [
      ('Maren Voss nods.', {'maren', 'voss'}),
      ("Voss's ledger", {'voss'}),
      ('Corvin-by-the-Sea', {'corvin'}),
      ('CAPTAIN VOSS', {'voss'}),
      ('Kaelen, not the shorter one', {'kaelen'}),
      ('Brambles, Marabel and Vossen', <String>{}),
      ('Élara and Maraé', <String>{}),
      ('a cup of hemlock tea', <String>{}),
      ('Hemlock Lane', {'hemlock'}),
      (r'{"text":"one\nMaren"}', {'maren'}),
    ]) {
      test('in "$text"', () => expect(inventedStockNames(text), found));
    }

    test('what the player wrote counts in any case', () {
      expect(stockNamesIn('my sister mara'), {'mara'});
      expect(
        stockNamesIn({
          'name': 'Ari',
          'aliases': ['VOSS'],
        }),
        {'voss'},
      );
    });

    test('a name in use is not invented', () {
      expect(inventedStockNames('Mara met Voss.', inUse: {'mara'}), {'voss'});
    });
  });

  group('the rule', () {
    test('leaves out the names in use, and is empty when all are', () {
      final rule = stockNameRule(inUse: {'mara'});
      expect(rule, isNot(contains(RegExp(r'\bMara\b'))));
      expect(rule, contains('Marta'));
      final all = {for (final name in stockNames) name.toLowerCase()};
      expect(stockNameRule(inUse: all), isEmpty);
      expect(stockNameNote(inUse: all), isEmpty);
      expect(withStockNameRule('Write.', stockNames), 'Write.');
    });
  });

  group('swapping', () {
    test('every string is cleaned, the same way each time', () {
      final names = StockNameSwapper('a sailor', seed: 1);
      final draft =
          names.clean({
                'name': 'Captain Maren Voss',
                'aliases': ['MAREN'],
                'Voss': 3,
                'nested': [
                  {'text': "Voss's ship. Maren sails."},
                ],
              })!
              as Map<String, dynamic>;
      expect(inventedStockNames(draft), isEmpty);
      final [_, first, last] = (draft['name'] as String).split(' ');
      expect(spareFirstNames, contains(first));
      expect(spareSurnames, contains(last));
      expect(draft['aliases'], [first.toUpperCase()]);
      expect(draft['Voss'], 3);
      expect(draft['nested'], [
        {'text': "$last's ship. $first sails."},
      ]);
      // And in the next part of the same draft.
      expect(names.clean('Maren rests.'), '$first rests.');
    });

    test('names in use and ordinary words stay', () {
      final names = StockNameSwapper('my old friend maren', seed: 1);
      const text = 'Maren drinks hemlock.';
      expect(names.clean(text), text);
    });

    test('a spare the draft or its request already has is not used', () {
      final but = spareFirstNames.toList()..remove('Tove');
      for (var seed = 0; seed < 20; seed++) {
        expect(StockNameSwapper(but, seed: seed).clean('Elara'), 'Tove');
        expect(
          StockNameSwapper('', seed: seed).clean('Elara: ${but.join(' ')}'),
          startsWith('Tove:'),
        );
      }
    });

    test('two names never get one spare, and a seed repeats', () {
      final text = stockNames.join(' ');
      final swapped = StockNameSwapper('', seed: 5).clean(text)! as String;
      expect(swapped.split(' ').toSet(), hasLength(stockNames.length));
      expect(StockNameSwapper('', seed: 5).clean(text), swapped);
    });
  });

  group('a turn', () {
    late MemoryDatabase database;
    late List<Map<String, dynamic>> requests;

    setUp(() async {
      database = MemoryDatabase();
      requests = [];
      await saveCampaignRows(database, 'c');
    });

    Future<TurnTrace> play(
      String narration, {
      String input = 'Ari walks on.',
      String id = 't1',
    }) async {
      final trace = TurnTrace(id);
      final turns = DirectTurnProvider(
        store: LocalTurnStore(database, recapLabel: 'Recap'),
        sx5: Sx5Loader(sourceUrl: ''),
        openRouter: OpenRouterClient(
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient.streaming((request, body) async {
            requests.add(
              jsonDecode(await utf8.decoder.bind(body).join())
                  as Map<String, dynamic>,
            );
            return sseResponse([
              openRouterDelta(
                jsonEncode({'narration': narration, 'proposals': <Object>[]}),
              ),
              openRouterDone,
            ]);
          }),
        ),
      );
      await for (final _ in turns.stream(
        trace,
        campaignId: 'c',
        playerInput: input,
        turnId: id,
      )) {}
      return trace;
    }

    String prompt() => [
      for (final message in requests.last['messages'] as List)
        messageText(message),
    ].join('\n');

    test('is told of every name, and its own prompt holds none', () async {
      await play('It rains.');
      expect(prompt(), endsWith(stockNameNote()));
      // An example in the app's own instructions would suggest the name.
      expect(stockNamesIn(prompt().replaceFirst(stockNameNote(), '')), isEmpty);
    });

    test('a name in the action, the cast or a place is allowed', () async {
      await database.put('characters', 'npc-c', {
        'id': 'npc-c',
        'name': 'Silas',
        'role': 'npc',
        'description': 'The harbor master, brother of Theron.',
      });
      await play('It rains.', input: 'I look for Voss.');
      expect(
        prompt(),
        endsWith(stockNameNote(inUse: {'silas', 'theron', 'voss'})),
      );
    });

    test('one that slips through is counted, then kept', () async {
      final trace = await play('Maren waves. "Maren," says Maren.');
      expect(trace.stockNamesSaid, 1);
      final next = await play('Maren nods.', id: 't2');
      expect(prompt(), endsWith(stockNameNote(inUse: {'maren'})));
      expect(next.stockNamesSaid, 0);
    });
  });
}
