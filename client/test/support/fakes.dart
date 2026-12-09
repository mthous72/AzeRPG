/// Test doubles shared by more than one test file.
///
/// Test files import these from here, never from each other, so a test file
/// can be moved or deleted without breaking another.
library;

import 'dart:convert';

import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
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
class FakeOpenRouterClient implements OpenRouterClient {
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

/// A turn client whose first stream disconnects after a partial reply and
/// whose retry recovers. [ids] records the turn ID each attempt used; set
/// [offline] to make loading turns fail.
class RecoveryClient extends TurnStreamClient {
  RecoveryClient({this.offline = false, super.mode})
      : super(baseUrl: 'http://test');
  bool offline;
  final ids = <String?>[];
  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) async {
    if (offline) throw const TurnStreamException('offline');
    if (ids.length > 1) {
      return [
        TurnRecord.fromJson(
            {'id': ids.last, 'player_input': 'look', 'narration': 'Recovered'})
      ];
    }
    return [];
  }

  @override
  Future<String> loadRecap(String campaignId) async => '';
  @override
  Stream<TurnEvent> streamTurnEvents(
      {required String campaignId,
      required String playerInput,
      String? turnId}) async* {
    ids.add(turnId);
    if (ids.length == 1) {
      yield const TurnEvent.narration('partial');
      throw const TurnStreamException('Disconnected', requestId: 'req-1');
    }
    yield const TurnEvent.narration('Recovered');
  }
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
    required String primaryNpcId,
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
