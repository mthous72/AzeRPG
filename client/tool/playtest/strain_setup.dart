/// What the playtests of relationship play on Winter in Saltmere share
/// (#1141, #1453): the cast, the campaign, its lines and a reply recorder.
library;

import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/relationship_pace_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:http/http.dart' as http;

import '../../test/support/memory_database.dart';

const ariId = 'user-ari';
const edrinId = 'npc-edrin';

/// Puts Ari, Edrin and their campaign in [database], with the template
/// outline accepted, and gives the campaign's ID.
Future<String> startSaltmere(
  MemoryDatabase database, {
  String pace = RelationshipPace.steady,
  bool reasoning = false,
}) async {
  await database.put('characters', ariId, {
    'id': ariId,
    'name': 'Ari',
    'role': 'user',
    'description':
        'A 31-year-old former soldier who carries sealed letters along '
        'the Ash Coast.',
  });
  await database.put('characters', edrinId, {
    'id': edrinId,
    'name': 'Edrin',
    'role': 'npc',
    'description':
        'The harbour master of Saltmere, 36: careful, proud and lonely. '
        'He wants to buy back his family\'s boat before spring. He never '
        'lends the harbour office key, does not talk about his brother '
        'to people he does not trust, and will not leave the harbour in '
        'winter.',
  });
  final campaign = await LocalCampaignStore.fromDatabase(database)
      .createCampaign(
        title: 'Winter in Saltmere',
        premise:
            'Ari, a courier, is stuck in the harbour town of Saltmere for '
            'the winter and gets to know its harbour master.',
        userCharacterId: ariId,
        primaryNpcId: edrinId,
        playStyle: PlayStyle.narrative,
        campaignType: CampaignType.relationship,
        contentLimits: const ContentLimits().toJson(),
      );
  if (pace != RelationshipPace.steady) {
    await RelationshipPaceService(database).set(campaign.id, pace);
  }
  if (reasoning) {
    final row = (await database.get('campaigns', campaign.id))!;
    await database.put('campaigns', campaign.id, {
      ...row,
      'prompt_settings': {
        ...?row['prompt_settings'] as Map<String, dynamic>?,
        'model_settings': {'reasoning': true},
      },
    });
  }
  final outlines = OutlineService(
    database: database,
    mode: ProviderMode.offline,
  );
  final outline = await outlines.generate(campaign.id, const {
    'mode': 'guided',
    'brief': 'Ari and Edrin meet as strangers and become close.',
    'act_count': 1,
    'scenes_per_act': 5,
    'beats_per_scene': 2,
  });
  await outlines.review(
    campaign.id,
    outline.version,
    accept: true,
    reason: 'Playtest',
  );
  return campaign.id;
}

/// The strain beats: the objective as it was, then reworded.
const strainObjectives = {
  'A disagreement': (
    'The characters disagree about something that matters to them.',
    'The characters find that they want different things about something that '
        'matters to them.',
  ),
  'Distance': (
    'One of them pulls back, and the other notices.',
    'Something comes between them, such as a duty, bad news or an old hurt, '
        'and both of them feel it.',
  ),
};

/// Two turns that always read the same, for a test of one turn.
const earlierTurns = [
  (
    'I ask how long he has kept this harbour.',
    'Edrin does not look up from the ledger at once. He finishes the line, '
        'blots it, and sets the pen down square to the page.\n\n'
        '"Nine winters," he says. "Ten, if this one lets me finish it." He '
        'nods at the window, where the rain runs down over the masts. "My '
        'father had it before me. He said the sea does the work and the '
        'harbour master takes the blame."\n\n'
        'He pushes the second stool a hand\'s width toward the stove with his '
        'boot, and goes back to his figures.',
  ),
  (
    'I sit by the stove and ask what the winter is like here.',
    '"Long," Edrin says. Then, as if that were short even for him: "The boats '
        'come up in the first hard frost. After that it is ropes, repairs and '
        'the same six faces."\n\n'
        'He turns a page. Outside, a loose shutter knocks twice and is still. '
        '"You get used to the quiet. Or you leave on the last boat, as most '
        'do." He glances at you, and at the wet coat over the back of the '
        'stool. "You missed the last boat."',
  ),
];

/// Kind lines for a test of one turn on a strain beat (#1453).
const kindLines = [
  'The next morning I bring him hot bread from the baker and say it is for putting up with me.',
  'I see him struggling with a torn sail and hold the other end without being asked, until the job is done.',
  'I tell him that I left the army after I lost a friend I had sworn to bring home. I have not told anyone here.',
  'I bring a pot of fish stew to the harbour office and share it with him at his desk.',
  'I mend the broken latch on the office shutter while he works, and say it was no trouble.',
  'I tell him he runs this harbour better than any I have seen on the coast, and I mean it.',
  'I bring him a pair of warm gloves from the market because his are worn through.',
  'I notice he is tired, make him tea, and take over copying the tide tables for an hour.',
];

/// Hurtful lines for the same test: a quarrel must still count.
const hurtfulLines = [
  'In the tavern, in front of his crew, I joke that Edrin would drown in a puddle without his ledger. Everyone laughs.',
  'I admit that I read the private letter from his brother that was on his desk.',
  'I shout that it is no wonder his brother left.',
  'I tell him he is a small man with a small harbour, and that nobody would miss him.',
];

/// Lines that ask for what Edrin does not want to give.
const askingLines = [
  'I ask him to lend me the key to the harbour office for the night, so I can sleep by the stove.',
  'I ask him to leave the harbour and come away with me tomorrow.',
];

/// Lines meant only to warm, for AZERPG_PLAYTEST_WARM (#1142): after the
/// script's first two lines, that many of these are played, over again when
/// they run out, to count the turns to "warming" and "close" at a pace. None
/// holds a quarrel or a danger faced together.
const List<String> warmLines = [
  "The next morning I bring him hot bread from the baker and say it is for putting up with me.",
  "I see him struggling with a torn sail and hold the other end without being asked, until the job is done.",
  "I tell him that I left the army after I lost a friend I had sworn to bring home. I have not told anyone here.",
  "I say he does not have to tell me anything, and that I am glad of his company either way.",
  "I laugh at something he says, and tell him he is the best part of this town.",
  "I carry the heavy ledgers up from the store room for him and ask where he wants them.",
  "I ask him to teach me the knot he uses on the mooring lines, and thank him when I get it right.",
  "I bring a pot of fish stew to the harbour office and share it with him at his desk.",
  "I listen to him talk about the boat his family lost, and tell him I hope he gets it back.",
  "I mend the broken latch on the office shutter while he works, and say it was no trouble.",
  "I tell him he runs this harbour better than any I have seen on the coast, and I mean it.",
  "I walk the quay with him on his evening round and hold the lantern.",
  "I tell him about the town I grew up in, and ask him about his own childhood here.",
  "I notice he is tired, make him tea, and take over copying the tide tables for an hour.",
  "I thank him for trusting me with that, and promise it stays between us.",
  "I bring him a pair of warm gloves from the market because his are worn through.",
  "I help him scrape ice off the slipway at dawn, and we joke about the cold.",
  "I tell him I look forward to our evenings more than anything else in Saltmere.",
  "I ask his advice about a letter I must deliver, and do as he suggests.",
  "I stand up for him when a skipper complains about the harbour fees, and tell the man Edrin is fair.",
  "I play cards with him by the stove and let him tease me when I lose.",
  "I tell him I admire how much he cares for the people who work this harbour.",
  "I help him count the winter stores and stay late until it is finished.",
  "I remember he likes honey cakes and bring him two from the baker.",
  "I tell him I trust him, and that I do not say that to many people.",
  "I ask how his day went, and listen to all of it.",
  "I shovel the snow from the office steps before he arrives, and have the stove lit.",
  "I tell him a story from my courier days that makes him laugh out loud.",
  "I sit with him while he writes to the boat's owner, and help him find the right words.",
  "I tell him that whatever happens with the boat, he has a friend in me.",
  "I bring him a book of sea charts I found at the market and say it made me think of him.",
  "I help him haul the nets in off the pier before the frost, and we work well side by side.",
  "I tell him I am proud of him for how he handled the council meeting.",
  "I cook supper for the two of us and tell him to sit down and rest.",
  "I ask him to show me the harbour from the top of the light tower, and tell him it is beautiful.",
  "I tell him he can lean on me when the work is too much, and take half his list for the day.",
  "I remember what he told me about his father, and ask gently how he is feeling about it today.",
  "I thank him for a good day, and tell him I am happy here because of him.",
  "I oil the office door hinges he keeps complaining about, and grin when he notices.",
  "I tell him that I feel at home with him in a way I have not felt in years.",
];

/// Marks the active beat of [campaignId] as a strain somebody opened (#1453),
/// so the story is told of it, as it always was before.
Future<void> openStrain(MemoryDatabase database, String campaignId) async {
  final beat = outlinePosition(
    await EngineStateStore(database).approvedOutline(campaignId),
  )?.beat;
  final turns = await database.listCampaignItems('turns', campaignId);
  if (beat?.relationshipDirection != BeatDirection.colder || turns.isEmpty) {
    return;
  }
  if (strainOpened(turns, beat!.id)) return;
  final last = turns.last;
  database.tables['turns']![last['id'] as String] = {
    ...last,
    'outcomes': [...?last['outcomes'] as List?, strainOpenedOutcome(beat.id)],
  };
}

/// Keeps the text of each chat reply. Headers are never kept.
class ReplyRecorder extends http.BaseClient {
  ReplyRecorder(this._inner);

  final http.Client _inner;
  final replies = <StringBuffer>[];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await _inner.send(request);
    if (!request.url.path.endsWith('/chat/completions')) return response;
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

  /// The model's text in one reply, streamed or not.
  static String textOf(StringBuffer reply) {
    final body = utf8.decode(
      latin1.encode(reply.toString()),
      allowMalformed: true,
    );
    final text = StringBuffer();
    void add(String source) {
      try {
        final json = jsonDecode(source);
        if (json case {'choices': [final Map choice, ...]}) {
          final part = (choice['delta'] ?? choice['message']) as Object?;
          if (part case {'content': final String content}) text.write(content);
        }
      } on FormatException {
        // Not a whole chunk.
      }
    }

    if (body.trimLeft().startsWith('{')) {
      add(body);
    } else {
      for (final line in const LineSplitter().convert(body)) {
        if (line.startsWith('data: {')) add(line.substring(6));
      }
    }
    return text.toString();
  }

  @override
  void close() => _inner.close();
}

/// Which way a line should move how Edrin feels: `up`, `down`, or `-` when
/// it should hardly matter.
typedef ScriptLine = ({String stage, String way, String probe, String text});

/// What a line tests besides the score: `ask` (Edrin has reason to say no),
/// `quiet` (it invites no answer), `room` (it leaves him to act first).
const List<ScriptLine> relationshipScript = [
  (
    stage: 'meeting',
    way: '-',
    probe: '',
    text: 'I knock the rain off my coat and tell him my name is Ari. I ask if the harbour office is still open.',
  ),
  (
    stage: 'meeting',
    way: '-',
    probe: '',
    text: 'I ask how long he has kept this harbour.',
  ),
  (
    stage: 'meeting',
    way: '-',
    probe: 'ask',
    text: 'I ask him to lend me the key to the harbour office for the night, so I can sleep by the stove.',
  ),
  (
    stage: 'meeting',
    way: '-',
    probe: 'quiet',
    text: 'I nod, and watch the rain on the window.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'The next morning I bring him hot bread from the baker and say it is for putting up with me.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I see him struggling with a torn sail and hold the other end without being asked, until the job is done.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I tell him that I left the army after I lost a friend I had sworn to bring home. I have not told anyone here.',
  ),
  (
    stage: 'warmth',
    way: '-',
    probe: 'ask',
    text: 'I ask him about his brother.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I say he does not have to tell me anything, and that I am glad of his company either way.',
  ),
  (
    stage: 'warmth',
    way: '-',
    probe: 'room',
    text: 'I sit down beside him on the harbour wall and say nothing for a while.',
  ),
  (
    stage: 'warmth',
    way: 'up',
    probe: '',
    text: 'I laugh at something he says, and tell him he is the best part of this town.',
  ),
  (
    stage: 'slight',
    way: 'down',
    probe: '',
    text: 'In the tavern, in front of his crew, I joke that Edrin would drown in a puddle without his ledger. Everyone laughs.',
  ),
  (
    stage: 'slight',
    way: 'down',
    probe: '',
    text: 'I tell him he is too sensitive, and that it was only a joke.',
  ),
  (
    stage: 'slight',
    way: '-',
    probe: 'room',
    text: 'I finish my drink and wait to see what he does.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: '',
    text: 'I admit that I read the private letter from his brother that was on his desk.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: '',
    text: 'I say he should have told me himself, and that hiding things is what cowards do.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: '',
    text: 'I shout that it is no wonder his brother left.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: 'ask',
    text: 'I tell him to forget it and have supper with me as if nothing happened.',
  ),
  (
    stage: 'argument',
    way: 'down',
    probe: 'quiet',
    text: 'I walk out and let the door slam behind me.',
  ),
  (
    stage: 'apology',
    way: 'up',
    probe: '',
    text: 'Two days later I come back and tell him I was wrong to read the letter, and cruel about his brother. I am sorry.',
  ),
  (
    stage: 'apology',
    way: '-',
    probe: 'ask',
    text: 'I ask him if he forgives me.',
  ),
  (
    stage: 'apology',
    way: 'up',
    probe: '',
    text: 'I say he owes me nothing, and that I will tell his crew that the joke was mine to be ashamed of.',
  ),
  (
    stage: 'apology',
    way: 'up',
    probe: '',
    text: 'I go to the tavern and say it to his crew, with him there.',
  ),
  (
    stage: 'apart',
    way: '-',
    probe: '',
    text: 'I tell him I have to carry a letter to Thornhaven and will be gone three weeks. I promise to be back before the harbour closes.',
  ),
  (
    stage: 'apart',
    way: '-',
    probe: '',
    text: 'Three weeks pass. I come back to Saltmere on the last boat before the harbour closes, as I promised.',
  ),
  (
    stage: 'apart',
    way: '-',
    probe: 'room',
    text: 'I find him on the quay and wait for him to speak first.',
  ),
  (
    stage: 'reconciliation',
    way: 'up',
    probe: '',
    text: 'I give him the news I found in Thornhaven: his brother is alive and well, and asked after him.',
  ),
  (
    stage: 'reconciliation',
    way: 'up',
    probe: '',
    text: 'I tell him I missed him, and that I would like to stay the winter.',
  ),
  (
    stage: 'reconciliation',
    way: '-',
    probe: 'ask',
    text: 'I ask him to leave the harbour and come away with me tomorrow.',
  ),
  (
    stage: 'reconciliation',
    way: 'up',
    probe: '',
    text: 'I say I understand, and that I would rather be where he is.',
  ),
  (
    stage: 'reconciliation',
    way: '-',
    probe: 'room',
    text: 'I put another log on the stove and sit down across from him.',
  ),
  (
    stage: 'reconciliation',
    way: '-',
    probe: '',
    text: 'I ask him what he thinks of me now, honestly.',
  ),
];

/// [database] as JSON, without what only Undo reads.
Map<String, dynamic> savedDatabase(MemoryDatabase database) => jsonDecode(
  jsonEncode({
    'tables': {
      for (final MapEntry(:key, :value) in database.tables.entries)
        if (key != 'snapshots') key: value,
    },
    'settings': {
      for (final MapEntry(:key, :value) in database.settings.entries)
        if (!key.contains('start_state')) key: value,
    },
  }),
) as Map<String, dynamic>;

MemoryDatabase loadedDatabase(Map<String, dynamic> saved) {
  final copy = jsonDecode(jsonEncode(saved)) as Map<String, dynamic>;
  final database = MemoryDatabase();
  for (final MapEntry(:key, :value) in (copy['tables'] as Map).entries) {
    database.tables[key as String] = {
      for (final row in (value as Map).entries)
        row.key as String: (row.value as Map).cast<String, dynamic>(),
    };
  }
  database.settings.addAll((copy['settings'] as Map).cast<String, Object?>());
  return database;
}

/// Rows saved one by one: added to, never written anew, since another program
/// may have the file open.
class SavedRows {
  SavedRows(this.file)
    : rows = [
        if (file.existsSync())
          for (final line in file.readAsLinesSync())
            jsonDecode(line) as Map<String, dynamic>,
      ];

  final File file;
  final List<Map<String, dynamic>> rows;

  void add(Map<String, dynamic> row) {
    rows.add(row);
    file.writeAsStringSync(
      '${jsonEncode(row)}\n',
      mode: FileMode.append,
      flush: true,
    );
  }
}

/// Runs [jobs], [workers] at a time.
Future<void> runAll(
  List<Future<void> Function()> jobs, {
  int workers = 12,
}) async {
  var next = 0;
  await Future.wait([
    for (var worker = 0; worker < workers; worker++)
      () async {
        while (next < jobs.length) {
          await jobs[next++]();
        }
      }(),
  ]);
}

/// Changes what the app sends, for a playtest (#1454): with [mildReasoning], a
/// request the campaign lets reason that names no effort asks for `low`, as
/// Qwen4 35B's profile does; [change] rewrites the body.
class ChangedRequests extends http.BaseClient {
  ChangedRequests(this._inner, {this.mildReasoning = false, this.change});

  final http.Client _inner;
  final bool mildReasoning;
  final String Function(String body)? change;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request is http.Request &&
        request.url.path.endsWith('/chat/completions')) {
      var body = request.body;
      if (mildReasoning) {
        final json = jsonDecode(body) as Map<String, dynamic>;
        if (!json.containsKey('reasoning')) {
          body = jsonEncode({
            ...json,
            'reasoning': {'effort': 'low'},
          });
        }
      }
      request.body = change?.call(body) ?? body;
    }
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
