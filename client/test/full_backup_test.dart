// Full backup and restore (#560): one file with every campaign, every library
// character and the settings worth keeping, never a key or per-device state;
// Restore imports everything; both are under Tools in simple mode too.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/main.dart';
import 'package:azerpg_client/screens/widgets/backup_restore.dart';
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/campaigns/default_models_service.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/campaign_setting_keys.dart';
import 'package:azerpg_client/services/characters/character_library_service.dart';
import 'package:azerpg_client/services/conversation/conversation_cache.dart';
import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/local_database_api.dart';
import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:azerpg_client/services/settings/advanced_features_store.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/settings/read_aloud_settings_store.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/settings/theme_choice_store.dart';
import 'package:azerpg_client/services/usage/usage_log.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_portability_test.dart'
    show character, seedCampaign, seedEngineState;
import 'support/advanced_features.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _ollama = CustomProvider(
  id: 'custom-ollama',
  name: 'Ollama',
  baseUrl: 'http://localhost:11434/v1',
  needsKey: true,
  models: ['llama3.2'],
);

/// The default campaign settings with default models (#510).
const _defaults = {
  'story_tone': 'eerie',
  'world_rules': 'Low magic.',
  'model_settings': {
    'model': 'anthropic/claude-haiku-5.5',
    'provider': 'openrouter',
    'temperature': 0.9,
  },
};

/// A device with two campaigns (one with engine state), a library character
/// no campaign uses, and every setting a backup keeps.
Future<MemoryDatabase> _phone() async {
  final phone = MemoryDatabase();
  await seedCampaign(phone, 'c1');
  await seedEngineState(phone, 'c1');
  await seedCampaign(phone, 'c2', turns: 3, title: 'Second Road');
  await phone.put('characters', 'lib-1', character('lib-1', 'npc', 'Wren'));
  phone.settings
    ..[defaultCampaignPromptSettingsKey] = _defaults
    ..[CustomProviderStore.key] = CustomProviderStore.encode([_ollama])
    ..[ThemeChoiceStore.key] = 'dark'
    ..[StoryTextSizeStore.key] = 125
    ..[ReadAloudSettingsStore.speedKey] = 125
    ..[ReadAloudSettingsStore.autoKey] = true;
  return phone;
}

/// [bytes] restored into [device] with [choices], as Restore does.
Future<ImportResult> _restore(
  MemoryDatabase device,
  Uint8List bytes, {
  Map<String, ImportChoice> choices = const {},
}) async {
  final porter = CampaignPorter(device);
  return porter.apply(
    await porter.plan(CampaignBundle.decode(bytes)),
    choices: choices,
  );
}

void main() {
  group('a full backup', () {
    test('restored into an empty database brings everything back', () async {
      final phone = await _phone();
      final export = await CampaignPorter(phone).backupFile();
      final laptop = MemoryDatabase();

      final result = await _restore(laptop, export.bytes);

      expect(export.campaigns, 2);
      expect(export.characters, 1);
      expect(result.backup, isTrue);
      expect(result.titles, unorderedEquals(['Marsh Lights', 'Second Road']));
      expect(result.charactersAdded, 1);
      // Every row comes back as it was: campaigns, their characters, the
      // library character, turns, snapshots, recaps and engine state.
      for (final table in phone.tables.keys) {
        expect(laptop.tables[table], phone.tables[table], reason: table);
      }
      // And every setting a backup keeps, the default models included.
      expect(laptop.settings, {
        defaultCampaignPromptSettingsKey: _defaults,
        CustomProviderStore.key: CustomProviderStore.encode([_ollama]),
        ThemeChoiceStore.key: 'dark',
        StoryTextSizeStore.key: 125,
        ReadAloudSettingsStore.speedKey: 125,
        ReadAloudSettingsStore.autoKey: true,
      });
    });

    test(
      'restores an extracted character, its card and the link (#785)',
      () async {
        final phone = await _phone();
        // Mara, a library character no campaign uses, and c1's NPC were both
        // pulled out of the card lib-card.
        await phone.put(
          'characters',
          'lib-card',
          character('lib-card', 'npc', 'The Marsh Family'),
        );
        const link = {
          'id': 'lib-card',
          'name': 'The Marsh Family',
          'fingerprint': 'sha256:abc',
        };
        await phone.put('characters', 'lib-mara', {
          ...character('lib-mara', 'npc', 'Mara'),
          'extensions': {sourceCardKey: link},
        });
        final npc = (await phone.get('characters', 'c1-npc'))!;
        await phone.put('characters', 'c1-npc', {
          ...npc,
          'extensions': {...npc['extensions'] as Map, sourceCardKey: link},
        });
        final laptop = MemoryDatabase();

        await _restore(
          laptop,
          (await CampaignPorter(phone).backupFile()).bytes,
        );

        final characters = laptop.tables['characters']!;
        expect(characters['lib-card'], phone.tables['characters']!['lib-card']);
        expect(SourceCardLink.of(characters['lib-mara']!)!.id, 'lib-card');
        expect(SourceCardLink.of(characters['c1-npc']!)!.id, 'lib-card');
        expect(characters['c1-npc'], phone.tables['characters']!['c1-npc']);
      },
    );

    test('is format 10, marked as a backup', () async {
      final phone = await _phone();
      final document = jsonDecode(
        utf8.decode((await CampaignPorter(phone).backupFile()).bytes),
      ) as Map;

      // Its snapshots are whole, so an app from before #757 imports it.
      expect(document['format_version'], CampaignBundle.backupFormatVersion);
      expect(CampaignBundle.backupFormatVersion, 10);
      expect(document['content']['backup'], isTrue);
      expect(
        [for (final c in document['content']['characters'] as List) c['id']],
        ['lib-1'],
      );
    });

    test(
      'of a device with no campaigns still restores its characters',
      () async {
        final phone = MemoryDatabase();
        await phone.put(
          'characters',
          'lib-1',
          character('lib-1', 'user', 'Ari'),
        );
        phone.settings[ThemeChoiceStore.key] = 'light';

        final export = await CampaignPorter(phone).backupFile();
        final laptop = MemoryDatabase();
        final result = await _restore(laptop, export.bytes);

        expect(result.titles, isEmpty);
        expect(result.charactersAdded, 1);
        expect(await laptop.get('characters', 'lib-1'), isNotNull);
        expect(laptop.settings[ThemeChoiceStore.key], 'light');
      },
    );

    test('never holds a key or per-device state', () async {
      final phone = await _phone();
      const secret = 'sk-or-v1-never-in-a-file';
      final perDevice = {
        CampaignSettingKeys.history.of('c1'): {'messages': secret},
        ConversationCache.pendingKey('c1'): {'turnId': 't', 'input': secret},
        'campaign_list': {'campaigns': secret},
        AdvancedFeaturesStore.key: true,
        DirectorModeStore.key('c1'): true,
        DefaultModelsService.dismissedKey('c1'): secret,
        CampaignStartState.key('c1'): {'turn_id': 'c1-t1', 'state': secret},
        'crash_reports': {'reports': secret},
        // Voices differ from one device to another (#769).
        ReadAloudSettingsStore.voiceKey: {'name': secret, 'locale': 'en-US'},
        // Cloud voices (#770): a restore must not start sending text to a
        // provider on a device with no key or no confirmation.
        ReadAloudSettingsStore.providerKey: 'gemini',
        ReadAloudSettingsStore.cloudVoicesKey: {'gemini': secret},
        ReadAloudSettingsStore.cloudConfirmedKey: ['gemini@$secret'],
        // The speech server (#815) and its confirmation stay on the device.
        ReadAloudSettingsStore.speechServerKey: {
          'name': secret,
          'baseUrl': 'http://$secret/v1',
          'model': 'm',
          'voice': 'v',
        },
        // The on-device voice (#898): a restore must not choose a voice
        // that is not installed here.
        ReadAloudSettingsStore.kokoroVoiceKey: secret,
        // The usage log choice (#967) belongs to this device.
        UsageLogStore.enabledKey: secret,
        'turn_events': {'events': secret},
        // Reports of replies (#656) were made on this device.
        'reply_reports': [secret],
        // Not a setting the app writes; a key must never travel however it
        // was stored.
        'openrouter_api_key': secret,
      };
      phone.settings.addAll(perDevice);

      final bytes = (await CampaignPorter(phone).backupFile()).bytes;
      final text = utf8.decode(bytes);
      final document = jsonDecode(text) as Map;

      expect(text, isNot(contains(secret)));
      expect((document['content']['settings'] as Map).keys.toSet(), {
        defaultCampaignPromptSettingsKey,
        CustomProviderStore.key,
        ThemeChoiceStore.key,
        StoryTextSizeStore.key,
        ReadAloudSettingsStore.speedKey,
        ReadAloudSettingsStore.autoKey,
      });
      for (final key in perDevice.keys) {
        expect(text, isNot(contains('"$key"')), reason: key);
      }
      // A custom provider that needs a key travels without it.
      expect(
        (document['content']['settings'][CustomProviderStore.key]['providers']
                as List)
            .single
            .keys,
        isNot(contains(anyOf('key', 'api_key'))),
      );
    });

    test('a restore keeps the settings this device has of its own', () async {
      final phone = await _phone();
      final bytes = (await CampaignPorter(phone).backupFile()).bytes;
      final laptop = MemoryDatabase()
        ..settings[ThemeChoiceStore.key] = 'light'
        ..settings[defaultCampaignPromptSettingsKey] = {'story_tone': 'bright'};

      await _restore(laptop, bytes);

      expect(laptop.settings[ThemeChoiceStore.key], 'light');
      expect(laptop.settings[defaultCampaignPromptSettingsKey], {
        'story_tone': 'bright',
      });
      // What the device lacked comes from the backup.
      expect(laptop.settings[StoryTextSizeStore.key], 125);
    });

    test('a library character on this device is kept as it is', () async {
      final phone = await _phone();
      final bytes = (await CampaignPorter(phone).backupFile()).bytes;
      final laptop = MemoryDatabase();
      await laptop.put('characters', 'lib-1', character('lib-1', 'npc', 'Kit'));

      final result = await _restore(laptop, bytes);

      expect(result.charactersAdded, 0);
      expect((await laptop.get('characters', 'lib-1'))!['name'], 'Kit');
    });

    test('a restore offers a character deleted since again', () async {
      final phone = await _phone();
      final export = await CampaignPorter(phone).backupFile();
      // A campaign came to use Wren, and then the player deleted her.
      await phone.put('campaigns', 'c3', {
        'id': 'c3',
        'title': 'The Lamp',
        'primary_npc_id': 'lib-1',
      });
      final library = CharacterLibraryService(phone);
      Future<bool> offered() async =>
          (await library.list()).any((one) => one.id == 'lib-1');
      expect(await library.delete('lib-1'), ['The Lamp']);
      expect(await offered(), isFalse);

      final result = await _restore(phone, export.bytes);

      expect(result.charactersAdded, 1);
      expect(await offered(), isTrue);
    });

    test('on a device with data, the per-campaign choices apply', () async {
      final phone = await _phone();
      final bytes = (await CampaignPorter(phone).backupFile()).bytes;
      final laptop = MemoryDatabase();
      await seedCampaign(laptop, 'c2', turns: 1, title: 'Second Road');

      final plan = await CampaignPorter(laptop)
          .plan(CampaignBundle.decode(bytes));
      final conflict = plan.conflicts.single;
      expect(conflict.campaign.id, 'c2');
      expect(conflict.suggested, ImportChoice.merge);

      final result = await CampaignPorter(laptop)
          .apply(plan, choices: {'c2': ImportChoice.newCopy});

      expect(
        result.titles,
        unorderedEquals(['Marsh Lights', 'Second Road (imported)']),
      );
      expect(await laptop.list('campaigns'), hasLength(3));
      expect(
        await laptop.listCampaignItems('turns', 'c2'),
        hasLength(1),
        reason: 'keep both leaves the device copy as it was',
      );
    });

    test('too large to restore is refused with a clear message', () async {
      final phone = await _phone();

      await expectLater(
        CampaignPorter(phone, maxBytes: 1000).backupFile(),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            startsWith('Everything on this device is too large to back up'),
          ),
        ),
      );
    });

    test('carries only the latest restore points, and says so', () async {
      final phone = MemoryDatabase();
      await seedCampaign(
        phone,
        'c1',
        turns: CampaignPorter.exportedSnapshots + 2,
      );

      final export = await CampaignPorter(phone).backupFile();

      expect(export.snapshotsLeftOut, 2);
      expect(
        backedUpMessage(export),
        'Backed up 1 campaign. Keys are not in the file. '
        '${CampaignExport.leftOutMessage}',
      );
    });
  });

  group('older files', () {
    test('a campaign export is still format 9, as before #560', () async {
      final phone = await _phone();
      final bytes = await CampaignPorter(phone).export(['c1']);
      final document = jsonDecode(utf8.decode(bytes)) as Map;

      expect(document['format_version'], 9);
      expect(document['content'].containsKey('backup'), isFalse);
      expect(document['content'].containsKey('characters'), isFalse);
      // Still without the default models (#510) or the backup settings.
      expect(document['content']['settings'].keys.toSet(), {
        defaultCampaignPromptSettingsKey,
        CustomProviderStore.key,
      });
      expect(
        document['content']['settings'][defaultCampaignPromptSettingsKey]
            .containsKey('model_settings'),
        isFalse,
      );
    });

    test('restores into an empty database, and asks for keys', () async {
      final phone = await _phone();
      final bytes = await CampaignPorter(phone).export(['c1', 'c2']);
      final laptop = MemoryDatabase();

      final result = await _restore(laptop, bytes);

      expect(result.backup, isFalse);
      expect(result.charactersAdded, 0);
      expect(await laptop.list('campaigns'), hasLength(2));
      expect(await laptop.get('characters', 'lib-1'), isNull);
      expect(laptop.settings.containsKey(ThemeChoiceStore.key), isFalse);
      expect(
        restoredMessage(result),
        'Restored 2 campaigns. Custom providers added: Ollama. '
        '$addKeysMessage',
      );
    });

    test('a format 9 file is never read as a backup', () async {
      final phone = await _phone();
      final content = (await CampaignPorter(
        phone,
      ).bundle(['c1'], backup: true)).content;
      final bytes = utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': 9,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      );

      final bundle = CampaignBundle.decode(bytes);

      expect(bundle.backup, isFalse);
      expect(bundle.characters, isEmpty);
      expect(
        bundle.settings.keys,
        isNot(contains(anyOf(ThemeChoiceStore.key, StoryTextSizeStore.key))),
      );
    });

    test('a newer format is refused', () async {
      final bytes = utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': CampaignBundle.formatVersion + 1,
          'checksum': CampaignBundle.checksumOf(const {}),
          'content': const {},
        }),
      );

      expect(
        () => CampaignBundle.decode(bytes),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('newer version'),
          ),
        ),
      );
    });

    test('a backup setting that cannot be read refuses the file', () async {
      final phone = await _phone();
      final content = (await CampaignPorter(
        phone,
      ).bundle(['c1'], backup: true)).content;
      (content['settings'] as Map)[ThemeChoiceStore.key] = 'neon';
      final bytes = utf8.encode(
        canonicalJson({
          'format': CampaignBundle.format,
          'format_version': 10,
          'checksum': CampaignBundle.checksumOf(content),
          'content': content,
        }),
      );

      expect(
        () => CampaignBundle.decode(bytes),
        throwsA(
          isA<BundleException>().having(
            (e) => e.message,
            'message',
            contains('Setting ${ThemeChoiceStore.key} is not readable.'),
          ),
        ),
      );
    });
  });

  group('Tools', () {
    final saved = <(String, Uint8List)>[];
    PickedFile? picked;

    setUp(() {
      saved.clear();
      picked = null;
    });

    Future<void> pumpApp(WidgetTester tester, MemoryDatabase database) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        AzeRpgApp(
          keyStore: InMemorySecureKeyStore(),
          localDatabase: database,
          pickBundle: () async => picked,
          saveBundle: (name, bytes) async {
            saved.add((name, bytes));
            return true;
          },
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> openTools(WidgetTester tester) async {
      await tester.tap(find.text('Tools'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'simple mode shows Back up everything and Restore from backup',
      (tester) async {
        await pumpApp(tester, MemoryDatabase());

        await openTools(tester);

        expect(find.text('Back up everything'), findsOneWidget);
        expect(find.text('Restore from backup'), findsOneWidget);
        expect(
          find.text('Crash reports'),
          findsNothing,
          reason: 'this is simple mode',
        );
      },
    );

    testWidgets('Advanced features shows them too', (tester) async {
      await pumpApp(tester, withAdvancedFeatures());

      await openTools(tester);

      expect(find.text('Back up everything'), findsOneWidget);
      expect(find.text('Restore from backup'), findsOneWidget);
    });

    testWidgets('backs up, then restores on a fresh install', (tester) async {
      final phone = await _phone();
      await pumpApp(tester, phone);

      await openTools(tester);
      await tester.tap(find.text('Back up everything'));
      await tester.pumpAndSettle();

      final (name, bytes) = saved.single;
      expect(name, startsWith('azerpg-backup-'));
      expect(name, endsWith(CampaignBundle.fileExtension));
      expect(
        find.text(
          'Backed up 2 campaigns and 1 library character. '
          'Keys are not in the file.',
        ),
        findsOneWidget,
      );

      // A fresh install, in simple mode.
      final laptop = MemoryDatabase();
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, laptop);
      picked = PickedFile(name: name, size: bytes.length, bytes: bytes);

      await openTools(tester);
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Restored 2 campaigns and 1 library character. '
          'Custom providers added: Ollama. $addKeysMessage',
        ),
        findsOneWidget,
      );
      expect(await laptop.list('campaigns'), hasLength(2));
      // The restored theme applies at once.
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
    });

    testWidgets('a file that is not a backup says so and changes nothing', (
      tester,
    ) async {
      final laptop = MemoryDatabase();
      await pumpApp(tester, laptop);
      final bytes = Uint8List.fromList(utf8.encode('not json'));
      picked = PickedFile(name: 'x.json', size: bytes.length, bytes: bytes);

      await openTools(tester);
      await tester.tap(find.text('Restore from backup'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('is not an AzeRPG campaign export'),
        findsOneWidget,
      );
      expect(laptop.tables, isEmpty);
    });
  });
}
