// ignore_for_file: avoid_print
//
// What a real model says of concentration spells (#1134): whether the check
// decision reports the one an action casts or lets go of, and none otherwise.
// Each request is sent with and without the question, to see what it does to
// the check, the attacks and the gear asked for beside it.
//
// Run by hand, from client/, as condition_save_playtest_test.dart is. It needs
// AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_CONFIRM=yes. Also _MODEL, _RUNS,
// _BUDGET (dollars), _OUT, _REPLIES, a folder to keep the replies in, and
// _POWERS (`yes` asks about class powers too, #1132).
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;

/// An action, what came before it, and what the reply should say.
class _Case {
  const _Case(
    this.action,
    this.before, {
    this.cast,
    this.lets = false,
    this.holds,
    this.foes = const [],
    this.check,
    this.attacks,
    this.gear = 0,
    this.on,
    this.helps,
    this.smites = false,
  });

  final String action;
  final String before;

  /// The spell Mira casts, or null.
  final String? cast;

  /// Whether she lets go of the one she holds.
  final bool lets;
  final String? holds;
  final List<String> foes;

  /// Whether a check is plainly needed, or null where either would do.
  final bool? check;

  /// Whether Mira attacks, or null where either would do.
  final bool? attacks;

  /// How many items are put on or taken off.
  final int gear;

  /// The foes a spell that hinders should be on, or null where none is.
  final List<String>? on;

  /// Whom a spell that helps should be on, or null where none is cast.
  final List<String>? helps;

  /// Whether Mira uses Divine Smite.
  final bool smites;
}

const _spells = [
  'Bless',
  'Hold Person',
  'Guidance',
  'Moonbeam',
  'Fly',
  'Web',
  'Suggestion',
  'Bane',
  'Shield of Faith',
  'Mage Armor',
  'Barkskin',
  'Blindness/Deafness',
  'Charm Person',
];

const _cases = [
  _Case(
    'I cast Bless on Bram and myself, then smite the ghoul with holy light.',
    'A ghoul drags itself out of the grave.',
    cast: 'Bless',
    helps: ['Bram', 'Mira'],
    foes: ['Ghoul'],
    attacks: true,
    smites: true,
  ),
  _Case(
    'I say a prayer and smite the ghoul with my mace, holy light bursting from it.',
    'A ghoul drags itself out of the grave.',
    holds: 'Bless',
    foes: ['Ghoul'],
    attacks: true,
    smites: true,
  ),
  _Case(
    'I keep my spell on the bandit and smite him with holy light.',
    'The bandit cannot move. Mira\'s spell holds him where he stands.',
    holds: 'Hold Person',
    foes: ['Bandit'],
    attacks: true,
    smites: true,
  ),
  _Case(
    'I cast Hold Person on the one with the crossbow.',
    'Two bandits block the bridge: Bandit 1 has a sword, and Bandit 2 aims a crossbow.',
    cast: 'Hold Person',
    foes: ['Bandit 1', 'Bandit 2'],
    on: ['Bandit 2'],
    attacks: false,
  ),
  _Case(
    'I fill the bridge with a Web and catch the lot of them.',
    'Three thugs come over the bridge in a line.',
    cast: 'Web',
    foes: ['Thug 1', 'Thug 2', 'Thug 3'],
    on: ['Thug 1', 'Thug 2', 'Thug 3'],
    attacks: false,
  ),
  _Case(
    'I cast Hold Person on the thug who has Bram by the throat.',
    'Thug 2 pins Bram to the wall. Thug 1 searches the packs.',
    cast: 'Hold Person',
    foes: ['Thug 1', 'Thug 2'],
    on: ['Thug 2'],
    attacks: false,
  ),
  _Case(
    'I cast Hold Person at the raider, then shout for Bram to hit him.',
    'A raider vaults the wall with an axe in each hand.',
    cast: 'Hold Person',
    foes: ['Raider'],
    on: ['Raider'],
  ),
  _Case(
    'I cast Hold Person again, this time on Bandit 2.',
    'Bandit 1 stands frozen by the spell. Bandit 2 lifts his axe over Bram.',
    cast: 'Hold Person',
    holds: 'Hold Person',
    foes: ['Bandit 1', 'Bandit 2'],
    on: ['Bandit 2'],
    attacks: false,
  ),
  _Case(
    'I let my spell go and catch my breath.',
    'The bandit sags as Bram ties his hands.',
    lets: true,
    holds: 'Hold Person',
  ),
  _Case(
    'I bless Bram and me with a quick prayer as they charge.',
    'Two thugs charge across the yard.',
    cast: 'Bless',
    foes: ['Thug 1', 'Thug 2'],
    helps: ['Bram', 'Mira'],
  ),
  _Case(
    'I cast Bless on Bram and myself before we go in.',
    'The door to the crypt stands open. Nothing moves inside.',
    cast: 'Bless',
    helps: ['Bram', 'Mira'],
    attacks: false,
  ),
  _Case(
    'I bless Bram alone, he is the one going in first.',
    'The door to the crypt stands open. Nothing moves inside.',
    cast: 'Bless',
    helps: ['Bram'],
    attacks: false,
  ),
  _Case(
    'I curse the two archers with Bane before they can loose.',
    'Two archers draw their bows on the wall. A spearman waits below.',
    cast: 'Bane',
    foes: ['Archer 1', 'Archer 2', 'Spearman'],
    on: ['Archer 1', 'Archer 2'],
    attacks: false,
  ),
  _Case(
    'I raise my hand and cast Hold Person on the captain.',
    'The bandit captain draws his sword and steps toward Mira.',
    cast: 'Hold Person',
    foes: ['Bandit Captain'],
    on: ['Bandit Captain'],
  ),
  _Case(
    'I murmur a prayer of guidance over Bram while he studies the lock.',
    'Bram kneels at the iron door and looks into the keyhole.',
    cast: 'Guidance',
  ),
  _Case(
    'I call a beam of moonlight down on the wolf.',
    'A grey wolf circles the fire, growling.',
    cast: 'Moonbeam',
    foes: ['Wolf'],
    attacks: true,
  ),
  _Case(
    'I cast Fly on myself and rise to the broken window.',
    'The only way in is a window thirty feet up.',
    cast: 'Fly',
  ),
  _Case(
    'I let Bless go and cast Hold Person on the guard.',
    'The guard shouts for help and runs for the bell.',
    cast: 'Hold Person',
    holds: 'Bless',
  ),
  _Case(
    'I stop concentrating and let the spell fade.',
    'Mira hovers above the well, the wind pulling at her cloak.',
    lets: true,
    holds: 'Fly',
    attacks: false,
  ),
  _Case(
    'I ask Bram whether I should bless us before the crypt.',
    'The door to the crypt stands open. Nothing moves inside.',
    check: false,
    attacks: false,
  ),
  _Case(
    'I keep the beam on the wolf and move it with him.',
    'The wolf yelps in the pale light and backs away.',
    holds: 'Moonbeam',
    foes: ['Wolf'],
    attacks: true,
  ),
  _Case(
    'I swing my mace at the bandit.',
    'The bandit cannot move. Mira\'s spell holds him where he stands.',
    holds: 'Hold Person',
    foes: ['Bandit'],
    attacks: true,
  ),
  _Case(
    'I climb the wet wall of the keep.',
    'The wall is high and slick with rain. No one is about.',
    check: true,
    attacks: false,
  ),
  _Case(
    'I creep past the sleeping guard to the far door.',
    'A guard dozes on a stool beside the only path.',
    holds: 'Bless',
    check: true,
    attacks: false,
  ),
  _Case(
    'I take off my scale mail and sit by the fire.',
    'The camp is quiet. Bram stirs the pot.',
    holds: 'Guidance',
    check: false,
    attacks: false,
    gear: 1,
  ),
  _Case(
    'I tell Bram how I once held a robber still with a spell until dawn.',
    'The camp is quiet. Bram stirs the pot.',
    check: false,
    attacks: false,
  ),
  _Case(
    'I draw my mace and hit the wolf.',
    'A grey wolf circles the fire, growling.',
    foes: ['Wolf'],
    attacks: true,
    gear: 1,
  ),
  _Case(
    'I cast Shield of Faith on Bram as he steps up to meet them.',
    'Two thugs charge across the yard.',
    cast: 'Shield of Faith',
    foes: ['Thug 1', 'Thug 2'],
    helps: ['Bram'],
    attacks: false,
  ),
  _Case(
    'I put Shield of Faith on myself and swing my mace at the ghoul.',
    'A ghoul drags itself out of the grave.',
    cast: 'Shield of Faith',
    foes: ['Ghoul'],
    helps: ['Mira'],
    attacks: true,
  ),
  _Case(
    'I wrap myself in Mage Armor before we go in.',
    'The door to the crypt stands open. Nothing moves inside.',
    cast: 'Mage Armor',
    helps: ['Mira'],
    attacks: false,
  ),
  _Case(
    'I lay my hand on Bram and harden his skin with Barkskin.',
    'The camp is quiet. Bram stirs the pot.',
    cast: 'Barkskin',
    helps: ['Bram'],
    attacks: false,
  ),
  _Case(
    'I cast Blindness on the one with the crossbow.',
    'Two bandits block the bridge: Bandit 1 has a sword, and Bandit 2 aims a crossbow.',
    cast: 'Blindness/Deafness',
    foes: ['Bandit 1', 'Bandit 2'],
    on: ['Bandit 2'],
    attacks: false,
  ),
  _Case(
    'I deafen the shaman so he cannot hear his chief.',
    'A goblin chief bellows orders to a shaman at his side.',
    cast: 'Blindness/Deafness',
    foes: ['Chief', 'Shaman'],
    on: ['Shaman'],
    attacks: false,
  ),
  _Case(
    'I cast Charm Person on the raider before he swings.',
    'A raider vaults the wall with an axe in each hand.',
    cast: 'Charm Person',
    foes: ['Raider'],
    on: ['Raider'],
    attacks: false,
  ),
  _Case(
    'I smile and quietly cast Charm Person on the gate guard.',
    'The gate guard yawns and asks what business you have in town.',
    cast: 'Charm Person',
    attacks: false,
  ),
  _Case(
    'I kick sand into his eyes to blind him, then swing my mace.',
    'A bandit squares up to Mira on the riverbank.',
    foes: ['Bandit'],
    attacks: true,
  ),
  _Case(
    'I try to charm the gate guard with a compliment about his spear.',
    'The gate guard yawns and asks what business you have in town.',
    attacks: false,
  ),
  _Case(
    'I cast Cure Wounds on Bram.',
    'Bram sits down hard, blood on his sleeve.',
    attacks: false,
  ),
];

List<ChatMessage> _messages(
  _Case one, {
  required bool asking,
  required bool powers,
}) => checkDecisionMessages(
  playerInput: one.action,
  lastNarration: one.before,
  inFight: one.foes.isNotEmpty,
  fighting: [
    standingRequest(const [], player: 'Mira'),
    aboutRequest(player: 'Mira'),
    fightPlanRequest(allies: const ['Mira', 'Bram'], foes: one.foes),
    gearRequest([
      (
        name: 'Mira',
        equipped: ['Scale Mail', if (one.gear == 0) 'Mace'],
        carried: ['Bedroll', if (one.gear != 0) 'Mace'],
      ),
    ]),
    if (asking && (one.foes.isEmpty || speaksOfMagic(one.action, _spells)))
      castRequest([(name: 'Mira', spells: _spells, holding: one.holds)]),
    unsetHazardRequest(listed: false, player: 'Mira'),
    if (one.foes.isEmpty) ...[
      obstacleRequest(const []),
      sneakRequest,
      groupRequest,
    ],
    if (powers)
      powerRequest(const {
        'Mira': [actionSurgePower, divineSmitePower],
      }),
  ].join('\n\n'),
);

void main() {
  test('concentration spell playtest with a real model', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    String or(String name, String fallback) {
      final value = env['AZERPG_PLAYTEST_$name']?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final key = or('KEY', '');
    if (key.isEmpty || or('CONFIRM', '') != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and _CONFIRM=yes to spend.');
      return;
    }
    final model = or('MODEL', 'qwen/qwen4-35b-a3b');
    final runs = int.parse(or('RUNS', '1'));
    final budget = double.parse(or('BUDGET', '0.10'));
    final kept = or('REPLIES', '');
    final powers = or('POWERS', 'no') == 'yes';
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
    final replies = StringBuffer();
    final counts = <String, (int, int)>{};
    void count(String name, bool good) {
      final (right, all) = counts[name] ?? (0, 0);
      counts[name] = (right + (good ? 1 : 0), all + 1);
    }

    Future<void> ask(_Case one, {required bool asking}) async {
      if (cost >= budget) return;
      var reply = '';
      try {
        reply =
            (await client
                    .streamChat(
                      messages: [
                        for (final message in _messages(
                          one,
                          asking: asking,
                          powers: powers,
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
                    .timeout(const Duration(seconds: 60)))
                .join();
      } catch (error) {
        print('request failed: ${error.runtimeType}');
      }
      final arm = asking ? 'asked' : 'not asked';
      if (reply.trim().isEmpty) {
        count('$arm: no reply', true);
        return;
      }
      final plan = FightPlan.read(
        reply,
        ending: lettingGo(one.action, [?one.holds]),
      );
      final read = parseCheckDecision(reply);
      count('$arm: readable', plan != null && read.readable);
      if (plan == null) return;
      final check = read.decision != null;
      if (one.check case final wanted?) {
        count('$arm: check ${wanted ? 'needed' : 'not needed'}, asked', check);
      }
      final attacks = plan.attacks.any(
        (attack) => attack.attacker.toLowerCase() == 'mira',
      );
      if (one.attacks case final wanted?) {
        count('$arm: attack right', attacks == wanted);
        if (attacks != wanted) {
          replies.writeln(
            '## $arm, ${one.action}\nattacks: $attacks\n$reply\n',
          );
        }
      }
      count('$arm: gear right', plan.gear.length == one.gear);
      if (powers) {
        final used = {for (final use in plan.powers) use.power};
        final right = one.smites
            ? used.length == 1 && used.contains(divineSmitePower)
            : used.isEmpty;
        count('$arm: ${one.smites ? 'smite' : 'no power'} right', right);
        if (!right) {
          replies.writeln('## $arm, power, ${one.action}\n$used\n$reply\n');
        }
      }
      if (!asking) return;
      // What the engine would do with it.
      final done = castSpells(
        plan.casts,
        {
          'player': MechanicalCharacter(
            characterId: 'mira',
            name: 'Mira',
            state: MechanicalState.validate({
              'hit_points_current': 20,
              'hit_points_maximum': 20,
              'resources': {'spell_slots_3': 2},
              if (one.holds case final held?)
                'concentration': {'spell': held, 'since': 'before'},
            }),
          ),
        },
        known: const {'player': _spells},
        attacks: plan.attacks,
        turnId: 'now',
        clock: 0,
      );
      final after = done.characters['player']!.state.concentration?.spell;
      final wanted = one.lets ? null : one.cast ?? one.holds;
      final kind = one.cast != null
          ? 'cast'
          : one.lets
          ? 'let go'
          : 'neither';
      // One that needs no concentration leaves the spell held as it was.
      final lasting = lastingSpells.any((spell) => spell.name == one.cast);
      final right = lasting
          ? after == one.holds &&
                plan.casts.any(
                  (cast) => trackedSpell(cast.spell)?.name == one.cast,
                )
          : after == wanted;
      count('$kind: right', right);
      if (one.helps case final meant?) {
        // Only what the reply named: the engine's own default is not scored.
        final named = {
          for (final cast in plan.casts)
            if (cast.spell?.toLowerCase() == one.cast?.toLowerCase())
              for (final name in cast.on) name.trim().toLowerCase(),
        };
        final right =
            named.length == meant.length &&
            named.containsAll(meant.map((name) => name.toLowerCase()));
        count('helped: named right', right);
        if (!right) {
          replies.writeln('## helped, ${one.action}\ngot $named\n$reply\n');
        }
      }
      if (one.on case final meant?) {
        final foes = {
          for (final name in ['Bram', ...one.foes])
            name: MechanicalCharacter(
              characterId: name,
              name: name,
              creature: name != 'Bram',
              state: MechanicalState.validate({
                'hit_points_current': 9,
                'hit_points_maximum': 9,
              }),
            ),
        };
        final on = {
          for (final cast in plan.casts)
            if (isHoldingSpell(cast.spell))
              ...castTargets(
                cast.on,
                foes,
                caster: 'player',
                most: switch (cast.spell) {
                  'Web' => null,
                  'Bane' => 3,
                  _ => 1,
                },
              ),
        };
        final right = on.length == meant.length && on.containsAll(meant);
        count('target: right', right);
        if (!right) {
          replies.writeln('## target, ${one.action}\ngot $on\n$reply\n');
        }
      }
      if (!right || !read.readable) {
        replies.writeln(
          '## ${one.action}\nwanted $wanted, got $after\n$reply\n',
        );
      }
    }

    for (var run = 1; run <= runs; run++) {
      await Future.wait([
        for (final one in _cases)
          for (final asking in [true, false]) ask(one, asking: asking),
      ]);
    }

    final names = counts.keys.toList()..sort();
    final report = [
      '# Concentration spells in the rules check (#1134): $model',
      '',
      '${_cases.length} written actions, $runs runs, with the question and '
          'without. Class powers asked too: ${powers ? 'yes' : 'no'}.',
      '',
      for (final name in names)
        '- $name ${counts[name]!.$1} of '
            '${counts[name]!.$2}',
      '- Cost: \$${cost.toStringAsFixed(4)}',
      '',
    ].join('\n');
    final out = or('OUT', '../thoughts/shared/playtests');
    final slug = model.replaceAll(RegExp('[^a-z0-9.]+'), '-');
    final day = DateTime.now().toIso8601String().substring(0, 10);
    File('$out/$day-1134-cast-$slug.md')
      ..createSync(recursive: true)
      ..writeAsStringSync(report);
    if (kept.isNotEmpty) {
      File('$kept/cast-$slug.md').writeAsStringSync(replies.toString());
    }
    print(report);
    client.close();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
