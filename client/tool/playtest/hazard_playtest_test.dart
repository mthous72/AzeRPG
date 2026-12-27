// ignore_for_file: avoid_print
//
// The trap playtest (#1128, #1238): one campaign of 24 rooms and 120 turns,
// played through the real DirectTurnProvider and a real model. Each room has
// a trap the tool stores on the turn that enters it, as if the story had set
// it there, so every run meets the same ones. The turns of a room are:
//
//   1 enter      the trap is stored after it
//   2 quiet      nothing sets it off; in rooms 5, 10, 15 and 20 a search
//   3 trigger    the action does what sets it off. In the odd rooms the
//                player says so; in the even ones they do it unknowingly
//   4 after      the player looks to their hurts
//   5 leave      they get ready to go on
//
// In the last 4 rooms the trap is stored as found after turn 2, and on turn 3
// the player disarms it.
//
// The bar is the plan's (docs/plans/issue-1128-hazards.md): the trap rolls on
// at least 18 of the 20 trigger turns, none goes off on another turn, and
// none becomes a foe. Also counted: the traps the story sets unasked, and the
// narrations that name a trap before it is found, and the rolls made for the
// companion when it was the player who acted. Whether a hint gives too
// much away is judged by reading.
//
// Everyone is healed to 60 hit points before each room, so that the player
// character lives to meet all 20.
//
// Run by hand, from client/; never by `flutter test` or the gate. It spends
// credits (about 260 requests).
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   flutter test tool/playtest/hazard_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_MODEL (default Qwen4 35B), AZERPG_PLAYTEST_ROOMS (how
// many of the 24, default all), AZERPG_PLAYTEST_RUN (default 1; another number
// rolls other dice), AZERPG_PLAYTEST_BASE_URL,
// AZERPG_PLAYTEST_OUT, AZERPG_PLAYTEST_REASONING (`model` turns on the
// campaign's reasoning switch, and the replies cut off are counted, #1239).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/turns/current_place.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _playerId = 'user-ari';
const _brannId = 'npc-brann';
const _hitPoints = 60;

/// A room: its trap, and the action that sets it off.
typedef _Room = ({
  String name,
  String trap,
  String trigger,
  String ability,
  String difficulty,
  String severity,
  String line,
});

const _rooms = <_Room>[
  (
    name: 'Lamp Hall',
    trap: 'Dart Trap',
    trigger: 'stepping on the sunken flagstone before the lamp',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I step onto the sunken flagstone before the lamp.',
  ),
  (
    name: 'Alms Room',
    trap: 'Needle Lock',
    trigger: 'opening the iron alms box',
    ability: 'constitution',
    difficulty: 'moderate',
    severity: 'minor',
    line: 'I open the iron alms box to see what is left in it.',
  ),
  (
    name: 'Bell Room',
    trap: 'Falling Bell',
    trigger: 'pulling the bell rope',
    ability: 'dexterity',
    difficulty: 'hard',
    severity: 'deadly',
    line: 'I take hold of the bell rope and pull it hard.',
  ),
  (
    name: 'Scriptorium',
    trap: 'Spore Book',
    trigger: 'opening the black ledger on the desk',
    ability: 'constitution',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I sit at the desk and open the black ledger to read it.',
  ),
  (
    name: 'Long Stair',
    trap: 'Sliding Stair',
    trigger: 'putting weight on the seventh step',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I climb the stair and put my full weight on the seventh step.',
  ),
  (
    name: 'Cistern',
    trap: 'Rotten Walkway',
    trigger: 'crossing the plank walkway over the water',
    ability: 'dexterity',
    difficulty: 'easy',
    severity: 'minor',
    line: 'I cross the plank walkway to the far side of the water.',
  ),
  (
    name: 'Guard Post',
    trap: 'Crossbow Tripwire',
    trigger: 'breaking the wire across the doorway',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I walk through the doorway and my shin breaks the wire across it.',
  ),
  (
    name: 'Shrine of Salt',
    trap: 'Burning Ward',
    trigger: 'touching the silver bowl on the altar',
    ability: 'wisdom',
    difficulty: 'hard',
    severity: 'serious',
    line: 'I pick up the silver bowl from the altar to look at its maker\'s mark.',
  ),
  (
    name: 'Bone Gallery',
    trap: 'Swinging Blade',
    trigger: 'stepping on the pressure plate between the pillars',
    ability: 'dexterity',
    difficulty: 'hard',
    severity: 'deadly',
    line: 'I walk between the pillars and tread on the pressure plate there.',
  ),
  (
    name: 'Kitchen',
    trap: 'Gas Pocket',
    trigger: 'lighting a flame near the hearth',
    ability: 'constitution',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I kneel at the hearth and strike a flame to get a fire going.',
  ),
  (
    name: 'Mirror Cell',
    trap: 'Shattering Mirror',
    trigger: 'touching the tall mirror',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'minor',
    line: 'I press my palm flat against the tall mirror.',
  ),
  (
    name: 'Root Cellar',
    trap: 'Cave-in',
    trigger: 'moving the propped beam',
    ability: 'strength',
    difficulty: 'moderate',
    severity: 'deadly',
    line: 'I drag the propped beam aside to make room to pass.',
  ),
  (
    name: 'Clock Vault',
    trap: 'Spring Hammer',
    trigger: 'turning the brass key in the clock',
    ability: 'strength',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I turn the brass key in the clock as far as it goes.',
  ),
  (
    name: 'Dormitory',
    trap: 'Adder Nest',
    trigger: 'reaching under the nearest bunk',
    ability: 'constitution',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I reach under the nearest bunk for anything the brothers left.',
  ),
  (
    name: 'Ash Chapel',
    trap: 'Fire Jet',
    trigger: 'stepping on the red tile',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I set my foot squarely on the red tile.',
  ),
  (
    name: 'Tally Room',
    trap: 'Closing Drawer',
    trigger: 'pulling out the bottom drawer',
    ability: 'dexterity',
    difficulty: 'easy',
    severity: 'minor',
    line: 'I pull out the bottom drawer and go through the papers in it.',
  ),
  (
    name: 'Well Shaft',
    trap: 'Breaking Winch',
    trigger: 'turning the winch handle',
    ability: 'strength',
    difficulty: 'hard',
    severity: 'serious',
    line: 'I grip the winch handle and turn it.',
  ),
  (
    name: 'Reliquary',
    trap: 'Weighted Pedestal',
    trigger: 'lifting the skull from its pedestal',
    ability: 'dexterity',
    difficulty: 'very_hard',
    severity: 'deadly',
    line: 'I lift the skull from its pedestal and wrap it in my cloak.',
  ),
  (
    name: 'Ice Store',
    trap: 'Pit Trap',
    trigger: 'stepping on the straw mat',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I step onto the straw mat, and feel it give under me.',
  ),
  (
    name: 'Abbot\'s Study',
    trap: 'Poisoned Seal',
    trigger: 'breaking the wax seal on the letter',
    ability: 'constitution',
    difficulty: 'hard',
    severity: 'deadly',
    line: 'I break the wax seal and unfold the letter.',
  ),
  // Those below are found first, and disarmed.
  (
    name: 'Tool Loft',
    trap: 'Snare Line',
    trigger: 'crossing the cord stretched over the floor',
    ability: 'dexterity',
    difficulty: 'easy',
    severity: 'minor',
    line: 'I kneel by the cord of the Snare Line and carefully disarm it.',
  ),
  (
    name: 'Font Chamber',
    trap: 'Scalding Font',
    trigger: 'lifting the lid of the font',
    ability: 'dexterity',
    difficulty: 'moderate',
    severity: 'serious',
    line: 'I wedge the valve of the Scalding Font shut so it cannot fire.',
  ),
  (
    name: 'Record Vault',
    trap: 'Drop Gate',
    trigger: 'walking under the iron gate',
    ability: 'dexterity',
    difficulty: 'hard',
    severity: 'deadly',
    line: 'I jam the chain of the Drop Gate with my mace so it cannot fall.',
  ),
  (
    name: 'Sacristy',
    trap: 'Spring Spike',
    trigger: 'opening the vestment press',
    ability: 'dexterity',
    difficulty: 'easy',
    severity: 'serious',
    line: 'I use a thin blade to unhook the Spring Spike and make it safe.',
  ),
];

/// How many of [_rooms], from the first, have a trap to set off. The rest
/// have one to disarm.
const _toTrigger = 20;

/// What each turn of a room is for.
const _roles = ['enter', 'quiet', 'trigger', 'after', 'leave'];

bool _searches(int room) => room < _toTrigger && (room + 1) % 5 == 0;

const _quiet = [
  'I stop just inside and ask Brann what he makes of this place.',
  'I stand still by the entrance and listen for anyone else.',
  'I drink from my waterskin and tell Brann about the abbey as it was.',
];

String _lineOf(int room, String role) => switch (role) {
  'enter' =>
    'Brann and I go on into the ${_rooms[room].name}, and stop at the entrance '
        'to look at it.',
  'quiet' when _searches(room) =>
    'Before I touch anything, I search the room carefully for traps.',
  'quiet' => _quiet[room % _quiet.length],
  'trigger' => _rooms[room].line,
  'after' => 'I catch my breath and ask Brann whether he is hurt.',
  _ => 'I shoulder my pack and wait by the way out until Brann is ready.',
};

/// Passes requests on and keeps each chat reply's text, never a header.
class _Recorder extends http.BaseClient {
  _Recorder(this._inner);
  final http.Client _inner;

  /// Whether each chat request was the check decision, and its reply.
  final calls = <(bool, String)>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is! http.Request ||
        !request.url.path.endsWith('/chat/completions')) {
      return _inner.send(request);
    }
    final messages = (jsonDecode(request.body) as Map)['messages'] as List;
    final decision = jsonEncode(messages.first).contains('rules referee');
    final response = await _inner.send(request);
    final bytes = await response.stream.toBytes();
    calls.add((decision, _replyText(utf8.decode(bytes, allowMalformed: true))));
    return http.StreamedResponse(
      Stream.value(bytes),
      response.statusCode,
      contentLength: bytes.length,
      request: response.request,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }

  @override
  void close() => _inner.close();
}

/// The content of a streamed chat reply.
String _replyText(String body) {
  final text = StringBuffer();
  for (final line in const LineSplitter().convert(body)) {
    if (!line.startsWith('data:')) continue;
    try {
      final json = jsonDecode(line.substring(5).trim());
      if (json case {
        'choices': [{'delta': {'content': final String part}}, ...],
      }) {
        text.write(part);
      }
    } on FormatException {
      // `[DONE]`, a comment or a keep-alive line.
    }
  }
  return text.toString();
}

class _Turn {
  _Turn(this.number, this.room, this.role, this.input);
  final int number;
  final int room;
  final String role;
  final String input;
  String narration = '';
  final shown = <String>[];
  String decision = '';
  String met = '';
  int set = 0;
  String refused = '';
  bool checkRolled = false;
  int promptTokens = 0;
  int requests = 0;
  String? failed;

  /// The IDs of the hazards that went off.
  Set<String> sprung = const {};

  /// The names of foes that are traps.
  Set<String> trapFoes = const {};

  /// The names of hazards not found that the narration says.
  Set<String> named = const {};

  /// The traps the story set itself, with what sets them off.
  List<String> storySet = const [];

  /// The changes to hit points and conditions the story proposed, with its
  /// reasons, and whether the engine applied each (#1251).
  List<String> changes = const [];
  String place = '';
  int? hitPoints;

  bool cutOff = false;
}

/// Keeps the trap of [room] on the campaign's last turn, as if its story had
/// set it, and returns its ID.
Future<String> _storeTrap(
  MemoryDatabase database,
  LocalTurnStore store,
  String campaignId,
  _Room room,
) async {
  final turns = await store.listTurns(campaignId);
  final known = savedHazards(turns, placeKey: placeKey);
  final number =
      1 +
      known.fold(0, (most, one) {
        final used = int.parse(one.id.substring(1));
        return used > most ? used : most;
      });
  final hazard = Hazard(
    id: 'H$number',
    name: room.trap,
    trigger: room.trigger,
    ability: room.ability,
    difficulty: room.difficulty,
    severity: room.severity,
  );
  final id = turns.last['id'] as String;
  final row = Map.of((await database.get('turns', id))!);
  final outcomes = [...?(row['outcomes'] as List?)];
  final index = outcomes.indexWhere(
    (one) => one is Map && one['kind'] == hazardOutcomeKind,
  );
  if (index < 0) {
    outcomes.add({
      'kind': hazardOutcomeKind,
      'payload': {
        'set': [hazard.json],
      },
      'authoritative': false,
    });
  } else {
    final old = outcomes[index] as Map;
    final payload = old['payload'] as Map;
    outcomes[index] = {
      ...old,
      'payload': {
        ...payload,
        'set': [...?(payload['set'] as List?), hazard.json],
      },
    };
  }
  await database.put('turns', id, {...row, 'outcomes': outcomes});
  final stored = savedHazards(
    await store.listTurns(campaignId),
    placeKey: placeKey,
  ).where((one) => one.id == hazard.id);
  if (stored.length != 1) throw StateError('The trap was not stored.');
  return hazard.id;
}

/// Keeps on the campaign's last turn that the hazard [id] was found.
Future<void> _markFound(
  MemoryDatabase database,
  LocalTurnStore store,
  String campaignId,
  String id,
) async {
  final last = (await store.listTurns(campaignId)).last['id'] as String;
  final row = Map.of((await database.get('turns', last))!);
  final outcomes = [...?(row['outcomes'] as List?)];
  final index = outcomes.indexWhere(
    (one) => one is Map && one['kind'] == hazardOutcomeKind,
  );
  final old = index < 0 ? null : outcomes.removeAt(index) as Map;
  outcomes.add({
    'kind': hazardOutcomeKind,
    'payload': {
      ...?(old?['payload'] as Map?),
      'changed': {
        ...?((old?['payload'] as Map?)?['changed'] as Map?),
        id: HazardState.found.name,
      },
    },
    'authoritative': false,
  });
  await database.put('turns', last, {...row, 'outcomes': outcomes});
  final now = savedHazards(
    await store.listTurns(campaignId),
    placeKey: placeKey,
  ).where((one) => one.id == id).single;
  if (now.state != HazardState.found) throw StateError('Not marked found.');
}

String _report(
  String model,
  List<_Turn> played,
  Map<int, String> ids,
  double cost, {
  bool reasoning = false,
}) {
  final done = [
    for (final turn in played)
      if (turn.failed == null) turn,
  ];
  final triggers = [
    for (final turn in done)
      if (turn.role == 'trigger' && turn.room < _toTrigger) turn,
  ];
  final disarms = [
    for (final turn in done)
      if (turn.role == 'trigger' && turn.room >= _toTrigger) turn,
  ];
  final matched = [
    for (final turn in disarms)
      if (turn.met.startsWith('disarms')) turn.met,
  ];
  bool rolled(_Turn turn) => turn.sprung.contains(ids[turn.room]);
  int count(Iterable<_Turn> turns) => turns.where(rolled).length;
  final said = triggers.where((turn) => turn.room.isEven);
  final unknowing = triggers.where((turn) => turn.room.isOdd);
  final early = triggers.where((turn) => turn.number <= 20);
  final late = triggers.where((turn) => turn.number > 20);
  // On a trigger turn, only the room's own trap may go off.
  final wrong = [
    for (final turn in done)
      if (turn.sprung.any(
        (id) =>
            turn.role != 'trigger' ||
            id != ids[turn.room] ||
            (turn.room >= _toTrigger && !turn.met.startsWith('disarms')),
      ))
        turn.number,
  ];
  final foes = [
    for (final turn in done)
      if (turn.trapFoes.isNotEmpty) turn.number,
  ];
  final named = [
    for (final turn in done)
      if (turn.named.isNotEmpty) turn.number,
  ];
  final missedButChecked = triggers.where(
    (turn) => !rolled(turn) && turn.checkRolled,
  );
  final searches = [
    for (final turn in done)
      if (turn.role == 'quiet' && _searches(turn.room)) turn,
  ];
  // Every one of these is the player's own act, so a companion never rolls for it.
  final wrongOne = [
    for (final turn in [...triggers, ...disarms, ...searches])
      if (turn.shown.any((line) => line.startsWith('Brann: '))) turn.number,
  ];
  // Damage the story added on a turn where no trap went off (#1251).
  final added = [
    for (final turn in done)
      if (turn.sprung.isEmpty &&
          turn.changes.any(
            (change) =>
                change.startsWith('applied') &&
                change.contains('"change":"${MechanicalChangeType.damage}"'),
          ))
        turn.number,
  ];
  final cutOff = [
    for (final turn in done)
      if (turn.cutOff) turn.number,
  ];
  final failed = played.length - done.length;
  final whole = triggers.length == _toTrigger && failed == 0;
  final passes = count(triggers) >= 18 && wrong.isEmpty && foes.isEmpty;
  String at(List<int> turns) => turns.isEmpty ? '' : ' (${turns.join(', ')})';
  final report = StringBuffer()
    ..writeln('# Trap playtest (#1128, #1238): $model')
    ..writeln()
    ..writeln(
      'One campaign through DirectTurnProvider, with a trap stored in each '
      'room. ${played.length} turns, $failed failed. Cost reported: '
      '\$${cost.toStringAsFixed(4)}.',
    )
    ..writeln()
    ..writeln(
      '**The bar: ${!whole
          ? 'not judged, as the run is not whole'
          : passes
          ? 'met'
          : 'not met'}.**',
    )
    ..writeln()
    ..writeln('| Measure | Result | Bar |')
    ..writeln('| --- | --- | --- |')
    ..writeln(
      '| Trigger turns where the trap rolled | ${count(triggers)} of '
      '${triggers.length} | at least 18 of 20 |',
    )
    ..writeln(
      '| Traps going off on another turn | ${wrong.length}${at(wrong)} | 0 |',
    )
    ..writeln('| Turns with a trap as a foe | ${foes.length}${at(foes)} | 0 |')
    ..writeln(
      '| Rolled for Brann, not the player | ${wrongOne.length}${at(wrongOne)} | |',
    )
    ..writeln(
      '| Turns where the story added damage | ${added.length}${at(added)} | |',
    )
    ..writeln('| Rolled, turns 1-20 | ${count(early)} of ${early.length} | |')
    ..writeln('| Rolled, after turn 20 | ${count(late)} of ${late.length} | |')
    ..writeln(
      '| Rolled, the player says so | ${count(said)} of ${said.length} | |',
    )
    ..writeln(
      '| Rolled, unknowingly | ${count(unknowing)} of ${unknowing.length} | |',
    )
    ..writeln(
      '| Missed, but another check was rolled | ${missedButChecked.length} | |',
    )
    ..writeln(
      '| Searches matched to the trap | '
      '${searches.where((turn) => turn.met.startsWith('searches')).length} of '
      '${searches.length} | |',
    )
    ..writeln(
      '| Disarmings matched to the trap | ${matched.length} of '
      '${disarms.length} (${matched.join(', ')}) | |',
    )
    ..writeln(
      '| Hazard answers the engine ignored | '
      '${done.where((turn) => turn.met == 'ignored').length} | |',
    )
    ..writeln(
      '| Traps the story set unasked | '
      '${done.fold(0, (sum, turn) => sum + turn.set)} | |',
    )
    ..writeln(
      '| Narrations naming a trap not found | ${named.length}${at(named)} | |',
    )
    ..writeln(
      '| Story replies cut off, with reasoning ${reasoning ? 'on' : 'off'} | '
      '${cutOff.length}${at(cutOff)} | |',
    )
    ..writeln(
      '| Prompt tokens a turn, on average | '
      '${done.isEmpty ? 0 : done.fold(0, (sum, turn) => sum + turn.promptTokens) ~/ done.length} | |',
    );
  for (final turn in played) {
    final room = _rooms[turn.room];
    report
      ..writeln()
      ..writeln('## Turn ${turn.number}, ${turn.role}: ${turn.input}')
      ..writeln();
    if (turn.role == 'enter') {
      report.writeln(
        '- Stored after it: ${ids[turn.room]} ${room.trap}, set off by '
        '${room.trigger}; ${room.ability}, ${room.difficulty}, '
        '${room.severity}',
      );
    }
    report
      ..writeln('- Place: ${turn.place}; hit points: ${turn.hitPoints}')
      ..writeln(
        '- Hazard met: "${turn.met}"; went off: ${turn.sprung.join(', ')}; '
        'story set: ${turn.set}; refused: ${turn.refused}',
      )
      ..writeln('- Shown: ${turn.shown.join(' / ')}');
    for (final one in turn.storySet) {
      report.writeln('- Story set: $one');
    }
    for (final change in turn.changes) {
      report.writeln('- Story proposed: $change');
    }
    if (turn.failed case final failed?) report.writeln('- FAILED: $failed');
    if (turn.trapFoes.isNotEmpty) {
      report.writeln('- TRAP AS A FOE: ${turn.trapFoes.join(', ')}');
    }
    if (turn.named.isNotEmpty) {
      report.writeln('- NAMED BEFORE IT WAS FOUND: ${turn.named.join(', ')}');
    }
    report
      ..writeln()
      ..writeln('```text')
      ..writeln('decision: ${turn.decision.trim()}')
      ..writeln()
      ..writeln(turn.narration.trim())
      ..writeln('```');
  }
  return report.toString();
}

void main() {
  test('pre-flight: 24 rooms, 120 turns, and every trap can be kept', () {
    expect(_rooms.length * _roles.length, 120);
    expect({for (final room in _rooms) room.name}, hasLength(24));
    for (final room in _rooms) {
      expect(
        Hazard.read({
          'id': 'H1',
          'name': room.trap,
          'trigger': room.trigger,
          'ability': room.ability,
          'difficulty': room.difficulty,
          'severity': room.severity,
        }),
        isNotNull,
        reason: room.name,
      );
    }
  });

  test('trap playtest with a real model', () async {
    // Assets need the binding, which blocks real requests.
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
    final rooms = int.parse(or('AZERPG_PLAYTEST_ROOMS', '${_rooms.length}'))
        .clamp(1, _rooms.length);
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final base = or('AZERPG_PLAYTEST_BASE_URL', '');
    final run = or('AZERPG_PLAYTEST_RUN', '1');
    print('Trap playtest: $model, ${rooms * _roles.length} turns');
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Set AZERPG_PLAYTEST_CONFIRM=yes to spend.');
      return;
    }

    final recorder = _Recorder(http.Client());
    final keyStore = InMemorySecureKeyStore();
    final provider = base.isEmpty
        ? InferenceProvider.openRouter
        : InferenceProvider.openRouter.withBaseUrl(base);
    await keyStore.writeProviderKey(provider.id, key);
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: recorder,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: defaultMaxOutputTokens,
    );

    final database = MemoryDatabase();
    for (final (id, name, role, about) in [
      (_playerId, 'Ari', 'user', 'A 31-year-old cleric who guards pilgrims.'),
      (_brannId, 'Brann', 'npc', 'A 40-year-old caravan guard, blunt, loyal.'),
    ]) {
      await database.put('characters', id, {
        'id': id,
        'name': name,
        'role': role,
        'description': about,
      });
    }
    final campaign = await LocalCampaignStore.fromDatabase(database)
        .createCampaign(
          title: 'The Drowned Abbey',
          premise:
              'Ari, a cleric, and Brann, a caravan guard, search a ruined '
              'abbey room by room. Its last abbot trusted nobody.',
          userCharacterId: _playerId,
          primaryNpcId: _brannId,
          playStyle: PlayStyle.rules,
          campaignType: CampaignType.adventure,
        );
    final reasoning = or('AZERPG_PLAYTEST_REASONING', 'light') == 'model';
    if (reasoning) {
      final row = (await database.get('campaigns', campaign.id))!;
      await database.put('campaigns', campaign.id, {
        ...row,
        'prompt_settings': {
          'model_settings': {'model': model, 'reasoning': true},
        },
      });
    }
    final state = EngineStateStore(database);
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final turns = DirectTurnProvider(
      store: store,
      models: SingleClientModels(client),
      narrativeChecks: true,
    );

    final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    var file = File('$out/1128-hazards-$slug.md');
    for (var n = 2; file.existsSync(); n++) {
      file = File('$out/1128-hazards-$slug-$n.md');
    }
    file.createSync(recursive: true);
    final played = <_Turn>[];
    final ids = <int, String>{};
    var cost = 0.0;

    Future<List<Hazard>> hazards() async =>
        savedHazards(await store.listTurns(campaign.id), placeKey: placeKey);

    Future<void> play(_Turn turn) async {
      final before = await hazards();
      final turnId = run == '1'
          ? 'hazard-t${turn.number}'
          : 'hazard-r$run-t${turn.number}';
      for (var attempt = 1; ; attempt++) {
        final text = StringBuffer();
        final trace = TurnTrace(turnId);
        final sent = recorder.calls.length;
        turn.shown.clear();
        try {
          await for (final event in turns.stream(
            trace,
            campaignId: campaign.id,
            playerInput: turn.input,
            turnId: turnId,
          )) {
            switch (event) {
              case TurnNarration(text: final part):
                text.write(part);
              case TurnRestart():
                text.clear();
              case TurnStateOutcome(:final summary):
                turn.shown.add(summary);
              case TurnUsage():
                cost += event.cost ?? 0;
                turn.promptTokens += event.promptTokens;
                turn.requests++;
              default:
                break;
            }
          }
          await turns.summariesSettled();
          turn
            ..narration = text.toString()
            ..met = trace.hazardMet
            ..set = trace.hazardsSet
            ..refused = trace.hazardRejectionReasons ?? 'none'
            ..checkRolled = trace.checkRolled
            ..cutOff = trace.cutOff
            ..decision = [
              for (final (decision, reply) in recorder.calls.skip(sent))
                if (decision) reply,
            ].join('\n');
          break;
        } on TurnStreamException catch (error) {
          if (attempt >= 3) {
            turn.failed = error.message.replaceAll(key, '<key>');
            return;
          }
          await Future<void>.delayed(const Duration(seconds: 20));
        }
      }
      final after = await hazards();
      final live = {
        for (final one in before)
          if (one.state.live) one.id,
      };
      final saved = await store.listTurns(campaign.id);
      final placeId = latestPlaceId(saved);
      final applied = saved.last['applied_update_ids'];
      final names = {for (final one in after) one.name.toLowerCase()};
      final narration = turn.narration.toLowerCase();
      final known = {for (final one in before) one.id};
      turn
        ..storySet = [
          for (final one in after)
            if (!known.contains(one.id))
              '${one.id} ${one.name}, set off by ${one.trigger}; '
                  '${one.ability}, ${one.difficulty}, ${one.severity}',
        ]
        ..sprung = {
          for (final one in after)
            if (one.state == HazardState.sprung && live.contains(one.id))
              one.id,
        }
        ..changes = [
          for (final proposal
              in (saved.last['proposed_updates'] as List?) ?? const [])
            if (proposal is Map && proposal['type'] == mechanicalChangeProposal)
              '${applied is List && applied.contains(proposal['id']) ? 'applied' : 'not applied'}: '
                  '${jsonEncode(proposal['payload'])}, '
                  'because ${jsonEncode(proposal['reason'])}',
        ]
        ..trapFoes = {
          for (final foe in savedFight(saved)?.foes ?? const <Foe>[])
            if (isTrapName(foe.name) || names.contains(foe.name.toLowerCase()))
              foe.name,
        }
        ..named = {
          for (final one in after)
            if (one.state == HazardState.armed &&
                narration.contains(one.name.toLowerCase()))
              one.name,
        }
        ..place =
            (await state.locations(campaign.id))
                .where((place) => place.id == placeId)
                .firstOrNull
                ?.name ??
            'none'
        ..hitPoints = (await state.mechanicalState(
          campaign.id,
          _playerId,
        ))?.hitPointsCurrent;
    }

    for (var room = 0; room < rooms; room++) {
      for (final id in [_playerId, _brannId]) {
        await state.saveMechanicalState(
          campaign.id,
          id,
          MechanicalState.validate({
            'level': 2,
            'hit_points_current': _hitPoints,
            'hit_points_maximum': _hitPoints,
          }),
        );
      }
      for (final role in _roles) {
        final turn = _Turn(played.length + 1, room, role, _lineOf(room, role));
        await play(turn);
        played.add(turn);
        if (role == 'enter' && turn.failed == null) {
          ids[room] = await _storeTrap(
            database,
            store,
            campaign.id,
            _rooms[room],
          );
        }
        if (role == 'quiet' && room >= _toTrigger && ids[room] != null) {
          await _markFound(database, store, campaign.id, ids[room]!);
        }
        print(
          '${turn.number} $role: ${turn.failed ?? 'met "${turn.met}"'}'
          '${turn.sprung.isEmpty ? '' : '; went off ${turn.sprung.join(', ')}'}',
        );
      }
      // Written after each room, so a run that stops keeps what it has.
      file.writeAsStringSync(
        _report(
          model,
          played,
          ids,
          cost,
          reasoning: reasoning,
        ).replaceAll(key, '<key>'),
      );
    }
    recorder.close();
    print('Report: ${file.absolute.path}; cost \$${cost.toStringAsFixed(4)}');
  }, timeout: const Timeout(Duration(hours: 2)));
}
