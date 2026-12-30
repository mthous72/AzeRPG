import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/engine/engine.dart' as engine;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/campaign_cards.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/engine_campaign.dart'
    show additionalNpcIdsKey;
import 'package:azerpg_client/services/diagnostic_logger.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/local_database_io.dart' as native;
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/settings/default_prompt_settings_store.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/memory_database.dart';

Map<String, dynamic> character(String id, String role, String name) => {
  'id': id,
  'name': name,
  'role': role,
  'description': '$name of the marsh',
  'provenance': {
    'source_format': 'png',
    'source_name': '${name.toLowerCase()}.png',
    'repair_status': 'repaired',
  },
  'extensions': {
    'unmapped_fields': {'first_mes': 'Hello, traveller.'},
    'depth_prompt': {'depth': 4},
  },
};

Map<String, dynamic> turn(
  String campaignId,
  int sequence, {
  String prefix = 't',
}) => {
  'id': '$campaignId-$prefix$sequence',
  'campaign_id': campaignId,
  'sequence': sequence,
  'player_input': 'act $sequence',
  'narration': 'story $sequence',
  'recap': 'recap through $sequence',
};

/// The time of the snapshot of turn [sequence]: [sequence] seconds into
/// 1 December 2026.
String snapshotTime(int sequence) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '2026-12-01T${two(sequence ~/ 3600)}:${two(sequence ~/ 60 % 60)}:'
      '${two(sequence % 60)}Z';
}

/// Saves a campaign [id] with its two characters, [turns] turns with their
/// snapshots, and a recap of them.
Future<void> seedCampaign(
  LocalDatabaseApi db,
  String id, {
  int turns = 2,
  String prefix = 't',
  String title = 'Marsh Lights',
}) async {
  await db.put('characters', '$id-pc', character('$id-pc', 'user', 'Mara'));
  await db.put('characters', '$id-npc', character('$id-npc', 'npc', 'Oren'));
  await db.put('campaigns', id, {
    'id': id,
    'title': title,
    'premise': 'Lights over the marsh.',
    'user_character_id': '$id-pc',
    'primary_npc_id': '$id-npc',
    'prompt_settings': {'tone': 'eerie'},
  });
  for (var i = 1; i <= turns; i++) {
    final t = turn(id, i, prefix: prefix);
    await db.put('turns', t['id'] as String, t);
    await db.put('snapshots', 'snapshot-${t['id']}', {
      'id': 'snapshot-${t['id']}',
      'campaign_id': id,
      'sequence': i,
      'created_at': snapshotTime(i),
    });
  }
  if (turns > 0) {
    await db.put('recaps', id, {
      'campaign_id': id,
      'summary': 'Recap of $turns turns',
      'through_sequence': turns,
    });
  }
}

/// Gives campaign [id], as [seedCampaign] saved it, engine state: two
/// outline versions, state for its NPC that names its first turn, hit
/// points for its player character, a journal entry for each turn and two
/// campaign facts that name the NPC, the player character and the first
/// turn, and a story summary through the last turn (#475). The snapshot of
/// the last turn keeps the state.
Future<void> seedEngineState(
  LocalDatabaseApi db,
  String id, {
  int turns = 2,
  String prefix = 't',
  String goal = 'Guard the marsh',
}) async {
  final store = EngineStateStore(db);
  final first = const engine.DeterministicOutlineProvider().build(
    engine.OutlineRequest.validate({
      'mode': 'guided',
      'brief': 'Follow the lights.',
      'campaign_id': id,
      'act_count': 1,
    }),
  );
  // Saved newest first, so an export cannot rely on the order of saving.
  await store.saveOutline(
    first.copyWith({
      'version': 2,
      'previous_version': 1,
      'brief': 'Find their source.',
    }),
  );
  await store.saveOutline(first);
  await store.saveNpcState(
    id,
    engine.NpcState.validate({
      'character_id': '$id-npc',
      'goals': [goal],
    }),
  );
  await store.saveMechanicalState(
    id,
    '$id-pc',
    engine.MechanicalState.validate({
      'hit_points_current': 7,
      'hit_points_maximum': 10,
    }),
  );
  await store.saveCampaignFact(
    engine.CampaignFact.memory(
      id,
      '$id-npc',
      engine.Memory.validate({
        'id': _uuid(901),
        'content': 'Mara paid the ferryman.',
        'visibility': 'player',
        'source_turn_id': '$id-${prefix}1',
        'created_at': '2026-12-01T00:00:01Z',
      }),
    ),
  );
  await store.saveCampaignFact(
    engine.CampaignFact.relationship(
      id,
      engine.Relationship.validate({
        'id': _uuid(902),
        'subject_id': '$id-npc',
        'object_id': '$id-pc',
        'value': 0.4,
        'label': 'owes a favour',
        'visibility': 'player',
        'updated_at': '2026-12-01T00:00:01Z',
      }),
    ),
  );
  // A place from play, and one the player added beside it, which a
  // snapshot does not keep.
  await store.saveLocation(
    id,
    engine.Location.validate({
      'id': _uuid(903),
      'name': 'The Causeway',
      'kind': 'wilderness',
      'visibility': 'player',
      'discovery': 'visited',
      'source': 'play',
      'source_turn_id': '$id-${prefix}1',
      'created_at': '2026-12-01T00:00:01Z',
      'updated_at': '2026-12-01T00:00:01Z',
    }),
  );
  await store.saveLocation(
    id,
    engine.Location.validate({
      'id': _uuid(904),
      'name': 'Ferry Landing',
      'links': [
        {'to': _uuid(903), 'direction': 'north', 'distance': 'near'},
      ],
      'source': 'player',
      'created_at': '2026-12-01T00:00:02Z',
      'updated_at': '2026-12-01T00:00:02Z',
    }),
  );
  for (var i = turns; i >= 1; i--) {
    await store.saveJournalEntry(
      engine.JournalEntry.validate({
        // Unique to the campaign, as IDs the engine makes are.
        'id': _uuid(id.hashCode % 100000 * 10 + i),
        'campaign_id': id,
        'turn_id': '$id-$prefix$i',
        'title': 'Entry $i',
        'summary': 'What happened in turn $i.',
        'event_type': 'turn',
        'created_at': snapshotTime(i),
      }),
    );
  }
  if (turns == 0) return;
  await db.applyChanges(
    LocalChanges(
      rows: [
        EngineStateStore.storySummaryRow(
          id,
          StoredStorySummary(
            summary: 'Mara followed the lights for $turns turns.',
            throughSequence: turns,
            throughTurnId: '$id-$prefix$turns',
          ),
        ),
      ],
    ),
  );
  final snapshotId = 'snapshot-$id-$prefix$turns';
  await db.put('snapshots', snapshotId, {
    'id': snapshotId,
    'campaign_id': id,
    'sequence': turns,
    'created_at': snapshotTime(turns),
    'state': (await store.snapshotState(id)).toJson(),
  });
}

String _uuid(int number) =>
    '00000000-0000-4000-8000-${number.toString().padLeft(12, '0')}';

/// New IDs that are UUIDs, as the app's are.
String Function() _uuids() {
  var next = 0;
  return () => _uuid(++next);
}

/// What an [EngineStateStore] reads for campaign [id], as JSON.
Future<Map<String, dynamic>> engineStateOf(
  LocalDatabaseApi db,
  String id, {
  required String pc,
  required String npc,
}) async {
  final store = EngineStateStore(db);
  return {
    'outlines': [for (final o in await store.outlines(id)) o.json],
    'npc': (await store.npcState(id, npc))?.json,
    'mechanical': (await store.mechanicalState(id, pc))?.json,
    'journal': [for (final e in await store.journal(id)) e.json],
    'facts': [for (final f in await store.campaignFacts(id)) f.toJson()],
    'summary': switch (await store.storySummary(id)) {
      final summary? => {
        'summary': summary.summary,
        'through_sequence': summary.throughSequence,
        'through_turn_id': summary.throughTurnId,
      },
      null => null,
    },
  };
}

final _settings = {
  'tone': 'grim',
  'model_settings': {'model': null, 'temperature': 1.1},
};

/// A file with [content] and a correct checksum, as if exported.
Uint8List fileWith(Map<String, dynamic> content, {int version = 1}) =>
    Uint8List.fromList(
      utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': version,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      ),
    );

Map<String, dynamic> contentOf(Uint8List bytes) =>
    (jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>)['content']
        as Map<String, dynamic>;

void main() {
  late MemoryDatabase phone;
  late MemoryDatabase desktop;

  setUp(() async {
    phone = MemoryDatabase();
    desktop = MemoryDatabase();
    await seedCampaign(phone, 'c1');
    await phone.put('characters', 'other', character('other', 'npc', 'Zed'));
    await phone.putSetting(defaultCampaignPromptSettingsKey, _settings);
    await phone.putSetting('campaign_list', '[{"id":"c1","title":"x"}]');
    await phone.putSetting('campaign_history_c1', '{"messages":[]}');
    await phone.putSetting('campaign_pending_c1', '{"input":"secret plan"}');
  });

  CampaignPorter porterOn(LocalDatabaseApi db) => CampaignPorter(
    db,
    clock: () => DateTime.utc(2026, 12, 9, 12),
    newId: _ids(),
  );

  Future<Uint8List> exportPhone([List<String> ids = const ['c1']]) =>
      porterOn(phone).export(ids);

  Future<ImportResult> importTo(
    LocalDatabaseApi db,
    Uint8List bytes, {
    Map<String, ImportChoice> choices = const {},
  }) async {
    final porter = porterOn(db);
    return porter.apply(
      await porter.plan(CampaignBundle.decode(bytes)),
      choices: choices,
    );
  }

  group('export', () {
    test('includes the campaign, its characters, turns, snapshots, recap '
        'and default settings', () async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;

      expect(campaign['campaign']['prompt_settings'], {'tone': 'eerie'});
      expect(
        [for (final c in campaign['characters']) c['id']],
        ['c1-npc', 'c1-pc'],
      );
      final mara = (campaign['characters'] as List).last as Map;
      expect(mara['provenance']['source_name'], 'mara.png');
      expect(
        mara['extensions']['unmapped_fields']['first_mes'],
        'Hello, traveller.',
      );
      expect([for (final t in campaign['turns']) t['sequence']], [1, 2]);
      expect([for (final s in campaign['snapshots']) s['sequence']], [1, 2]);
      expect(campaign['recap'], {
        'summary': 'Recap of 2 turns',
        'through_sequence': 2,
      });
      // Without the default models, a setting of the device (#510).
      expect(content['settings'], {
        defaultCampaignPromptSettingsKey: {'tone': 'grim'},
      });
    });

    test('leaves out failed story summary attempts (#500)', () async {
      await seedEngineState(phone, 'c1');
      final store = EngineStateStore(phone);
      const attempts = StorySummaryAttempts(
        failures: 2,
        lastAttemptSequence: 2,
      );
      await store.saveStorySummaryAttempts('c1', attempts);

      Map<String, dynamic> engineState(Uint8List bytes) =>
          ((contentOf(bytes)['campaigns'] as List).single
                  as Map)['engine_state']
              as Map<String, dynamic>;
      final summary =
          (engineState(await exportPhone())['story_summaries'] as List).single
              as Map;
      expect(summary.keys, isNot(contains('failures')));
      expect(summary.keys, isNot(contains('last_attempt_sequence')));
      expect(summary['summary'], 'Mara followed the lights for 2 turns.');

      // A campaign with failed attempts and no summary exports none, and
      // the file imports.
      await phone.applyChanges(
        LocalChanges(
          deletedRows: [
            (
              table: EngineTables.storySummaries,
              id: EngineStateStore.storySummaryId('c1'),
            ),
          ],
        ),
      );
      await store.saveStorySummaryAttempts('c1', attempts);
      final bytes = await exportPhone();
      expect(engineState(bytes)['story_summaries'], isEmpty);
      await importTo(desktop, bytes);
      expect(desktop.tables[EngineTables.storySummaries], isNull);
    });

    test('leaves out private and device-only data', () async {
      final text = utf8.decode(await exportPhone());

      expect(text, isNot(contains('Zed')), reason: 'unrelated character');
      expect(text, isNot(contains('campaign_list')));
      expect(text, isNot(contains('campaign_history')));
      expect(text, isNot(contains('secret plan')), reason: 'pending turn');
    });

    test('is deterministic and verifiable', () async {
      final first = await exportPhone();
      final second = await CampaignPorter(
        phone,
        clock: () => DateTime.utc(2027),
        newId: _ids(),
      ).export(['c1']);

      expect(canonicalJson(contentOf(first)), canonicalJson(contentOf(second)));
      final document = jsonDecode(utf8.decode(first)) as Map<String, dynamic>;
      expect(document['format'], 'azerpg-campaign-bundle');
      expect(document['format_version'], 9);
      expect(document['database_schema'], native.LocalDatabase.schemaVersion);
      expect(document['exported_at'], '2026-12-09T12:00:00.000Z');
      expect(
        document['checksum'],
        CampaignBundle.checksumOf(document['content']),
      );
      expect(first, await exportPhone(), reason: 'same data, same bytes');
    });

    test('refuses a campaign that is not on the device', () async {
      expect(() => exportPhone(['missing']), throwsA(isA<BundleException>()));
    });

    test('refuses a campaign whose character is missing', () async {
      phone.tables['characters']!.remove('c1-npc');
      expect(
        () => exportPhone(),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('one of its characters is missing'),
          ),
        ),
      );
    });
  });

  group('round trip', () {
    test('keeps where the journal has a relationship, beside the state '
        '(#1148)', () async {
      const standing = {'band': 'warming', 'warmest': 'close', 'score': 0.51};
      final state = engine.NpcState.validate({
        'character_id': 'c1-npc',
        'relationships': {'Ari': 0.51},
      });
      final row = EngineStateStore.npcStateRow(
        'c1',
        state,
        standing: engine.RelationshipStanding.read(standing),
      );
      await phone.put(row.table, row.id, row.payload);

      await importTo(desktop, await exportPhone());

      final store = EngineStateStore(desktop);
      expect(
        (await store.relationshipStanding('c1', 'c1-npc'))?.toJson(),
        standing,
      );
      // Not in the state, whose unknown fields an older app refuses.
      expect((await store.npcState('c1', 'c1-npc'))!.json, state.json);
    });

    test('a new device gets every row and the default settings', () async {
      final result = await importTo(desktop, await exportPhone());

      expect(result.titles, ['Marsh Lights']);
      expect(result.settingsImported, isTrue);
      for (final table in ['campaigns', 'turns', 'snapshots', 'recaps']) {
        expect(desktop.tables[table], phone.tables[table], reason: table);
      }
      expect(desktop.tables['characters']!.keys, {'c1-pc', 'c1-npc'});
      expect(
        desktop.tables['characters']!['c1-pc'],
        phone.tables['characters']!['c1-pc'],
      );
      expect(desktop.settings[defaultCampaignPromptSettingsKey], {
        'tone': 'grim',
      });
      expect(desktop.settings, isNot(contains('campaign_pending_c1')));
      // And back again: the export from the new device has the same content.
      expect(
        canonicalJson(contentOf(await porterOn(desktop).export(['c1']))),
        canonicalJson(contentOf(await exportPhone())),
      );
    });

    test('a turn keeps the place it ended at (#347)', () async {
      final placeId = '00000000-0000-4000-8000-000000000347';
      for (final t in phone.tables['turns']!.values) {
        t['location_id'] = placeId;
      }

      await importTo(desktop, await exportPhone());

      final turns = await desktop.listCampaignItems('turns', 'c1');
      expect(turns, hasLength(2));
      for (final t in turns) {
        expect(t['location_id'], placeId);
      }
    });

    test("an older bundle's default models are not imported, its other "
        'defaults are (#510)', () async {
      final content = contentOf(await exportPhone());
      content['settings'] = {
        defaultCampaignPromptSettingsKey: {
          'story_tone': 'Grim',
          'model_settings': {
            'model': 'grok-4.3',
            'provider': 'xai',
            'temperature': 1.1,
          },
        },
      };
      final campaign = (content['campaigns'] as List).single as Map;
      campaign['campaign']['prompt_settings'] = {
        'model_settings': {'model': 'grok-4.7', 'provider': 'xai'},
      };

      final result = await importTo(desktop, fileWith(content));

      expect(result.settingsImported, isTrue);
      expect(desktop.settings[defaultCampaignPromptSettingsKey], {
        'story_tone': 'Grim',
      });
      final defaults = await DefaultPromptSettingsStore(
        LocalSettingsRepository(desktop),
      ).load();
      expect(defaults!.storyTone, 'Grim');
      expect(defaults.modelSettings.provider, openRouterProviderId);
      expect(defaults.modelSettings.model, isNull);
      expect(defaults.modelSettings.temperature, isNull);
      // A campaign's own model settings still travel with it.
      final models = await CampaignModelSettingsService(desktop).load('c1');
      expect(models.provider, 'xai');
      expect(models.model, 'grok-4.7');
    });

    test('a device with its own default settings keeps them', () async {
      await desktop.putSetting(defaultCampaignPromptSettingsKey, {'tone': 'x'});

      final result = await importTo(desktop, await exportPhone());

      expect(result.settingsImported, isFalse);
      expect(desktop.settings[defaultCampaignPromptSettingsKey], {'tone': 'x'});
    });

    test(
      'a character that differs from the device copy gets a new ID',
      () async {
        await desktop.put(
          'characters',
          'c1-pc',
          character('c1-pc', 'user', 'Local Mara'),
        );

        await importTo(desktop, await exportPhone());

        expect(desktop.tables['characters']!['c1-pc']!['name'], 'Local Mara');
        final campaign = desktop.tables['campaigns']!['c1']!;
        expect(campaign['user_character_id'], isNot('c1-pc'));
        expect(
          desktop.tables['characters']![campaign['user_character_id']]!['name'],
          'Mara',
        );
      },
    );

    test('a turn ID used by another campaign is not taken over', () async {
      await seedCampaign(desktop, 'other');
      await desktop.put('turns', 'c1-t1', {...turn('other', 3), 'id': 'c1-t1'});

      await importTo(desktop, await exportPhone());

      expect(desktop.tables['turns']!['c1-t1']!['campaign_id'], 'other');
      final imported = await desktop.listCampaignItems('turns', 'c1');
      expect(
        [for (final t in imported) t['narration']],
        ['story 1', 'story 2'],
      );
    });
  });

  group('invalid files', () {
    Future<void> expectRefused(List<int> bytes, Matcher message) async {
      await expectLater(
        () => importTo(desktop, Uint8List.fromList(bytes)),
        throwsA(
          isA<BundleException>().having((e) => e.message, 'message', message),
        ),
      );
      expect(desktop.tables, isEmpty, reason: 'nothing was written');
      expect(desktop.settings, isEmpty);
    }

    test('are refused before anything is written', () async {
      await expectRefused(utf8.encode('not json'), contains('damaged'));
      await expectRefused(
        utf8.encode('{"format":"other"}'),
        contains('not an AzeRPG campaign export'),
      );
      await expectRefused(
        fileWith(
          contentOf(await exportPhone()),
          version: CampaignBundle.formatVersion + 1,
        ),
        contains('newer version of AzeRPG'),
      );
      await expectRefused(
        utf8.encode('{"format":"azerpg-campaign-bundle","format_version":1}'),
        contains('incomplete'),
      );
    });

    test('a changed or corrupted export fails its checksum', () async {
      final text = utf8.decode(await exportPhone());
      await expectRefused(
        utf8.encode(text.replaceFirst('story 2', 'story X')),
        contains('checksum'),
      );
      final bytes = await exportPhone();
      await expectRefused(
        bytes.sublist(0, bytes.length - 40),
        contains('damaged'),
      );
    });

    test('an incomplete campaign is refused with its problems named', () async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['characters'] as List).removeWhere((c) => c['role'] == 'npc');
      (campaign['turns'] as List).removeAt(0);

      await expectRefused(
        fileWith(content),
        allOf(
          contains('"Marsh Lights": is missing its main NPC.'),
          contains('not numbered 1 to 1'),
        ),
      );
    });

    test('rows that do not belong are refused', () async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      campaign['turns'][1]['campaign_id'] = 'elsewhere';
      campaign['snapshots'][0]['sequence'] = 9;
      campaign['recap']['through_sequence'] = 5;

      await expectRefused(
        fileWith(content),
        allOf(
          contains('turn 2 belongs to another campaign'),
          contains('a snapshot of a turn it does not have'),
          contains('a recap that does not match its turns'),
        ),
      );
    });

    test('a failed write saves nothing', () async {
      final bytes = await exportPhone();
      desktop.failNextChanges = true;

      await expectLater(importTo(desktop, bytes), throwsStateError);
      expect(desktop.tables, isEmpty);
    });
  });

  group('upgrades', () {
    test(
      'an export from before recaps and #159 settings is upgraded',
      () async {
        final content = contentOf(await exportPhone());
        final campaign = (content['campaigns'] as List).single as Map;
        campaign.remove('recap');
        content['settings'] = {
          legacyCampaignPromptSettingsKey: {
            'tone': 'old',
            'model_settings': {
              'model': 'openai/gpt-4o-mini',
              'temperature': 0.9,
            },
          },
        };

        await importTo(desktop, fileWith(content));

        expect(desktop.tables['recaps'], isNull);
        expect(desktop.tables['turns']!.length, 2);
        // The model settings are converted, then left out (#510).
        expect(desktop.settings[defaultCampaignPromptSettingsKey], {
          'tone': 'old',
        });
      },
    );
  });

  group('conflicts', () {
    Future<ImportPlan> planOn(LocalDatabaseApi db, Uint8List bytes) =>
        porterOn(db).plan(CampaignBundle.decode(bytes));

    test('a new campaign needs no choice', () async {
      final plan = await planOn(desktop, await exportPhone());

      expect(plan.conflicts, isEmpty);
      expect(plan.campaigns.single.choices, isEmpty);
    });

    test(
      'merge adds the newer turns when the device has the earlier ones',
      () async {
        await seedCampaign(desktop, 'c1', turns: 1, title: 'Desktop title');
        await seedCampaign(phone, 'c1', turns: 3);
        final bytes = await exportPhone();

        final planned = (await planOn(desktop, bytes)).conflicts.single;
        expect(planned.canMerge, isTrue);
        expect(planned.newTurns, 2);
        expect(planned.suggested, ImportChoice.merge);
        expect(planned.choices, [
          ImportChoice.merge,
          ImportChoice.newCopy,
          ImportChoice.replace,
        ]);

        await importTo(desktop, bytes);

        final turns = await desktop.listCampaignItems('turns', 'c1');
        expect([for (final t in turns) t['id']], ['c1-t1', 'c1-t2', 'c1-t3']);
        expect((await desktop.listCampaignItems('snapshots', 'c1')).length, 3);
        expect(desktop.tables['recaps']!['c1']!['through_sequence'], 3);
        expect(desktop.tables['campaigns']!['c1']!['title'], 'Desktop title');
      },
    );

    test('merge is not offered when the turns differ', () async {
      await seedCampaign(desktop, 'c1', turns: 3, prefix: 'desk');

      final planned = (await planOn(
        desktop,
        await exportPhone(),
      )).conflicts.single;

      expect(planned.canMerge, isFalse);
      expect(planned.choices, [ImportChoice.newCopy, ImportChoice.replace]);
      expect(planned.suggested, ImportChoice.newCopy);
      await expectLater(
        importTo(
          desktop,
          await exportPhone(),
          choices: {'c1': ImportChoice.merge},
        ),
        throwsArgumentError,
      );
    });

    test('keep both imports a separate copy with new IDs', () async {
      await seedCampaign(desktop, 'c1', turns: 3, prefix: 'desk');
      final before = jsonEncode(desktop.tables);

      final result = await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.newCopy},
      );

      expect(result.titles, ['Marsh Lights (imported)']);
      final copy = desktop.tables['campaigns']!.values.singleWhere(
        (c) => c['id'] != 'c1',
      );
      expect(copy['title'], 'Marsh Lights (imported)');
      final turns = await desktop.listCampaignItems('turns', copy['id']);
      expect([for (final t in turns) t['narration']], ['story 1', 'story 2']);
      expect(
        desktop.tables['characters']![copy['primary_npc_id']]!['name'],
        'Oren',
      );
      expect(desktop.tables['recaps']![copy['id']]!['through_sequence'], 2);
      // The device's campaign and its rows are untouched.
      final original = jsonDecode(before) as Map<String, dynamic>;
      for (final table in original.keys) {
        for (final id in (original[table] as Map).keys) {
          expect(desktop.tables[table]![id], original[table][id]);
        }
      }
    });

    test('replace swaps the device campaign for the imported one', () async {
      await seedCampaign(
        desktop,
        'c1',
        turns: 3,
        prefix: 'desk',
        title: 'Desktop title',
      );

      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.replace},
      );

      final turns = await desktop.listCampaignItems('turns', 'c1');
      expect([for (final t in turns) t['id']], ['c1-t1', 'c1-t2']);
      expect((await desktop.listCampaignItems('snapshots', 'c1')).length, 2);
      expect(desktop.tables['recaps']!['c1']!['summary'], 'Recap of 2 turns');
      expect(desktop.tables['campaigns']!['c1']!['title'], 'Marsh Lights');
    });

    test(
      'a changed model travels with the campaign; merge keeps the device\'s',
      () async {
        const changed = CampaignModelSettings(
          model: 'anthropic/claude-3.5-sonnet',
          temperature: 1.1,
          maxOutputTokens: 1024,
        );
        await CampaignModelSettingsService(phone).set('c1', changed);
        Map<String, dynamic>? model(Map<String, dynamic> campaign) =>
            (campaign['prompt_settings'] as Map)['model_settings']
                as Map<String, dynamic>?;
        final expected = changed.toJson();

        // Replace.
        await seedCampaign(desktop, 'c1', turns: 3, prefix: 'desk');
        await importTo(
          desktop,
          await exportPhone(),
          choices: {'c1': ImportChoice.replace},
        );
        expect(model(desktop.tables['campaigns']!['c1']!), expected);
        expect(
          (desktop.tables['campaigns']!['c1']!['prompt_settings']
              as Map)['tone'],
          'eerie',
        );

        // Keep both.
        final other = MemoryDatabase();
        await seedCampaign(other, 'c1', turns: 3, prefix: 'desk');
        await importTo(
          other,
          await exportPhone(),
          choices: {'c1': ImportChoice.newCopy},
        );
        final copy = other.tables['campaigns']!.values.singleWhere(
          (c) => c['id'] != 'c1',
        );
        expect(model(copy), expected);
        expect(model(other.tables['campaigns']!['c1']!), isNull);

        // Merge keeps the device's campaign details, its model included.
        final earlier = MemoryDatabase();
        await seedCampaign(earlier, 'c1', turns: 1);
        await seedCampaign(phone, 'c1', turns: 3);
        await CampaignModelSettingsService(phone).set('c1', changed);
        await importTo(
          earlier,
          await exportPhone(),
          choices: {'c1': ImportChoice.merge},
        );
        expect(await earlier.listCampaignItems('turns', 'c1'), hasLength(3));
        expect(model(earlier.tables['campaigns']!['c1']!), isNull);
      },
    );

    test('export all moves several campaigns at once', () async {
      await seedCampaign(phone, 'c2', title: 'Second');
      final result = await importTo(desktop, await exportPhone(['c1', 'c2']));

      expect(result.titles, ['Marsh Lights', 'Second']);
      expect(desktop.tables['campaigns']!.keys, {'c1', 'c2'});
    });
  });

  group('engine state', () {
    Future<Map<String, dynamic>> stateOf(LocalDatabaseApi db, String id) =>
        engineStateOf(db, id, pc: '$id-pc', npc: '$id-npc');

    setUp(() => seedEngineState(phone, 'c1'));

    test('is exported with the campaign, in a fixed order', () async {
      final content = contentOf(await exportPhone());
      final state =
          ((content['campaigns'] as List).single as Map)['engine_state'] as Map;

      expect(state.keys, [
        'campaign_facts',
        'journal_entries',
        'locations',
        'mechanical_states',
        'npc_states',
        'outlines',
        'story_summaries',
      ]);
      expect((state['story_summaries'] as List).single, {
        'id': 'c1:story-summary',
        'campaign_id': 'c1',
        'summary': 'Mara followed the lights for 2 turns.',
        'through_sequence': 2,
        'through_turn_id': 'c1-t2',
      });
      expect(
        [for (final row in state['locations']) row['location']['name']],
        ['The Causeway', 'Ferry Landing'],
      );
      expect(
        [for (final row in state['campaign_facts']) row['kind']],
        ['memory', 'relationship'],
      );
      expect([for (final row in state['outlines']) row['version']], [1, 2]);
      expect(
        [for (final row in state['journal_entries']) row['title']],
        ['Entry 1', 'Entry 2'],
      );
      expect((state['npc_states'] as List).single['id'], 'c1:c1-npc');
      expect(
        (state['mechanical_states'] as List).single['character_id'],
        'c1-pc',
      );
      // Rows are the database's, unchanged.
      expect(
        (state['outlines'] as List).first,
        phone.tables[EngineTables.outlines]!['c1:1'],
      );
    });

    test('a campaign with none is exported with empty lists', () async {
      await seedCampaign(phone, 'c2');
      final content = contentOf(await exportPhone(['c2']));
      expect(((content['campaigns'] as List).single as Map)['engine_state'], {
        'outlines': <Object>[],
        'npc_states': <Object>[],
        'mechanical_states': <Object>[],
        'journal_entries': <Object>[],
        'campaign_facts': <Object>[],
        'locations': <Object>[],
        'story_summaries': <Object>[],
      });
    });

    test('a new device gets it all', () async {
      await importTo(desktop, await exportPhone());

      expect(await stateOf(desktop, 'c1'), await stateOf(phone, 'c1'));
      for (final table in EngineTables.all) {
        expect(desktop.tables[table], phone.tables[table], reason: table);
      }
      expect(desktop.tables['snapshots'], phone.tables['snapshots']);
    });

    test(
      'keep both renames it for the copy and leaves the original alone',
      () async {
        await seedCampaign(desktop, 'c1');
        await seedEngineState(desktop, 'c1', goal: 'Stay on the device');
        final before = jsonEncode(desktop.tables);
        final porter = CampaignPorter(desktop, newId: _uuids());

        await porter.apply(
          await porter.plan(CampaignBundle.decode(await exportPhone())),
          choices: {'c1': ImportChoice.newCopy},
        );

        final copy = desktop.tables['campaigns']!.values.singleWhere(
          (c) => c['id'] != 'c1',
        );
        final id = copy['id'] as String;
        final npc = copy['primary_npc_id'] as String;
        final pc = copy['user_character_id'] as String;
        final turnIds = [
          for (final t in await desktop.listCampaignItems('turns', id)) t['id'],
        ];
        final state = await engineStateOf(desktop, id, pc: pc, npc: npc);
        final source = await stateOf(phone, 'c1');

        // The same state, under the copy's IDs.
        expect([for (final o in state['outlines']) o['version']], [1, 2]);
        expect([for (final o in state['outlines']) o['campaign_id']], [id, id]);
        expect(state['npc']['character_id'], npc);
        expect(state['npc']['goals'], ['Guard the marsh']);
        expect(state['mechanical'], source['mechanical']);
        final facts = (state['facts'] as List).cast<Map<String, dynamic>>();
        expect([for (final f in facts) f['owner_id']], [npc, npc]);
        expect(facts[0]['record']['source_turn_id'], turnIds[0]);
        expect(facts[1]['record']['object_id'], pc);
        final journal = (state['journal'] as List).cast<Map<String, dynamic>>();
        expect([for (final e in journal) e['turn_id']], turnIds);
        expect([for (final e in journal) e['campaign_id']], [id, id]);
        expect(
          {for (final e in journal) e['id']},
          isNot(anyElement(isIn([for (final e in source['journal']) e['id']]))),
        );
        // Nothing in the copy still names the campaign it came from: not `c1`,
        // nor an ID that starts with it (`c1-npc`, `c1:1`). The two letters
        // alone would also match the random IDs inside the outline.
        final oldId = RegExp('[":]c1[":-]');
        for (final table in [...EngineTables.all, 'snapshots']) {
          final rows = await desktop.listCampaignItems(table, id);
          expect(rows, isNotEmpty, reason: table);
          expect(jsonEncode(rows), isNot(contains(oldId)), reason: table);
        }
        expect(
          jsonEncode(phone.tables[EngineTables.npcStates]),
          contains(oldId),
          reason: 'the check finds an old ID where there is one',
        );
        final kept = SnapshotState.of(
          (await desktop.listCampaignItems('snapshots', id)).last,
        );
        expect(kept.npcStates.single['id'], '$id:$npc');
        expect(kept.outline!['id'], '$id:2');
        expect(kept.campaignFacts, hasLength(2));
        // The snapshot keeps the place from play only.
        expect(
          [for (final row in kept.locations) row['id']],
          ['$id:${_uuid(903)}'],
        );
        final places = await EngineStateStore(desktop).locations(id);
        expect(
          [for (final place in places) place.name],
          ['The Causeway', 'Ferry Landing'],
        );
        expect(places.first.sourceTurnId, turnIds[0]);
        expect(places.last.links.single.to, places.first.id);
        expect(state['summary'], {
          'summary': 'Mara followed the lights for 2 turns.',
          'through_sequence': 2,
          'through_turn_id': turnIds.last,
        });
        expect(
          desktop.tables[EngineTables.storySummaries],
          contains(EngineStateStore.storySummaryId(id)),
        );

        // The device's campaign and its rows are untouched.
        final original = jsonDecode(before) as Map<String, dynamic>;
        for (final table in original.keys) {
          for (final rowId in (original[table] as Map).keys) {
            expect(
              desktop.tables[table]![rowId],
              original[table][rowId],
              reason: '$table $rowId',
            );
          }
        }

        // Restoring the copy changes only the copy.
        await desktop.restoreCampaignTo(id, 2);
        expect(
          (await engineStateOf(desktop, id, pc: pc, npc: npc))['npc']['goals'],
          ['Guard the marsh'],
        );
        expect((await stateOf(desktop, 'c1'))['npc']['goals'], [
          'Stay on the device',
        ]);
      },
    );

    test(
      'replace swaps the device\'s engine state for the imported one',
      () async {
        await seedCampaign(desktop, 'c1', turns: 3, prefix: 'desk');
        await seedEngineState(
          desktop,
          'c1',
          turns: 3,
          prefix: 'desk',
          goal: 'Stay on the device',
        );
        await EngineStateStore(desktop).saveNpcState(
          'c1',
          engine.NpcState.validate({'character_id': 'someone-else'}),
        );

        await importTo(
          desktop,
          await exportPhone(),
          choices: {'c1': ImportChoice.replace},
        );

        expect(await stateOf(desktop, 'c1'), await stateOf(phone, 'c1'));
        for (final table in EngineTables.all) {
          expect(desktop.tables[table], phone.tables[table], reason: table);
        }
      },
    );

    test('merge takes the imported state when it adds turns', () async {
      await seedCampaign(desktop, 'c1', turns: 1);
      await seedEngineState(desktop, 'c1', turns: 1, goal: 'An earlier goal');

      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.merge},
      );

      expect(await stateOf(desktop, 'c1'), await stateOf(phone, 'c1'));
      expect(await desktop.listCampaignItems('turns', 'c1'), hasLength(2));
    });

    test('merge keeps the device\'s summary when the file has none', () async {
      await seedCampaign(desktop, 'c1', turns: 1);
      await seedEngineState(desktop, 'c1', turns: 1);
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['engine_state'] as Map)['story_summaries'] = <Object>[];

      await importTo(
        desktop,
        fileWith(content, version: 6),
        choices: {'c1': ImportChoice.merge},
      );

      expect((await stateOf(desktop, 'c1'))['summary'], {
        'summary': 'Mara followed the lights for 1 turns.',
        'through_sequence': 1,
        'through_turn_id': 'c1-t1',
      });
    });

    test('merge keeps the device\'s state when it adds no turns', () async {
      await seedCampaign(desktop, 'c1');
      await seedEngineState(desktop, 'c1', goal: 'Stay on the device');
      final before = jsonEncode(desktop.tables);

      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.merge},
      );

      expect(jsonEncode(desktop.tables), before);
    });

    test('a format 2 export imports with no campaign facts', () async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['engine_state'] as Map).remove('campaign_facts');
      for (final snapshot in campaign['snapshots'] as List) {
        ((snapshot as Map)['state'] as Map?)?.remove('campaign_facts');
      }

      await importTo(desktop, fileWith(content, version: 2));

      expect(desktop.tables[EngineTables.campaignFacts], isNull);
      expect(
        (await stateOf(desktop, 'c1'))['npc'],
        (await stateOf(phone, 'c1'))['npc'],
      );
      // Restoring to a snapshot from before campaign facts leaves none.
      await EngineStateStore(desktop).saveCampaignFact(
        (await EngineStateStore(phone).campaignFacts('c1')).first,
      );
      await desktop.restoreCampaignTo('c1', 2);
      expect(
        await desktop.listCampaignItems(EngineTables.campaignFacts, 'c1'),
        isEmpty,
      );
    });

    test('a format 5 export imports with no story summary', () async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['engine_state'] as Map).remove('story_summaries');

      await importTo(desktop, fileWith(content, version: 5));

      expect(desktop.tables[EngineTables.storySummaries], isNull);
      expect(
        (await stateOf(desktop, 'c1'))['npc'],
        (await stateOf(phone, 'c1'))['npc'],
      );
      expect((await stateOf(desktop, 'c1'))['summary'], isNull);
    });

    group('pin state (#487)', () {
      Future<void> pinOnPhone() async {
        final store = EngineStateStore(phone);
        final [memory, relationship] = await store.campaignFacts('c1');
        await store.saveCampaignFact(
          memory.pinnedByPlayer('2026-12-02T00:00:00Z'),
        );
        await store.saveCampaignFact(relationship.unpinnedByPlayer());
      }

      test('travels with the campaign', () async {
        await pinOnPhone();
        final content = contentOf(await exportPhone());
        final facts =
            (((content['campaigns'] as List).single as Map)['engine_state']
                    as Map)['campaign_facts']
                as List;
        expect(facts[0]['pinned'], isTrue);
        expect(facts[0]['pinned_at'], '2026-12-02T00:00:00Z');
        expect(facts[1]['player_unpinned'], isTrue);

        await importTo(desktop, await exportPhone());

        expect(
          desktop.tables[EngineTables.campaignFacts],
          phone.tables[EngineTables.campaignFacts],
        );
        final [memory, relationship] = await EngineStateStore(desktop)
            .campaignFacts('c1');
        expect(memory.pinned, isTrue);
        expect(memory.pinnedAt, '2026-12-02T00:00:00Z');
        expect(relationship.playerUnpinned, isTrue);
      });

      test('is kept by a copy', () async {
        await pinOnPhone();
        await seedCampaign(desktop, 'c1');
        final porter = CampaignPorter(desktop, newId: _uuids());
        await porter.apply(
          await porter.plan(CampaignBundle.decode(await exportPhone())),
          choices: {'c1': ImportChoice.newCopy},
        );

        final copy = desktop.tables['campaigns']!.values.singleWhere(
          (c) => c['id'] != 'c1',
        );
        final [memory, relationship] = await EngineStateStore(desktop)
            .campaignFacts(copy['id'] as String);
        expect(memory.pinned, isTrue);
        expect(memory.pinnedAt, '2026-12-02T00:00:00Z');
        expect(relationship.playerUnpinned, isTrue);
      });

      test('a format 6 export imports with nothing pinned', () async {
        // A memory of high importance, as a format 6 export holds it: no
        // pin state, which an older bundle never gets on import.
        await EngineStateStore(phone).saveCampaignFact(
          engine.CampaignFact.memory(
            'c1',
            'c1-npc',
            engine.Memory.validate({
              'id': _uuid(950),
              'content': 'Mara swore an oath.',
              'visibility': 'player',
              'importance': 0.95,
              'created_at': '2026-12-01T00:00:03Z',
            }),
          ),
        );
        final content = contentOf(await exportPhone());

        await importTo(desktop, fileWith(content, version: 6));

        final facts = await EngineStateStore(desktop).campaignFacts('c1');
        expect(facts, hasLength(3));
        expect(facts.where((fact) => fact.pinned), isEmpty);
        expect([
          for (final row in desktop.tables[EngineTables.campaignFacts]!.values)
            row.containsKey('pinned'),
        ], everyElement(isFalse));
      });

      test('that cannot be read is refused', () async {
        final content = contentOf(await exportPhone());
        final campaign = (content['campaigns'] as List).single as Map;
        final facts =
            (campaign['engine_state'] as Map)['campaign_facts'] as List;
        facts[0]['pinned'] = 'yes';
        facts[0]['pinned_at'] = '2026-12-02T00:00:00Z';

        await expectLater(
          () => importTo(
            desktop,
            fileWith(content, version: CampaignBundle.formatVersion),
          ),
          throwsA(
            isA<BundleException>().having(
              (e) => e.message,
              'message',
              contains('has campaign facts that cannot be read.'),
            ),
          ),
        );
        expect(desktop.tables, isEmpty, reason: 'nothing was written');
      });
    });

    group('lore (#474)', () {
      Future<void> addLoreOnPhone() => EngineStateStore(phone).saveCampaignFact(
        engine.CampaignFact.worldFact(
          'c1',
          engine.WorldFact.validate({
            'id': _uuid(960),
            'statement': 'The Tidewardens: They guard the channel.',
            'visibility': 'director',
            'created_at': '2026-12-01T00:00:04Z',
          }),
          lore: const engine.FactLore(
            source: engine.LoreSource.card,
            entry: 'The Tidewardens',
            keys: ['wardens'],
            characterId: 'c1-npc',
          ),
        ),
      );

      test('travels with the campaign', () async {
        await addLoreOnPhone();
        final content = contentOf(await exportPhone());
        final facts =
            (((content['campaigns'] as List).single as Map)['engine_state']
                    as Map)['campaign_facts']
                as List;
        expect(facts.last['lore'], {
          'source': 'card',
          'entry': 'The Tidewardens',
          'keys': ['wardens'],
          'character_id': 'c1-npc',
        });

        await importTo(desktop, await exportPhone());

        expect(
          desktop.tables[EngineTables.campaignFacts],
          phone.tables[EngineTables.campaignFacts],
        );
        final lore = (await EngineStateStore(desktop).campaignFacts('c1'))
            .singleWhere((fact) => fact.isLore);
        expect(lore.lore!.keys, ['wardens']);
      });

      test("a copy names the copied character as the lore's owner", () async {
        await addLoreOnPhone();
        await seedCampaign(desktop, 'c1');
        final porter = CampaignPorter(desktop, newId: _uuids());
        await porter.apply(
          await porter.plan(CampaignBundle.decode(await exportPhone())),
          choices: {'c1': ImportChoice.newCopy},
        );

        final copy = desktop.tables['campaigns']!.values.singleWhere(
          (c) => c['id'] != 'c1',
        );
        final npc = copy['primary_npc_id'] as String;
        expect(npc, isNot('c1-npc'));
        final lore = (await EngineStateStore(desktop).campaignFacts(
          copy['id'] as String,
        )).singleWhere((fact) => fact.isLore);
        expect(lore.lore!.characterId, npc);
        expect(lore.lore!.entry, 'The Tidewardens');
      });

      test('that cannot be read is refused', () async {
        await addLoreOnPhone();
        final content = contentOf(await exportPhone());
        final campaign = (content['campaigns'] as List).single as Map;
        final facts =
            (campaign['engine_state'] as Map)['campaign_facts'] as List;
        (facts.last as Map)['lore'] = {'source': 'rumour', 'entry': 'x'};

        await expectLater(
          () => importTo(
            desktop,
            fileWith(content, version: CampaignBundle.formatVersion),
          ),
          throwsA(
            isA<BundleException>().having(
              (e) => e.message,
              'message',
              contains('has campaign facts that cannot be read.'),
            ),
          ),
        );
        expect(desktop.tables, isEmpty, reason: 'nothing was written');
      });
    });

    test('a format 1 export imports with no engine state', () async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      campaign.remove('engine_state');
      for (final snapshot in campaign['snapshots'] as List) {
        (snapshot as Map).remove('state');
      }

      await importTo(desktop, fileWith(content));

      expect(await desktop.listCampaignItems('turns', 'c1'), hasLength(2));
      for (final table in EngineTables.all) {
        expect(desktop.tables[table], isNull, reason: table);
      }
      expect((await stateOf(desktop, 'c1'))['outlines'], isEmpty);
    });

    group('that is damaged is refused:', () {
      Future<void> expectRefused(
        void Function(Map<String, dynamic> state) damage,
        String message,
      ) async {
        final content = contentOf(await exportPhone());
        final campaign = (content['campaigns'] as List).single as Map;
        damage(campaign['engine_state'] as Map<String, dynamic>);
        await expectLater(
          () => importTo(desktop, fileWith(content, version: 2)),
          throwsA(
            isA<BundleException>().having(
              (e) => e.message,
              'message',
              contains(message),
            ),
          ),
        );
        expect(desktop.tables, isEmpty, reason: 'nothing was written');
      }

      test('not an object', () async {
        final content = contentOf(await exportPhone());
        ((content['campaigns'] as List).single as Map)['engine_state'] = 5;
        await expectLater(
          () => importTo(desktop, fileWith(content, version: 2)),
          throwsA(
            isA<BundleException>().having(
              (e) => e.message,
              'message',
              contains('engine state is not readable'),
            ),
          ),
        );
      });
      test(
        'a list that is not rows',
        () => expectRefused(
          (state) => state['outlines'] = ['x'],
          'outlines are not readable',
        ),
      );
      test(
        'a row of another campaign',
        () => expectRefused(
          (state) => state['npc_states'][0]['campaign_id'] = 'c9',
          'NPC states that do not belong to it',
        ),
      );
      test(
        'a row listed twice',
        () => expectRefused(
          (state) => (state['journal_entries'] as List).add(
            state['journal_entries'][0],
          ),
          'journal entries more than once',
        ),
      );
      test(
        'an outline the engine cannot read',
        () => expectRefused(
          (state) => state['outlines'][0]['outline']['acts'] = <Object>[],
          'an outline that cannot be read',
        ),
      );
      test(
        'an outline under the wrong version',
        () => expectRefused(
          (state) => state['outlines'][0]['version'] = 7,
          'an outline that cannot be read',
        ),
      );
      test(
        'NPC state the engine cannot read',
        () => expectRefused(
          (state) => state['npc_states'][0]['state']['goals'] = 'none',
          'NPC states that cannot be read',
        ),
      );
      test(
        'NPC state holding a number JSON cannot store (#605)',
        () => expectRefused(
          (state) =>
              state['npc_states'][0]['state']['emotions'] = {'fear': 'nan'},
          'NPC states that cannot be read',
        ),
      );
      test(
        'NPC state of another character',
        () => expectRefused(
          (state) => state['npc_states'][0]['character_id'] = 'c1-pc',
          'NPC states that cannot be read',
        ),
      );
      test(
        'mechanical state the engine cannot read',
        () => expectRefused(
          (state) =>
              state['mechanical_states'][0]['state']['hit_points_current'] = -1,
          'mechanical states that cannot be read',
        ),
      );
      test(
        'a journal entry the engine cannot read',
        () => expectRefused(
          (state) => state['journal_entries'][0]['title'] = '',
          'journal entries that cannot be read',
        ),
      );
      test(
        'a journal entry of a turn the campaign does not have',
        () => expectRefused(
          (state) => state['journal_entries'][0]['turn_id'] = 'c1-t9',
          'a journal entry of a turn it does not have',
        ),
      );
      test(
        'a campaign fact the engine cannot read',
        () => expectRefused(
          (state) => state['campaign_facts'][0]['record']['content'] = '',
          'campaign facts that cannot be read',
        ),
      );
      test(
        'a campaign fact of an unknown kind',
        () => expectRefused(
          (state) => state['campaign_facts'][0]['kind'] = 'rumour',
          'campaign facts that cannot be read',
        ),
      );
      test(
        'a campaign fact under another ID',
        () => expectRefused(
          (state) => state['campaign_facts'][0]['id'] = 'c1:other',
          'campaign facts that cannot be read',
        ),
      );
      test(
        'a relationship whose owner is not its subject',
        () => expectRefused(
          (state) => state['campaign_facts'][1]['owner_id'] = 'c1-pc',
          'campaign facts that cannot be read',
        ),
      );
      test(
        'a place the engine cannot read',
        () => expectRefused(
          (state) => state['locations'][0]['location']['source'] = 'rumour',
          'places that cannot be read',
        ),
      );
      test(
        'a place under another ID',
        () => expectRefused(
          (state) => state['locations'][0]['id'] = 'c1:x',
          'places that cannot be read',
        ),
      );
      test(
        'a route to a place the file does not have',
        () => expectRefused(
          (state) =>
              state['locations'][1]['location']['links'][0]['to'] = _uuid(999),
          'places that do not fit together',
        ),
      );
      test(
        'a story summary of a later turn',
        () => expectRefused(
          (state) => state['story_summaries'][0]['through_sequence'] = 3,
          'a story summary that does not match its turns',
        ),
      );
      test(
        'a story summary of another turn',
        () => expectRefused(
          (state) => state['story_summaries'][0]['through_turn_id'] = 'c1-t1',
          'a story summary that does not match its turns',
        ),
      );
      test(
        'an empty story summary',
        () => expectRefused(
          (state) => state['story_summaries'][0]['summary'] = ' ',
          'a story summary that does not match its turns',
        ),
      );
      test(
        'a story summary under another ID',
        () => expectRefused(
          (state) => state['story_summaries'][0]['id'] = 'c1:summary',
          'a story summary that does not match its turns',
        ),
      );
      test(
        'two story summaries',
        () => expectRefused(
          (state) => (state['story_summaries'] as List).add({
            ...state['story_summaries'][0] as Map,
            'id': 'c1:story-summary-2',
          }),
          'more than one story summary',
        ),
      );
      test(
        'two places with one name',
        () => expectRefused(
          (state) => state['locations'][1]['location']['name'] = 'causeway',
          'places that do not fit together',
        ),
      );
    });
  });

  group('a merge of the campaign row (#553)', () {
    /// Sets c1's other NPCs on [db] to [ids], saving each as an NPC.
    Future<void> giveNpcs(LocalDatabaseApi db, List<String> ids) async {
      for (final id in ids) {
        await db.put('characters', id, character(id, 'npc', 'Npc $id'));
      }
      final row = (await db.get('campaigns', 'c1'))!;
      await db.put('campaigns', 'c1', {...row, 'additional_npc_ids': ids});
    }

    Future<Map<String, dynamic>> mergeIntoDesktop() async {
      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.merge},
      );
      return desktop.tables['campaigns']!['c1']!;
    }

    setUp(() => seedCampaign(desktop, 'c1', turns: 1));

    test(
      'lists an NPC added on the other device, with its character',
      () async {
        await giveNpcs(phone, ['zed']);

        final campaign = await mergeIntoDesktop();

        expect(campaign['additional_npc_ids'], ['zed']);
        expect(desktop.tables['characters']!['zed']!['name'], 'Npc zed');
      },
    );

    test("keeps an NPC only the device lists, after the file's", () async {
      await giveNpcs(phone, ['zed', 'both']);
      await giveNpcs(desktop, ['desk', 'both']);

      final campaign = await mergeIntoDesktop();

      expect(campaign['additional_npc_ids'], ['zed', 'both', 'desk']);
    });

    test("over the NPC limit, the file's NPCs come first", () async {
      final file = [for (var i = 1; i <= 4; i++) 'file-$i'];
      final device = [for (var i = 1; i <= 4; i++) 'desk-$i'];
      await giveNpcs(phone, file);
      await giveNpcs(desktop, device);

      final campaign = await mergeIntoDesktop();

      expect(engine.maxCampaignNpcs, 6);
      expect(campaign['additional_npc_ids'], [...file, 'desk-1', 'desk-2']);
    });

    test("a file at the NPC limit drops the device's own", () async {
      final file = [for (var i = 1; i <= 6; i++) 'file-$i'];
      await giveNpcs(phone, file);
      await giveNpcs(desktop, ['desk']);

      final campaign = await mergeIntoDesktop();

      expect(campaign['additional_npc_ids'], file);
    });

    test("keeps the device's rename, model settings and play style", () async {
      const deskModel = CampaignModelSettings(
        model: 'desk/model',
        temperature: 0.4,
        maxOutputTokens: 512,
      );
      const phoneModel = CampaignModelSettings(
        model: 'phone/model',
        temperature: 1.2,
        maxOutputTokens: 2048,
      );
      await CampaignModelSettingsService(desktop).set('c1', deskModel);
      await CampaignModelSettingsService(phone).set('c1', phoneModel);
      final row = (await desktop.get('campaigns', 'c1'))!;
      await desktop.put('campaigns', 'c1', {
        ...row,
        'title': 'Desk rename',
        'play_style': 'narrative',
      });
      await giveNpcs(phone, ['zed']);

      final campaign = await mergeIntoDesktop();

      expect(campaign['title'], 'Desk rename');
      expect(campaign['play_style'], 'narrative');
      expect(
        (campaign['prompt_settings'] as Map)['model_settings'],
        deskModel.toJson(),
      );
      expect(campaign['additional_npc_ids'], ['zed']);
      expect(await desktop.listCampaignItems('turns', 'c1'), hasLength(2));
    });

    test("a merge that adds no turns keeps the device's row", () async {
      await desktop.put('turns', 'c1-t2', turn('c1', 2));
      await giveNpcs(phone, ['zed']);
      final before = jsonEncode(desktop.tables['campaigns']!['c1']);

      await mergeIntoDesktop();

      expect(jsonEncode(desktop.tables['campaigns']!['c1']), before);
      expect(
        desktop.tables['campaigns']!['c1']!,
        isNot(contains('additional_npc_ids')),
      );
    });
  });

  group('character copies (#515)', () {
    /// Gives campaign c1 on [db] its own copy of [characterId], named [name].
    Future<void> giveCopy(
      LocalDatabaseApi db,
      String characterId,
      String role,
      String name,
    ) async {
      final row = (await db.get('campaigns', 'c1'))!;
      final copies = Map<String, dynamic>.from(
        (row[characterCopiesKey] as Map?) ?? const <String, dynamic>{},
      );
      await db.put('campaigns', 'c1', {
        ...row,
        characterCopiesKey: {
          ...copies,
          characterId: {...character(characterId, role, name)},
        },
      });
    }

    Map<String, dynamic> campaignIn(Map<String, dynamic> content) =>
        ((content['campaigns'] as List).single as Map)['campaign']
            as Map<String, dynamic>;

    test(
      'travel with the campaign, and the next card read returns them',
      () async {
        await giveCopy(phone, 'c1-npc', 'npc', 'Oren the Elder');

        await importTo(desktop, await exportPhone());

        expect(
          (await CampaignCards(desktop).card('c1', 'c1-npc'))?['name'],
          'Oren the Elder',
        );
        expect(desktop.tables['characters']!['c1-npc']!['name'], 'Oren');
      },
    );

    test('import as a new copy renames each copy with its character', () async {
      await giveCopy(phone, 'c1-npc', 'npc', 'Oren the Elder');
      await seedCampaign(desktop, 'c1', turns: 3, prefix: 'desk');

      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.newCopy},
      );

      final copy = desktop.tables['campaigns']!.values.singleWhere(
        (c) => c['id'] != 'c1',
      );
      final npcId = copy['primary_npc_id'] as String;
      expect(npcId, isNot('c1-npc'));
      expect((copy[characterCopiesKey] as Map).keys, [npcId]);
      expect(copy[characterCopiesKey][npcId]['id'], npcId);
      expect(
        (await CampaignCards(desktop).card(copy['id'], npcId))?['name'],
        'Oren the Elder',
      );
      // The device's own campaign has no copies.
      expect(
        desktop.tables['campaigns']!['c1']!,
        isNot(contains(characterCopiesKey)),
      );
    });

    test('a character imported under a new ID has its copy renamed', () async {
      await giveCopy(phone, 'c1-pc', 'user', 'Mara the Bold');
      await desktop.put(
        'characters',
        'c1-pc',
        character('c1-pc', 'user', 'Local Mara'),
      );

      await importTo(desktop, await exportPhone());

      final campaign = desktop.tables['campaigns']!['c1']!;
      final pcId = campaign['user_character_id'] as String;
      expect(pcId, isNot('c1-pc'));
      expect((campaign[characterCopiesKey] as Map).keys, [pcId]);
      expect(
        (await CampaignCards(desktop).card('c1', pcId))?['name'],
        'Mara the Bold',
      );
      expect(desktop.tables['characters']!['c1-pc']!['name'], 'Local Mara');
    });

    test(
      "a merge takes the file's copies and keeps the device's others (#553)",
      () async {
        await seedCampaign(desktop, 'c1', turns: 1);
        await giveCopy(desktop, 'c1-npc', 'npc', 'Desk Oren');
        await giveCopy(desktop, 'c1-pc', 'user', 'Desk Mara');
        await seedCampaign(phone, 'c1', turns: 3);
        await giveCopy(phone, 'c1-npc', 'npc', 'Phone Oren');

        await importTo(
          desktop,
          await exportPhone(),
          choices: {'c1': ImportChoice.merge},
        );

        final cards = CampaignCards(desktop);
        expect((await cards.card('c1', 'c1-npc'))?['name'], 'Phone Oren');
        // The file has no copy of Mara: the device's own edit stays.
        expect((await cards.card('c1', 'c1-pc'))?['name'], 'Desk Mara');
        expect(desktop.tables['characters']!['c1-npc']!['name'], 'Oren');
      },
    );

    test("a merge that adds no turns keeps the device's copies", () async {
      await seedCampaign(desktop, 'c1', turns: 2);
      await giveCopy(desktop, 'c1-npc', 'npc', 'Desk Oren');
      await giveCopy(phone, 'c1-npc', 'npc', 'Phone Oren');

      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.merge},
      );

      expect(
        (await CampaignCards(desktop).card('c1', 'c1-npc'))?['name'],
        'Desk Oren',
      );
    });

    test("a removed other NPC's copy is not exported", () async {
      final row = (await phone.get('campaigns', 'c1'))!;
      await phone.put('campaigns', 'c1', {
        ...row,
        'additional_npc_ids': ['other'],
      });
      await giveCopy(phone, 'other', 'npc', 'Zed Again');
      await giveCopy(phone, 'gone', 'npc', 'Gone');
      final removed = (await phone.get('campaigns', 'c1'))!;
      await phone.put('campaigns', 'c1', {
        ...removed,
        'additional_npc_ids': <String>[],
      });

      final campaign = campaignIn(contentOf(await exportPhone()));

      expect(campaign, isNot(contains(characterCopiesKey)));
      // Still kept on this device.
      expect(
        (phone.tables['campaigns']!['c1']![characterCopiesKey] as Map).keys,
        containsAll(['other', 'gone']),
      );
    });

    test('an export with no copies has no character_copies key', () async {
      final campaign = campaignIn(contentOf(await exportPhone()));
      expect(campaign, isNot(contains(characterCopiesKey)));
    });

    test('the written format_version is 9', () async {
      await giveCopy(phone, 'c1-npc', 'npc', 'Oren the Elder');
      final document = jsonDecode(utf8.decode(await exportPhone())) as Map;
      expect(document['format_version'], 9);
      // A campaign export stays format 9; only a full backup is 10 (#560).
      expect(CampaignBundle.campaignsFormatVersion, 9);
    });

    test('a format 8 export imports with no copies', () async {
      final content = contentOf(await exportPhone());

      await importTo(desktop, fileWith(content, version: 8));

      expect(
        desktop.tables['campaigns']!['c1']!,
        isNot(contains(characterCopiesKey)),
      );
      expect(
        (await CampaignCards(desktop).card('c1', 'c1-npc'))?['name'],
        'Oren',
      );
    });

    group('that cannot be read are refused:', () {
      Future<void> expectRefused(Map<String, dynamic> copies) async {
        final content = contentOf(await exportPhone());
        campaignIn(content)[characterCopiesKey] = copies;
        expect(
          () => CampaignBundle.decode(
            fileWith(content, version: CampaignBundle.formatVersion),
          ),
          throwsA(
            isA<BundleException>().having(
              (e) => e.toString(),
              'message',
              contains('has character copies that cannot be read'),
            ),
          ),
        );
        expect(desktop.tables, isEmpty);
      }

      test(
        'an unknown ID',
        () => expectRefused({
          'stranger': character('stranger', 'npc', 'Stranger'),
        }),
      );
      test(
        'a wrong role',
        () => expectRefused({'c1-npc': character('c1-npc', 'user', 'Oren')}),
      );
      test(
        'a mismatched id',
        () => expectRefused({'c1-npc': character('c1-pc', 'npc', 'Oren')}),
      );
      test('not an object', () => expectRefused({'c1-npc': 'Oren'}));
    });
  });

  group('a campaign with only an NPC card (#717)', () {
    /// The export of campaign c1 made into one whose only card is the saved
    /// NPC card Mara, played as the player: no primary NPC, and a copy of
    /// the card with the player's role. [copyRole] is the copy's role, or
    /// null for no copy.
    Future<Uint8List> npcOnly({String? copyRole = 'user'}) async {
      final content = contentOf(await exportPhone());
      final bundled = (content['campaigns'] as List).single as Map;
      final campaign = bundled['campaign'] as Map<String, dynamic>
        ..remove('primary_npc_id');
      final mara = character('c1-pc', 'npc', 'Mara');
      bundled['characters'] = [mara];
      if (copyRole != null) {
        campaign[characterCopiesKey] = {
          'c1-pc': character('c1-pc', copyRole, 'Mara'),
        };
      }
      return fileWith(content, version: CampaignBundle.formatVersion);
    }

    test(
      'is accepted: the saved card is an NPC, the campaign plays a copy',
      () async {
        final bundle = CampaignBundle.decode(await npcOnly());

        expect(bundle.campaigns.single.campaign['user_character_id'], 'c1-pc');
      },
    );

    for (final (name, copyRole) in [
      ('without the copy', null),
      ('with a copy that is still an NPC', 'npc'),
    ]) {
      test('is refused $name', () async {
        final bytes = await npcOnly(copyRole: copyRole);

        expect(
          () => CampaignBundle.decode(bytes),
          throwsA(isA<BundleException>()),
        );
      });
    }
  });

  group('snapshot state (#556)', () {
    setUp(() => seedEngineState(phone, 'c1'));

    /// The exported content and its campaign's snapshot of turn 2, the one
    /// that keeps engine state.
    Future<(Map<String, dynamic>, Map<String, dynamic>)> exported() async {
      final content = contentOf(await exportPhone());
      final campaign = (content['campaigns'] as List).single as Map;
      final snapshot = (campaign['snapshots'] as List)
          .cast<Map<String, dynamic>>()
          .singleWhere((s) => s['sequence'] == 2);
      return (content, snapshot);
    }

    Future<void> expectRefused(
      Map<String, dynamic> content,
      String message,
    ) async {
      await expectLater(
        () => importTo(desktop, fileWith(content, version: 9)),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains(message),
          ),
        ),
      );
      expect(desktop.tables, isEmpty, reason: 'nothing was written');
    }

    test('a fact row of another campaign is refused', () async {
      final (content, snapshot) = await exported();
      final facts = snapshot['state']['campaign_facts'] as List;
      facts.add({
        ...facts.first as Map,
        'id': 'c2:${_uuid(901)}',
        'campaign_id': 'c2',
      });

      await expectRefused(
        content,
        '"Marsh Lights": its snapshot of turn 2 is damaged: '
        'it has campaign facts that do not belong to it.',
      );
    });

    test('a row the engine cannot read is refused', () async {
      final (content, snapshot) = await exported();
      snapshot['state']['npc_states'][0]['state']['goals'] = 'none';

      await expectRefused(
        content,
        '"Marsh Lights": its snapshot of turn 2 is damaged: '
        'it has NPC states that cannot be read.',
      );
    });

    test('a NaN in a row is refused (#605)', () async {
      final (content, snapshot) = await exported();
      snapshot['state']['npc_states'][0]['state']['relationships'] = {
        'trust': 'nan',
      };

      await expectRefused(
        content,
        '"Marsh Lights": its snapshot of turn 2 is damaged: '
        'it has NPC states that cannot be read.',
      );
    });

    test('an outline of another campaign is refused', () async {
      final (content, snapshot) = await exported();
      snapshot['state']['outline']['campaign_id'] = 'c2';

      await expectRefused(content, 'its snapshot of turn 2 is damaged');
    });

    test('rows that are not a list are refused', () async {
      final (content, snapshot) = await exported();
      snapshot['state']['locations'] = 'none';

      await expectRefused(
        content,
        'its snapshot of turn 2 is damaged: '
        'its places are not readable.',
      );
    });

    test('a state that is not an object is refused', () async {
      final (content, snapshot) = await exported();
      snapshot['state'] = 5;

      await expectRefused(
        content,
        '"Marsh Lights": its snapshot of turn 2 cannot be read.',
      );
    });

    test('two snapshots of one turn are refused', () async {
      final (content, snapshot) = await exported();
      final campaign = (content['campaigns'] as List).single as Map;
      (campaign['snapshots'] as List).add({
        ...snapshot,
        'id': 'snapshot-c1-t2-again',
      });

      await expectRefused(
        content,
        '"Marsh Lights": has more than one snapshot of turn 2.',
      );
    });

    test(
      'a snapshot from before the first turn imports and restores',
      () async {
        final (content, snapshot) = await exported();
        final campaign = (content['campaigns'] as List).single as Map;
        // The state from before turn 1 (#546): the outline and the NPC, no
        // facts yet.
        (campaign['snapshots'] as List).insert(0, {
          'id': 'snapshot-c1-start',
          'campaign_id': 'c1',
          'sequence': 0,
          'created_at': snapshotTime(0),
          'state': {...snapshot['state'] as Map, 'campaign_facts': <Object>[]},
        });

        await importTo(desktop, fileWith(content, version: 9));

        expect(desktop.tables['snapshots'], contains('snapshot-c1-start'));
        await desktop.restoreCampaignTo('c1', 0);
        expect(await desktop.listCampaignItems('turns', 'c1'), isEmpty);
        final state = await engineStateOf(
          desktop,
          'c1',
          pc: 'c1-pc',
          npc: 'c1-npc',
        );
        expect(state['npc']['goals'], ['Guard the marsh']);
        expect(state['facts'], isEmpty);
      },
    );

    test(
      'a damaged snapshot from before the first turn is named as such',
      () async {
        final (content, snapshot) = await exported();
        final campaign = (content['campaigns'] as List).single as Map;
        final state = jsonDecode(jsonEncode(snapshot['state'])) as Map;
        state['mechanical_states'][0]['campaign_id'] = 'c2';
        (campaign['snapshots'] as List).insert(0, {
          'id': 'snapshot-c1-start',
          'campaign_id': 'c1',
          'sequence': 0,
          'created_at': snapshotTime(0),
          'state': state,
        });

        await expectRefused(
          content,
          'its snapshot from before the first turn is damaged: '
          'it has mechanical states that do not belong to it.',
        );
      },
    );

    test('a negative sequence is refused', () async {
      final (content, snapshot) = await exported();
      snapshot['sequence'] = -1;

      await expectRefused(content, 'a snapshot of a turn it does not have');
    });

    test(
      'a restore skips rows of another campaign planted in its snapshot',
      () async {
        await seedCampaign(desktop, 'c1');
        await seedEngineState(desktop, 'c1');
        await seedCampaign(desktop, 'c2');
        await seedEngineState(desktop, 'c2');
        Map<String, Object?> rowsOf(String campaignId) => {
          for (final table in EngineTables.all)
            table: {
              for (final MapEntry(:key, :value)
                  in (desktop.tables[table] ?? const {}).entries)
                if (value['campaign_id'] == campaignId) key: value,
            },
        };
        final otherBefore = jsonEncode(rowsOf('c2'));
        // A damaged database: c1's snapshot holds c2's rows, changed.
        final snapshot = desktop.tables['snapshots']!['snapshot-c1-t2']!;
        final state = snapshot['state'] as Map<String, dynamic>;
        final fact = jsonDecode(
          jsonEncode(
            desktop.tables[EngineTables.campaignFacts]!['c2:${_uuid(901)}'],
          ),
        ) as Map<String, dynamic>;
        fact['record']['content'] = 'Planted.';
        (state['campaign_facts'] as List).add(fact);
        final npc = jsonDecode(
          jsonEncode(desktop.tables[EngineTables.npcStates]!['c2:c2-npc']),
        ) as Map;
        npc['state']['goals'] = ['Planted.'];
        (state['npc_states'] as List).add(npc);
        await desktop.put('snapshots', 'snapshot-c1-t2', snapshot);

        await desktop.restoreCampaignTo('c1', 2);

        expect(jsonEncode(rowsOf('c2')), otherBefore);
        expect(
          jsonEncode(desktop.tables[EngineTables.campaignFacts]),
          isNot(contains('Planted.')),
        );
        expect(
          jsonEncode(desktop.tables[EngineTables.npcStates]),
          isNot(contains('Planted.')),
        );
        final restored = await engineStateOf(
          desktop,
          'c1',
          pc: 'c1-pc',
          npc: 'c1-npc',
        );
        expect(restored['facts'], hasLength(2));
        expect(restored['npc']['goals'], ['Guard the marsh']);
      },
    );

    test('a skipped row is logged by its table only', () {
      final records = <DiagnosticRecord>[];
      final own = {
        'id': 'c1:${_uuid(1)}',
        'campaign_id': 'c1',
        'record': 'Kept.',
      };
      final restored = SnapshotState.restoring(
        {
          'state': {
            'outline': {'id': 'c2:1', 'campaign_id': 'c2', 'version': 1},
            'campaign_facts': [
              own,
              {
                'id': 'c2:${_uuid(1)}',
                'campaign_id': 'c2',
                'record': 'Secret.',
              },
              {
                'id': 'c3:${_uuid(1)}',
                'campaign_id': 'c3',
                'record': 'Secret.',
              },
            ],
          },
        },
        'c1',
        logger: DiagnosticLogger(sink: records.add),
      );

      expect(restored.campaignFacts, [own]);
      expect(restored.outline, isNull);
      expect(
        [for (final r in records) r.fields],
        unorderedEquals([
          {
            'level': 'warning',
            'logger': 'azerpg.client',
            'event': SnapshotState.snapshotRowsSkippedEvent,
            'table': EngineTables.campaignFacts,
            'count': 2,
          },
          {
            'level': 'warning',
            'logger': 'azerpg.client',
            'event': SnapshotState.snapshotRowsSkippedEvent,
            'table': EngineTables.outlines,
            'count': 1,
          },
        ]),
      );
      expect(
        [for (final r in records) r.toJson()].join(),
        allOf(isNot(contains('Secret')), isNot(contains('c2'))),
      );
    });
  });

  group('local database', () {
    TestWidgetsFlutterBinding.ensureInitialized();
    useIsolatedAppStorage(perTest: true, prefix: 'azerpg-portable');

    test('bundles record the current schema', () {
      expect(CampaignPorter.databaseSchema, native.LocalDatabase.schemaVersion);
    });

    test('applies changes in one transaction', () async {
      final database = await LocalDatabase.open();
      await database.put('turns', 'keep', turn('c1', 1));

      await expectLater(
        database.applyChanges(
          LocalChanges(
            clearedCampaigns: {'c1'},
            rows: [
              (table: 'turns', id: 'new', payload: turn('c1', 2)),
              (table: 'no_such_table', id: 'x', payload: const {}),
            ],
          ),
        ),
        throwsA(anything),
      );

      final turns = await database.list('turns');
      expect([for (final t in turns) t['sequence']], [1]);
    });

    test('exports and re-imports a campaign as a copy', () async {
      final database = await LocalDatabase.open();
      await seedCampaign(database, 'c1');
      final porter = CampaignPorter(database);

      final bytes = await porter.export(['c1']);
      final plan = await porter.plan(CampaignBundle.decode(bytes));
      // The same campaign is already here, so merging would change nothing.
      expect(plan.conflicts.single.newTurns, 0);
      await porter.apply(plan, choices: {'c1': ImportChoice.newCopy});

      final campaigns = await database.list('campaigns');
      expect(
        {for (final c in campaigns) c['title']},
        {'Marsh Lights', 'Marsh Lights (imported)'},
      );
      final copy = campaigns.singleWhere((c) => c['id'] != 'c1');
      expect((await database.listCampaignItems('turns', copy['id'])).length, 2);
      expect((await database.listCampaignItems('turns', 'c1')).length, 2);
    });

    test('a copy gets the engine state, and restores on its own', () async {
      final database = await LocalDatabase.open();
      await seedCampaign(database, 'c1');
      await seedEngineState(database, 'c1');
      final porter = CampaignPorter(database);

      final plan = await porter.plan(
        CampaignBundle.decode(await porter.export(['c1'])),
      );
      await porter.apply(plan, choices: {'c1': ImportChoice.newCopy});

      final copy = (await database.list('campaigns'))
          .singleWhere((c) => c['id'] != 'c1');
      final id = copy['id'] as String;
      Future<Map<String, dynamic>> copied() => engineStateOf(
        database,
        id,
        pc: copy['user_character_id'] as String,
        npc: copy['primary_npc_id'] as String,
      );
      final original = await engineStateOf(
        database,
        'c1',
        pc: 'c1-pc',
        npc: 'c1-npc',
      );
      expect((await copied())['outlines'], hasLength(2));
      expect((await copied())['journal'], hasLength(2));
      expect((await copied())['facts'], hasLength(2));
      expect((await copied())['mechanical'], original['mechanical']);

      // Turn 1's snapshot is from before engine state: restoring to it
      // clears the copy's, and only the copy's.
      await database.restoreCampaignTo(id, 1);
      expect((await copied())['outlines'], isEmpty);
      expect((await copied())['npc'], isNull);
      expect((await copied())['facts'], isEmpty);
      expect((await copied())['journal'], hasLength(1));
      expect(
        await engineStateOf(database, 'c1', pc: 'c1-pc', npc: 'c1-npc'),
        original,
      );
    });

    test('a restore skips a row of another campaign planted in its snapshot '
        '(#556)', () async {
      final database = await LocalDatabase.open();
      await seedCampaign(database, 'c1');
      await seedEngineState(database, 'c1');
      await seedCampaign(database, 'c2');
      await seedEngineState(database, 'c2');
      final factId = 'c2:${_uuid(901)}';
      final otherFact = await database.get(EngineTables.campaignFacts, factId);
      final snapshot = (await database.get('snapshots', 'snapshot-c1-t2'))!;
      final planted = jsonDecode(jsonEncode(otherFact)) as Map;
      planted['record']['content'] = 'Planted.';
      (snapshot['state']['campaign_facts'] as List).add(planted);
      await database.put('snapshots', 'snapshot-c1-t2', snapshot);

      await database.restoreCampaignTo('c1', 2);

      expect(await database.get(EngineTables.campaignFacts, factId), otherFact);
      expect(
        await database.listCampaignItems(EngineTables.campaignFacts, 'c1'),
        hasLength(2),
      );
    });
  });

  group('characters extracted from a card (#785)', () {
    const cardId = 'family-card';

    /// Makes c1's NPC a character pulled out of a card saved on the phone.
    Future<void> extractNpc(MemoryDatabase db) async {
      await db.put(
        'characters',
        cardId,
        character(cardId, 'npc', 'The Marsh Family'),
      );
      final npc = (await db.get('characters', 'c1-npc'))!;
      await db.put('characters', 'c1-npc', {
        ...npc,
        'extensions': {
          ...npc['extensions'] as Map,
          sourceCardKey: {
            'id': cardId,
            'name': 'The Marsh Family',
            'fingerprint': 'sha256:abc',
          },
        },
      });
    }

    String? linkOf(MemoryDatabase db, Object? id) =>
        SourceCardLink.of(db.tables['characters']![id]!)?.id;

    test('the export carries the source card, not as a member', () async {
      await extractNpc(phone);

      final bundle = CampaignBundle.decode(await exportPhone());
      final bundled = bundle.campaigns.single;
      expect(
        [for (final c in bundled.characters) c['id']],
        ['c1-npc', 'c1-pc', cardId],
      );
      expect(bundled.campaign.containsKey(additionalNpcIdsKey), isFalse);
      expect(bundled.campaign['primary_npc_id'], 'c1-npc');
    });

    test('a missing source card is left out', () async {
      await extractNpc(phone);
      await phone.applyChanges(
        const LocalChanges(deletedRows: [(table: 'characters', id: cardId)]),
      );

      final bundle = CampaignBundle.decode(await exportPhone());
      expect(
        [for (final c in bundle.campaigns.single.characters) c['id']],
        ['c1-npc', 'c1-pc'],
      );
    });

    test('an empty device keeps the IDs and the link', () async {
      await extractNpc(phone);

      await importTo(desktop, await exportPhone());

      expect(
        desktop.tables['characters']![cardId]!['name'],
        'The Marsh Family',
      );
      expect(linkOf(desktop, 'c1-npc'), cardId);
    });

    test('keep both links the copy to the imported card', () async {
      await extractNpc(phone);
      await seedCampaign(desktop, 'c1', turns: 3, prefix: 'desk');

      await importTo(
        desktop,
        await exportPhone(),
        choices: {'c1': ImportChoice.newCopy},
      );

      final copy = desktop.tables['campaigns']!.values.singleWhere(
        (c) => c['id'] != 'c1',
      );
      final npcId = copy['primary_npc_id'];
      expect(npcId, isNot('c1-npc'));
      final link = linkOf(desktop, npcId);
      expect(link, isNot(cardId));
      expect(desktop.tables['characters']![link]!['name'], 'The Marsh Family');
      expect(
        (desktop.tables['characters']![npcId]!['extensions']
            as Map)[sourceCardKey]['name'],
        'The Marsh Family',
      );
    });
  });
}

/// Predictable new IDs.
String Function() _ids() {
  var next = 0;
  return () => 'new-${++next}';
}
