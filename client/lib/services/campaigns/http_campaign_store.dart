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
    return _request(() => _httpClient.get(_routes.campaigns()), 200,
        (json) => jsonObjectList(json).map(CampaignSummary.fromJson).toList());
  }

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    required String primaryNpcId,
    // The backend has no play styles, campaign types or content limits.
    String playStyle = 'rules',
    String campaignType = 'adventure',
    Map<String, dynamic>? contentLimits,
  }) async {
    final promptSettings = await _defaults?.forNewCampaign();
    return _request(
      () => _httpClient.post(
        _routes.campaigns(),
        headers: _json,
        body: jsonEncode({
          'title': title,
          'premise': premise,
          'user_character_id': userCharacterId,
          'primary_npc_id': primaryNpcId,
          if (promptSettings != null) 'prompt_settings': promptSettings,
        }),
      ),
      201,
      (json) => CampaignSummary.fromJson(jsonObject(json)),
    );
  }

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) =>
      _postJson(
          'characters/preview',
          200,
          {
            'format': format,
            'content': content,
            'source_name': sourceName,
          },
          CharacterCard.fromJson);

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) =>
      _postJson(
          'characters',
          201,
          {'character': character, 'expected_role': expectedRole},
          SavedCharacter.fromJson);

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) async {
    return _request(() => _httpClient.get(_routes.snapshots(campaignId)), 200,
        (json) => jsonObjectList(json).map(CampaignSnapshot.fromJson).toList());
  }

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) async {
    await sendChecked(
      () => _httpClient.post(_routes.restoreSnapshot(campaignId, snapshotId)),
      timeout: timeout,
      onFailure: _failure,
      accept: (status) => status == 200,
      anyError: true,
    );
  }

  Future<T> _postJson<T>(String path, int expected, Map<String, Object?> body,
          T Function(Map<String, dynamic> json) read) =>
      _request(
        () => _httpClient.post(_routes.api(path),
            headers: _json, body: jsonEncode(body)),
        expected,
        (json) => read(jsonObject(json)),
      );

  /// Sends one request with [timeout] and reads its body with [read]. Every
  /// failure is a [CampaignApiException] the screens can show.
  Future<T> _request<T>(Future<http.Response> Function() request, int expected,
          T Function(Object? json) read) =>
      requestJson(
        request,
        timeout: timeout,
        onFailure: _failure,
        read: read,
        accept: (status) => status == expected,
        anyError: true,
      );

  static CampaignApiException _failure(FailedRequest failure) =>
      CampaignApiException(switch (failure.reason) {
        RequestFailure.timeout => 'The campaign server did not respond in time',
        RequestFailure.unreachable => 'Unable to reach the campaign server',
        RequestFailure.status => _message(failure.response!),
        RequestFailure.malformed =>
          'The campaign server sent an unreadable reply',
      });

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
