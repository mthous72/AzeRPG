import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'campaign_prompt_settings.dart';
import 'card_import/local_card_parser.dart';
import 'local_database.dart';

class CampaignApiException implements Exception {
  const CampaignApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CampaignSummary {
  const CampaignSummary({required this.id, required this.title});

  final String id;
  final String title;

  factory CampaignSummary.fromJson(Map<String, dynamic> json) {
    return CampaignSummary(
      id: json['id'] as String,
      title: json['title'] as String,
    );
  }
}

class CampaignSnapshot {
  const CampaignSnapshot({
    required this.id,
    required this.sequence,
    required this.createdAt,
  });

  final String id;
  final int sequence;
  final DateTime createdAt;

  factory CampaignSnapshot.fromJson(Map<String, dynamic> json) {
    return CampaignSnapshot(
      id: json['id'] as String,
      sequence: json['sequence'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

class CampaignApiClient {
  CampaignApiClient(
      {required this.baseUrl,
      http.Client? httpClient,
      LocalDatabase? localDatabase,
      CampaignRepository? campaignRepository,
      CharacterRepository? characterRepository,
      SettingsRepository? settingsRepository,
      SnapshotRepository? snapshotRepository,
      this.timeout = const Duration(seconds: 15)})
      : _httpClient = httpClient ?? http.Client(),
        // No fallback to LocalDatabase.current: in backend mode the app passes
        // no database, and every call must then go to the backend.
        _localDatabase = localDatabase,
        _campaignRepository = campaignRepository ??
            (localDatabase == null
                ? null
                : LocalCampaignRepository(localDatabase)),
        _characterRepository = characterRepository ??
            (localDatabase == null
                ? null
                : LocalCharacterRepository(localDatabase)),
        _snapshotRepository = snapshotRepository ??
            (localDatabase == null
                ? null
                : LocalSnapshotRepository(localDatabase)),
        _settingsRepository = settingsRepository ??
            (localDatabase == null
                ? null
                : LocalSettingsRepository(localDatabase));

  final String baseUrl;

  /// How long to wait for any one campaign server response.
  final Duration timeout;
  final http.Client _httpClient;
  final _cardParser = LocalCardParser();
  final LocalDatabase? _localDatabase;
  final CampaignRepository? _campaignRepository;
  final CharacterRepository? _characterRepository;
  final SettingsRepository? _settingsRepository;
  final SnapshotRepository? _snapshotRepository;

  /// The saved default prompt settings, in the backend's JSON shape, or null
  /// when none are saved or they cannot be read.
  Future<Map<String, dynamic>?> _defaultPromptSettings() async {
    try {
      return await _settingsRepository
          ?.read<Map<String, dynamic>>(defaultCampaignPromptSettingsKey);
    } catch (_) {
      // Settings are optional; a campaign without them uses engine defaults.
      return null;
    }
  }

  Future<List<CampaignSummary>> listCampaigns() async {
    if (_campaignRepository != null) {
      final rows = await _campaignRepository.list();
      return rows.map(CampaignSummary.fromJson).toList();
    }
    final response = await _send(
        () => _httpClient.get(Uri.parse('$baseUrl/api/v1/campaigns')));
    if (response.statusCode != 200) {
      throw CampaignApiException(_message(response));
    }
    return (jsonDecode(response.body) as List<dynamic>)
        .map((item) => CampaignSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    required String primaryNpcId,
  }) async {
    final promptSettings = await _defaultPromptSettings();
    if (_campaignRepository != null) {
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final payload = {
        'id': id,
        'title': title,
        'premise': premise,
        'user_character_id': userCharacterId,
        'primary_npc_id': primaryNpcId,
        if (promptSettings != null) 'prompt_settings': promptSettings,
      };
      await _campaignRepository.save(payload);
      return CampaignSummary.fromJson(payload);
    }
    final response = await _send(() => _httpClient.post(
          Uri.parse('$baseUrl/api/v1/campaigns'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'title': title,
            'premise': premise,
            'user_character_id': userCharacterId,
            'primary_npc_id': primaryNpcId,
            if (promptSettings != null) 'prompt_settings': promptSettings,
          }),
        ));
    if (response.statusCode != 201) {
      throw CampaignApiException(_message(response));
    }
    return CampaignSummary.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) async {
    if (_characterRepository != null) {
      // [content] is Base64 for PNG and text for JSON/Markdown, matching the
      // backend preview contract.
      return switch (format) {
        'png' =>
          _cardParser.parsePng(base64Decode(content), sourceName: sourceName),
        'json' => _cardParser.parseJson(content, sourceName: sourceName),
        _ => _cardParser.parseMarkdown(content, sourceName: sourceName),
      };
    }
    final response = await _send(() => _httpClient.post(
          Uri.parse('$baseUrl/api/v1/characters/preview'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'format': format,
            'content': content,
            'source_name': sourceName
          }),
        ));
    if (response.statusCode != 200) {
      throw CampaignApiException(_message(response));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> repairCharacter({
    required Map<String, dynamic> card,
    required String name,
    required String description,
  }) async {
    if (_localDatabase != null) {
      final updated = Map<String, dynamic>.from(
        card['character'] is Map<String, dynamic>
            ? card['character'] as Map<String, dynamic>
            : card,
      );
      updated['name'] = name.trim();
      updated['description'] = description.trim();
      final result = Map<String, dynamic>.from(card);
      result['character'] = updated;
      // A reviewed name resolves only the missing-name diagnostic. Errors in
      // the source card (invalid JSON, damaged PNG) must still block saving.
      result['diagnostics'] = [
        for (final d in (card['diagnostics'] as List<dynamic>? ?? const []))
          if (!(name.trim().isNotEmpty &&
              d is Map &&
              d['code'] == 'missing_required_field' &&
              d['field_path'] == 'character.name'))
            d,
      ];
      return result;
    }
    final response = await _send(() => _httpClient.post(
          Uri.parse('$baseUrl/api/v1/characters/repair'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(
              {'card': card, 'name': name, 'description': description}),
        ));
    if (response.statusCode != 200) {
      throw CampaignApiException(_message(response));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async {
    if (_localDatabase != null) {
      final id = character['id'] as String? ??
          DateTime.now().microsecondsSinceEpoch.toString();
      final saved = Map<String, dynamic>.from(character)..['id'] = id;
      await _characterRepository!.save(saved);
      return saved;
    }
    final response = await _send(() => _httpClient.post(
          Uri.parse('$baseUrl/api/v1/characters'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(
              {'character': character, 'expected_role': expectedRole}),
        ));
    if (response.statusCode != 201) {
      throw CampaignApiException(_message(response));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    final snapshots = _snapshotRepository;
    if (snapshots != null) {
      final rows = await snapshots.listForCampaign(campaignId);
      return rows.map(CampaignSnapshot.fromJson).toList();
    }
    final response = await _send(() => _httpClient.get(
          Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/snapshots'),
        ));
    if (response.statusCode != 200) {
      throw CampaignApiException(_message(response));
    }
    final payload = jsonDecode(response.body) as List<dynamic>;
    return payload
        .map((item) => CampaignSnapshot.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async {
    final repository = _snapshotRepository;
    if (repository != null) {
      final snapshots = await repository.listForCampaign(campaignId);
      final snapshot = snapshots.firstWhere((item) => item['id'] == snapshotId,
          orElse: () => <String, dynamic>{});
      final sequence = snapshot['sequence'];
      if (sequence is! int) {
        throw const CampaignApiException('Snapshot is not available locally');
      }
      // Offline, a campaign's state is its turns, so removing later turns
      // (and the snapshots taken after them) restores it.
      await repository.restoreTo(campaignId, sequence);
      return;
    }
    final response = await _send(() => _httpClient.post(
          Uri.parse(
            '$baseUrl/api/v1/campaigns/$campaignId/snapshots/$snapshotId/restore',
          ),
        ));
    if (response.statusCode != 200) {
      throw CampaignApiException(_message(response));
    }
  }

  /// Sends one request with [timeout], turning a timeout or a network
  /// failure into a [CampaignApiException] the screens can show.
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(timeout);
    } on TimeoutException {
      throw const CampaignApiException(
          'The campaign server did not respond in time');
    } on http.ClientException {
      throw const CampaignApiException('Unable to reach the campaign server');
    }
  }

  String _message(http.Response response) {
    if (response.body.isEmpty) return 'Campaign server returned an error';
    try {
      final payload = jsonDecode(response.body) as Map<String, dynamic>;
      return payload['detail'] as String? ??
          'Campaign server returned an error';
    } catch (_) {
      return 'Campaign server returned HTTP ${response.statusCode}';
    }
  }
}
