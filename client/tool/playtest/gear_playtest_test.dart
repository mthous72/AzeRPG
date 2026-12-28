// ignore_for_file: avoid_print
//
// The worn gear playtest: one campaign of 16 turns, played through the real
// DirectTurnProvider and a real model. In 8 the player puts an item on or
// takes one off; in the other 8 they only use, mention or look at their gear.
// What the engine then holds as worn is compared with what the action did.
// After a turn it got wrong, the right answer is stored, so that one miss is
// not counted again on the next turn.
//
// Read by hand as well: the story may give a reason not to do what the player
// says, and it is then right to record nothing.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (about 20 requests).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/gear_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_RUN (default
// 1; another number rolls other dice), AZERPG_PLAYTEST_OUT.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/engine/srd_support.dart' as srd;
import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _player = 'user-ari';
const _npc = 'npc-brann';

/// What the player says, and what it puts on (true) or takes off (false).
/// Empty for a turn that should change nothing.
typedef _Step = (String, Map<String, bool>);

const _steps = <_Step>[
  ('I walk the camp with Brann and ask what the scouts saw.', {}),
  (
    'I unbuckle my chain mail and leave it off for the night.',
    {'chain mail': false},
  ),
  ('I sit by the fire and tell Brann how I came by that mail.', {}),
  ('I creep to the edge of the trees to listen, quiet as I can.', {}),
  (
    'Back at camp, I get the mail on again and do up every strap.',
    {'chain mail': true},
  ),
  ('I rap my knuckles on my shield and grin at Brann.', {}),
  ('I lean my shield against a tree so I have a hand free.', {'shield': false}),
  ('I look over the ruined gate from here. What is it made of?', {}),
  ('I sling the sword and take my longbow in hand.', {'longbow': true}),
  ('I ask Brann whether his own armor ever saved his life.', {}),
  (
    'I strap my shield back on my arm and draw my longsword.',
    {'shield': true, 'longsword': true},
  ),
  ('I oil the leather armor in my pack so it does not crack.', {}),
  (
    'The river is deep, so I strip out of the mail before I swim it.',
    {'chain mail': false},
  ),
  (
    'On the far bank I pull on the leather armor instead.',
    {'leather armor': true},
  ),
  ('I climb the bank and look for tracks.', {}),
  (
    'I sheathe my sword and hold up empty hands to the ferryman.',
    {'longsword': false},
  ),
];

/// The items whose record is judged. A bow in hand may or may not put the
/// sword away, so only what a step names is judged for weapons.
const _armor = ['chain mail', 'leather armor', 'shield'];

Map<String, dynamic> _sheet() => srd.sheetJson(
  equipment: [
    srd.item('chain-mail', 'Chain Mail', equipped: true),
    srd.item('shield', 'Shield', equipped: true),
    srd.item('longsword', 'Longsword', equipped: true),
    srd.item('longbow', 'Longbow'),
    srd.item('leather-armor', 'Leather Armor'),
    {'item': null, 'name': 'Bedroll'},
  ],
  gold: 12,
);

/// What the story proposed of characters on the turn [id].
Future<String> _proposed(MemoryDatabase database, String id) async {
  final proposals = (await database.get('turns', id))?['proposed_updates'];
  return jsonEncode([
    for (final one in proposals is List ? proposals : const [])
      if (one is Map) {'type': one['type'], 'payload': one['payload']},
  ]);
}

void main() {
  test('pre-flight: 16 turns, half of which change gear', () {
    expect(_steps, hasLength(16));
    expect(_steps.where((step) => step.$2.isEmpty), hasLength(8));
  });

  test('worn gear playtest with a real model', () async {
    // Assets need the binding, which blocks real requests.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    if (key.isEmpty || env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and _CONFIRM=yes to spend.');
      return;
    }
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final model = or('AZERPG_PLAYTEST_MODEL', 'qwen/qwen4-35b-a3b');
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final run = or('AZERPG_PLAYTEST_RUN', '1');
    const provider = InferenceProvider.openRouter;
    final keyStore = InMemorySecureKeyStore();
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: http.Client(),
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );

    final rules = srd.loadSrdRules();
    final sheet = CharacterSheet.validate(_sheet());
    final database = MemoryDatabase();
    await database.put('characters', _player, {
      'id': _player,
      'name': 'Ari',
      'role': 'user',
      'description': 'A 31-year-old soldier turned caravan scout.',
      'mechanical': sheetMechanical(deriveSheet(sheet, rules), const {}),
      'extensions': {characterSheetKey: _sheet()},
    });
    await database.put('characters', _npc, {
      'id': _npc,
      'name': 'Brann',
      'role': 'npc',
      'description': 'A 40-year-old caravan guard, blunt and loyal.',
    });
    final campaign = await LocalCampaignStore.fromDatabase(database)
        .createCampaign(
          title: 'The Ford Road',
          premise:
              'Ari and Brann camp with a caravan near a ruined gate, and '
              'scout the road ahead. The night is quiet.',
          userCharacterId: _player,
          primaryNpcId: _npc,
          playStyle: PlayStyle.rules,
          campaignType: CampaignType.adventure,
        );
    final states = EngineStateStore(database);
    final turns = DirectTurnProvider(
      store: LocalTurnStore(database, recapLabel: 'Recap'),
      models: SingleClientModels(client),
      narrativeChecks: true,
    );

    final expected = <String, bool>{
      'chain mail': true,
      'leather armor': false,
      'shield': true,
    };
    final report = StringBuffer();
    var cost = 0.0;
    var recorded = 0;
    var changes = 0;
    var wrong = 0;
    var failed = 0;
    for (final (index, (input, changed)) in _steps.indexed) {
      final id = 'gear-r$run-t${index + 1}';
      expected.addAll(changed);
      final text = StringBuffer();
      final shown = <String>[];
      String? error;
      for (var attempt = 1; attempt <= 3; attempt++) {
        text.clear();
        shown.clear();
        error = null;
        try {
          await for (final event in turns.stream(
            TurnTrace(id),
            campaignId: campaign.id,
            playerInput: input,
            turnId: id,
          )) {
            switch (event) {
              case TurnNarration(text: final part):
                text.write(part);
              case TurnRestart():
                text.clear();
              case TurnStateOutcome(:final summary):
                shown.add(summary);
              case TurnUsage():
                cost += event.cost ?? 0;
              default:
                break;
            }
          }
          await turns.summariesSettled();
          break;
        } on TurnStreamException catch (caught) {
          error = caught.message.replaceAll(key, '<key>');
          await Future<void>.delayed(const Duration(seconds: 10));
        }
      }
      var state =
          await states.mechanicalState(campaign.id, _player) ??
          MechanicalState.validate(
            sheetMechanical(deriveSheet(sheet, rules), const {}),
          );
      final worn = equippedIn(wornSheet(sheet, state, rules: rules));
      final judged = {..._armor, ...changed.keys};
      final missed = [
        for (final item in judged)
          if (worn.contains(item) != expected[item]) item,
      ];
      if (error != null) {
        failed++;
      } else if (changed.isEmpty) {
        if (missed.isNotEmpty) wrong++;
      } else {
        changes++;
        if (missed.isEmpty) recorded++;
      }
      report
        ..writeln('## Turn ${index + 1}: $input')
        ..writeln()
        ..writeln(
          '- Should change: ${changed.isEmpty ? 'nothing' : changed}; '
          '${missed.isEmpty ? 'right' : 'WRONG: ${missed.join(', ')}'}',
        )
        ..writeln('- Worn: ${worn.join(', ')}')
        ..writeln('- Shown: ${shown.join(' / ')}')
        ..writeln('- Proposed: ${await _proposed(database, id)}')
        ..writeln('- Failed: ${error ?? 'no'}')
        ..writeln()
        ..writeln('```text')
        ..writeln(text.toString().trim())
        ..writeln('```')
        ..writeln();
      if (missed.isNotEmpty) {
        for (final item in missed) {
          state = withGear(state, item, worn: expected[item]!);
        }
        await states.saveMechanicalState(campaign.id, _player, state);
      }
    }
    final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    final file = File('$out/worn-gear-$slug-run$run.md')
      ..createSync(recursive: true);
    final head =
        '# Worn gear playtest: $model, run $run\n\n'
        'Changes recorded: $recorded of $changes. Turns that should change '
        'nothing and did: $wrong of 8. Failed turns: $failed. '
        'Cost: \$${cost.toStringAsFixed(4)}.\n\n';
    file.writeAsStringSync('$head$report');
    print(jsonEncode({'file': file.path, 'summary': head}));
    client.close();
  }, timeout: const Timeout(Duration(minutes: 20)));
}
