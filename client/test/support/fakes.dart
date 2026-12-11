/// Test doubles shared by more than one test file.
///
/// Test files import these from here, never from each other, so a test file
/// can be moved or deleted without breaking another.
library;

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
  @override
  Future<String?> read(
          {required String key,
          IOSOptions? iOptions,
          AndroidOptions? aOptions,
          LinuxOptions? lOptions,
          WebOptions? webOptions,
          MacOsOptions? mOptions,
          WindowsOptions? wOptions}) async =>
      values[key];
  @override
  Future<void> write(
      {required String key,
      required String? value,
      IOSOptions? iOptions,
      AndroidOptions? aOptions,
      LinuxOptions? lOptions,
      WebOptions? webOptions,
      MacOsOptions? mOptions,
      WindowsOptions? wOptions}) async {
    if (value != null) values[key] = value;
  }
}

/// An OpenRouter key store whose key and failures a test sets directly.
///
/// [InMemorySecureKeyStore] in `lib/` covers the plain case; use this one to
/// make reads or writes fail, or to count reads.
class FakeKeyStore implements SecureKeyStore {
  FakeKeyStore({this.key, this.readError, this.writeError});

  /// Every call fails as it does on a desktop with no OS keyring.
  FakeKeyStore.failing()
      : readError = _noKeyring,
        writeError = _noKeyring;

  static final _noKeyring =
      PlatformException(code: 'keyring', message: 'no keyring');

  String? key;

  /// Thrown by [readOpenRouterKey] when set.
  final Object? readError;

  /// Thrown by [writeOpenRouterKey] and [deleteOpenRouterKey] when set.
  final Object? writeError;

  /// How many times the key was read.
  int reads = 0;

  @override
  Future<String?> readOpenRouterKey() async {
    reads++;
    if (readError != null) throw readError!;
    return key;
  }

  @override
  Future<void> writeOpenRouterKey(String key) async {
    if (writeError != null) throw writeError!;
    this.key = key;
  }

  @override
  Future<void> deleteOpenRouterKey() async {
    if (writeError != null) throw writeError!;
    key = null;
  }
}

/// An OpenRouter client whose connection test result a test chooses.
class FakeOpenRouterClient implements InferenceClient {
  FakeOpenRouterClient({
    this.accepts = true,
    this.unreachable = false,
    this.delay = Duration.zero,
  });

  final bool accepts;
  final bool unreachable;
  final Duration delay;

  @override
  void close() {}

  @override
  InferenceProvider get provider =>
      InferenceProvider.openRouter.withBaseUrl(baseUrl);

  @override
  String get baseUrl => 'https://example.test/api/v1';

  @override
  String get model => 'test/model';

  @override
  double get temperature => 0.7;

  @override
  int get maxOutputTokens => 2048;

  @override
  Duration get timeout => const Duration(seconds: 30);

  @override
  Future<List<OpenRouterModel>> listModels() async => const [];

  @override
  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
  }) async =>
      '';

  @override
  Stream<String> streamGenerate({
    required String systemPrompt,
    required String userMessage,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(OpenRouterUsage usage)? onUsage,
  }) async* {}

  @override
  Stream<String> streamChat({
    required List<Map<String, String>> messages,
    String? model,
    double? temperature,
    int? maxOutputTokens,
    void Function(OpenRouterUsage usage)? onUsage,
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

  late final TurnStreamClient client =
      TurnStreamClient.withProvider(this, mode: mode);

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

  @override
  Stream<TurnEvent> stream(
    TurnTrace trace, {
    required String campaignId,
    required String playerInput,
    String? turnId,
    bool opening = false,
  }) {
    turnIds.add(turnId);
    openings.add(opening);
    return play(playerInput, turnId);
  }

  /// The events of one turn. Plays nothing by default.
  Stream<TurnEvent> play(String playerInput, String? turnId) =>
      const Stream.empty();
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
            id: turnIds.last!, playerInput: 'look', narration: 'Recovered')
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
Future<String> seedLocalCampaign(LocalDatabase database) async {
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

/// A key store kept in memory.
class InMemorySecureKeyStore implements SecureKeyStore {
  String? _key;

  @override
  Future<void> writeOpenRouterKey(String key) async {
    final normalized = key.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(key, 'key', 'OpenRouter key cannot be empty');
    }
    _key = normalized;
  }

  @override
  Future<String?> readOpenRouterKey() async => _key;

  @override
  Future<void> deleteOpenRouterKey() async {
    _key = null;
  }
}

/// A campaign store whose calls all fail. Tests override the calls they use.
class FakeCampaignStore implements CampaignStore {
  @override
  Future<List<CampaignSummary>> listCampaigns() => throw UnimplementedError();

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
  }) =>
      throw UnimplementedError();

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) =>
      throw UnimplementedError();

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) =>
      throw UnimplementedError();

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) =>
      throw UnimplementedError();

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) =>
      throw UnimplementedError();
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
    return SavedCharacter(
        {...copy, 'id': copy['id'] ?? 'character-${saved.length}'});
  }
}

Map<String, dynamic> _jsonCopy(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;
