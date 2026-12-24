/// Cloud voices from Gemini text-to-speech (#770, ADR-026).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'clip_speech_engine.dart';
import 'cloud_voice_errors.dart';
import 'cloud_voice_provider.dart';
import 'speech_engine.dart';
import 'wav_clip.dart';

/// A [ClipSource] on the Gemini `interactions` endpoint. The key is read for
/// each request, sent only in `x-goog-api-key` and only to Google's
/// origin, and never kept.
class GeminiClipSource implements ClipSource {
  GeminiClipSource(this._client, this._readKey, this._canUse);

  final http.Client _client;
  final Future<String?> Function() _readKey;
  final Future<bool> Function() _canUse;

  static const _provider = CloudVoiceProvider.gemini;
  static const defaultVoice = 'Kore';

  @override
  ClipProfile get profile => const ClipProfile(
    id: 'gemini',
    revision: 1,
    model: 'gemini-3.8-flash-tts',
    voice: defaultVoice,
    settings: {'destination': 'https://generativelanguage.googleapis.com'},
    playerSpeed: true,
  );

  @override
  ClipFormat get format => ClipFormat.wav;

  @override
  Future<List<SpeechVoice>> voices() async => [
    for (final name in CloudVoiceProvider.geminiVoices)
      (name: name, locale: ''),
  ];

  @override
  Future<Uint8List> synthesize(ClipRequest request) async {
    if (!await _canUse()) {
      throw const CloudVoiceException(
        CloudVoiceProblem.notConfirmed,
        _provider,
      );
    }
    final key = await _readKey();
    if (key == null || key.trim().isEmpty) {
      throw const CloudVoiceException(CloudVoiceProblem.badKey, _provider);
    }
    final voice = request.voice.isEmpty ? defaultVoice : request.voice;
    final response = await sendCloudRequest(
      _provider,
      () => _client.post(
        Uri.parse('${_provider.origin}/v1beta/interactions'),
        headers: {
          'x-goog-api-key': key.trim(),
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': profile.model,
          'input': [
            {
              'type': 'user_input',
              'content': [
                {'type': 'text', 'text': request.text},
              ],
            },
          ],
          'response_format': {'type': 'audio'},
          'generation_config': {
            'speech_config': [
              {'voice': voice},
            ],
          },
        }),
      ),
    );
    final failure = CloudVoiceException.forStatus(
      _provider,
      response.statusCode,
      response.body,
    );
    if (failure != null) throw failure;
    final audio = _audioIn(response.body);
    if (audio == null) {
      throw const CloudVoiceException(CloudVoiceProblem.rejected, _provider);
    }
    final riff =
        audio.length >= 4 &&
        String.fromCharCodes(audio.sublist(0, 4)) == 'RIFF';
    return riff ? audio : wavFromPcm16(audio);
  }

  /// The last audio item's bytes in `steps[].content[]`, or null.
  static Uint8List? _audioIn(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map || json['steps'] is! List) return null;
      String? data;
      for (final step in json['steps'] as List) {
        if (step is! Map || step['content'] is! List) continue;
        for (final item in step['content'] as List) {
          if (item is Map &&
              item['type'] == 'audio' &&
              item['data'] is String) {
            data = item['data'] as String;
          }
        }
      }
      if (data == null || data.isEmpty) return null;
      return base64Decode(data);
    } on FormatException {
      return null;
    }
  }
}
