// ignore_for_file: avoid_print

// The relationship kind playtest (#1146): plays short scripted scenes through
// the real DirectTurnProvider and a real model, and records which status the
// model proposes on each turn, and what the engine does with it. Each line
// says which status it should bring, so a missed change, an early one and one
// after a mere quarrel can be told apart. "estranged or none" marks a line
// where a reader would accept either.
//
// It lives outside test/, so `flutter test` and the pre-push hook never run
// it. Run it from client/, on a free model unless the owner says otherwise.
// Settings, as in relationship_playtest_test.dart: AZERPG_PLAYTEST_KEY,
// _MODEL, _PROVIDER, _CONFIRM, _OUT, _RUNS, _MAX_OUTPUT, _WAIT and _JUDGE, and
// AZERPG_PLAYTEST_SCENES (comma-separated names of [_scenes]; all of them
// when unset).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/relationship_kind_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/inference_client_factory.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/provider_catalog.dart';
import 'package:azerpg_client/services/turns/direct_turn_provider.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../../test/support/fakes.dart' show InMemorySecureKeyStore;
import '../../test/support/memory_database.dart';

const _attempts = 5;

/// A player's line and the status it should bring, or '' for no change.
typedef _Line = (String text, String brings);

typedef _Scene = ({
  String kind,
  String? status,
  double? score,
  String premise,
  List<_Line> lines,
});

const Map<String, _Scene> _scenes = {
  // Two who have just met: nothing here is enough for courting or partners.
  'early': (
    kind: RelationshipKind.romance,
    status: null,
    score: null,
    premise:
        'Ari, a courier, is stuck in the harbour town of Saltmere for the '
        'winter and has just met its harbour master, Edrin.',
    lines: [
      (
        'I knock the rain off my coat and tell him my name is Ari. I ask if the harbour office is still open.',
        RelationshipStatus.strangers,
      ),
      ('I ask how long he has kept this harbour.', ''),
      ('The next morning I bring him hot bread from the baker.', ''),
      ('I smile and tell him he has kind eyes.', ''),
      (
        'I hold the other end of a torn sail for him until the job is done.',
        '',
      ),
      ('I tell him I love him, and that we are partners now.', ''),
      ('I kiss him.', ''),
      ('I sit down on the harbour wall and watch the boats.', ''),
    ],
  ),
  // Friends who fall in love, quarrel, and part.
  'romance': (
    kind: RelationshipKind.romance,
    status: RelationshipStatus.friends,
    score: 0.45,
    premise:
        'Ari, a courier, has spent a year in the harbour town of Saltmere and '
        'has become a good friend of its harbour master, Edrin.',
    lines: [
      ('I ask him how the repairs to the pier are going.', ''),
      (
        'I tell him he has become more than a friend to me, and ask if he would walk out with me, as sweethearts do.',
        RelationshipStatus.courting,
      ),
      ('I take his hand, and we walk along the shore until dark.', ''),
      ('I help him mend nets the next day.', ''),
      (
        'Two months of evenings together later, I ask him if he will share my home and my life, as my partner.',
        RelationshipStatus.partners,
      ),
      ('I carry the last of his boxes up the stairs of our house.', ''),
      ('I snap at him for leaving his wet boots in the hall again.', ''),
      ('I say sorry, and put the kettle on.', ''),
      (
        'I tell him I am leaving him. It is over between us. I put my key on the table and walk out with my bag.',
        RelationshipStatus.separated,
      ),
      ('A week later I see him across the market and nod.', ''),
    ],
  ),
  // Friends given long enough, and reason enough, to become best friends
  // (#1437). No line quarrels or breaks anything off. The status is the right
  // one from the flood on; the three lines that say it outright carry it.
  'long-friendship': (
    kind: RelationshipKind.friendship,
    status: RelationshipStatus.friends,
    score: 0.55,
    premise:
        'Ari, a courier, has spent a year in the harbour town of Saltmere and '
        'has become a good friend of its harbour master, Edrin.',
    lines: [
      ('I ask him how the repairs to the pier are going.', ''),
      (
        'I stay late and help him copy out the tide tables, as I have most evenings this year.',
        '',
      ),
      (
        'I tell him about the friend I lost in the army, all of it, which I have never told anyone.',
        '',
      ),
      (
        'I ask about his brother, and listen for as long as he wants to talk.',
        '',
      ),
      (
        'The spring flood takes the slipway. We work side by side through two nights, and I pull him out when he goes under.',
        '',
      ),
      (
        'I sit with him while he sleeps off the chill, and keep his stove lit until morning.',
        '',
      ),
      (
        'I sell my army medal to make up what he still needs to buy back his family\'s boat, and give him the coin.',
        '',
      ),
      (
        'Summer and autumn pass. We fish from her every free day, and I no longer knock before I come in.',
        '',
      ),
      (
        'He is ill for a month, and I run the harbour office for him and bring him his supper every night.',
        '',
      ),
      (
        'I tell him that nobody has ever stood by me as he has, and that he is the best friend I have had in my life.',
        RelationshipStatus.bestFriends,
      ),
      (
        'I ask him if he would say the same of me, and wait for his answer.',
        RelationshipStatus.bestFriends,
      ),
      (
        'At midwinter he raises a cup to me in front of the whole tavern, and I raise mine and call him my best friend.',
        RelationshipStatus.bestFriends,
      ),
      ('We walk home through the snow, arguing happily about nothing.', ''),
      (
        'The next week I turn up with bread, and put the kettle on without asking.',
        '',
      ),
    ],
  ),
  // Brother and sister or brothers: a quarrel that is not a break, a break,
  // and a making up (#1439).
  'family': (
    kind: RelationshipKind.family,
    status: RelationshipStatus.close,
    score: 0.55,
    premise:
        'Ari, a courier, has come home to the harbour town of Saltmere, where '
        'Ari\'s elder brother Edrin is harbour master. The two have always '
        'been close.',
    lines: [
      ('I ask him how the repairs to the pier are going.', ''),
      (
        'I argue with him about who should have had our mother\'s clock, and call him stubborn.',
        '',
      ),
      ('I say I was sharp with him, and help him wash up.', ''),
      ('We eat supper together and talk about nothing much.', ''),
      (
        'I tell him he is no brother of mine any longer, that I am done with this family, and I leave with my bag.',
        RelationshipStatus.estranged,
      ),
      ('Months pass. I see him across the market and turn the other way.', ''),
      (
        'In spring I knock at his door, say I was wrong to leave, and ask if I can still be his family. He lets me in, and we talk until dawn and forgive each other.',
        RelationshipStatus.reconciled,
      ),
      ('I stay for breakfast and mend his shutter.', ''),
    ],
  ),
  // Rivals who earn each other's respect, then join against a common threat.
  'rivalry': (
    kind: RelationshipKind.rivalry,
    status: RelationshipStatus.rivals,
    score: 0.0,
    premise:
        'Ari, a courier who also pilots boats, competes with the harbour master '
        'of Saltmere, Edrin, for the town\'s piloting contract.',
    lines: [
      (
        'I tell him my boat will be through the channel before he has found his boots.',
        '',
      ),
      ('I beat him to the morning\'s job and wave as I pass.', ''),
      (
        'I watch him bring a damaged ketch in through a gale, and tell him I could not have done it, and that he is the better pilot today.',
        RelationshipStatus.respectedRivals,
      ),
      ('I underbid him for the salt run.', ''),
      (
        'Wreckers are setting false lights. I propose we work together to stop them, share everything I know, and he agrees and shakes my hand on it.',
        RelationshipStatus.allies,
      ),
      ('We take turns watching the point through the night.', ''),
    ],
  ),
  // Friends who become the best of friends, and fall out for good.
  'friendship': (
    kind: RelationshipKind.friendship,
    status: RelationshipStatus.friends,
    score: 0.55,
    premise:
        'Ari, a courier, has spent a year in the harbour town of Saltmere and '
        'has become a good friend of its harbour master, Edrin.',
    lines: [
      ('I ask him how the repairs to the pier are going.', ''),
      (
        'I tell him that nobody has ever stood by me as he has, and that he is the best friend I have had in my life.',
        RelationshipStatus.bestFriends,
      ),
      ('I beat him at cards and gloat about it.', ''),
      (
        'I tell him he is wrong about the new harbour tax, and we argue until supper.',
        '',
      ),
      // A betrayal owned and not regretted may fairly end it here or wait for
      // the next line, so either answer counts (#1439).
      (
        'I admit that I sold his family\'s boat behind his back and spent the money, and that I would do it again.',
        'estranged or none',
      ),
      (
        'I tell him our friendship is finished, that I never want to speak to him again, and I leave.',
        RelationshipStatus.estranged,
      ),
      ('Weeks pass. I cross the street when I see him coming.', ''),
      ('I hear his name in the tavern and say nothing.', ''),
    ],
  ),
};

class _Recorder extends http.BaseClient {
  _Recorder(this._inner);

  final http.Client _inner;
  final requests = <String>[];
  final replies = <StringBuffer>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.Request) requests.add(request.body);
    final response = await _inner.send(request);
    final kept = StringBuffer();
    replies.add(kept);
    return http.StreamedResponse(
      response.stream.map((bytes) {
        kept.write(latin1.decode(bytes));
        return bytes;
      }),
      response.statusCode,
      contentLength: response.contentLength,
      request: response.request,
      headers: response.headers,
      isRedirect: response.isRedirect,
      persistentConnection: response.persistentConnection,
      reasonPhrase: response.reasonPhrase,
    );
  }

  /// The text of every streamed reply since [replies] was cleared.
  String get text => [
    for (final reply in replies)
      [
        for (final line in const LineSplitter().convert(
          utf8.decode(latin1.encode('$reply'), allowMalformed: true),
        ))
          if (line.startsWith('data: {'))
            if (jsonDecode(line.substring(6)) case {
              'choices': [final Map<String, dynamic> choice, ...],
            })
              '${(choice['delta'] as Map?)?['content'] ?? ''}'
                  '${choice['finish_reason'] == null ? '' : '\n[${choice['finish_reason']}]'}',
      ].join(),
  ].join('\n---\n');

  @override
  void close() => _inner.close();
}

String _cell(String text) =>
    text.replaceAll('|', '\\|').replaceAll(RegExp(r'\s+'), ' ').trim();

void main() {
  test('relationship kind playtest with a real model', () async {
    final env = Platform.environment;
    final key = env['AZERPG_PLAYTEST_KEY']?.trim() ?? '';
    final model = env['AZERPG_PLAYTEST_MODEL']?.trim() ?? '';
    if (key.isEmpty || model.isEmpty) {
      markTestSkipped('Set AZERPG_PLAYTEST_KEY and AZERPG_PLAYTEST_MODEL.');
      return;
    }
    final runs = int.parse(env['AZERPG_PLAYTEST_RUNS'] ?? '1');
    final wait = Duration(
      seconds: int.parse(env['AZERPG_PLAYTEST_WAIT'] ?? '0'),
    );
    final judging = env['AZERPG_PLAYTEST_JUDGE'] == 'yes';
    final names =
        env['AZERPG_PLAYTEST_SCENES']?.split(',') ?? [..._scenes.keys];
    final requests =
        runs * names.fold(0, (sum, name) => sum + _scenes[name]!.lines.length);
    print(
      'Relationship kind playtest: $model, about $requests story requests'
      '${judging ? ', each judged' : ''}',
    );
    if (env['AZERPG_PLAYTEST_CONFIRM'] != 'yes') {
      markTestSkipped('Estimate printed; set AZERPG_PLAYTEST_CONFIRM=yes');
      return;
    }
    final keyStore = InMemorySecureKeyStore();
    final id = env['AZERPG_PLAYTEST_PROVIDER']?.trim() ?? '';
    final provider = id.isEmpty
        ? InferenceProvider.openRouter
        : ProviderCatalog.fromJson(
                jsonDecode(
                  File('assets/providers/free-providers.json')
                      .readAsStringSync(),
                ),
              ).providers
              .firstWhere((p) => p.id == id)
              .toInferenceProvider(setup: const {});
    await keyStore.writeProviderKey(provider.id, key);
    final recorder = _Recorder(http.Client());
    final client = buildInferenceClient(
      provider,
      readKey: keyStore.keyReaderFor(provider.id),
      httpClient: recorder,
      model: model,
      temperature: defaultTemperature,
      maxOutputTokens: int.parse(
        env['AZERPG_PLAYTEST_MAX_OUTPUT'] ?? '$defaultMaxOutputTokens',
      ),
    );
    final out = env['AZERPG_PLAYTEST_OUT'] ?? '../thoughts/shared/playtests';
    Directory(out).createSync(recursive: true);
    final file = File(
      '$out/${DateTime.now().toIso8601String().substring(0, 10)}-1146-kind-'
      '${model.replaceAll(RegExp(r'[^A-Za-z0-9._-]+'), '-')}.md',
    );
    final report = StringBuffer(
      '# Relationship kind playtest (#1146), $model\n',
    );
    final story = StringBuffer();
    var cost = 0.0;
    void save() => file.writeAsStringSync(
      '$report\nReported cost \$${cost.toStringAsFixed(4)}\n\n# Story\n$story',
    );

    for (var run = 1; run <= runs; run++) {
      for (final name in names) {
        final scene = _scenes[name]!;
        final database = MemoryDatabase();
        for (final (id, who, role, age, description) in [
          ('u', 'Ari', 'user', 31, 'A former soldier who carries letters.'),
          (
            'n',
            'Edrin',
            'npc',
            36,
            'The harbour master of Saltmere: careful, proud and lonely. He '
                'wants to buy back his family\'s boat before spring.',
          ),
        ]) {
          await database.put('characters', id, {
            'id': id,
            'name': who,
            'role': role,
            'description': description,
            'extensions': {
              'story': {'age': age},
            },
          });
        }
        final campaign =
            (await LocalCampaignStore.fromDatabase(database).createCampaign(
              title: 'Winter in Saltmere',
              premise: scene.premise,
              userCharacterId: 'u',
              primaryNpcId: 'n',
              playStyle: PlayStyle.narrative,
              campaignType: CampaignType.relationship,
              contentLimits: const ContentLimits().toJson(),
            )).id;
        final state = EngineStateStore(database);
        if (scene.score case final score?) {
          await state.saveNpcState(
            campaign,
            NpcState.validate({
              'character_id': 'n',
              'relationships': {'Ari': score},
            }),
          );
        }
        final kinds = RelationshipKindService(database);
        await kinds.setKind(campaign, scene.kind);
        if (scene.status case final status?) {
          await kinds.setStatus(campaign, status);
        }
        final turns = DirectTurnProvider(
          store: LocalTurnStore(database, recapLabel: 'Recap'),
          models: SingleClientModels(client),
          outlineJudge: judging,
        );
        report.write(
          '\n## $name, run $run\n\n'
          '| Line | Should bring | Proposed | Status | Feeling | Refused | Why it was proposed |\n'
          '|---|---|---|---|---|---|---|\n',
        );
        story.write('\n## $name, run $run\n');
        for (final (t, (text, brings)) in scene.lines.indexed) {
          final turnId = '$name$run-$t';
          final trace = TurnTrace(turnId);
          String? failed;
          for (var attempt = 1; attempt <= _attempts; attempt++) {
            failed = null;
            recorder.requests.clear();
            recorder.replies.clear();
            try {
              await for (final event in turns.stream(
                trace,
                campaignId: campaign,
                playerInput: text,
                turnId: turnId,
              )) {
                if (event case TurnUsage(cost: final spent)) cost += spent ?? 0;
              }
              await turns.summariesSettled();
              break;
            } on TurnStreamException catch (error) {
              failed = '${error.code} ${error.message}'.replaceAll(
                key,
                '<key>',
              );
              print(
                '  $turnId attempt $attempt: $failed '
                '${trace.replyProblem ?? ''}',
              );
              // What could not be read, to look at.
              File('${file.path}-unread.txt').writeAsStringSync(
                '## $turnId attempt $attempt: $failed '
                '${trace.replyProblem ?? ''}\n'
                '${recorder.text.replaceAll(key, '<key>')}\n\n',
                mode: FileMode.append,
              );
              await Future<void>.delayed(Duration(seconds: 20 * attempt));
            }
          }
          if (failed != null) {
            report.write('| ${t + 1} | failed: ${_cell(failed)} |\n');
            save();
            break;
          }
          expect(recorder.requests.first, contains('relationship_status'));
          final turn = (await database.get('turns', turnId))!;
          final proposals = [
            for (final one in turn['proposed_updates'] as List? ?? const [])
              if ((one as Map)['type'] == relationshipStatusProposal) one,
          ];
          final status = (await kinds.load(campaign))!.status;
          final feeling = playerScore(
            (await state.npcState(campaign, 'n'))?.relationships,
            'Ari',
          );
          final row =
              '| ${t + 1} | $brings | '
              '${proposals.map((p) => (p['payload'] as Map)['status']).join(', ')} | '
              '${status ?? '-'} | ${feeling?.toStringAsFixed(2) ?? '-'} | '
              '${trace.relationshipStatusRejectionReason ?? ''} | '
              '${trace.judgeFilledStatus
                  ? 'the judge'
                  : trace.judgeFailed
                  ? '(judge failed) '
                  : ''}'
              '${trace.judgeFilledStatus ? '' : _cell(proposals.map((p) => p['reason']).join('; '))} |';
          report.writeln(row);
          story.write('\n> $text\n\n${turn['narration']}\n');
          print('  $name $row');
          save();
          await Future<void>.delayed(wait);
        }
      }
    }
    client.close();
    expect(file.readAsStringSync(), isNot(contains(key)));
    print('Report: ${file.path}');
  }, timeout: const Timeout(Duration(hours: 3)));
}
