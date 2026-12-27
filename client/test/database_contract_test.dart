// The device database and its test double, MemoryDatabase, keep the same
// contract (#582). Restore is written twice, as SQL in LocalDatabase and
// over maps in MemoryDatabase, and so are listCampaignFields and
// campaignIdsOf. Every rule of a restore (#546, #554, #555, #556, #564,
// #670, #500) runs here against both, so tests that use MemoryDatabase
// cannot pass while SQLite behaves differently.
import 'package:azerpg_client/engine/engine.dart' show Location;
import 'package:azerpg_client/services/campaign_setting_keys.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/local_database_io.dart';
import 'package:azerpg_client/services/snapshot_chain.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/memory_database.dart';

const _c1 = 'c1';
const _c2 = 'c2';

/// Every table with a `campaign_id`.
const _campaignTables = ['turns', 'snapshots', 'recaps', ...EngineTables.all];

String _uuid(int number) =>
    '00000000-0000-4000-8000-${number.toString().padLeft(12, '0')}';

/// The engine state of campaign [campaign] after turn [n]: an outline of
/// version [n], an NPC's mood and the player character's hit points at
/// [n], a world fact for each turn so far, and house rules of turn [n].
SnapshotState _stateAt(String campaign, int n) => SnapshotState(
  outline: _outline(campaign, n),
  npcStates: [
    {
      'id': '$campaign:npc',
      'campaign_id': campaign,
      'character_id': '$campaign-npc',
      'state': {'mood': n},
    },
  ],
  mechanicalStates: [
    {
      'id': '$campaign:pc',
      'campaign_id': campaign,
      'character_id': '$campaign-pc',
      'state': {'hit_points_current': n},
    },
  ],
  campaignFacts: [for (var i = 1; i <= n; i++) _fact(campaign, i)],
  houseRules: 'Rule $n.',
);

Map<String, dynamic> _outline(String campaign, int version) => {
  'id': '$campaign:outline:$version',
  'campaign_id': campaign,
  'version': version,
  'outline': {'title': 'Version $version'},
};

Map<String, dynamic> _fact(String campaign, int i) => {
  'id': '$campaign:fact$i',
  'campaign_id': campaign,
  'kind': 'world_fact',
  'owner_id': null,
  'record': {'statement': 'Fact $i.'},
};

/// Writes campaign [campaign] as it is after turn [turns]: its rows, each
/// turn's snapshot (all but the latest kept as changes, #564), a journal
/// entry per turn, a recap, a story summary through the last turn, a lore
/// fact, and its settings.
Future<void> _seed(
  LocalDatabaseApi db,
  String campaign, {
  int turns = 3,
}) async {
  await db.put(
    'campaigns',
    campaign,
    campaignWithHouseRules({
      'id': campaign,
      'title': 'Campaign $campaign',
      'user_character_id': '$campaign-pc',
    }, 'Rule $turns.'),
  );
  final snapshots = <Map<String, dynamic>>[];
  for (var n = 1; n <= turns; n++) {
    await db.put('turns', '$campaign-t$n', {
      'id': '$campaign-t$n',
      'campaign_id': campaign,
      'sequence': n,
      'player_input': 'Act $n',
      'narration': 'Reply $n.',
    });
    snapshots.add({
      'id': '$campaign-s$n',
      'campaign_id': campaign,
      'sequence': n,
      'created_at': '2026-12-0${n}T00:00:00Z',
      'state': _stateAt(campaign, n).toJson(),
    });
    await db.put(EngineTables.journalEntries, '$campaign-j$n', {
      'id': '$campaign-j$n',
      'campaign_id': campaign,
      'turn_id': '$campaign-t$n',
      'text': 'Entry $n.',
    });
    await db.put(
      EngineTables.outlines,
      '$campaign:outline:$n',
      _outline(campaign, n),
    );
  }
  for (final snapshot in compactedSnapshots(snapshots)) {
    await db.put('snapshots', snapshot['id'] as String, snapshot);
  }
  final now = _stateAt(campaign, turns);
  for (final (table, rows) in [
    (EngineTables.npcStates, now.npcStates),
    (EngineTables.mechanicalStates, now.mechanicalStates),
    (EngineTables.campaignFacts, now.campaignFacts),
  ]) {
    for (final row in rows) {
      await db.put(table, row['id'] as String, row);
    }
  }
  await db.put(EngineTables.campaignFacts, '$campaign:lore', {
    ..._fact(campaign, 99),
    'id': '$campaign:lore',
    'lore': {'source': 'card', 'entry': 'Old Harbour'},
  });
  await db.put('recaps', campaign, {
    'campaign_id': campaign,
    'summary': 'Recap through $turns.',
    'through_sequence': turns,
  });
  await db.put(EngineTables.storySummaries, '$campaign:story-summary', {
    'id': '$campaign:story-summary',
    'campaign_id': campaign,
    'summary': 'Summary through $turns.',
    'through_sequence': turns,
    'through_turn_id': '$campaign-t$turns',
  });
  for (final key in CampaignSettingKeys.all) {
    await db.putSetting(key.of(campaign), {'for': campaign});
  }
}

/// Campaign [campaign]'s rows in every table, sorted by ID, and its
/// settings: what a restore may change.
Future<Map<String, Object?>> _dump(LocalDatabaseApi db, String campaign) async {
  int byId(Map<String, dynamic> a, Map<String, dynamic> b) =>
      '${a['id']}'.compareTo('${b['id']}');
  return {
    'campaign': await db.get('campaigns', campaign),
    for (final table in _campaignTables)
      table: (await db.listCampaignItems(table, campaign))..sort(byId),
    for (final key in CampaignSettingKeys.all)
      key.of(campaign): await db.getSetting<Object>(key.of(campaign)),
  };
}

Future<List<Object?>> _ids(
  LocalDatabaseApi db,
  String table,
  String campaign,
) async =>
    [for (final row in await db.listCampaignItems(table, campaign)) row['id']]
      ..sort((a, b) => '$a'.compareTo('$b'));

Future<Object?> _row(LocalDatabaseApi db, String table, String id) async =>
    await db.get(table, id);

void main() {
  useIsolatedAppStorage(perTest: true, prefix: 'azerpg-contract');
  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database (SQLite)': LocalDatabase.open,
    'test double (MemoryDatabase)': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi db;

      setUp(() async => db = await open());
      tearDown(() => db.close());

      group('restoreCampaignTo', () {
        setUp(() async {
          await _seed(db, _c1);
          await _seed(db, _c2);
        });

        test(
          'removes later turns and snapshots; the kept one is whole',
          () async {
            await db.restoreCampaignTo(_c1, 2);

            expect(await _ids(db, 'turns', _c1), ['$_c1-t1', '$_c1-t2']);
            final snapshots = await db.listCampaignItems('snapshots', _c1);
            expect([for (final s in snapshots) s['sequence']], [1, 2]);
            // Snapshot 2 kept only its changes (#564); as the latest, it is
            // whole again, with the state it kept.
            final kept = snapshots.last;
            expect(kept.containsKey('changes'), isFalse);
            expect(kept['state'], _stateAt(_c1, 2).toJson());
            expect(snapshots.first.containsKey('changes'), isTrue);
          },
        );

        test('puts back the engine state the snapshot kept', () async {
          await db.restoreCampaignTo(_c1, 2);

          expect(
            (await _row(db, EngineTables.npcStates, '$_c1:npc')
                as Map)['state'],
            {'mood': 2},
          );
          expect(
            (await _row(db, EngineTables.mechanicalStates, '$_c1:pc')
                as Map)['state'],
            {'hit_points_current': 2},
          );
          expect(await _ids(db, EngineTables.outlines, _c1), [
            '$_c1:outline:1',
            '$_c1:outline:2',
          ]);
          // A fact play made later goes; lore stays (#554).
          expect(await _ids(db, EngineTables.campaignFacts, _c1), [
            '$_c1:fact1',
            '$_c1:fact2',
            '$_c1:lore',
          ]);
        });

        test(
          'drops the removed turns\' journal entries and the recap',
          () async {
            await db.restoreCampaignTo(_c1, 2);

            expect(await _ids(db, EngineTables.journalEntries, _c1), [
              '$_c1-j1',
              '$_c1-j2',
            ]);
            expect(await db.listCampaignItems('recaps', _c1), isEmpty);
          },
        );

        test('drops a story summary that covers removed turns', () async {
          await db.restoreCampaignTo(_c1, 2);
          expect(
            await db.listCampaignItems(EngineTables.storySummaries, _c1),
            isEmpty,
          );
        });

        test('goes back to the summary before one that is dropped', () async {
          Map<String, dynamic> through(int turn) => {
            'summary': 'Summary through $turn.',
            'through_sequence': turn,
            'through_turn_id': '$_c1-t$turn',
          };
          final id = '$_c1:story-summary';
          await db.put(EngineTables.storySummaries, id, {
            'id': id,
            'campaign_id': _c1,
            ...through(3),
            'earlier': [through(1), through(2)],
            'failures': 1,
            'last_attempt_sequence': 3,
          });
          await db.restoreCampaignTo(_c1, 2);
          expect(await db.listCampaignItems(EngineTables.storySummaries, _c1), [
            {
              'id': id,
              'campaign_id': _c1,
              ...through(2),
              'earlier': [through(1)],
            },
          ]);
        });

        test(
          'keeps an earlier story summary, with its failed attempts',
          () async {
            final summary = {
              'id': '$_c1:story-summary',
              'campaign_id': _c1,
              'summary': 'Summary through 1.',
              'through_sequence': 1,
              'through_turn_id': '$_c1-t1',
              'failures': 1,
              'last_attempt_sequence': 3,
            };
            await db.put(
              EngineTables.storySummaries,
              '$_c1:story-summary',
              summary,
            );
            await db.restoreCampaignTo(_c1, 2);
            expect(
              await db.listCampaignItems(EngineTables.storySummaries, _c1),
              [summary],
            );
          },
        );

        test(
          'drops failed attempts made after the kept turns (#500)',
          () async {
            Map<String, dynamic> failed(int last) => {
              'id': '$_c1:story-summary',
              'campaign_id': _c1,
              'summary': '',
              'through_sequence': 0,
              'through_turn_id': '',
              'failures': 2,
              'last_attempt_sequence': last,
            };
            await db.put(
              EngineTables.storySummaries,
              '$_c1:story-summary',
              failed(3),
            );
            await db.restoreCampaignTo(_c1, 2);
            expect(
              await db.listCampaignItems(EngineTables.storySummaries, _c1),
              isEmpty,
            );

            await db.put(
              EngineTables.storySummaries,
              '$_c1:story-summary',
              failed(1),
            );
            await db.restoreCampaignTo(_c1, 1);
            expect(
              await db.listCampaignItems(EngineTables.storySummaries, _c1),
              [failed(1)],
            );
          },
        );

        test(
          'keeps the player\'s own pin choices on the facts (#554)',
          () async {
            await db.put(EngineTables.campaignFacts, '$_c1:fact1', {
              ..._fact(_c1, 1),
              'player_unpinned': true,
            });
            await db.restoreCampaignTo(_c1, 2);
            expect(
              (await _row(db, EngineTables.campaignFacts, '$_c1:fact1')
                  as Map)['player_unpinned'],
              isTrue,
            );
          },
        );

        test('puts back lore the campaign no longer has', () async {
          final lore = {
            ..._fact(_c1, 50),
            'id': '$_c1:lore-kept',
            'lore': {'source': 'card', 'entry': 'Kept'},
          };
          final state = _stateAt(_c1, 2);
          await db.put('snapshots', '$_c1-s2', {
            'id': '$_c1-s2',
            'campaign_id': _c1,
            'sequence': 2,
            'created_at': '2026-12-02T00:00:00Z',
            'state': {
              ...state.toJson(),
              'campaign_facts': [...state.campaignFacts, lore],
            },
          });
          // Snapshot 2 also kept a lore fact the campaign has since lost.
          await db.restoreCampaignTo(_c1, 2);
          expect(
            await _row(db, EngineTables.campaignFacts, '$_c1:lore-kept'),
            lore,
          );
        });

        test(
          'puts back the house rules the turns were played under (#670)',
          () async {
            await db.restoreCampaignTo(_c1, 2);
            expect(
              campaignHouseRules(await db.get('campaigns', _c1)),
              'Rule 2.',
            );
          },
        );

        test(
          'keeps house rules the player changed after the last turn',
          () async {
            await db.put(
              'campaigns',
              _c1,
              campaignWithHouseRules(
                (await db.get('campaigns', _c1))!,
                'Changed by hand.',
              ),
            );
            await db.restoreCampaignTo(_c1, 2);
            expect(
              campaignHouseRules(await db.get('campaigns', _c1)),
              'Changed by hand.',
            );
          },
        );

        test(
          'clears the history and pending turn, keeps preferences (#555)',
          () async {
            await db.restoreCampaignTo(_c1, 2);
            for (final key in CampaignSettingKeys.all) {
              final cleared =
                  key.effects[CampaignKeyOperation.restore] ==
                  CampaignKeyEffect.clear;
              expect(
                await db.getSetting<Object>(key.of(_c1)),
                cleared ? isNull : {'for': _c1},
                reason: key.of(_c1),
              );
            }
          },
        );

        test('leaves every other campaign as it was', () async {
          final before = await _dump(db, _c2);
          await db.restoreCampaignTo(_c1, 1);
          expect(await _dump(db, _c2), before);
        });

        test('skips a snapshot row of another campaign (#556)', () async {
          final state = _stateAt(_c1, 2).toJson();
          final intruder = {
            'id': '$_c2:pc',
            'campaign_id': _c2,
            'character_id': '$_c2-pc',
            'state': {'hit_points_current': -5},
          };
          await db.put('snapshots', '$_c1-s2', {
            'id': '$_c1-s2',
            'campaign_id': _c1,
            'sequence': 2,
            'created_at': '2026-12-02T00:00:00Z',
            'state': {
              ...state,
              'mechanical_states': [
                ...state['mechanical_states'] as List,
                intruder,
              ],
            },
          });
          final c2 = await _row(db, EngineTables.mechanicalStates, '$_c2:pc');
          await db.restoreCampaignTo(_c1, 2);
          expect(await _row(db, EngineTables.mechanicalStates, '$_c2:pc'), c2);
        });

        test(
          'before the first turn, uses the saved start state (#546)',
          () async {
            await db.applyChanges(
              LocalChanges(
                deletedRows: [
                  for (var n = 1; n <= 3; n++)
                    (table: 'snapshots', id: '$_c1-s$n'),
                ],
                settings: {
                  CampaignStartState.key(_c1): CampaignStartState.value(
                    firstTurnId: '$_c1-t1',
                    state: const SnapshotState(
                      npcStates: [
                        {
                          'id': '$_c1:npc',
                          'campaign_id': _c1,
                          'character_id': '$_c1-npc',
                          'state': {'mood': 0},
                        },
                      ],
                    ),
                  ),
                },
              ),
            );

            await db.restoreCampaignTo(_c1, 0);

            expect(await db.listCampaignItems('turns', _c1), isEmpty);
            expect(
              (await _row(db, EngineTables.npcStates, '$_c1:npc')
                  as Map)['state'],
              {'mood': 0},
            );
            expect(
              await db.listCampaignItems(EngineTables.mechanicalStates, _c1),
              isEmpty,
            );
            expect(await _ids(db, EngineTables.campaignFacts, _c1), [
              '$_c1:lore',
            ]);
            // The start state is kept for the next first turn (#546).
            expect(
              await db.getSetting<Object>(CampaignStartState.key(_c1)),
              isNotNull,
            );
          },
        );

        test(
          'a start state saved before another first turn is not used',
          () async {
            await db.applyChanges(
              LocalChanges(
                deletedRows: [
                  for (var n = 1; n <= 3; n++)
                    (table: 'snapshots', id: '$_c1-s$n'),
                ],
                settings: {
                  CampaignStartState.key(_c1): CampaignStartState.value(
                    firstTurnId: 'another-turn',
                    state: const SnapshotState(
                      npcStates: [
                        {
                          'id': '$_c1:npc',
                          'campaign_id': _c1,
                          'character_id': '$_c1-npc',
                          'state': {'mood': 0},
                        },
                      ],
                    ),
                  ),
                },
              ),
            );

            await db.restoreCampaignTo(_c1, 0);

            expect(
              await db.listCampaignItems(EngineTables.npcStates, _c1),
              isEmpty,
            );
          },
        );

        test('rolls back places from play and repairs links to them', () async {
          final played = LocationRows.of(
            _c1,
            Location.validate({
              'id': _uuid(1),
              'name': 'The Causeway',
              'kind': 'wilderness',
              'visibility': 'player',
              'discovery': 'visited',
              'source': 'play',
              'source_turn_id': '$_c1-t3',
              'created_at': '2026-12-03T00:00:00Z',
              'updated_at': '2026-12-03T00:00:00Z',
            }),
          );
          final made = LocationRows.of(
            _c1,
            Location.validate({
              'id': _uuid(2),
              'name': 'Ferry Landing',
              'links': [
                {'to': _uuid(1), 'direction': 'north', 'distance': 'near'},
              ],
              'source': 'player',
              'created_at': '2026-12-03T00:00:00Z',
              'updated_at': '2026-12-03T00:00:00Z',
            }),
          );
          await db.applyChanges(LocalChanges(rows: [played, made]));

          await db.restoreCampaignTo(_c1, 2);

          expect(await _ids(db, EngineTables.locations, _c1), [made.id]);
          final landing =
              await _row(db, EngineTables.locations, made.id) as Map;
          expect((landing['location'] as Map)['links'] ?? const [], isEmpty);
        });
      });

      group('listCampaignFields', () {
        setUp(() async {
          for (final (id, sequence) in [('b', 2), ('a', 1), ('c', 3)]) {
            await db.put('turns', id, {
              'id': id,
              'campaign_id': _c1,
              'sequence': sequence,
              'object': {'n': sequence},
              'list': [sequence],
              'flag': sequence.isOdd,
              if (sequence != 2) 'text': 'Turn $sequence',
            });
          }
          await db.put('turns', 'other', {
            'id': 'other',
            'campaign_id': _c2,
            'sequence': 1,
          });
        });

        test('reads the fields, in sequence order, of one campaign', () async {
          expect(
            await db.listCampaignFields('turns', _c1, const [
              'sequence',
              'object',
              'list',
              'flag',
              'text',
            ]),
            [
              {
                'sequence': 1,
                'object': {'n': 1},
                'list': [1],
                'flag': true,
                'text': 'Turn 1',
              },
              {
                'sequence': 2,
                'object': {'n': 2},
                'list': [2],
                'flag': false,
              },
              {
                'sequence': 3,
                'object': {'n': 3},
                'list': [3],
                'flag': true,
                'text': 'Turn 3',
              },
            ],
          );
        });

        test('leaves out a field no row has', () async {
          expect(await db.listCampaignFields('turns', _c1, const ['missing']), [
            {},
            {},
            {},
          ]);
        });

        test('refuses a name that is not a field', () async {
          expect(
            () => db.listCampaignFields('turns', _c1, const ['a.b']),
            throwsArgumentError,
          );
        });
      });

      group('campaignIdsOf', () {
        test(
          'names each ID\'s campaign, over more IDs than one query takes',
          () async {
            final count = maxIdsPerQuery + 20;
            await db.applyChanges(
              LocalChanges(
                rows: [
                  for (var i = 0; i < count; i++)
                    (
                      table: 'turns',
                      id: 'turn-$i',
                      payload: {
                        'id': 'turn-$i',
                        'campaign_id': i.isEven ? _c1 : _c2,
                        'sequence': i + 1,
                      },
                    ),
                ],
              ),
            );

            final owners = await db.campaignIdsOf('turns', [
              for (var i = 0; i < count; i++) 'turn-$i',
              'unknown',
            ]);

            expect(owners, hasLength(count));
            expect(owners['turn-0'], _c1);
            expect(owners['turn-${count - 1}'], _c2);
            expect(owners.containsKey('unknown'), isFalse);
          },
        );
      });
    });
  }

  test('both databases leave a restored campaign exactly the same', () async {
    final sqlite = await LocalDatabase.open();
    addTearDown(sqlite.close);
    final memory = MemoryDatabase();
    for (final db in [sqlite, memory]) {
      await _seed(db, _c1, turns: 5);
      await db.restoreCampaignTo(_c1, 3);
    }
    expect(await _dump(sqlite, _c1), await _dump(memory, _c1));
    for (final db in [sqlite, memory]) {
      await db.restoreCampaignTo(_c1, 1);
    }
    expect(await _dump(sqlite, _c1), await _dump(memory, _c1));
  });
}
