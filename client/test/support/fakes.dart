/// Test doubles shared by more than one test file.
///
/// Test files import these from here, never from each other, so a test file
/// can be moved or deleted without breaking another.
library;

import 'dart:async';
import 'dart:convert';

import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/openrouter_models.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/turn_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'memory_database.dart';

/// Simulates a missing settings table.
class UnreadableSettingsDatabase extends MemoryDatabase {
  @override
  Future<T?> getSetting<T>(String key) async =>
      throw StateError('settings table is gone');
}

/// Simulates a full disk during a settings write.
class UnwritableSettingsDatabase extends MemoryDatabase {
  @override
  Future<void> putSetting(String key, Object value) async =>
      throw StateError('disk full');
}

class CountingSettingsDatabase extends MemoryDatabase {
  int reads = 0;

  @override
  Future<T?> getSetting<T>(String key) {
    reads++;
    return super.getSetting<T>(key);
  }
}

/// Settings reads wait for [release].
class GatedSettingsDatabase extends MemoryDatabase {
  final release = Completer<void>();

  @override
  Future<T?> getSetting<T>(String key) async {
    await release.future;
    return super.getSetting<T>(key);
  }
}

/// Settings kept in memory, round-tripped through JSON as SQLite stores them.
class MemorySettingsRepository implements SettingsRepository {
  MemorySettingsRepository({this.failWrites = false});

  final bool failWrites;
  final values = <String, Object>{};

  @override
  Future<void> save(String key, Object value) async {
    if (failWrites) throw StateError('disk full');
    // Round-trip through JSON, as the SQLite settings table does.
    values[key] = jsonDecode(jsonEncode(value)) as Object;
  }

  @override
  Future<T?> read<T>(String key) async => values[key] as T?;
}

/// Campaigns kept in memory; [saved] lists them in save order.
class MemoryCampaignRepository implements CampaignRepository {
  final saved = <Map<String, dynamic>>[];

  @override
  Future<void> save(Map<String, dynamic> campaign) async => saved.add(campaign);

  @override
  Future<List<Map<String, dynamic>>> list() async => saved;
}

/// Secure storage kept in memory, for pages that cache data in it.
class MemoryStorage extends FlutterSecureStorage {
  final Map<String, String> values = {};

  /// What [checkUpgradeStatus] reports; the real plugin is never asked.
  SecureStorageUpgradeStatus upgradeStatus =
      SecureStorageUpgradeStatus.unsupported;

  /// Set to make [checkUpgradeStatus] fail.
  Object? upgradeError;

  @override
  Future<SecureStorageUpgradeStatus> checkUpgradeStatus({
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (upgradeError != null) throw upgradeError!;
    return upgradeStatus;
  }

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values[key];
  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    if (value != null) values[key] = value;
  }

  @override
  Future<bool> containsKey({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => values.containsKey(key);
}

/// A key store whose OpenRouter key and failures a test sets directly.
///
/// [InMemorySecureKeyStore] covers the plain case; use this one to make
/// reads or writes fail, or to count reads. Other providers' keys are kept
/// in [others].
class FakeKeyStore extends SecureKeyStore {
  FakeKeyStore({this.key, this.readError, this.writeError});

  /// Every call fails as it does on a desktop with no OS keyring.
  FakeKeyStore.failing() : readError = _noKeyring, writeError = _noKeyring;

  static final _noKeyring = PlatformException(
    code: 'keyring',
    message: 'no keyring',
  );

  /// The OpenRouter key.
  String? key;

  /// Every other provider's key, by provider ID.
  final others = <String, String>{};

  final _setups = <String, Map<String, String>>{};

  /// Thrown by every read when set.
  final Object? readError;

  /// Thrown by every write and delete when set.
  final Object? writeError;

  /// How many times a key was read.
  int reads = 0;

  @override
  Future<String?> readProviderKey(String providerId) async {
    reads++;
    if (readError != null) throw readError!;
    return providerId == SecureKeyStore.openRouterId ? key : others[providerId];
  }

  @override
  Future<void> writeProviderKey(String providerId, String key) async {
    if (writeError != null) throw writeError!;
    if (providerId == SecureKeyStore.openRouterId) {
      this.key = key;
    } else {
      others[providerId] = key;
    }
  }

  @override
  Future<void> deleteProviderKey(String providerId) async {
    if (writeError != null) throw writeError!;
    if (providerId == SecureKeyStore.openRouterId) {
      key = null;
    } else {
      others.remove(providerId);
    }
    _setups.remove(providerId);
  }

  @override
  Future<Set<String>> providersWithKeys(Iterable<String> providerIds) async {
    if (readError != null) throw readError!;
    return {
      for (final id in providerIds)
        if ((id == SecureKeyStore.openRouterId ? key : others[id]) != null) id,
    };
  }

  @override
  Future<void> writeProviderSetup(
    String providerId,
    Map<String, String> setup,
  ) async {
    if (writeError != null) throw writeError!;
    _setups[providerId] = Map.of(setup);
  }

  @override
  Future<Map<String, String>> readProviderSetup(String providerId) async {
    if (readError != null) throw readError!;
    return Map.of(_setups[providerId] ?? const {});
  }
}

/// An OpenRouter client whose connection test result a test chooses.
class FakeOpenRouterClient extends ChatClient {
  FakeOpenRouterClient({
    this.accepts = true,
    this.unreachable = false,
    this.delay = Duration.zero,
  }) : super(
         provider: InferenceProvider.openRouter.withBaseUrl(
           'https://example.test/api/v1',
         ),
         readKey: () async => null,
         model: 'test/model',
         temperature: 0.7,
         maxOutputTokens: 2048,
         timeout: const Duration(seconds: 30),
       );

  final bool accepts;
  final bool unreachable;
  final Duration delay;

  @override
  void close() {}

  @override
  Future<List<OpenRouterModel>> listModels() async => const [];

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    int? maxOutputTokens,
  }) async => '';

  @override
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(OpenRouterUsage usage)? onUsage,
    bool lightReasoning = false,
    void Function()? onActivity,
    Future<void>? abortTrigger,
  }) async* {}

  @override
  Future<bool> testConnection() async {
    await Future<void>.delayed(delay);
    if (unreachable) {
      throw const OpenRouterException('Unable to reach OpenRouter');
    }
    return accepts;
  }
}

/// A turn provider for tests. It loads [turns] and [recap] and plays turns
/// with [play]; subclasses override what they need. Pages and controllers
/// get [client], the real [TurnStreamClient] playing through it.
class FakeTurnProvider implements TurnProvider {
  FakeTurnProvider({
    List<TurnRecord>? turns,
    this.recap = '',
    this.mode = ProviderMode.direct,
  }) : turns = turns ?? [];

  List<TurnRecord> turns;
  String recap;
  final ProviderMode mode;

  /// The turn ID each turn was played with, in order.
  final turnIds = <String?>[];

  /// Whether each turn, in the order of [turnIds], was the opening.
  final openings = <bool>[];

  /// The abort trigger each turn was given, in the order of [turnIds]
  /// (#526).
  final abortTriggers = <Future<void>?>[];

  late final TurnStreamClient client = TurnStreamClient.withProvider(
    this,
    mode: mode,
  );

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async => turns;

  @override
  Future<String> loadRecap(String campaignId) async => recap;

  /// Where the campaign is in its outline, or null.
  CurrentScene? scene;

  @override
  Future<CurrentScene?> loadScene(String campaignId) async => scene;

  /// The name of the place the campaign is at, or null.
  String? place;

  @override
  Future<String?> loadPlace(String campaignId) async => place;

  /// The characters' hit points and conditions, one line each.
  List<String> status = const [];

  @override
  Future<List<String>> loadStatus(String campaignId) async => status;

  /// Whether the latest of [turns] can be undone (#546). Off by default,
  /// so Undo and Regenerate show only in tests that ask for them.
  bool undoable = false;

  /// How many turns were undone (#546).
  int undos = 0;

  @override
  Future<bool> canUndoLastTurn(String campaignId) async =>
      undoable && turns.isNotEmpty;

  /// Removes the latest of [turns], as a restore to the snapshot before it
  /// would.
  @override
  Future<TurnRecord?> undoLastTurn(String campaignId) async {
    if (!await canUndoLastTurn(campaignId)) return null;
    undos++;
    return turns.removeLast();
  }

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
    Future<void>? abortTrigger,
  }) {
    abortTriggers.add(abortTrigger);
    turnIds.add(turnId);
    openings.add(opening);
    return play(playerInput, turnId);
  }

  /// The events of one turn. Plays nothing by default.
  Stream<TurnEvent> play(String playerInput, String? turnId) =>
      const Stream.empty();
}

enum _HangingMode { controller, gated, partial }

/// Lets tests keep a turn in progress and control how it ends.
class HangingProvider extends FakeTurnProvider {
  /// Uses [events] directly so tests can push events or replace the controller.
  HangingProvider({super.turns}) : _mode = _HangingMode.controller;

  /// Waits silently until the test completes [end].
  HangingProvider.gated({super.turns}) : _mode = _HangingMode.gated;

  /// Sends partial narration and then listens to a new controller each turn.
  HangingProvider.partial({super.turns}) : _mode = _HangingMode.partial;

  final _HangingMode _mode;
  // ignore: close_sinks - the fake's stream, ended by the tests that drive it
  late StreamController<TurnEvent> events = StreamController<TurnEvent>();
  late final end = Completer<void>();
  final streams = <StreamController<TurnEvent>>[];

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) => switch (_mode) {
    _HangingMode.controller => events.stream,
    _HangingMode.gated => _waitForEnd(),
    _HangingMode.partial => _playPartial(),
  };

  Stream<TurnEvent> _waitForEnd() async* {
    await end.future;
  }

  Stream<TurnEvent> _playPartial() async* {
    final source = StreamController<TurnEvent>();
    streams.add(source);
    yield const TurnEvent.narration('partial');
    yield* source.stream;
  }
}

/// History loads as usual, but the recap fails.
class RecapFailingProvider extends FakeTurnProvider {
  RecapFailingProvider({super.turns});

  @override
  Future<String> loadRecap(String campaignId) async =>
      throw const TurnStreamException('Unable to load the recap');
}

/// A turn provider whose first turn disconnects after a partial reply and
/// whose retry recovers. Set [offline] to make loading turns fail.
class RecoveryProvider extends FakeTurnProvider {
  RecoveryProvider({this.offline = false, super.mode});

  bool offline;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async {
    if (offline) throw const TurnStreamException('offline');
    if (turnIds.length > 1) {
      return [
        TurnRecord(
          id: turnIds.last!,
          playerInput: 'look',
          narration: 'Recovered',
        ),
      ];
    }
    return [];
  }

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) async* {
    if (turnIds.length == 1) {
      yield const TurnEvent.narration('partial');
      throw const TurnStreamException('Disconnected', requestId: 'req-1');
    }
    yield const TurnEvent.narration('Recovered');
  }
}

var _seeded = 0;

/// Saves a player character, Ari, and a primary NPC, Edrin, in [database],
/// then the campaign "Ash Coast" with them. Returns the campaign's ID.
Future<String> seedLocalCampaign(LocalDatabaseApi database) async {
  final store = LocalCampaignStore.fromDatabase(database);
  final stamp = '${DateTime.now().microsecondsSinceEpoch}-${_seeded++}';
  final user = await store.saveCharacter(
    character: {'id': 'user-$stamp', 'name': 'Ari', 'role': 'user'},
    expectedRole: 'user',
  );
  final npc = await store.saveCharacter(
    character: {
      'id': 'npc-$stamp',
      'name': 'Edrin',
      'role': 'npc',
      'description': 'The harbor master.',
    },
    expectedRole: 'npc',
  );
  final campaign = await store.createCampaign(
    title: 'Ash Coast',
    premise: 'A storm is coming.',
    userCharacterId: user.id,
    primaryNpcId: npc.id,
  );
  return campaign.id;
}

/// A key store kept in memory, checked as [FlutterSecureKeyStore] checks
/// IDs, keys and setup values. [readIds] lists every key read, by provider.
class InMemorySecureKeyStore extends SecureKeyStore {
  InMemorySecureKeyStore();

  /// A store already holding [key] as the OpenRouter key.
  factory InMemorySecureKeyStore.withOpenRouterKey(String key) {
    final store = InMemorySecureKeyStore();
    // The in-memory write completes before it returns.
    unawaited(store.writeOpenRouterKey(key));
    return store;
  }

  final _keys = <String, String>{};
  final _setups = <String, Map<String, String>>{};

  /// The provider ID of every key read, in order.
  final readIds = <String>[];

  @override
  Future<void> writeProviderKey(String providerId, String key) async {
    SecureKeyStore.checkProviderId(providerId);
    _keys[providerId] = SecureKeyStore.normalizeKey(key);
  }

  @override
  Future<String?> readProviderKey(String providerId) async {
    SecureKeyStore.checkProviderId(providerId);
    readIds.add(providerId);
    return _keys[providerId];
  }

  @override
  Future<void> deleteProviderKey(String providerId) async {
    SecureKeyStore.checkProviderId(providerId);
    _keys.remove(providerId);
    _setups.remove(providerId);
  }

  @override
  Future<Set<String>> providersWithKeys(Iterable<String> providerIds) async {
    providerIds.forEach(SecureKeyStore.checkProviderId);
    return {...providerIds.where(_keys.containsKey)};
  }

  @override
  Future<void> writeProviderSetup(
    String providerId,
    Map<String, String> setup,
  ) async {
    SecureKeyStore.checkProviderId(providerId);
    final normalized = SecureKeyStore.normalizeSetup(setup);
    if (normalized.isEmpty) {
      _setups.remove(providerId);
    } else {
      _setups[providerId] = normalized;
    }
  }

  @override
  Future<Map<String, String>> readProviderSetup(String providerId) async {
    SecureKeyStore.checkProviderId(providerId);
    return Map.of(_setups[providerId] ?? const {});
  }
}

/// A campaign store whose calls all fail. Tests override the calls they use.
class FakeCampaignStore implements CampaignStore {
  @override
  Future<List<CampaignSummary>> listCampaigns() => throw UnimplementedError();

  @override
  Future<void> renameCampaign(String campaignId, String title) =>
      throw UnimplementedError();

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = 'rules',
    String campaignType = 'adventure',
    Map<String, dynamic>? contentLimits,
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = 'uncertain',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) => throw UnimplementedError();

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) => throw UnimplementedError();

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) => throw UnimplementedError();

  /// No saved character has the name, unless a test says otherwise.
  @override
  Future<List<SameNamedCharacter>> charactersNamed(
    String name,
    String role,
  ) async => const [];

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) =>
      throw UnimplementedError();

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) => throw UnimplementedError();
}

/// A campaign store for the character pages. Each card preview answers with
/// [preview], or else with [card]. Each saved character is kept in [saved],
/// copied as JSON would carry it, and returned with an ID.
class FakeCharacterStore extends FakeCampaignStore {
  FakeCharacterStore({this.card, this.preview});

  Map<String, dynamic>? card;
  Future<CharacterCard> Function()? preview;
  final saved = <Map<String, dynamic>>[];

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) async =>
      preview != null ? preview!() : CharacterCard.fromJson(_jsonCopy(card!));

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async {
    final copy = _jsonCopy(character);
    saved.add(copy);
    return SavedCharacter({
      ...copy,
      'id': copy['id'] ?? 'character-${saved.length}',
    });
  }
}

Map<String, dynamic> _jsonCopy(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
