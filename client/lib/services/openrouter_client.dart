import 'dart:convert';

import 'package:http/http.dart' as http;

import 'secure_key_store.dart';

class OpenRouterException implements Exception {
  const OpenRouterException(this.message);

  final String message;

  @override
  String toString() => 'OpenRouterException: $message';
}

class OpenRouterClient {
  OpenRouterClient({
    required SecureKeyStore keyStore,
    http.Client? httpClient,
    this.baseUrl = 'https://openrouter.ai/api/v1',
    this.model = 'openai/gpt-4o-mini',
  })  : _keyStore = keyStore,
        _httpClient = httpClient ?? http.Client();

  final SecureKeyStore _keyStore;
  final http.Client _httpClient;
  final String baseUrl;
  final String model;

  Future<bool> testConnection() async {
    final key = await _readKey();
    final response = await _send(
      () => _httpClient.get(
        Uri.parse('$baseUrl/models'),
        headers: _headers(key),
      ),
    );
    return response.statusCode == 200;
  }

  Future<String> generate({
    required String systemPrompt,
    required String userMessage,
  }) async {
    final key = await _readKey();
    final response = await _send(
      () => _httpClient.post(
        Uri.parse('$baseUrl/chat/completions'),
        headers: {..._headers(key), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': model,
          'messages': [
            {'role': 'system', 'content': systemPrompt},
            {'role': 'user', 'content': userMessage},
          ],
        }),
      ),
    );

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>?;
    final firstChoice = choices?.firstOrNull as Map<String, dynamic>?;
    final message = firstChoice?['message'] as Map<String, dynamic>?;
    final content = message?['content'] as String?;
    if (content == null || content.isEmpty) {
      throw const OpenRouterException(
          'OpenRouter returned no generated content');
    }
    return content;
  }

  Map<String, String> _headers(String key) {
    return {
      'Authorization': 'Bearer $key',
      'Content-Type': 'application/json',
      'X-Title': 'AzeRPG',
    };
  }

  Future<String> _readKey() async {
    final key = await _keyStore.readOpenRouterKey();
    if (key == null || key.isEmpty) {
      throw const OpenRouterException('OpenRouter key is not configured');
    }
    return key;
  }

  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      final response = await request();
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw const OpenRouterException('OpenRouter request failed');
      }
      return response;
    } on OpenRouterException {
      rethrow;
    } catch (_) {
      throw const OpenRouterException('Unable to reach OpenRouter');
    }
  }
}
