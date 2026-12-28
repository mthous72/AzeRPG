// A campaign's engine state is stored on the device, kept by each snapshot
// and put back by a restore (#263). Every test runs against the device
// database and against the test double, so the two cannot drift apart.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'support/snapshot_states.dart';
import 'support/app_storage.dart';
import 'support/memory_database.dart';

const campaignId = '1765274400000001';
const otherCampaign = '1765274400000009';
const userId = '1765274400000002';
const npcId = '1765274400000003';

OutlineDraft outline({int version = 1, String brief = 'Reach the harbour.'}) {
  final draft = const DeterministicOutlineProvider().build(
    OutlineRequest.validate({
      'mode': 'guided',
      'brief': brief,
      'campaign_id': campaignId,
      'act_count': 1,
    }),
  );
  return version == 1
      ? draft
      : draft.copyWith({'version': version, 'previous_version': version - 1});
}

NpcState npc(List<String> goals, {String id = npcId}) =>
    NpcState.validate({'character_id': id, 'goals': goals});

MechanicalState hitPoints(int current) => MechanicalState.validate({
  'hit_points_current': current,
  'hit_points_maximum': 10,
});

JournalEntry entry(String turnId, String title) => JournalEntry.validate({
  'campaign_id': campaignId,
  'turn_id': turnId,
  'title': title,
  'summary': 'What happened.',
  'event_type': 'turn',
});

CampaignFact memoryOf(String content, {String campaign = campaignId}) =>
    CampaignFact.memory(
      campaign,
      npcId,
      Memory.validate({'content': content, 'visibility': 'player'}),
    );

CampaignFact feeling(double value, {String? id}) => CampaignFact.relationship(
  campaignId,
  Relationship.validate({
    'id': ?id,
    'subject_id': npcId,
    'object_id': userId,
    'value': value,
  }),
);

String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(
  int n,
  String name, {
  String source = LocationSource.play,
  int? parent,
  List<int> linksTo = const [],
  String createdAt = '2026-12-01T00:00:00Z',
  String description = '',
}) => Location.validate({
  'id': placeId(n),
  'name': name,
  'description': description,
  'parent_id': parent == null ? null : placeId(parent),
  'links': [
    for (final to in linksTo) {'to': placeId(to)},
  ],
  'source': source,
  'created_at': createdAt,
  'updated_at': createdAt,
});

LocalRow placeRow(Location location) =>
    EngineStateStore.locationRow(campaignId, location);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final storage = useIsolatedAppStorage(
    perTest: true,
    prefix: 'azerpg-engine-state',
  );

  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database': LocalDatabase.open,
    'test double': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi database;
      late EngineStateStore state;
      late LocalTurnStore turns;

      setUp(() async {
        database = await open();
        state = EngineStateStore(database);
        turns = LocalTurnStore(database, recapLabel: 'Recap');
      });
      tearDown(() => database.close());

      /// Plays turn [number], saving [engineRows] with it.
      Future<void> play(
        int number, {
        List<LocalRow> engineRows = const [],
      }) async {
        await turns.saveTurn(
          campaignId: campaignId,
          existing: await turns.listTurns(campaignId),
          id: 't$number',
          playerInput: 'Action $number',
          narration: 'Result $number.',
          engineRows: engineRows,
        );
      }

      Future<void> restoreTo(int sequence) =>
          database.restoreCampaignTo(campaignId, sequence);

      test('a campaign starts with no engine state', () async {
        expect(await state.outlines(campaignId), isEmpty);
        expect(await state.latestOutline(campaignId), isNull);
        expect(await state.npcState(campaignId, npcId), isNull);
        expect(await state.mechanicalState(campaignId, userId), isNull);
        expect(await state.journal(campaignId), isEmpty);
      });

      test(
        'outline versions are kept, and the latest is the highest',
        () async {
          final first = outline();
          final second = outline(version: 2, brief: 'Find the ship.');
          await state.saveOutline(second);
          await state.saveOutline(first);

          final versions = await state.outlines(campaignId);
          expect([for (final draft in versions) draft.version], [1, 2]);
          expect(versions.first.json, first.json);
          expect(
            (await state.latestOutline(campaignId))?.brief,
            'Find the ship.',
          );
          expect(await state.outlines(otherCampaign), isEmpty);
        },
      );

      test('saving a version again replaces it', () async {
        await state.saveOutline(outline());
        await state.saveOutline(outline(brief: 'Changed.'));

        final versions = await state.outlines(campaignId);
        expect(versions.single.brief, 'Changed.');
      });

      test('NPC state is kept per campaign and character', () async {
        await state.saveNpcState(campaignId, npc(['Stay hidden']));
        await state.saveNpcState(otherCampaign, npc(['Leave town']));
        await state.saveNpcState(campaignId, npc(['Watch'], id: 'other-npc'));

        expect((await state.npcState(campaignId, npcId))?.goals, [
          'Stay hidden',
        ]);
        expect((await state.npcState(otherCampaign, npcId))?.goals, [
          'Leave town',
        ]);
        expect(await state.npcState(campaignId, 'nobody'), isNull);
      });

      test('mechanical state is kept per campaign and character', () async {
        await state.saveMechanicalState(campaignId, userId, hitPoints(7));
        await state.saveMechanicalState(campaignId, npcId, hitPoints(3));

        expect(
          (await state.mechanicalState(campaignId, userId))?.hitPointsCurrent,
          7,
        );
        expect(
          (await state.mechanicalState(campaignId, npcId))?.hitPointsCurrent,
          3,
        );
        expect(await state.mechanicalState(otherCampaign, userId), isNull);
      });

      test('what is read is validated', () async {
        // A whole number where the model holds a decimal one.
        await database.put(EngineTables.npcStates, '$campaignId:$npcId', {
          'id': '$campaignId:$npcId',
          'campaign_id': campaignId,
          'character_id': npcId,
          'state': {
            'character_id': npcId,
            'emotions': {'fear': 1},
          },
        });
        final read = await state.npcState(campaignId, npcId);
        expect(read!.json['emotions']['fear'], isA<double>());

        await database.put(EngineTables.npcStates, '$campaignId:$npcId', {
          'id': '$campaignId:$npcId',
          'campaign_id': campaignId,
          'character_id': npcId,
          'state': {'character_id': npcId, 'goals': 'not a list'},
        });
        expect(
          state.npcState(campaignId, npcId),
          throwsA(isA<ValidationError>()),
        );
      });

      test('the journal is read oldest first', () async {
        final env = _Clock();
        JournalEntry at(String turnId, String title) => JournalEntry.validate({
          'campaign_id': campaignId,
          'turn_id': turnId,
          'title': title,
          'summary': 'S',
          'event_type': 'turn',
        }, env);
        final first = at('t1', 'First');
        final second = at('t2', 'Second');
        await state.saveJournalEntry(second);
        await state.saveJournalEntry(first);

        expect(
          [for (final item in await state.journal(campaignId)) item.title],
          ['First', 'Second'],
        );
      });

      test('a whole second is read before a fraction of it (#528)', () async {
        JournalEntry at(String turnId, String title, String time) =>
            JournalEntry.validate({
              'id': '00000000-0000-4000-8000-00000000000${turnId[1]}',
              'campaign_id': campaignId,
              'turn_id': turnId,
              'title': title,
              'summary': 'S',
              'event_type': 'turn',
              'created_at': time,
            });
        // The later entry has the lower ID, so only the time orders them.
        await state.saveJournalEntry(
          at('t1', 'Later', '2026-12-01T00:00:00.250000Z'),
        );
        await state.saveJournalEntry(at('t2', 'First', '2026-12-01T00:00:00Z'));
        expect(
          [for (final item in await state.journal(campaignId)) item.title],
          ['First', 'Later'],
        );

        await state.saveLocation(
          campaignId,
          place(1, 'Later', createdAt: '2026-12-01T00:00:00.250000Z'),
        );
        await state.saveLocation(
          campaignId,
          place(2, 'First', createdAt: '2026-12-01T00:00:00Z'),
        );
        expect(
          [for (final p in await state.locations(campaignId)) p.name],
          ['First', 'Later'],
        );
      });

      test('a snapshot keeps the engine state as the turn left it', () async {
        await state.saveOutline(outline());
        await state.saveNpcState(campaignId, npc(['Before']));
        await play(
          1,
          engineRows: [
            EngineStateStore.npcStateRow(campaignId, npc(['After'])),
            EngineStateStore.mechanicalStateRow(
              campaignId,
              userId,
              hitPoints(6),
            ),
            EngineStateStore.journalEntryRow(entry('t1', 'Turn one')),
          ],
        );

        // The rows were saved with the turn.
        expect((await state.npcState(campaignId, npcId))?.goals, ['After']);
        expect((await state.journal(campaignId)).single.title, 'Turn one');

        final snapshot = (await wholeSnapshots(database, campaignId)).single;
        final kept = SnapshotState.of(snapshot);
        expect(kept.outlineVersion, 1);
        expect(
          kept.outline!['outline'],
          (await state.latestOutline(campaignId))!.json,
        );
        expect(kept.npcStates.single['state']['goals'], ['After']);
        expect(kept.mechanicalStates.single['state']['hit_points_current'], 6);
      });

      test('a snapshot does not keep another campaign\'s state', () async {
        await state.saveNpcState(otherCampaign, npc(['Elsewhere']));
        await play(1);

        final snapshot = (await wholeSnapshots(database, campaignId)).single;
        expect(SnapshotState.of(snapshot).npcStates, isEmpty);
      });

      test('a restore puts the engine state back', () async {
        final first = outline();
        await state.saveOutline(first);
        await play(
          1,
          engineRows: [
            EngineStateStore.npcStateRow(campaignId, npc(['One'])),
            EngineStateStore.mechanicalStateRow(
              campaignId,
              userId,
              hitPoints(9),
            ),
            EngineStateStore.journalEntryRow(entry('t1', 'Turn one')),
          ],
        );
        await play(
          2,
          engineRows: [
            EngineStateStore.outlineRow(
              outline(version: 2, brief: 'New plan.'),
            ),
            EngineStateStore.npcStateRow(campaignId, npc(['Two'])),
            EngineStateStore.npcStateRow(campaignId, npc(['New'], id: 'npc-2')),
            EngineStateStore.mechanicalStateRow(
              campaignId,
              userId,
              hitPoints(2),
            ),
            EngineStateStore.journalEntryRow(entry('t2', 'Turn two')),
          ],
        );
        // A change to the first version after its snapshot was taken.
        await state.saveOutline(first.copyWith({'brief': 'Edited later.'}));
        await state.saveNpcState(otherCampaign, npc(['Untouched']));

        await restoreTo(1);

        expect(
          [for (final turn in await turns.listTurns(campaignId)) turn['id']],
          ['t1'],
        );
        final versions = await state.outlines(campaignId);
        expect(versions.single.json, first.json);
        expect((await state.npcState(campaignId, npcId))?.goals, ['One']);
        expect(await state.npcState(campaignId, 'npc-2'), isNull);
        expect(
          (await state.mechanicalState(campaignId, userId))?.hitPointsCurrent,
          9,
        );
        expect(
          [for (final item in await state.journal(campaignId)) item.title],
          ['Turn one'],
        );
        expect((await state.npcState(otherCampaign, npcId))?.goals, [
          'Untouched',
        ]);
      });

      test(
        'a snapshot keeps the outline in play under a newer draft',
        () async {
          final accepted = outline().copyWith({'review_status': 'accepted'});
          await state.saveOutline(accepted);
          await play(1);
          expect(
            SnapshotState.of(
              (await wholeSnapshots(database, campaignId)).single,
            ).approvedOutline,
            isNull,
            reason: 'the latest outline is the one in play',
          );

          await state.saveOutline(outline(version: 2, brief: 'A draft.'));
          await play(2);
          // Turns move the outline in play on after the snapshot is taken.
          await play(
            3,
            engineRows: [
              EngineStateStore.outlineRow(
                accepted.copyWith({'brief': 'Moved on by a turn.'}),
              ),
            ],
          );
          final kept = SnapshotState.of(
            (await wholeSnapshots(database, campaignId))[1],
          );
          expect(kept.outlineVersion, 2);
          expect(kept.approvedOutline?['version'], 1);

          await restoreTo(2);

          final versions = await state.outlines(campaignId);
          expect([for (final draft in versions) draft.version], [1, 2]);
          expect(versions.first.json, accepted.json);
          expect(versions.last.brief, 'A draft.');
          expect(
            (await state.approvedOutline(campaignId))?.json,
            accepted.json,
          );
        },
      );

      test(
        'a snapshot from before turns moved outlines is still restored',
        () async {
          final accepted = outline().copyWith({'review_status': 'accepted'});
          await state.saveOutline(accepted);
          await state.saveOutline(outline(version: 2));
          await play(1);
          // As the app wrote it before: a state with no `approved_outline`.
          final snapshot = (await wholeSnapshots(database, campaignId)).single;
          final old = Map<String, dynamic>.from(snapshot['state'] as Map)
            ..remove('approved_outline');
          await database.put('snapshots', snapshot['id'] as String, {
            ...snapshot,
            'state': old,
          });
          await play(
            2,
            engineRows: [EngineStateStore.outlineRow(outline(version: 3))],
          );

          await restoreTo(1);

          expect(
            [
              for (final draft in await state.outlines(campaignId))
                draft.version,
            ],
            [1, 2],
          );
          expect(
            (await state.approvedOutline(campaignId))?.json,
            accepted.json,
          );
        },
      );

      test('a restore keeps earlier outline versions', () async {
        await state.saveOutline(outline());
        await state.saveOutline(outline(version: 2));
        await play(1);
        await play(
          2,
          engineRows: [EngineStateStore.outlineRow(outline(version: 3))],
        );

        await restoreTo(1);

        expect(
          [for (final draft in await state.outlines(campaignId)) draft.version],
          [1, 2],
        );
      });

      test(
        'restoring to a snapshot from before engine state clears it',
        () async {
          // As schema v3 wrote it: a snapshot with no state.
          await database.applyChanges(
            const LocalChanges(
              rows: [
                (
                  table: 'turns',
                  id: 't1',
                  payload: {
                    'id': 't1',
                    'campaign_id': campaignId,
                    'sequence': 1,
                    'player_input': 'look',
                    'narration': 'ok',
                  },
                ),
                (
                  table: 'snapshots',
                  id: 'snapshot-t1',
                  payload: {
                    'id': 'snapshot-t1',
                    'campaign_id': campaignId,
                    'sequence': 1,
                    'created_at': '2026-01-01T00:00:00.000Z',
                  },
                ),
              ],
            ),
          );
          await play(
            2,
            engineRows: [
              EngineStateStore.outlineRow(outline()),
              EngineStateStore.npcStateRow(campaignId, npc(['Later'])),
              EngineStateStore.journalEntryRow(entry('t2', 'Turn two')),
            ],
          );

          await restoreTo(1);

          expect(await state.outlines(campaignId), isEmpty);
          expect(await state.npcState(campaignId, npcId), isNull);
          expect(await state.journal(campaignId), isEmpty);
          expect(await turns.listTurns(campaignId), hasLength(1));
        },
      );

      test(
        'campaign facts are kept per campaign, and a damaged one is left out',
        () async {
          final remembered = memoryOf('The lantern was lit.');
          await state.saveCampaignFact(remembered);
          await state.saveCampaignFact(
            memoryOf('Elsewhere.', campaign: otherCampaign),
          );
          await database.put(EngineTables.campaignFacts, '$campaignId:bad', {
            'id': '$campaignId:bad',
            'campaign_id': campaignId,
            'kind': 'memory',
            'owner_id': npcId,
            'record': {'content': ''},
          });

          final facts = await state.campaignFacts(campaignId);
          expect(
            [for (final fact in facts) fact.toJson()],
            [remembered.toJson()],
          );
          expect(facts.single.rowId, '$campaignId:${remembered.id}');
        },
      );

      test('a restore puts campaign facts back', () async {
        final first = feeling(0.1);
        await play(
          1,
          engineRows: [
            EngineStateStore.campaignFactRow(first),
            EngineStateStore.campaignFactRow(memoryOf('Turn one.')),
          ],
        );
        await play(
          2,
          engineRows: [
            // The same relationship, changed, and a new memory.
            EngineStateStore.campaignFactRow(feeling(0.9, id: first.id)),
            EngineStateStore.campaignFactRow(memoryOf('Turn two.')),
          ],
        );
        expect(await state.campaignFacts(campaignId), hasLength(3));
        final kept = SnapshotState.of(
          (await wholeSnapshots(
            database,
            campaignId,
          )).firstWhere((snapshot) => snapshot['sequence'] == 1),
        );
        expect(kept.campaignFacts, hasLength(2));

        await restoreTo(1);

        final facts = await state.campaignFacts(campaignId);
        expect(facts, hasLength(2));
        final relationship = facts
            .map((fact) => fact.record)
            .whereType<Relationship>()
            .single;
        expect(relationship.value, 0.1);
        expect(
          [
            for (final fact in facts)
              if (fact.record case final Memory memory) memory.content,
          ],
          ['Turn one.'],
        );
      });

      test(
        'restoring to a snapshot from before campaign facts clears them',
        () async {
          // As schema v4 wrote it: a snapshot whose state has no facts.
          await play(
            1,
            engineRows: [
              EngineStateStore.npcStateRow(campaignId, npc(['One'])),
            ],
          );
          final snapshot = (await wholeSnapshots(database, campaignId)).single;
          final state4 = {...snapshot['state'] as Map}
            ..remove('campaign_facts');
          await database.put('snapshots', snapshot['id'] as String, {
            ...snapshot,
            'state': state4,
          });
          await play(
            2,
            engineRows: [EngineStateStore.campaignFactRow(memoryOf('Later.'))],
          );

          await restoreTo(1);

          expect(await state.campaignFacts(campaignId), isEmpty);
          expect((await state.npcState(campaignId, npcId))?.goals, ['One']);
        },
      );

      test('places are kept per campaign, oldest first', () async {
        await state.saveLocation(
          campaignId,
          place(2, 'Mill', createdAt: '2026-12-02T00:00:00Z'),
        );
        await state.saveLocation(
          campaignId,
          place(1, 'Village', createdAt: '2026-12-01T00:00:00Z'),
        );
        await state.saveLocation(otherCampaign, place(3, 'Elsewhere'));
        // Damaged, and stored under another place's ID: both left out.
        await database.put(EngineTables.locations, '$campaignId:bad', {
          'id': '$campaignId:bad',
          'campaign_id': campaignId,
          'location': {'name': 'No source'},
        });
        final misfiled = placeRow(place(4, 'Misfiled'));
        await database.put(EngineTables.locations, '$campaignId:other', {
          ...misfiled.payload,
          'id': '$campaignId:other',
        });

        final places = await state.locations(campaignId);
        expect([for (final p in places) p.name], ['Village', 'Mill']);
        expect(placeRow(places.first).id, '$campaignId:${placeId(1)}');
        expect(
          [for (final p in await state.locations(otherCampaign)) p.name],
          ['Elsewhere'],
        );
      });

      test('a snapshot keeps only the places from play', () async {
        await play(
          1,
          engineRows: [
            placeRow(place(1, 'Village')),
            placeRow(place(2, 'Garden', source: LocationSource.player)),
            placeRow(place(3, 'Lore Tower', source: LocationSource.lorebook)),
          ],
        );

        final kept = SnapshotState.of(
          (await wholeSnapshots(database, campaignId)).single,
        );
        expect(
          [for (final row in kept.locations) row['id']],
          ['$campaignId:${placeId(1)}'],
        );
      });

      test(
        'a restore rolls back places from play and keeps the rest',
        () async {
          await play(
            1,
            engineRows: [
              placeRow(place(1, 'Village', description: 'As it was.')),
            ],
          );
          // After turn 1: a later place from play, the village changed, and
          // places from elsewhere, some pointing at the later place.
          await play(
            2,
            engineRows: [
              placeRow(place(1, 'Village', description: 'Changed.')),
              placeRow(place(2, 'Mill', linksTo: [1])),
            ],
          );
          await state.saveLocation(
            campaignId,
            place(3, 'Garden', source: LocationSource.player, linksTo: [2, 1]),
          );
          await state.saveLocation(
            campaignId,
            place(4, 'Shed', source: LocationSource.story, parent: 2),
          );
          await state.saveLocation(
            campaignId,
            place(5, 'Hut', source: LocationSource.card, parent: 1),
          );
          await state.saveLocation(otherCampaign, place(2, 'Mill'));

          await restoreTo(1);

          final places = {
            for (final p in await state.locations(campaignId)) p.name: p,
          };
          expect(
            places.keys,
            unorderedEquals(['Village', 'Garden', 'Shed', 'Hut']),
          );
          expect(places['Village']!.description, 'As it was.');
          // The removed mill is no longer linked to, nor anything's parent.
          expect(
            [for (final link in places['Garden']!.links) link.to],
            [placeId(1)],
          );
          expect(places['Garden']!.source, LocationSource.player);
          expect(places['Shed']!.parentId, isNull);
          expect(places['Hut']!.parentId, placeId(1));
          // What is left fits together, and another campaign is untouched.
          expect(LocationMap(places.values).locations, hasLength(4));
          expect(
            [for (final p in await state.locations(otherCampaign)) p.name],
            ['Mill'],
          );
        },
      );

      test(
        'restoring to a snapshot from before places keeps the rest',
        () async {
          // As schema v5 wrote it: a snapshot whose state has no places.
          await play(1);
          final snapshot = (await wholeSnapshots(database, campaignId)).single;
          final state5 = {...snapshot['state'] as Map}..remove('locations');
          await database.put('snapshots', snapshot['id'] as String, {
            ...snapshot,
            'state': state5,
          });
          await play(2, engineRows: [placeRow(place(1, 'Village'))]);
          await state.saveLocation(
            campaignId,
            place(2, 'Garden', source: LocationSource.player, linksTo: [1]),
          );

          await restoreTo(1);

          final places = await state.locations(campaignId);
          expect([for (final p in places) p.name], ['Garden']);
          expect(places.single.links, isEmpty);
        },
      );

      test('a story summary is kept per campaign', () async {
        expect(await state.storySummary(campaignId), isNull);
        await database.applyChanges(
          LocalChanges(
            rows: [
              EngineStateStore.storySummaryRow(
                campaignId,
                const StoredStorySummary(
                  summary: 'Ari came ashore.',
                  throughSequence: 3,
                  throughTurnId: 't3',
                ),
              ),
            ],
          ),
        );

        final stored = await state.storySummary(campaignId);
        expect(stored?.summary, 'Ari came ashore.');
        expect(stored?.throughSequence, 3);
        expect(stored?.throughTurnId, 't3');
        expect(await state.storySummary(otherCampaign), isNull);
      });

      test('a story summary that cannot be read is none', () async {
        final id = EngineStateStore.storySummaryId(campaignId);
        for (final payload in [
          {'id': id, 'campaign_id': campaignId, 'summary': 'S'},
          {
            'id': id,
            'campaign_id': campaignId,
            'summary': '',
            'through_sequence': 1,
            'through_turn_id': 't1',
          },
          {
            'id': id,
            'campaign_id': campaignId,
            'summary': 'S',
            'through_sequence': '1',
            'through_turn_id': 't1',
          },
        ]) {
          await database.put(EngineTables.storySummaries, id, payload);
          expect(
            await state.storySummary(campaignId),
            isNull,
            reason: '$payload',
          );
        }
      });

      test(
        'a restore keeps a story summary only up to the restore point',
        () async {
          for (var n = 1; n <= 4; n++) {
            await play(n);
          }
          Future<void> summarize(int through) => database.applyChanges(
            LocalChanges(
              rows: [
                EngineStateStore.storySummaryRow(
                  campaignId,
                  StoredStorySummary(
                    summary: 'Through $through.',
                    throughSequence: through,
                    throughTurnId: 't$through',
                  ),
                ),
              ],
            ),
          );

          await summarize(2);
          await restoreTo(3);
          expect((await state.storySummary(campaignId))?.summary, 'Through 2.');
          await restoreTo(2);
          expect((await state.storySummary(campaignId))?.summary, 'Through 2.');
          await restoreTo(1);
          expect(await state.storySummary(campaignId), isNull);
        },
      );

      test('a restore goes back to an earlier story summary', () async {
        for (var n = 1; n <= 30; n++) {
          await play(n);
        }
        for (var through = 3; through <= 30; through += 3) {
          await state.saveStorySummary(
            campaignId,
            StoredStorySummary(
              summary: 'Through $through.',
              throughSequence: through,
              throughTurnId: 't$through',
            ),
          );
        }
        // Failed attempts keep them.
        await state.saveStorySummaryAttempts(
          campaignId,
          const StorySummaryAttempts(failures: 1, lastAttemptSequence: 30),
        );
        final row = await database.get(
          EngineTables.storySummaries,
          EngineStateStore.storySummaryId(campaignId),
        );
        expect(
          [
            for (final one
                in row![EngineStateStore.earlierSummariesKey] as List)
              one['through_sequence'],
          ],
          [18, 21, 24, 27],
        );
        expect(
          EngineStateStore.bundledStorySummary(row),
          isNot(contains(EngineStateStore.earlierSummariesKey)),
        );

        await restoreTo(29);
        final kept = await state.storySummary(campaignId);
        expect(kept?.summary, 'Through 27.');
        expect(kept?.throughTurnId, 't27');
        expect((await state.storySummaryAttempts(campaignId)).failures, 0);
        await restoreTo(20);
        expect((await state.storySummary(campaignId))?.summary, 'Through 18.');
        await restoreTo(17);
        expect(await state.storySummary(campaignId), isNull);
      });

      group('failed story summary attempts (#500)', () {
        const three = StorySummaryAttempts(failures: 3, lastAttemptSequence: 4);
        Future<void> summarize(int through) => state.saveStorySummary(
          campaignId,
          StoredStorySummary(
            summary: 'Through $through.',
            throughSequence: through,
            throughTurnId: 't$through',
          ),
        );

        test('are kept without a summary, which stays none', () async {
          expect((await state.storySummaryAttempts(campaignId)).failures, 0);
          await state.saveStorySummaryAttempts(campaignId, three);

          final attempts = await EngineStateStore(database)
              .storySummaryAttempts(campaignId);
          expect(attempts.failures, 3);
          expect(attempts.lastAttemptSequence, 4);
          expect(await state.storySummary(campaignId), isNull);
          expect((await state.storySummaryAttempts(otherCampaign)).failures, 0);
        });

        test(
          'are kept with a summary, and a saved summary clears them',
          () async {
            await summarize(2);
            await state.saveStorySummaryAttempts(campaignId, three);
            expect(
              (await state.storySummary(campaignId))?.summary,
              'Through 2.',
            );
            expect((await state.storySummaryAttempts(campaignId)).failures, 3);

            await summarize(3);
            expect((await state.storySummaryAttempts(campaignId)).failures, 0);
          },
        );

        test('follow a restore with the summary', () async {
          for (var n = 1; n <= 4; n++) {
            await play(n);
          }
          await summarize(2);
          await state.saveStorySummaryAttempts(campaignId, three);
          await restoreTo(3);
          expect(
            (await state.storySummaryAttempts(campaignId)).failures,
            3,
            reason: 'kept with the kept summary',
          );
          await restoreTo(1);
          expect(
            (await state.storySummaryAttempts(campaignId)).failures,
            0,
            reason: 'dropped with the summary',
          );
        });

        test(
          'without a summary, a restore before the last drops them',
          () async {
            for (var n = 1; n <= 4; n++) {
              await play(n);
            }
            await state.saveStorySummaryAttempts(
              campaignId,
              const StorySummaryAttempts(failures: 2, lastAttemptSequence: 3),
            );
            await restoreTo(3);
            expect((await state.storySummaryAttempts(campaignId)).failures, 2);
            await restoreTo(2);
            expect((await state.storySummaryAttempts(campaignId)).failures, 0);
          },
        );

        test('are left out of the summary a bundle carries', () {
          final row = {
            ...EngineStateStore.storySummaryRow(
              campaignId,
              const StoredStorySummary(
                summary: 'S',
                throughSequence: 1,
                throughTurnId: 't1',
              ),
            ).payload,
            'failures': 2,
            'last_attempt_sequence': 5,
          };
          expect(
            EngineStateStore.bundledStorySummary(row),
            EngineStateStore.storySummaryRow(
              campaignId,
              const StoredStorySummary(
                summary: 'S',
                throughSequence: 1,
                throughTurnId: 't1',
              ),
            ).payload,
          );
          expect(
            EngineStateStore.bundledStorySummary({
              ...row,
              'summary': '',
              'through_sequence': 0,
            }),
            isNull,
          );
        });
      });

      test('replacing a campaign deletes its engine state', () async {
        await state.saveLocation(campaignId, place(1, 'Gone'));
        await state.saveCampaignFact(memoryOf('Gone.'));
        await state.saveOutline(outline());
        await state.saveNpcState(campaignId, npc(['Gone']));
        await state.saveMechanicalState(campaignId, userId, hitPoints(5));
        await state.saveJournalEntry(entry('t1', 'Gone'));
        await state.saveNpcState(otherCampaign, npc(['Kept']));
        await database.applyChanges(
          LocalChanges(
            rows: [
              EngineStateStore.storySummaryRow(
                campaignId,
                const StoredStorySummary(
                  summary: 'Gone.',
                  throughSequence: 1,
                  throughTurnId: 't1',
                ),
              ),
            ],
          ),
        );

        await database.applyChanges(
          const LocalChanges(clearedCampaigns: {campaignId}),
        );

        for (final table in EngineTables.all) {
          expect(
            await database.listCampaignItems(table, campaignId),
            isEmpty,
            reason: table,
          );
        }
        expect((await state.npcState(otherCampaign, npcId))?.goals, ['Kept']);
      });

      test('changes delete rows before they put rows', () async {
        await state.saveLocation(campaignId, place(1, 'Gone'));
        await state.saveLocation(campaignId, place(2, 'Kept'));
        await state.saveLocation(campaignId, place(3, 'Old'));

        await database.applyChanges(
          LocalChanges(
            deletedRows: [
              (
                table: EngineTables.locations,
                id: placeRow(place(1, 'Gone')).id,
              ),
              (table: EngineTables.locations, id: placeRow(place(3, 'Old')).id),
              // A row that is not there is passed over.
              (table: EngineTables.locations, id: '$campaignId:missing'),
            ],
            rows: [placeRow(place(3, 'New'))],
          ),
        );

        expect(
          [for (final p in await state.locations(campaignId)) p.name],
          ['Kept', 'New'],
        );
      });

      // The test double cannot fail part way; see failNextChanges.
      if (name == 'device database') {
        test('a failed change deletes nothing', () async {
          await state.saveLocation(campaignId, place(1, 'Kept'));
          await expectLater(
            database.applyChanges(
              LocalChanges(
                deletedRows: [
                  (
                    table: EngineTables.locations,
                    id: placeRow(place(1, 'K')).id,
                  ),
                ],
                rows: [
                  (table: 'no_such_table', id: 'x', payload: const {'id': 'x'}),
                ],
              ),
            ),
            throwsA(anything),
          );
          expect(
            [for (final p in await state.locations(campaignId)) p.name],
            ['Kept'],
          );
        });
      }
    });
  }

  test(
    'a version 4 database gains campaign facts and keeps its state',
    () async {
      sqfliteFfiInit();
      const tables = [
        'outlines',
        'npc_states',
        'mechanical_states',
        'journal_entries',
      ];
      final v4 = await databaseFactoryFfi.openDatabase(
        storage.databasePath,
        options: OpenDatabaseOptions(
          version: 4,
          onCreate: (db, _) async {
            for (final table in ['characters', 'campaigns']) {
              await db.execute(
                'CREATE TABLE $table (id TEXT PRIMARY KEY, '
                'payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
              );
            }
            for (final table in ['turns', 'snapshots', 'recaps', ...tables]) {
              await db.execute(
                'CREATE TABLE $table (id TEXT PRIMARY KEY, '
                'campaign_id TEXT NOT NULL, payload TEXT NOT NULL, '
                'updated_at TEXT NOT NULL)',
              );
            }
            await db.execute(
              'CREATE TABLE settings (key TEXT PRIMARY KEY, '
              'value TEXT NOT NULL, updated_at TEXT NOT NULL)',
            );
            await db.execute(
              'CREATE TABLE schema_meta (key TEXT PRIMARY '
              'KEY, value TEXT NOT NULL)',
            );
          },
        ),
      );
      final row = EngineStateStore.npcStateRow(campaignId, npc(['Kept']));
      await v4.insert('npc_states', {
        'id': row.id,
        'campaign_id': campaignId,
        'payload': jsonEncode(row.payload),
        'updated_at': '2026-12-01T00:00:00Z',
      });
      await v4.close();

      final database = await LocalDatabase.open();
      addTearDown(database.close);
      final state = EngineStateStore(database);

      expect((await state.npcState(campaignId, npcId))?.goals, ['Kept']);
      expect(await state.campaignFacts(campaignId), isEmpty);
      await state.saveCampaignFact(memoryOf('After the upgrade.'));
      expect(await state.campaignFacts(campaignId), hasLength(1));
    },
  );

  test('a version 5 database gains places and keeps its facts', () async {
    sqfliteFfiInit();
    const tables = [
      'outlines',
      'npc_states',
      'mechanical_states',
      'journal_entries',
      'campaign_facts',
    ];
    final v5 = await databaseFactoryFfi.openDatabase(
      storage.databasePath,
      options: OpenDatabaseOptions(
        version: 5,
        onCreate: (db, _) async {
          for (final table in ['characters', 'campaigns']) {
            await db.execute(
              'CREATE TABLE $table (id TEXT PRIMARY KEY, '
              'payload TEXT NOT NULL, updated_at TEXT NOT NULL)',
            );
          }
          for (final table in ['turns', 'snapshots', 'recaps', ...tables]) {
            await db.execute(
              'CREATE TABLE $table (id TEXT PRIMARY KEY, '
              'campaign_id TEXT NOT NULL, payload TEXT NOT NULL, '
              'updated_at TEXT NOT NULL)',
            );
          }
          await db.execute(
            'CREATE TABLE settings (key TEXT PRIMARY KEY, '
            'value TEXT NOT NULL, updated_at TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE schema_meta (key TEXT PRIMARY '
            'KEY, value TEXT NOT NULL)',
          );
        },
      ),
    );
    final fact = EngineStateStore.campaignFactRow(memoryOf('Kept.'));
    await v5.insert('campaign_facts', {
      'id': fact.id,
      'campaign_id': campaignId,
      'payload': jsonEncode(fact.payload),
      'updated_at': '2026-12-01T00:00:00Z',
    });
    await v5.close();

    final database = await LocalDatabase.open();
    addTearDown(database.close);
    final state = EngineStateStore(database);

    expect(await state.campaignFacts(campaignId), hasLength(1));
    expect(await state.locations(campaignId), isEmpty);
    await state.saveLocation(campaignId, place(1, 'After the upgrade'));
    expect(await state.locations(campaignId), hasLength(1));
  });

  test(
    'a version 6 database gains story summaries and keeps its places',
    () async {
      // The current schema with the story summaries table left out, as
      // version 6 made it.
      var database = await LocalDatabase.open();
      await EngineStateStore(database)
          .saveLocation(campaignId, place(1, 'Kept'));
      await database.close();
      sqfliteFfiInit();
      final v6 = await databaseFactoryFfi.openDatabase(
        storage.databasePath,
        options: OpenDatabaseOptions(singleInstance: false),
      );
      await v6.execute('DROP TABLE story_summaries');
      await v6.execute('PRAGMA user_version = 6');
      await v6.close();

      database = await LocalDatabase.open();
      addTearDown(database.close);
      final state = EngineStateStore(database);

      expect(await state.locations(campaignId), hasLength(1));
      expect(await state.storySummary(campaignId), isNull);
      await database.applyChanges(
        LocalChanges(
          rows: [
            EngineStateStore.storySummaryRow(
              campaignId,
              const StoredStorySummary(
                summary: 'After the upgrade.',
                throughSequence: 1,
                throughTurnId: 't1',
              ),
            ),
          ],
        ),
      );
      expect(
        (await state.storySummary(campaignId))?.summary,
        'After the upgrade.',
      );
    },
  );

  test('a row\'s updated_at always has six fraction digits (#528)', () {
    final times = [
      DateTime.utc(2026, 12, 9, 10),
      DateTime.utc(2026, 12, 9, 10, 0, 0, 250),
      DateTime.utc(2026, 12, 9, 10, 0, 0, 250, 1),
    ];
    final written = [
      for (final time in times) LocalDatabase.updatedAtNow(time),
    ];
    expect(written, [
      '2026-12-09T10:00:00.000000Z',
      '2026-12-09T10:00:00.250000Z',
      '2026-12-09T10:00:00.250001Z',
    ]);
    // SQL sorts the column as text: that is the order of the times.
    expect([...written]..sort(), written);
    expect([for (final text in written) DateTime.parse(text)], times);
  });

  test('a snapshot with a damaged state is read as having none', () {
    for (final state in [
      null,
      'text',
      <String, dynamic>{},
      {'outline': 'x', 'npc_states': 5, 'mechanical_states': null},
      {'approved_outline': 'x'},
      {
        'approved_outline': {'id': 'c:1'},
      },
      {
        'outline': {'id': 'c:1'},
        'npc_states': [
          'x',
          {'no': 'id'},
        ],
      },
    ]) {
      final read = SnapshotState.of({'state': state});
      expect(read.outline, isNull);
      expect(read.approvedOutline, isNull);
      expect(read.outlines, isEmpty);
      expect(read.outlineVersion, 0);
      expect(read.npcStates, isEmpty);
      expect(read.mechanicalStates, isEmpty);
    }
    expect(SnapshotState.of(null).toJson(), {
      'outline': null,
      'approved_outline': null,
      'npc_states': <Object>[],
      'mechanical_states': <Object>[],
      'campaign_facts': <Object>[],
      'locations': <Object>[],
    });
  });
}

/// A clock that moves on a second each time it is read.
class _Clock extends EngineEnv {
  var _second = 0;

  @override
  String now() => formatTimestamp(DateTime.utc(2026, 1, 1, 0, 0, _second++));
}
