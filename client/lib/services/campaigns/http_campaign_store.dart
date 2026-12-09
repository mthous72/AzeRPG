import 'dart:convert';

import 'package:http/http.dart' as http;

import '../api_routes.dart';
import '../json_http.dart';
import '../local_database.dart';
import '../network_timeouts.dart';
import '../settings/default_prompt_settings_store.dart';
import 'campaign_store.dart';

/// Campaigns, characters and snapshots kept by the AzeRPG backend.
class HttpCampaignStore implements CampaignStore {
  HttpCampaignStore({
    required this.baseUrl,
    required http.Client httpClient,
    SettingsRepository? settings,
    Duration? timeout,
  })  : timeout = timeout ?? NetworkTimeouts.standard.request,
        _httpClient = httpClient,
        _routes = ApiRoutes(baseUrl),
        _defaults =
            settings == null ? null : DefaultPromptSettingsStore(settings);

  final String baseUrl;
  final http.Client _httpClient;
  final ApiRoutes _routes;

  /// Default campaign settings, kept on the device and sent with each new
  /// campaign.
  final DefaultPromptSettingsStore? _defaults;

  /// How long to wait for any one response.
  final Duration timeout;

  static const _json = {'Content-Type': 'application/json'};

  @override
  Future<List<CampaignSummary>> listCampaigns() async {
    final response = await _send(() => _httpClient.get(_routes.campaigns()));
    _expect(response, 200);
    return (jsonDecode(response.body) as List<dynamic>)
        .map((item) => CampaignSummary.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    required String primaryNpcId,
  }) async {
    final promptSettings = await _defaults?.forNewCampaign();
    final response = await _send(() => _httpClient.post(
          _routes.campaigns(),
          headers: _json,
          body: jsonEncode({
            'title': title,
            'premise': premise,
            'user_character_id': userCharacterId,
            'primary_npc_id': primaryNpcId,
            if (promptSettings != null) 'prompt_settings': promptSettings,
          }),
        ));
    _expect(response, 201);
    return CampaignSummary.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  @override
  Future<Map<String, dynamic>> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) =>
      _postJson('characters/preview', 200, {
        'format': format,
        'content': content,
        'source_name': sourceName,
      });

  @override
  Future<Map<String, dynamic>> repairCharacter({
    required Map<String, dynamic> card,
    required String name,
    required String description,
  }) =>
      _postJson('characters/repair', 200,
          {'card': card, 'name': name, 'description': description});

  @override
  Future<Map<String, dynamic>> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) =>
      _postJson('characters', 201,
          {'character': character, 'expected_role': expectedRole});

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    final response =
        await _send(() => _httpClient.get(_routes.snapshots(campaignId)));
    _expect(response, 200);
    return (jsonDecode(response.body) as List<dynamic>)
        .map((item) => CampaignSnapshot.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async {
    final response = await _send(() =>
        _httpClient.post(_routes.restoreSnapshot(campaignId, snapshotId)));
    _expect(response, 200);
  }

  Future<Map<String, dynamic>> _postJson(
      String path, int expected, Map<String, Object?> body) async {
    final response = await _send(() => _httpClient.post(_routes.api(path),
        headers: _json, body: jsonEncode(body)));
    _expect(response, expected);
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  /// Sends one request with [timeout], turning a timeout or a network
  /// failure into a [CampaignApiException] the screens can show.
  Future<http.Response> _send(Future<http.Response> Function() request) =>
      sendWithTimeout(
        request,
        timeout: timeout,
        onFailure: (failure) => CampaignApiException(switch (failure) {
          HttpFailure.timeout => 'The campaign server did not respond in time',
          HttpFailure.unreachable => 'Unable to reach the campaign server',
        }),
      );

  static void _expect(http.Response response, int status) {
    if (response.statusCode != status) {
      throw CampaignApiException(_message(response));
    }
  }

  /// The backend's `detail`, or a generic message.
  static String _message(http.Response response) {
    final decoded = tryDecodeJson(response.body);
    if (decoded is! Map) {
      return response.body.isEmpty
          ? 'Campaign server returned an error'
          : 'Campaign server returned HTTP ${response.statusCode}';
    }
    final detail = decoded['detail'];
    if (detail == null) return 'Campaign server returned an error';
    return errorDetail(detail) ??
        'Campaign server returned HTTP ${response.statusCode}';
  }
}
