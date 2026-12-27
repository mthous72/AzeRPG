// The models that refused an Explicit mode turn (#700): the device setting,
// the warning under the model pickers and in a campaign's content limits,
// clearing it, and that no export, backup or safety copy carries it.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show ContentLimits;
import 'package:azerpg_client/screens/widgets/campaign_model_panel.dart';
import 'package:azerpg_client/screens/widgets/play/play_panels.dart';
import 'package:azerpg_client/explicit/refusal_flag_notice.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/settings/explicit_mode_store.dart';
import 'package:azerpg_client/services/settings/refusal_flag_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/model_router.dart';

/// A store whose saves fail, as a full disk would.
class _UnsavableDatabase extends MemoryDatabase {
  @override
  Future<void> putSetting(String key, Object value) =>
      throw StateError('disk full');
}

/// A store whose reads fail.
class _UnreadableDatabase extends MemoryDatabase {
  @override
  Future<T?> getSetting<T>(String key) => throw StateError('unreadable');
}

void main() {
  group('the store', () {
    test('starts with no flags', () async {
      final store = RefusalFlagStore(MemoryDatabase());
      await store.load();
      expect(store.flagged, isEmpty);
      expect(store.isFlagged('groq', 'llama'), isFalse);
    });

    test('flags and clears a provider and model, and keeps them', () async {
      final database = MemoryDatabase();
      final store = RefusalFlagStore(database);
      await store.flag('groq', 'llama');
      await store.flag('groq', 'llama');
      await store.flag('openrouter', 'a/b');
      expect(store.isFlagged('groq', 'llama'), isTrue);
      expect(store.isFlagged('groq', 'other'), isFalse);
      expect(store.isFlagged('mistral', 'llama'), isFalse);
      expect(database.settings[RefusalFlagStore.key], {
        'groq': ['llama'],
        'openrouter': ['a/b'],
      });

      final reopened = RefusalFlagStore(database);
      await reopened.load();
      expect(reopened.isFlagged('openrouter', 'a/b'), isTrue);

      await reopened.clear('groq', 'llama');
      expect(reopened.isFlagged('groq', 'llama'), isFalse);
      expect(database.settings[RefusalFlagStore.key], {
        'openrouter': ['a/b'],
      });
    });

    test('ignores blank names and unreadable values', () async {
      final database = MemoryDatabase()
        ..settings[RefusalFlagStore.key] = {
          'groq': ['llama', 3, ''],
          '': ['x'],
          'bad': 'text',
        };
      final store = RefusalFlagStore(database);
      await store.load();
      expect(store.flagged.map((f) => '${f.provider}/${f.model}'), [
        'groq/llama',
      ]);
      await store.flag('', 'm');
      await store.flag('p', '');
      expect(store.flagged, hasLength(1));
      database.settings[RefusalFlagStore.key] = 'not a map';
      final other = RefusalFlagStore(database);
      await other.load();
      expect(other.flagged, isEmpty);
    });

    test('never throws when reading or saving fails', () async {
      final unreadable = RefusalFlagStore(_UnreadableDatabase());
      await unreadable.load();
      expect(unreadable.flagged, isEmpty);

      final unsavable = RefusalFlagStore(_UnsavableDatabase());
      await unsavable.flag('groq', 'llama');
      // Still shown for the session, so the warning is not lost.
      expect(unsavable.isFlagged('groq', 'llama'), isTrue);
      await unsavable.clear('groq', 'llama');
      expect(unsavable.isFlagged('groq', 'llama'), isFalse);
    });
  });

  group('never exported or backed up', () {
    test('is in neither list of settings a bundle carries', () {
      expect(
        CampaignBundle.portableSettings,
        isNot(contains(RefusalFlagStore.key)),
      );
      expect(
        CampaignBundle.backupSettings,
        isNot(contains(RefusalFlagStore.key)),
      );
    });

    test('an export, a backup and a safety copy hold no flag', () async {
      final database = MemoryDatabase();
      const campaignId = 'c1';
      await saveCampaignRows(database, campaignId);
      final store = RefusalFlagStore(database);
      await store.flag('zzprovider', 'zzmodel-that-refused');
      final porter = CampaignPorter(database);

      final files = {
        'export': (await porter.exportFile([campaignId])).bytes,
        'backup': (await porter.backupFile()).bytes,
        'safety copy': (await porter.exportFile(
          [campaignId],
          allSnapshots: true,
          compactSnapshots: true,
        )).bytes,
      };
      for (final MapEntry(key: name, value: bytes) in files.entries) {
        final text = utf8.decode(bytes, allowMalformed: true);
        expect(text, isNot(contains('zzmodel-that-refused')), reason: name);
        expect(text, isNot(contains('zzprovider')), reason: name);
        expect(text, isNot(contains(RefusalFlagStore.key)), reason: name);
        final bundle = CampaignBundle.decode(bytes);
        expect(
          bundle.settings.keys,
          isNot(contains(RefusalFlagStore.key)),
          reason: name,
        );
      }
    });

    test('a restored backup leaves the flags of the device alone', () async {
      final phone = MemoryDatabase();
      await RefusalFlagStore(phone).flag('groq', 'llama');
      final bytes = (await CampaignPorter(phone).backupFile()).bytes;

      final laptop = MemoryDatabase();
      final porter = CampaignPorter(laptop);
      await porter.apply(await porter.plan(CampaignBundle.decode(bytes)));
      expect(laptop.settings, isNot(contains(RefusalFlagStore.key)));
    });
  });

  group('the notice', () {
    Future<RefusalFlagStore> pump(
      WidgetTester tester,
      MemoryDatabase database,
    ) async {
      final store = RefusalFlagStore(database);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RefusalFlagNotice(
              store: store,
              provider: 'groq',
              model: 'llama',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets('shows nothing when the model is not flagged', (tester) async {
      await pump(tester, MemoryDatabase());
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
    });

    testWidgets('shows nothing when the flags cannot be read', (tester) async {
      await pump(tester, _UnreadableDatabase());
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('warns, is labelled, and clears the flag', (tester) async {
      final database = MemoryDatabase()
        ..settings[RefusalFlagStore.key] = {
          'groq': ['llama'],
        };
      final handle = tester.ensureSemantics();
      final store = await pump(tester, database);
      expect(find.text(RefusalFlagNotice.pickerMessage), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Refused Explicit mode warning')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('refusal-flag-clear')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
      expect(store.isFlagged('groq', 'llama'), isFalse);
      expect(database.settings[RefusalFlagStore.key], <String, dynamic>{});
      handle.dispose();
    });

    testWidgets('clears the warning even if the save fails', (tester) async {
      final database = _UnsavableDatabase()
        ..settings[RefusalFlagStore.key] = {
          'groq': ['llama'],
        };
      await pump(tester, database);
      await tester.tap(find.byKey(const Key('refusal-flag-clear')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('on the model screen', () {
    late InMemorySecureKeyStore keys;

    setUp(() async {
      keys = InMemorySecureKeyStore();
      await keys.writeProviderKey('groq', 'gsk-test');
    });

    Future<RefusalFlagStore> open(
      WidgetTester tester, {
      required String model,
      required Map<String, Object> flags,
    }) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final database = MemoryDatabase()..settings[RefusalFlagStore.key] = flags;
      final store = RefusalFlagStore(database);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CampaignModelPanel(
                onSave: (_) {},
                current: CampaignModelSettings(provider: 'groq', model: model),
                router: testRouter(keys, refusalFlags: store),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return store;
    }

    testWidgets(
      tags: 'explicit-mode',
      'warns under a flagged model and clears it',
      (tester) async {
        final store = await open(
          tester,
          model: 'vision-1',
          flags: {
            'groq': ['vision-1'],
          },
        );
        expect(find.byKey(const Key('refusal-flag-message')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('refusal-flag-clear')));
        await tester.tap(find.byKey(const Key('refusal-flag-clear')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
        expect(store.flagged, isEmpty);
      },
    );

    testWidgets('says nothing under a model that is not flagged', (
      tester,
    ) async {
      await open(
        tester,
        model: 'llama-3.3-70b',
        flags: {
          'groq': ['vision-1'],
        },
      );
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
    });
  });

  group("in a campaign's content limits", () {
    Future<void> open(
      WidgetTester tester, {
      required bool explicit,
      required bool flagged,
    }) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final database = MemoryDatabase()
        ..settings[RefusalFlagStore.key] = {
          if (flagged) 'groq': ['llama'],
        };
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: ContentLimitsPanel(
                onSave: (_) {},
                current: ContentLimits(explicitMode: explicit),
                explicitMode: ExplicitModeStore(database),
                refusals: RefusalFlagStore(database),
                storyModel: const ModelChoice(provider: 'groq', model: 'llama'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets(
      tags: 'explicit-mode',
      'warns when Explicit mode is on and the model is flagged',
      (tester) async {
        await open(tester, explicit: true, flagged: true);
        expect(find.text(RefusalFlagNotice.campaignMessage), findsOneWidget);
        // A warning, never a block: Save is still there and enabled.
        final save = tester.widget<TextButton>(
          find.byKey(const Key('content-limits-save')),
        );
        expect(save.onPressed, isNotNull);
      },
    );

    testWidgets('is silent with Explicit mode off', (tester) async {
      await open(tester, explicit: false, flagged: true);
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
    });

    testWidgets('is silent when the model is not flagged', (tester) async {
      await open(tester, explicit: true, flagged: false);
      expect(find.byKey(const Key('refusal-flag-message')), findsNothing);
    });
  });
}
