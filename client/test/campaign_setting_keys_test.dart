// Every per-campaign settings key is declared in one place, with an effect
// for each operation (#583). The expected table below is the behaviour of
// #555 and #562; a new key must be added to the registry and to it.
import 'package:azerpg_client/services/campaign_setting_keys.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/portable/safety_copies.dart';
import 'package:flutter_test/flutter_test.dart';

import 'campaign_portability_test.dart' show seedCampaign, seedEngineState;
import 'support/app_storage.dart';
import 'support/memory_database.dart';

const _clear = CampaignKeyEffect.clear;
const _keep = CampaignKeyEffect.keep;
const _carry = CampaignKeyEffect.carry;

/// The effects, in the order delete, replace, restore, safety copy.
final _expected = <String, (CampaignSettingKey, List<CampaignKeyEffect>)>{
  'campaign_history_': (
    CampaignSettingKeys.history,
    [_clear, _clear, _clear, _keep],
  ),
  'campaign_pending_': (
    CampaignSettingKeys.pending,
    [_clear, _clear, _clear, _keep],
  ),
  'director_mode:': (
    CampaignSettingKeys.directorMode,
    [_clear, _keep, _keep, _keep],
  ),
  'npc_intent:': (CampaignSettingKeys.npcIntent, [_clear, _keep, _keep, _keep]),
  'narration_variety:': (
    CampaignSettingKeys.narrationVariety,
    [_clear, _keep, _keep, _keep],
  ),
  'outline_judge:': (
    CampaignSettingKeys.outlineJudge,
    [_clear, _keep, _keep, _keep],
  ),
  'narration_check:': (
    CampaignSettingKeys.narrationCheck,
    [_clear, _keep, _keep, _keep],
  ),
  'encounters:': (
    CampaignSettingKeys.encounters,
    [_clear, _keep, _keep, _keep],
  ),
  'encounter_request:': (
    CampaignSettingKeys.encounterRequest,
    [_clear, _clear, _clear, _keep],
  ),
  'model_defaults_dismissed:': (
    CampaignSettingKeys.defaultsDismissed,
    [_clear, _keep, _keep, _keep],
  ),
  'campaign_start_state_': (
    CampaignSettingKeys.startState,
    [_clear, _keep, _keep, _carry],
  ),
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  useIsolatedAppStorage(perTest: true, prefix: 'azerpg-campaign-keys');

  test('key strings are unchanged', () {
    for (final MapEntry(key: prefix, value: (key, _)) in _expected.entries) {
      expect(key.of('c1'), '${prefix}c1');
    }
    expect(CampaignSettingKeys.all, hasLength(_expected.length));
  });

  test('every key declares every operation', () {
    for (final key in CampaignSettingKeys.all) {
      expect(key.effects.keys, unorderedEquals(CampaignKeyOperation.values));
    }
  });

  test('the effects are the documented table', () {
    for (final MapEntry(key: prefix, value: (key, effects))
        in _expected.entries) {
      expect(
        [for (final op in CampaignKeyOperation.values) key.effects[op]],
        effects,
        reason: prefix,
      );
    }
  });

  test('clearedBy and carriedBySafetyCopy follow the effects', () {
    String k(CampaignSettingKey key) => key.of('c1');
    final play = {
      k(CampaignSettingKeys.history),
      k(CampaignSettingKeys.pending),
      k(CampaignSettingKeys.encounterRequest),
    };
    expect(
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.delete, 'c1'),
      CampaignSettingKeys.all.map(k).toSet(),
    );
    expect(
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.replace, 'c1'),
      play,
    );
    expect(
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.restore, 'c1'),
      play,
    );
    expect(
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.safetyCopy, 'c1'),
      isEmpty,
    );
    expect(CampaignSettingKeys.carriedBySafetyCopy, [
      CampaignSettingKeys.startState,
    ]);
  });

  test('only a safety copy may carry', () {
    expect(
      () => CampaignSettingKey(
        of: (id) => id,
        effects: {
          for (final op in CampaignKeyOperation.values)
            op: CampaignKeyEffect.carry,
        },
      ),
      throwsA(isA<AssertionError>()),
    );
  });

  final databases = <String, Future<LocalDatabaseApi> Function()>{
    'device database': LocalDatabase.open,
    'test double': () async => MemoryDatabase(),
  };

  for (final MapEntry(key: name, value: open) in databases.entries) {
    group(name, () {
      late LocalDatabaseApi database;

      Object valueOf(CampaignSettingKey key, String id) => {
        'seeded': key.of(id),
      };

      Future<void> seed(LocalDatabaseApi db, String id) async {
        await seedCampaign(db, id, turns: 3, title: 'Campaign $id');
        await seedEngineState(db, id, turns: 3);
        for (final key in CampaignSettingKeys.all) {
          await db.putSetting(key.of(id), valueOf(key, id));
        }
      }

      setUp(() async {
        database = await open();
        await seed(database, 'c1');
        await seed(database, 'c2');
      });
      tearDown(() => database.close());

      Future<void> expectOutcome(
        CampaignKeyOperation operation, {
        bool afterBringBack = false,
      }) async {
        for (final (key, effects) in _expected.values) {
          final effect = effects[operation.index];
          final stored = await database.getSetting<Object>(key.of('c1'));
          // After a delete, a safety copy brings back only what it carries.
          final gone = afterBringBack ? effect != _carry : effect == _clear;
          if (gone) {
            expect(stored, isNull, reason: '${key.of('c1')} $operation');
          } else {
            expect(stored, valueOf(key, 'c1'), reason: key.of('c1'));
          }
          // The other campaign is untouched.
          expect(
            await database.getSetting<Object>(key.of('c2')),
            valueOf(key, 'c2'),
            reason: key.of('c2'),
          );
        }
      }

      test('delete', () async {
        await CampaignDeleter(database).delete('c1');
        await expectOutcome(CampaignKeyOperation.delete);
      });

      test('Replace', () async {
        final other = MemoryDatabase();
        await seed(other, 'c1');
        final porter = CampaignPorter(database);
        await porter.apply(
          await porter.plan(
            CampaignBundle.decode(await CampaignPorter(other).export(['c1'])),
          ),
          choices: {'c1': ImportChoice.replace},
        );
        await expectOutcome(CampaignKeyOperation.replace);
      });

      test('restore', () async {
        await database.restoreCampaignTo('c1', 1);
        await expectOutcome(CampaignKeyOperation.restore);
      });

      test('safety copy: delete, then bring back', () async {
        final copies = SafetyCopies(database, newId: () => 'copy-1');
        await CampaignDeleter(database, safetyCopies: copies).delete('c1');
        await copies.bringBack('copy-1');
        await expectOutcome(
          CampaignKeyOperation.safetyCopy,
          afterBringBack: true,
        );
      });
    });
  }
}
