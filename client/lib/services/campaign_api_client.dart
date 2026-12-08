import 'dart:convert';

import 'package:http/http.dart' as http;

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
  CampaignApiClient({required this.baseUrl, http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _httpClient;

  Future<List<CampaignSummary>> listCampaigns() async {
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
}
