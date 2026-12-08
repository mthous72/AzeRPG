import 'dart:convert';

import 'package:http/http.dart' as http;

import 'local_database.dart';

class CampaignApiException implements Exception {
  const CampaignApiException(this.message);

  final String message;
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
      CharacterRepository? characterRepository})
      : _httpClient = httpClient ?? http.Client(),
        _localDatabase = localDatabase ?? LocalDatabase.current,
        _campaignRepository = campaignRepository ??
            (localDatabase == null
                ? null
                : LocalCampaignRepository(localDatabase)),
        _characterRepository = characterRepository ??
            (localDatabase == null
                ? null
                : LocalCharacterRepository(localDatabase));

  final String baseUrl;
  final http.Client _httpClient;
  final LocalDatabase? _localDatabase;
  final CampaignRepository? _campaignRepository;
  final CharacterRepository? _characterRepository;

  Future<List<CampaignSummary>> listCampaigns() async {
    if (_campaignRepository != null) {
      final rows = await _campaignRepository.list();
      return rows.map(CampaignSummary.fromJson).toList();
    }
    final response = await _httpClient
        .get(Uri.parse('$baseUrl/api/v1/campaigns'))
        .timeout(const Duration(seconds: 15));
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
    if (_campaignRepository != null) {
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final payload = {
        'id': id,
        'title': title,
        'premise': premise,
        'user_character_id': userCharacterId,
        'primary_npc_id': primaryNpcId,
      };
      await _campaignRepository.save(payload);
      return CampaignSummary.fromJson(payload);
    }
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/v1/campaigns'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'title': title,
        'premise': premise,
        'user_character_id': userCharacterId,
        'primary_npc_id': primaryNpcId,
      }),
    );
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
      if (format == 'json') return _previewLocalJson(content, sourceName);
      if (format == 'markdown') {
        return _previewLocalMarkdown(content, sourceName);
      }
      throw const CampaignApiException(
          'PNG import requires the online parser in this build');
    }
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/v1/characters/preview'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(
          {'format': format, 'content': content, 'source_name': sourceName}),
    );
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
      result['diagnostics'] = <dynamic>[];
      return result;
    }
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/v1/characters/repair'),
      headers: {'Content-Type': 'application/json'},
      body:
          jsonEncode({'card': card, 'name': name, 'description': description}),
    );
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
    final response = await _httpClient.post(
      Uri.parse('$baseUrl/api/v1/characters'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'character': character, 'expected_role': expectedRole}),
    );
    if (response.statusCode != 201) {
      throw CampaignApiException(_message(response));
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    if (_localDatabase != null) {
      final rows =
          await _localDatabase.listCampaignItems('snapshots', campaignId);
      return rows.map(CampaignSnapshot.fromJson).toList();
    }
    final response = await _httpClient.get(
      Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/snapshots'),
    );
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
    if (_localDatabase != null) {
      final snapshots =
          await _localDatabase.listCampaignItems('snapshots', campaignId);
      final snapshot = snapshots.firstWhere((item) => item['id'] == snapshotId,
          orElse: () => <String, dynamic>{});
      final sequence = snapshot['sequence'];
      if (sequence is! int) {
        throw const CampaignApiException('Snapshot is not available locally');
      }
      await _localDatabase.deleteCampaignItemsAfter(
          'turns', campaignId, sequence);
      await _localDatabase.putSetting(
          'restored_snapshot_$campaignId', snapshotId);
      return;
    }
    final response = await _httpClient.post(
      Uri.parse(
        '$baseUrl/api/v1/campaigns/$campaignId/snapshots/$snapshotId/restore',
      ),
    );
    if (response.statusCode != 200) {
      throw CampaignApiException(_message(response));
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

  Map<String, dynamic> _previewLocalJson(String content, String sourceName) {
    final payload = jsonDecode(content);
    if (payload is! Map<String, dynamic>) {
      throw const CampaignApiException(
          'JSON character card must contain an object');
    }
    final source = payload['data'] is Map<String, dynamic>
        ? payload['data'] as Map<String, dynamic>
        : payload;
    final name =
        (source['name'] ?? source['character_name'] ?? source['char_name'])
            ?.toString()
            .trim();
    final role = (source['role'] ?? source['type'] ?? source['character_type'])
        ?.toString()
        .toLowerCase();
    final normalizedRole =
        role == 'user' || role == 'player' || role == 'pc' ? 'user' : 'npc';
    final description =
        (source['description'] ?? source['bio'] ?? source['backstory'] ?? '')
            .toString();
    return {
      'character': {
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': name?.isNotEmpty == true ? name : 'Unnamed character',
        'role': normalizedRole,
        'description': description,
        'aliases': <String>[],
        'goals': <String>[],
        'personality':
            source['personality'] is List ? source['personality'] : <String>[],
        'extensions': payload['extensions'] ?? <String, dynamic>{},
        'provenance': {'source_format': 'json', 'source_name': sourceName},
      },
      'diagnostics': role == null
          ? [
              {
                'code': 'ambiguous_role',
                'severity': 'warning',
                'message': 'Role is missing; confirm the selected role.'
              }
            ]
          : <dynamic>[],
    };
  }

  Map<String, dynamic> _previewLocalMarkdown(
      String content, String sourceName) {
    final fields = <String, String>{};
    for (final line in content.split('\n')) {
      final match = RegExp(r'^\s*#?\s*([^:]+):\s*(.*)$').firstMatch(line);
      if (match != null) {
        fields[match.group(1)!.trim().toLowerCase()] = match.group(2)!.trim();
      }
    }
    final name = fields['name'] ?? fields['character'] ?? 'Unnamed character';
    final role = (fields['role'] ?? '').toLowerCase();
    return {
      'character': {
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': name,
        'role': role == 'user' || role == 'player' ? 'user' : 'npc',
        'description': content,
        'aliases': <String>[],
        'goals': <String>[],
        'personality': <String>[],
        'extensions': <String, dynamic>{},
        'provenance': {'source_format': 'markdown', 'source_name': sourceName},
      },
      'diagnostics': role.isEmpty
          ? [
              {
                'code': 'ambiguous_role',
                'severity': 'warning',
                'message': 'Role is missing; confirm the selected role.'
              }
            ]
          : <dynamic>[],
    };
  }
}
