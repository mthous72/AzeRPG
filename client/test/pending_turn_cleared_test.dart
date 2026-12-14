// A snapshot restore and a Replace import clear the campaign's cached
// history and pending turn, so reopening it does not offer an old action
// again; director mode and the player's other preferences are kept. A
// Merge import is unchanged (#555).
import 'package:azerpg_client/services/campaign_setting_keys.dart';
import 'package:azerpg_client/services/campaigns/campaign_deleter.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/conversation/conversation_controller.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/local_turn_store.dart';
import 'package:azerpg_client/services/turns/offline_turn_provider.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_storage.dart';
import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const _campaignId = 'c';
const _interrupted = 'A previous turn was interrupted. Retry to recover it.';

/// Saves [count] played turns of [_campaignId] in [database], `t1` on.
Future<void> _seed(LocalDatabaseApi database, int count) async {
  await saveCampaignRows(database, _campaignId);
  final store = LocalTurnStore(database, recapLabel: 'Recap');
  for (var n = 1; n <= count; n++) {
    await store.saveTurn(
      campaignId: _campaignId,
      existing: await store.listTurns(_campaignId),
      id: 't$n',
      playerInput: 'Action $n',
      narration: 'Result $n.',
    );
  }
}

/// Leaves a turn [turnId] pending on [database], as a turn that failed and
/// was not dismissed does, and sets the player's preferences.
Future<void> _leavePending(
  LocalDatabaseApi database, {
  String turnId = 'lost',
}) async {
  final cache = ConversationCache(DatabaseCacheStore(database), _campaignId);
  final turn = (turnId: turnId, input: 'Open the door');
  await cache.savePending(turn);
  await cache.saveHistory(
    ConversationHistory(messages: const [], recap: '', pending: turn),
  );
  await DirectorModeStore(database).set(_campaignId, on: true);
  await database.putSetting(
    DefaultModelsService.dismissedKey(_campaignId),
    'fingerprint',
  );
}

/// The campaign opened on [database], as the play screen opens it.
Future<ConversationController> _open(LocalDatabaseApi database) async {
  final controller = ConversationController(
    campaignId: _campaignId,
    streamClient: TurnStreamClient.withProvider(
      OfflineTurnProvider(store: LocalTurnStore(database, recapLabel: 'Recap')),
      mode: ProviderMode.offline,
    ),
    cache: ConversationCache(DatabaseCacheStore(database), _campaignId),
  );
  addTearDown(controller.dispose);
  await controller.reload();
  return controller;
}

/// Exports [_campaignId] from a device that played [turns] turns.
Future<CampaignBundle> _bundle(int turns) async {
  final other = MemoryDatabase();
  await _seed(other, turns);
  return CampaignBundle.decode(
    await CampaignPorter(other).export([_campaignId]),
  );
}

Future<void> _import(
  LocalDatabaseApi database,
  ImportChoice choice, {
  int turns = 2,
}) async {
  final porter = CampaignPorter(database);
  await porter.apply(
    await porter.plan(await _bundle(turns)),
    choices: {_campaignId: choice},
  );
}

Future<void> _expectPreferencesKept(LocalDatabaseApi database) async {
  expect(await DirectorModeStore(database).isOn(_campaignId), isTrue);
  expect(
    await database.getSetting<String>(
      DefaultModelsService.dismissedKey(_campaignId),
    ),
    'fingerprint',
  );
}

void main() {
  final storage = useIsolatedAppStorage(perTest: true, prefix: 'azerpg-555-');

  test('the deleter and the restore clear the same play keys', () {
    expect(
      CampaignDeleter.changesFor(_campaignId).deletedSettings,
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.delete, _campaignId),
    );
    expect(
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.restore, _campaignId),
      {
        ConversationCache.historyKey(_campaignId),
        ConversationCache.pendingKey(_campaignId),
      },
    );
    expect(
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.replace, _campaignId),
      CampaignSettingKeys.clearedBy(CampaignKeyOperation.restore, _campaignId),
    );
  });

  for (final (name, openDatabase)
      in <(String, Future<LocalDatabaseApi> Function())>[
    ('memory database', () async => MemoryDatabase()),
    (
      'local database',
      () async {
        expect(storage.dir.existsSync(), isTrue);
        final database = await LocalDatabase.open();
        addTearDown(database.close);
        return database;
      },
    ),
  ]) {
    group('on the $name', () {
      late LocalDatabaseApi database;

      setUp(() async {
        database = await openDatabase();
      });

      test('a pending turn is offered again when nothing changed', () async {
        await _seed(database, 2);
        await _leavePending(database);

        final controller = await _open(database);
        expect(controller.errorMessage, _interrupted);
        expect(controller.canRetry, isTrue);
      });

      test(
        'a restore clears the pending turn and keeps director mode',
        () async {
          await _seed(database, 3);
          await _leavePending(database);

          await database.restoreCampaignTo(_campaignId, 1);

          for (final key in CampaignSettingKeys.clearedBy(
            CampaignKeyOperation.restore,
            _campaignId,
          )) {
            expect(await database.getSetting<String>(key), isNull, reason: key);
          }
          await _expectPreferencesKept(database);
          final controller = await _open(database);
          expect(controller.errorMessage, isNull);
          expect(controller.status, TurnStatus.ready);
          expect(controller.canRetry, isFalse);
          expect(controller.messages.map((m) => m.text), [
            'Action 1',
            'Result 1.',
          ]);
        },
      );

      test(
        'a Replace import clears the pending turn and keeps director mode',
        () async {
          await _seed(database, 3);
          await _leavePending(database);

          await _import(database, ImportChoice.replace);

          for (final key in CampaignSettingKeys.clearedBy(
            CampaignKeyOperation.replace,
            _campaignId,
          )) {
            expect(await database.getSetting<String>(key), isNull, reason: key);
          }
          await _expectPreferencesKept(database);
          final controller = await _open(database);
          expect(controller.errorMessage, isNull);
          expect(controller.status, TurnStatus.ready);
          expect(controller.canRetry, isFalse);
        },
      );

      test(
          'a Merge keeps the pending turn; reopening drops it when the file '
          'brings its ID', () async {
        await _seed(database, 1);
        await _leavePending(database, turnId: 't2');

        await _import(database, ImportChoice.merge);

        // A merge does not touch the play keys...
        expect(
          await database.getSetting<String>(
            ConversationCache.pendingKey(_campaignId),
          ),
          isNotNull,
        );
        await _expectPreferencesKept(database);
        // ...the reload finds the turn saved and drops it, as before.
        final controller = await _open(database);
        expect(controller.errorMessage, isNull);
        expect(controller.status, TurnStatus.ready);
        expect(controller.canRetry, isFalse);
        expect(
          await ConversationCache(
            DatabaseCacheStore(database),
            _campaignId,
          ).readPending(),
          (turnId: null, input: null),
        );
      });
    });
  }
}
