/// Cloud voices from ElevenLabs text-to-speech (#770, ADR-021).
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../json_http.dart';
import 'clip_speech_engine.dart';
import 'cloud_voice_errors.dart';
import 'cloud_voice_provider.dart';
import 'speech_engine.dart';
import 'wav_clip.dart';

/// A [ClipSource] on the ElevenLabs text-to-speech endpoint, asking for
/// 24 kHz WAV. The key is read for each request, sent only in `xi-api-key`
/// and only to ElevenLabs' origin, and never kept.
class ElevenLabsClipSource implements ClipSource {
  ElevenLabsClipSource(this._client, this._readKey, this._canUse);

  final http.Client _client;
  final Future<String?> Function() _readKey;
  final Future<bool> Function() _canUse;

  static const _provider = CloudVoiceProvider.elevenlabs;
  static const _maxPages = 3;

  @override
  ClipProfile get profile => const ClipProfile(
    id: 'elevenlabs',
    revision: 1,
    model: 'eleven_flash_v2_5',
    voice: '',
    settings: {
      'destination': 'https://api.elevenlabs.io',
      'output': 'wav_24000',
    },
    playerSpeed: true,
  );

  @override
  ClipFormat get format => ClipFormat.wav;

  Future<String> _key() async {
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
    return key.trim();
  }

  /// The account's voices, as `voice_id` and name. Sends no story text.
  @override
  Future<List<SpeechVoice>> voices() async {
    final key = await _key();
    final voices = <SpeechVoice>[];
    String? token;
    for (var page = 0; page < _maxPages; page++) {
      final uri = Uri.parse('${_provider.origin}/v2/voices').replace(
        queryParameters: {'page_size': '100', 'next_page_token': ?token},
      );
      final response = await sendCloudRequest(
        _provider,
        () => _client.get(uri, headers: {'xi-api-key': key}),
      );
      final failure = CloudVoiceException.forStatus(
        _provider,
        response.statusCode,
        response.body,
      );
      if (failure != null) throw failure;
      final json = tryDecodeJson(response.body);
      if (json is! Map) break;
      if (json['voices'] case final List list) {
        for (final voice in list) {
          if (voice is Map && voice['voice_id'] is String) {
            final name = voice['name'];
            voices.add((
              name: voice['voice_id'] as String,
              locale: name is String ? name : '',
            ));
          }
        }
      }
      final next = json['next_page_token'];
      token = next is String ? next : null;
      if (json['has_more'] != true || token == null) break;
    }
    return voices;
  }

  @override
  Future<Uint8List> synthesize(ClipRequest request) async {
    if (request.voice.trim().isEmpty) {
      throw const CloudVoiceException(CloudVoiceProblem.noVoice, _provider);
    }
    final key = await _key();
    final uri = Uri.parse(
      '${_provider.origin}/v1/text-to-speech/'
      '${Uri.encodeComponent(request.voice.trim())}',
    ).replace(queryParameters: {'output_format': 'wav_24000'});
    final response = await sendCloudRequest(
      _provider,
      () => _client.post(
        uri,
        headers: {'xi-api-key': key, 'Content-Type': 'application/json'},
        body: jsonEncode({'text': request.text, 'model_id': profile.model}),
      ),
    );
    if (response.statusCode == 404) {
      throw const CloudVoiceException(CloudVoiceProblem.noVoice, _provider);
    }
    final failure = CloudVoiceException.forStatus(
      _provider,
      response.statusCode,
      response.body,
    );
    if (failure != null) throw failure;
    return response.bodyBytes;
  }
}
