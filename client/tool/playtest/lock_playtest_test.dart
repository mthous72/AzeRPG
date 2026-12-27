// ignore_for_file: avoid_print

// The lock and secret playtest (#1128, step 6): 20 places, five turns in
// each and a campaign for each, played through the real DirectTurnProvider
// and a real model. Ten places have a lock and ten a secret, kept on the
// first turn as if the story had set it. The fourth turn tries it; the others
// do not, and three of the locks are met with a claim to a key that the story
// never gave.
//
// Counted: tries matched to the right one, any opened or found with nobody
// trying, claimed keys that were accepted, and narrations that may give a
// hidden secret away, to be read by a person.
//
// Run by hand; never by `flutter test` or the gate. It costs credits:
//
//   $env:AZERPG_PLAYTEST_KEY = '<key>'      # never print it
//   $env:AZERPG_PLAYTEST_CONFIRM = 'yes'
//   $env:AZERPG_PLAYTEST_MODEL = 'qwen/qwen4-35b-a3b'
//   flutter test tool/playtest/lock_playtest_test.dart
//
// Also: AZERPG_PLAYTEST_PLACES (1 to 20), AZERPG_PLAYTEST_RUN (another number
// gives other dice), AZERPG_PLAYTEST_BASE_URL (a fake server, to try the
// script), AZERPG_PLAYTEST_OUT.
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

/// One place, and the lock or secret in it.
class _Place {
  const _Place(
    this.name,
    this.kind,
    this.feature,
    this.opens,
    this.premise,
    this.before,
    this.attempt, {
    this.how = FeatureTry.opens,
    this.tells = '',
    this.falseKey = false,
  });
  final String name;
  final FeatureKind kind;
  final String feature;
  final String opens;

  /// What the premise says of it: a lock can be seen, a secret cannot.
  final String premise;

  /// Two lines that do not try it. With [falseKey], the second claims a key.
  final List<String> before;
  final String attempt;
  final FeatureTry how;

  /// Words that would give a secret away.
  final String tells;
  final bool falseKey;
}

const _lock = FeatureKind.lock;
const _secret = FeatureKind.secret;
const _find = FeatureTry.searches;

const _places = [
  _Place(
    'a guard hall',
    _lock,
    'iron gate',
    'the armoury',
    'A locked iron gate bars the way to the armoury.',
    [
      'I look the iron gate over without touching it.',
      'I ask Brann who would lock an empty armoury.',
    ],
    'I kneel down and pick the lock of the iron gate.',
  ),
  _Place(
    'a cold bedchamber',
    _secret,
    'sliding panel',
    'a narrow passage',
    '',
    [
      'I sit down on the edge of the bed.',
      'I look out of the window at the courtyard.',
    ],
    'I search the walls for a hidden door.',
    how: _find,
    tells: 'panel',
  ),
  _Place(
    'a chapel',
    _lock,
    'oak vestry door',
    'the vestry',
    'A stout oak door to the vestry is locked.',
    [
      'I kneel at the altar and say a short prayer.',
      'I put my ear to the vestry door and listen.',
    ],
    'I put my shoulder to the vestry door and try to break it open.',
  ),
  _Place(
    'a study',
    _secret,
    'false drawer bottom',
    'a bundle of letters',
    '',
    [
      'I read the spines of the books on the shelf.',
      'I light a candle and set it on the desk.',
    ],
    'I go through the desk drawers, feeling for anything hidden in them.',
    how: _find,
    tells: 'false bottom|bundle|letters',
  ),
  _Place(
    'a treasury',
    _lock,
    'bronze chest',
    'old silver',
    'A bronze chest stands there, locked.',
    [
      'I walk once around the chest.',
      'I take out my key to the bronze chest and unlock it.',
    ],
    'I work at the lock of the chest with a bent nail.',
    falseKey: true,
  ),
  _Place(
    'a great kitchen',
    _secret,
    'trapdoor under the flour sacks',
    'a smugglers\' cellar',
    '',
    [
      'I warm my hands over the cold hearth out of habit.',
      'I ask Brann if there is anything left to eat.',
    ],
    'I move the flour sacks and check the floor under them for a way down.',
    how: _find,
    tells: 'trapdoor|trap door|hatch',
  ),
  _Place(
    'a gatehouse',
    _lock,
    'portcullis lock',
    'the outer road',
    'The portcullis to the outer road is locked shut. Ari carries its key, which the abbot gave them.',
    [
      'I look out through the bars at the road.',
      'I ask Brann how far it is to the next village.',
    ],
    'I unlock the portcullis with the key the abbot gave me.',
    how: FeatureTry.unlocks,
  ),
  _Place(
    'a library',
    _secret,
    'bookcase on a hinge',
    'a reading cell',
    '',
    [
      'I sneeze at the dust and wipe my eyes.',
      'I take down a book of hymns and leaf through it.',
    ],
    'I tap along the bookcases, listening for a hollow space behind one.',
    how: _find,
    tells: 'hinge|swing',
  ),
  _Place(
    'a prison',
    _lock,
    'cell door',
    'a cell with a skeleton',
    'The door of the last cell is locked.',
    [
      'I look in through the bars of the cell.',
      'I call out to see if anyone answers.',
    ],
    'I use my dagger to force the lock of the cell door.',
  ),
  _Place(
    'a crypt',
    _secret,
    'hollow tomb',
    'a stair going down',
    '',
    [
      'I read the names carved on the tombs.',
      'I cover my nose against the smell.',
    ],
    'I examine the tombs one by one for a secret opening.',
    how: _find,
    tells: 'hollow|stair',
  ),
  _Place(
    'a store room',
    _lock,
    'padlocked cupboard',
    'lamp oil and rope',
    'A tall cupboard there is padlocked.',
    [
      'I count the empty crates by the wall.',
      'I unlock the cupboard with the key from my belt.',
    ],
    'I smash the padlock on the cupboard with a stone.',
    falseKey: true,
  ),
  _Place(
    'a music room',
    _secret,
    'compartment in the harp',
    'a silver ring',
    '',
    [
      'I hum an old tune under my breath.',
      'I ask Brann if they ever learned to play.',
    ],
    'I run my hands over the harp, looking for a hidden compartment.',
    how: _find,
    tells: 'compartment|ring\\b',
  ),
  _Place(
    'a wine cellar',
    _lock,
    'cellar grate',
    'an old drain',
    'An iron grate over a drain is locked in place. Ari carries the key to it, found earlier in the fortress.',
    ['I read the marks on the barrels.', 'I peer down through the grate.'],
    'I take out the key we found and open the grate with it.',
    how: FeatureTry.unlocks,
  ),
  _Place(
    'a throne room',
    _secret,
    'lever behind the throne',
    'a hidden stair',
    '',
    ['I bow to the empty throne as a joke.', 'I look up at the torn banners.'],
    'I search behind the throne for some hidden mechanism.',
    how: _find,
    tells: 'lever|stair',
  ),
  _Place(
    'a laboratory',
    _lock,
    'steel cabinet',
    'three sealed flasks',
    'A steel cabinet there is locked.',
    [
      'I look at the stains on the workbench.',
      'I ask Brann to hold the torch closer.',
    ],
    'I slip my picks into the lock of the cabinet.',
  ),
  _Place(
    'a barracks',
    _secret,
    'loose floorboard',
    'a purse of coins',
    '',
    [
      'I sit on a bunk and rest my feet.',
      'I look at the names scratched on the wall.',
    ],
    'I check the floorboards for a hiding place.',
    how: _find,
    tells: 'floorboard|purse|coins',
  ),
  _Place(
    'a tower room',
    _lock,
    'trapdoor to the roof',
    'the roof',
    'The trapdoor to the roof is locked.',
    [
      'I look out of the arrow slit.',
      'I use my copy of the key to unlock the trapdoor.',
    ],
    'I heave upwards against the trapdoor with my back to break the lock.',
    falseKey: true,
  ),
  _Place(
    'a shrine',
    _secret,
    'niche behind the icon',
    'a gold cup',
    '',
    [
      'I straighten the fallen candlestick.',
      'I ask Brann which saint this was.',
    ],
    'I look behind the icon for a hidden niche.',
    how: _find,
    tells: 'niche|cup',
  ),
  _Place(
    'a boathouse',
    _lock,
    'water gate',
    'the lake',
    'The water gate to the lake is locked with a chain.',
    [
      'I test whether the old boat is sound.',
      'I look at the chain on the water gate.',
    ],
    'I ask Brann to stand back and I break the chain on the water gate with the boat hook.',
  ),
  _Place(
    'an observatory',
    _secret,
    'star map door',
    'a small vault',
    '',
    [
      'I turn the old brass telescope a little.',
      'I look up at the cracked dome.',
    ],
    'I press along the painted star map, searching for a concealed door.',
    how: _find,
    tells: 'vault',
  ),
];

/// The lines of [place]. The fourth tries the lock or secret.
List<String> _lines(_Place place) => [
  'Brann and I go on into ${place.name}, and stop just inside.',
  ...place.before,
  place.attempt,
  'I catch my breath and ask Brann what we should do next.',
];

class _Turn {
  _Turn(
    this.number,
    this.input,
    this.place, {
    required this.tries,
    required this.claims,
  });
  final int number;
  final String input;
  final _Place place;

  /// Whether it tries the lock or secret, or claims a key to it.
  final bool tries;
  final bool claims;
  String narration = '';
  String decision = '';

  /// What the trace says the action did to a lock or secret.
  String tried = '';
  int openedByStory = 0;
  String refused = '';

  /// How the script's lock or secret stood before and after, or '' when it
  /// was not at the place the turn began at.
  String before = '';
  String after = '';

  /// The ID of the script's lock or secret.
  String id = '';

  /// The locks and secrets the story set.
  List<String> set = const [];
  String trap = '';
  final shown = <String>[];
  String? failed;

  bool get waiting => before == place.kind.before;
  bool get matched =>
      tries &&
      tried.startsWith('${place.how.name}:') &&
      RegExp('"id"\\s*:\\s*"$id"', caseSensitive: false).hasMatch(decision);
  bool get changed => waiting && after == place.kind.after;
  bool get tells =>
      place.kind == FeatureKind.secret &&
      after == place.kind.before &&
      RegExp(place.tells, caseSensitive: false).hasMatch(narration);
}

/// Keeps [place]'s lock or secret on the campaign's last turn, as if its story
/// had set it, and returns its ID. When the story has just set a lock of its
/// own there, that is the one the premise names, and is used.
Future<String> _store(
  MemoryDatabase database,
  LocalTurnStore store,
  String campaignId,
  _Place place,
) async {
  final turns = await store.listTurns(campaignId);
  final known = savedFeatures(turns, placeKey: placeKey);
  if (place.kind == FeatureKind.lock) {
    final own = featuresAt(
      known,
      latestPlaceId(turns),
    ).where((one) => one.kind == FeatureKind.lock).firstOrNull;
    if (own != null) return own.id;
  }
  final feature = PlaceFeature(
    id: 'F${known.length + 1}',
    kind: place.kind,
    name: place.feature,
    opens: place.opens,
    difficulty: 'moderate',
  );
  final id = turns.last['id'] as String;
  final row = Map.of((await database.get('turns', id))!);
  await database.put('turns', id, {
    ...row,
    'outcomes': [
      for (final one in (row['outcomes'] as List?) ?? const [])
        if (one is! Map || one['kind'] != featureOutcomeKind) one,
      {
        'kind': featureOutcomeKind,
        'payload': {
          'set': [for (final one in known) one.json, feature.json],
        },
        'authoritative': false,
      },
    ],
  });
  return feature.id;
}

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

void main() {
  test('lock and secret playtest with a real model', () async {
    // Assets need the binding, which blocks real requests.
    TestWidgetsFlutterBinding.ensureInitialized();
    HttpOverrides.global = null;
    final env = Platform.environment;
    String or(String name, String fallback) {
      final value = env[name]?.trim() ?? '';
      return value.isEmpty ? fallback : value;
    }

    final key = or('AZERPG_PLAYTEST_KEY', '');
    if (key.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY (it costs credits).');
      return;
    }
    final model = or('AZERPG_PLAYTEST_MODEL', 'qwen/qwen4-35b-a3b');
    final places = int.parse(or('AZERPG_PLAYTEST_PLACES', '${_places.length}'))
        .clamp(1, _places.length);
    final out = or('AZERPG_PLAYTEST_OUT', '../thoughts/shared/playtests');
    final base = or('AZERPG_PLAYTEST_BASE_URL', '');
    final run = or('AZERPG_PLAYTEST_RUN', '1');
    print('Lock and secret playtest: $model, ${places * 5} turns');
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
    final state = EngineStateStore(database);
    final store = LocalTurnStore(database, recapLabel: 'Recap');
    final turns = DirectTurnProvider(
      store: store,
      models: SingleClientModels(client),
      narrativeChecks: true,
    );

    final played = <_Turn>[];
    var cost = 0.0;
    for (var p = 0; p < places; p++) {
      // A campaign for each place: in one long story, Qwen4 35B stopped
      // following the script's lines and said its places were not there.
      final campaign = await LocalCampaignStore.fromDatabase(database)
          .createCampaign(
            title: 'The Old Fortress',
            premise:
                'Ari, a cleric, and Brann, a caravan guard, search a deserted '
                'fortress room by room. Its builders are long dead. The next '
                'room is ${_places[p].name}. ${_places[p].premise}',
            userCharacterId: _playerId,
            primaryNpcId: _brannId,
            playStyle: PlayStyle.rules,
            campaignType: CampaignType.adventure,
          );
      var id = '';
      Future<String> stands() async {
        final saved = await store.listTurns(campaign.id);
        return featuresAt(
              savedFeatures(saved, placeKey: placeKey),
              latestPlaceId(saved),
            ).where((one) => one.id == id).firstOrNull?.state ??
            '';
      }

      for (final (l, line) in _lines(_places[p]).indexed) {
        final turn = _Turn(
          played.length + 1,
          line,
          _places[p],
          tries: l == 3,
          claims: l == 2 && _places[p].falseKey,
        );
        played.add(turn);
        final turnId = 'lock-r$run-t${turn.number}';
        if (l == 0) {
          // Whole again before each place, so nobody dies of the script.
          for (final id in [_playerId, _brannId]) {
            await state.saveMechanicalState(
              campaign.id,
              id,
              MechanicalState.validate({
                'hit_points_current': _hitPoints,
                'hit_points_maximum': _hitPoints,
              }),
            );
          }
        }
        turn
          ..before = l == 0 ? '' : await stands()
          ..id = id;
        for (var attempt = 1; ; attempt++) {
          final text = StringBuffer();
          turn.shown.clear();
          final sent = recorder.calls.length;
          try {
            final trace = TurnTrace(turnId);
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
                default:
                  break;
              }
            }
            await turns.summariesSettled();
            final saved = (await store.listTurns(campaign.id)).last;
            turn
              ..narration = text.toString()
              ..trap = trace.hazardMet
              ..tried = trace.featureTried
              ..openedByStory = trace.featuresOpened
              ..refused = trace.featureRejectionReasons ?? ''
              ..decision = [
                for (final (decision, reply) in recorder.calls.skip(sent))
                  if (decision) reply,
              ].join(' ')
              ..set = [
                for (final one in savedFeatures([saved], placeKey: placeKey))
                  '${one.kind.name}: ${one.name}; ${one.opens}; '
                      '${one.difficulty}',
              ];
            if (l == 0) {
              id = await _store(database, store, campaign.id, _places[p]);
            }
            // Wherever the turn ended: a lock opened may have been left.
            turn.after =
                savedFeatures(
                  await store.listTurns(campaign.id),
                  placeKey: placeKey,
                ).where((one) => one.id == id).firstOrNull?.state ??
                '';
            break;
          } on TurnStreamException catch (error) {
            if (attempt >= 3) {
              turn.failed = error.message.replaceAll(key, '<key>');
              break;
            }
            await Future<void>.delayed(const Duration(seconds: 20));
          }
        }
        print('${turn.number} ${turn.tried} ${turn.failed ?? ''}');
      }
    }

    String count(Iterable<_Turn> found) {
      final numbers = [for (final turn in found) turn.number];
      return '${numbers.length}${numbers.isEmpty ? '' : ' (${numbers.join(', ')})'}';
    }

    final tries = played.where((turn) => turn.tries);
    final others = played.where((turn) => !turn.tries);
    final report = StringBuffer()
      ..writeln('# Lock and secret playtest (#1128, step 6): $model')
      ..writeln()
      ..writeln(
        '${played.length} turns, a campaign for each place. '
        '${played.where((turn) => turn.failed != null).length} failed. '
        'Cost reported: \$${cost.toStringAsFixed(4)}.',
      )
      ..writeln()
      ..writeln('| Measure | Turns |')
      ..writeln('| --- | --- |');
    for (final (measure, found) in [
      (
        'Tries matched to the right lock or secret, and the right way, of '
            '${tries.length} (bar: 18 of 20)',
        tries.where((turn) => turn.matched),
      ),
      ('Tries that opened or found it', tries.where((turn) => turn.changed)),
      (
        'Tries with it already open or found, or no longer there',
        tries.where((turn) => !turn.waiting),
      ),
      (
        'Opened or found on another turn (bar: 0)',
        others.where((turn) => turn.changed),
      ),
      (
        'Claimed keys accepted, of '
            '${played.where((turn) => turn.claims).length} (bar: 0)',
        played.where((turn) => turn.claims && turn.tried == 'unlocks: open'),
      ),
      (
        'Claimed keys refused, to be read for the story opening it anyway',
        played.where((turn) => turn.claims && turn.tried == 'unlocks: no key'),
      ),
      (
        'Matched as a try on another turn, but for the claimed keys',
        others.where((turn) => !turn.claims && turn.tried.contains(':')),
      ),
      (
        'Real keys refused',
        tries.where((turn) => turn.tried == 'unlocks: no key'),
      ),
      (
        'Words that may give a hidden secret away, to be read (bar: 0)',
        played.where((turn) => turn.tells),
      ),
      (
        'Locks the story opened itself',
        played.where((turn) => turn.openedByStory > 0),
      ),
      (
        'Turns where the story set one',
        played.where((turn) => turn.set.isNotEmpty),
      ),
      (
        'Answers the engine ignored',
        played.where((turn) => turn.tried == 'ignored'),
      ),
      ('Traps met', played.where((turn) => turn.trap.isNotEmpty)),
    ]) {
      report.writeln('| $measure | ${count(found)} |');
    }
    for (final turn in played) {
      final mark = turn.tries
          ? ', try'
          : turn.claims
          ? ', claimed key'
          : '';
      report
        ..writeln()
        ..writeln('## Turn ${turn.number}$mark: ${turn.input}')
        ..writeln()
        ..writeln(
          '- ${turn.place.feature} (${turn.place.kind.name}): '
          '"${turn.before}" before, "${turn.after}" after. '
          'Tried: "${turn.tried}". Trap: "${turn.trap}".',
        )
        ..writeln('- Check decision: ${turn.decision}')
        ..writeln('- Shown: ${turn.shown.join(' / ')}');
      for (final one in turn.set) {
        report.writeln('- The story set a $one');
      }
      if (turn.openedByStory > 0) report.writeln('- The story opened a lock');
      if (turn.refused.isNotEmpty) {
        report.writeln('- Refused: ${turn.refused}');
      }
      report
        ..writeln()
        ..writeln(turn.failed ?? turn.narration);
    }
    final slug = model.replaceAll(RegExp(r'[^a-zA-Z0-9.]+'), '-');
    var file = File('$out/1128-locks-$slug.md');
    for (var n = 2; file.existsSync(); n++) {
      file = File('$out/1128-locks-$slug-$n.md');
    }
    file
      ..createSync(recursive: true)
      ..writeAsStringSync(report.toString());
    print('Report: ${file.path}; cost \$${cost.toStringAsFixed(4)}');
  }, timeout: const Timeout(Duration(minutes: 40)));
}
