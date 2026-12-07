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

class CampaignApiClient {
  CampaignApiClient({required this.baseUrl, http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final String baseUrl;
  final http.Client _httpClient;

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
