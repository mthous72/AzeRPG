// Simple creation pre-fills the Relationship choice from the main NPC's
// imported card (#667). No real model is asked: the client is a fake.
import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show CampaignType;
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/characters/relationship_suggester.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/model_router.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/png_fixtures.dart';

/// Replies with [reply] for each card, or waits for [pending] when set;
/// throws with [fails].
class _Client extends FakeOpenRouterClient {
  _Client({this.reply = _adventure});

  String Function(String user) reply;
  bool fails = false;
  Completer<String>? pending;
  final List<String> users = [];

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async {
    users.add(userMessage);
    if (fails) throw InferenceException('Provider unreachable');
    if (pending case final wait?) return wait.future;
    return reply(userMessage);
  }
}

String _adventure(String _) => '{"type": "adventure"}';

/// A spouse card is close; any other an adventure.
String _byCard(String user) => user.contains('wife')
    ? '{"type": "relationship", "start": "close"}'
    : '{"type": "adventure"}';

class _Models implements TaskModels {
  _Models(this.client);

  final _Client client;

  TaskModel get _model =>
      TaskModel(client: client, defaultModel: 'test/default');

  @override
  Future<TaskModel> forCampaign(String campaignId, ModelTask task) async =>
      _model;

  @override
  Future<TaskModel> forDefaults(ModelTask task) async => _model;

  @override
  Future<TurnBackup> nsfwFallbackFor(String campaignId) async =>
      TurnBackup.none;

  @override
  Future<TurnBackup> backupFor(String campaignId) async => TurnBackup.none;
}

PickedFile _file(String name, {String? scenario}) {
  final bytes = utf8.encode(
    jsonEncode(
      charaCardV2(
        name: name,
        data: {'first_mes': '{{char}} greets {{user}}.', 'scenario': ?scenario},
      ),
    ),
  );
  return PickedFile(
    name: '${name.toLowerCase()}.json',
    size: bytes.length,
    bytes: bytes,
  );
}

const _spouse =
    '{{char}} is the wife of {{user}}; they have been married '
    'for ten years.';

void main() {
  late MemoryDatabase database;
  late LocalCampaignStore store;
  late List<PickedFile> files;
  late _Client client;
  CampaignSummary? created;

  setUp(() {
    database = MemoryDatabase();
    store = LocalCampaignStore(
      campaigns: LocalCampaignRepository(database),
      characters: LocalCharacterRepository(database),
      snapshots: LocalSnapshotRepository(database),
      settings: LocalSettingsRepository(database),
    );
    files = [];
    client = _Client(reply: _byCard);
    created = null;
  });

  Future<void> open(WidgetTester tester, {bool suggester = true}) async {
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CampaignCreationPage(
          campaignStore: store,
          onCreated: (campaign) => created = campaign,
          playStyles: true,
          contentLimits: true,
          advancedFeatures: false,
          relationshipSuggester: suggester
              ? ModelRelationshipSuggester.routed(_Models(client))
              : null,
          pickFile: () async => files.isEmpty ? null : files.removeAt(0),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, Key key) async {
    final finder = find.byKey(key);
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> importCard(WidgetTester tester, Key key, PickedFile file) async {
    files.add(file);
    await tapKey(tester, key);
    final use = find.text('Use this character');
    await tester.ensureVisible(use);
    await tester.pumpAndSettle();
    await tester.tap(use);
    await tester.pumpAndSettle();
    expect(find.byType(CharacterSetupPage), findsNothing);
  }

  Future<void> importCharacter(WidgetTester tester) =>
      importCard(tester, const Key('simple-character'), _file('Ari'));

  Future<void> addNpc(WidgetTester tester, String name, {String? scenario}) =>
      importCard(
        tester,
        const Key('simple-add-npc'),
        _file(name, scenario: scenario),
      );

  bool selected(WidgetTester tester, String key) =>
      tester.widget<ListTile>(find.byKey(Key(key))).selected;

  Finder note() => find.text('Suggested from the card');

  Future<Map<String, dynamic>> play(WidgetTester tester) async {
    await tapKey(tester, const Key('simple-play'));
    expect(created, isNotNull);
    final rows = await database.list('campaigns');
    return rows.singleWhere((row) => row['id'] == created!.id);
  }

  testWidgets('a spouse card pre-fills Relationship, Close', (tester) async {
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);

    expect(selected(tester, 'relationship-start-close'), isTrue);
    expect(note(), findsOneWidget);
    // The card went to the model with its macros filled.
    expect(client.users.single, contains('Edrin is the wife of Ari'));

    final row = await play(tester);
    expect(row['campaign_type'], CampaignType.relationship);
    expect(row['relationship_start'], 'close');
  });

  testWidgets('a card with no relationship sets Off', (tester) async {
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Brann');

    expect(client.users, hasLength(1));
    expect(selected(tester, 'relationship-start-off'), isTrue);
    expect(note(), findsNothing);
    expect((await play(tester))['campaign_type'], CampaignType.adventure);
  });

  for (final (name, setUpClient) in <(String, void Function(_Client))>[
    ('a failed call', (client) => client.fails = true),
    ('an invalid reply', (client) => client.reply = (_) => 'Close, I think.'),
    (
      'a band not in the fixed set',
      (client) =>
          client.reply = (_) => '{"type": "relationship", "start": "married"}',
    ),
  ]) {
    testWidgets('$name leaves Strangers and shows no error', (tester) async {
      setUpClient(client);
      await open(tester);
      await importCharacter(tester);
      await addNpc(tester, 'Edrin', scenario: _spouse);

      expect(client.users, hasLength(1));
      expect(selected(tester, 'relationship-start-uncertain'), isTrue);
      expect(note(), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.textContaining('unreachable'), findsNothing);
      expect((await play(tester))['campaign_type'], CampaignType.relationship);
    });
  }

  testWidgets('the player can change the suggestion before Play', (
    tester,
  ) async {
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);
    expect(selected(tester, 'relationship-start-close'), isTrue);

    await tapKey(tester, const Key('relationship-start-wary'));
    expect(selected(tester, 'relationship-start-wary'), isTrue);
    expect(note(), findsNothing);

    final row = await play(tester);
    expect(row['relationship_start'], 'wary');
  });

  testWidgets('the player can turn the suggestion Off', (tester) async {
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);

    await tapKey(tester, const Key('relationship-start-off'));

    expect((await play(tester))['campaign_type'], CampaignType.adventure);
  });

  testWidgets('a late suggestion never replaces the player\'s choice', (
    tester,
  ) async {
    final reply = Completer<String>();
    client.pending = reply;
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);
    await tapKey(tester, const Key('relationship-start-hostile'));

    reply.complete('{"type": "relationship", "start": "close"}');
    await tester.pumpAndSettle();

    expect(selected(tester, 'relationship-start-hostile'), isTrue);
    expect(note(), findsNothing);
    expect((await play(tester))['relationship_start'], 'hostile');
  });

  testWidgets('a late suggestion never replaces Off (#1067)', (tester) async {
    final reply = Completer<String>();
    client.pending = reply;
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);
    await tapKey(tester, const Key('relationship-start-off'));

    reply.complete('{"type": "relationship", "start": "close"}');
    await tester.pumpAndSettle();

    expect(selected(tester, 'relationship-start-off'), isTrue);
    expect((await play(tester))['campaign_type'], CampaignType.adventure);
  });

  testWidgets('a choice made before an NPC is replaced stays', (tester) async {
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Brann');
    await tapKey(tester, const Key('relationship-start-warming'));
    await tapKey(tester, const Key('simple-npc-remove-0'));
    await addNpc(tester, 'Edrin', scenario: _spouse);

    // The player already chose, so the new card is not even asked about.
    expect(client.users, hasLength(1));
    expect(selected(tester, 'relationship-start-warming'), isTrue);
    expect(note(), findsNothing);
  });

  testWidgets('removing the main NPC clears their suggestion and reads the '
      'next main NPC', (tester) async {
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);
    await addNpc(tester, 'Brann');
    // Only the main NPC's card is read.
    expect(client.users, hasLength(1));
    expect(selected(tester, 'relationship-start-close'), isTrue);

    await tapKey(tester, const Key('simple-npc-remove-0'));

    expect(client.users, hasLength(2));
    expect(selected(tester, 'relationship-start-off'), isTrue);
    expect(note(), findsNothing);
  });

  testWidgets('a suggestion that arrives after Play is ignored', (
    tester,
  ) async {
    final reply = Completer<String>();
    client.pending = reply;
    await open(tester);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);

    final row = await play(tester);
    reply.complete('{"type": "relationship", "start": "close"}');
    await tester.pumpAndSettle();

    // The default the player saw, not the late suggestion.
    expect(row['campaign_type'], CampaignType.relationship);
    expect(row['relationship_start'], isNot('close'));
  });

  testWidgets('without a suggester (offline) no model is asked', (
    tester,
  ) async {
    await open(tester, suggester: false);
    await importCharacter(tester);
    await addNpc(tester, 'Edrin', scenario: _spouse);

    expect(client.users, isEmpty);
    expect(selected(tester, 'relationship-start-uncertain'), isTrue);
  });
}
