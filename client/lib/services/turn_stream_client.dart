import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import 'diagnostic_logger.dart';
import 'direct_turn_prompt.dart';
import 'local_database.dart';
import 'local_recap.dart';
import 'openrouter_client.dart';
import 'secure_key_store.dart';
import 'sse_parser.dart';

class TurnStreamException implements Exception {
  const TurnStreamException(this.message, {this.requestId});
  final String message;
  final String? requestId;
  @override
  String toString() => 'TurnStreamException: $message';
}

class TurnStreamClient {
  TurnStreamClient({
    required this.baseUrl,
    http.Client? httpClient,
    DiagnosticLogger? logger,
    this.providerMode = 'backend',
    SecureKeyStore? keyStore,
    LocalDatabase? localDatabase,
    OpenRouterClient? openRouterClient,
    this.offlineSeed,
    this.connectTimeout = const Duration(seconds: 30),
    this.requestTimeout = const Duration(seconds: 15),
    this.recapTimeout = const Duration(seconds: 30),
    this.idleTimeout = const Duration(seconds: 40),
  })  : _httpClient = httpClient ?? http.Client(),
        _logger = logger ?? const DiagnosticLogger(),
        _keyStore = keyStore,
        _openRouterClient = openRouterClient,
        _localDatabase = localDatabase ?? LocalDatabase.current {
    final database = _localDatabase;
    if (database != null) {
      _turns = LocalTurnRepository(database);
      _snapshots = LocalSnapshotRepository(database);
      _recaps = LocalRecapRepository(database);
      _campaigns = LocalCampaignRepository(database);
      _characters = LocalCharacterRepository(database);
    }
  }

  final String baseUrl;
  final http.Client _httpClient;
  final DiagnosticLogger _logger;
  final String providerMode;
  final SecureKeyStore? _keyStore;
  final OpenRouterClient? _openRouterClient;
  final LocalDatabase? _localDatabase;

  // Local storage, set when a database is available.
  TurnRepository? _turns;
  SnapshotRepository? _snapshots;
  RecapRepository? _recaps;
  CampaignRepository? _campaigns;
  CharacterRepository? _characters;

  final int? offlineSeed;

  /// How long to wait for the campaign server to start a turn stream. Gaps
  /// between events are bounded by the caller.
  final Duration connectTimeout;

  /// How long to wait for the turn list.
  final Duration requestTimeout;

  /// How long to wait for a recap; the backend writes it with the model.
  final Duration recapTimeout;

  /// How long a started turn stream may go without sending anything. It ends
  /// the HTTP stream itself, so a stalled connection is closed, not leaked.
  final Duration idleTimeout;
  String? lastRequestId;

  /// Offline and direct modes keep turns in the local database.
  bool get _isLocal => providerMode == 'offline' || providerMode == 'direct';

  Stream<String> streamTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    if (providerMode == 'offline') {
      yield* _streamOfflineTurn(
          campaignId: campaignId, playerInput: playerInput, turnId: turnId);
      return;
    }
    if (providerMode == 'direct') {
      yield* _streamDirectTurn(
          campaignId: campaignId, playerInput: playerInput, turnId: turnId);
      return;
    }
    late http.StreamedResponse response;
    try {
      final requestId = _requestId();
      lastRequestId = requestId;
      final request = http.Request(
        'POST',
        Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns/stream'),
      )
        ..headers['Content-Type'] = 'application/json'
        ..headers['X-Request-ID'] = requestId
        ..body = jsonEncode({
          'player_input': playerInput,
          if (turnId != null) 'turn_id': turnId
        });
      if (providerMode == 'backend') {
        final key = await _keyStore?.readOpenRouterKey();
        if (key != null && key.trim().isNotEmpty) {
          // The key is sent only over HTTPS, or to a server on this machine.
          if (!_isSecureOrLoopback(Uri.parse(baseUrl))) {
            throw const TurnStreamException(
                'Backend provider mode requires HTTPS');
          }
          request.headers['X-OpenRouter-Key'] = key.trim();
        }
      }
      response = await _httpClient.send(request).timeout(connectTimeout);
    } on TurnStreamException {
      rethrow;
    } catch (error) {
      _logger.error('campaign stream request failed: $error');
      throw TurnStreamException('Unable to reach the campaign server',
          requestId: lastRequestId);
    }
    if (response.statusCode != 200) {
      await response.stream.drain();
      final message = switch (response.statusCode) {
        401 => 'The campaign server needs your OpenRouter key. '
            'Add it in OpenRouter settings.',
        404 => 'The campaign server does not know this campaign.',
        409 => 'This action conflicts with a saved turn. Reload the campaign.',
        503 =>
          'The campaign provider is unavailable. Check its configuration and retry.',
        _ =>
          'The campaign server could not complete the turn (HTTP ${response.statusCode}).',
      };
      throw TurnStreamException(message,
          requestId: response.headers['x-request-id'] ?? lastRequestId);
    }
    var completed = false;
    final requestId = response.headers['x-request-id'] ?? lastRequestId;
    lastRequestId = requestId;
    try {
      await for (final event in response.stream
          .timeout(idleTimeout)
          .transform(const SseParser())) {
        final decoded = jsonDecode(event.data);
        final payload = decoded is Map<String, dynamic>
            ? decoded
            : const <String, dynamic>{};
        if (event.event == 'error' || payload.containsKey('error')) {
          throw TurnStreamException(_errorMessage(payload['error']),
              requestId: requestId);
        }
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Turn stream event is not an object');
        }
        if (event.event == 'complete') completed = true;
        final text = payload['text'];
        if (text is String && text.isNotEmpty) yield text;
      }
      if (!completed) {
        throw TurnStreamException('The turn stream disconnected',
            requestId: requestId);
      }
    } on TurnStreamException catch (error) {
      _logger.error('campaign stream failed: ${error.message}');
      rethrow;
    } on TimeoutException {
      // Passed on as a timeout, so the page can report it as one.
      _logger.error('campaign stream stopped responding');
      rethrow;
    } catch (error) {
      _logger.error('campaign stream disconnected: $error');
      throw TurnStreamException('The turn stream disconnected',
          requestId: requestId);
    }
  }

  Future<List<Map<String, dynamic>>> loadTurns(String campaignId) async {
    if (_isLocal) {
      return await _turns?.listForCampaign(campaignId) ?? const [];
    }
    final response = await _httpClient
        .get(Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/turns'))
        .timeout(requestTimeout);
    if (response.statusCode != 200) {
      throw const TurnStreamException('Unable to reload the campaign');
    }
    return (jsonDecode(response.body) as List<dynamic>)
        .cast<Map<String, dynamic>>();
  }

  Future<String> loadRecap(String campaignId) async {
    if (_isLocal) return _localRecap(campaignId);
    final response = await _httpClient
        .post(Uri.parse('$baseUrl/api/v1/campaigns/$campaignId/recap'),
            headers: {'Content-Type': 'application/json'}, body: '{}')
        .timeout(recapTimeout);
    if (response.statusCode != 200) {
      throw const TurnStreamException('Unable to load the recap');
    }
    final decoded = jsonDecode(response.body);
    final summary = decoded is Map<String, dynamic> ? decoded['summary'] : null;
    if (summary is! String) {
      throw const TurnStreamException('Unable to load the recap');
    }
    return summary;
  }

  String get _recapLabel =>
      providerMode == 'offline' ? 'Offline recap' : 'Recap';

  /// The stored recap when it covers the latest turn; otherwise one built
  /// from the turns, which is then stored.
  Future<String> _localRecap(String campaignId) async {
    final turns = await loadTurns(campaignId);
    if (turns.isEmpty) return LocalRecap.empty;
    final latest = turns.last['sequence'];
    final stored = await _recaps?.read(campaignId);
    if (stored != null && stored.throughSequence == latest) {
      return stored.summary;
    }
    return _storeRecap(campaignId, turns);
  }

  /// Builds the recap of [turns] and stores it. A recap that cannot be stored
  /// is still returned: it is rebuilt next time.
  Future<String> _storeRecap(
      String campaignId, List<Map<String, dynamic>> turns) async {
    final summary =
        LocalRecap.build(turns, label: _recapLabel, seed: offlineSeed ?? 0);
    final latest = turns.last['sequence'];
    if (latest is int) {
      try {
        await _recaps?.save(
            campaignId, StoredRecap(summary: summary, throughSequence: latest));
      } catch (error) {
        _logger.error('recap could not be stored: $error');
      }
    }
    return summary;
  }

  /// The text of a stream `error` value: a string, or an object's `message`
  /// or `detail`.
  static String _errorMessage(Object? error) {
    if (error is String && error.trim().isNotEmpty) return error;
    if (error is Map) {
      for (final key in const ['message', 'detail']) {
        final value = error[key];
        if (value is String && value.trim().isNotEmpty) return value;
      }
    }
    return 'Turn generation failed';
  }

  String _requestId() => DateTime.now().microsecondsSinceEpoch.toString();

  static bool _isSecureOrLoopback(Uri uri) =>
      uri.scheme == 'https' ||
      const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);

  /// Direct mode: stream from OpenRouter with the stored key, then save the
  /// turn locally. A failed or cut-off reply saves nothing.
  Stream<String> _streamDirectTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    final turns = _turns;
    if (turns == null) {
      throw const TurnStreamException('Local storage is not available');
    }
    final openRouter = _openRouterClient ??
        (_keyStore == null ? null : OpenRouterClient(keyStore: _keyStore));
    if (openRouter == null) {
      throw const TurnStreamException('Direct mode is not configured');
    }
    final existing = await turns.listForCampaign(campaignId);
    if (turnId != null) {
      // A retry of a turn that already finished replays it instead of
      // generating (and paying for) a second reply.
      for (final turn in existing) {
        if (turn['id'] == turnId) {
          lastRequestId = turnId;
          yield turn['narration'] as String? ?? '';
          return;
        }
      }
    }
    final campaign =
        _findById(await _campaigns!.list(), campaignId) ?? const {};
    final characters = await _characters!.list();
    final prompt = DirectTurnPrompt.build(
      campaign: campaign,
      userCharacter: _findById(characters, campaign['user_character_id']),
      primaryNpc: _findById(characters, campaign['primary_npc_id']),
      history: existing,
      playerInput: playerInput,
    );
    final narration = StringBuffer();
    try {
      await for (final chunk in openRouter.streamGenerate(
        systemPrompt: prompt.systemPrompt,
        userMessage: prompt.userMessage,
        model: prompt.model,
        temperature: prompt.temperature,
        maxOutputTokens: prompt.maxOutputTokens,
      )) {
        narration.write(chunk);
        yield chunk;
      }
    } on OpenRouterException catch (error) {
      _logger.error('direct turn failed: ${error.message}');
      throw TurnStreamException(error.message);
    }
    if (narration.isEmpty) {
      throw const TurnStreamException('OpenRouter returned no narration');
    }
    final id = turnId ?? _requestId();
    await _saveLocalTurn(
      campaignId: campaignId,
      existing: existing,
      id: id,
      playerInput: playerInput,
      narration: narration.toString(),
    );
    lastRequestId = id;
  }

  static Map<String, dynamic>? _findById(
      List<Map<String, dynamic>> rows, Object? id) {
    for (final row in rows) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  /// Saves a played turn after [existing], its snapshot, and the campaign's
  /// updated recap.
  Future<void> _saveLocalTurn({
    required String campaignId,
    required List<Map<String, dynamic>> existing,
    required String id,
    required String playerInput,
    required String narration,
  }) async {
    final sequence = existing.length + 1;
    final turn = <String, dynamic>{
      'id': id,
      'campaign_id': campaignId,
      'sequence': sequence,
      'player_input': playerInput,
      'narration': narration,
    };
    final recap = await _storeRecap(campaignId, [...existing, turn]);
    await _turns!.save({...turn, 'recap': recap});
    await _snapshots!.save({
      'id': 'snapshot-$id',
      'campaign_id': campaignId,
      'sequence': sequence,
      'created_at': DateTime.now().toUtc().toIso8601String(),
    });
  }

  Stream<String> _streamOfflineTurn({
    required String campaignId,
    required String playerInput,
    String? turnId,
  }) async* {
    final turns = _turns;
    if (turns == null) {
      throw const TurnStreamException('Offline storage is not available');
    }
    final existing = await turns.listForCampaign(campaignId);
    final id = turnId ?? _requestId();
    final random = Random((offlineSeed ?? 0) + existing.length);
    final responses = [
      'the world responds with a cautious silence',
      'a new path opens beyond the familiar road',
      'an unexpected ally answers from the shadows',
    ];
    final narration =
        'Offline turn ${existing.length + 1}: ${responses[random.nextInt(responses.length)]} to "$playerInput".';
    await _saveLocalTurn(
      campaignId: campaignId,
      existing: existing,
      id: id,
      playerInput: playerInput,
      narration: narration,
    );
    lastRequestId = id;
    for (final chunk in [
      narration.substring(0, narration.length ~/ 2),
      narration.substring(narration.length ~/ 2)
    ]) {
      yield chunk;
    }
  }
}
