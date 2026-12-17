/// The player's own speech server for read-aloud (#815): one speech-only
/// profile, kept apart from the story provider and its key.
library;

import 'package:flutter/foundation.dart';

/// The ID of the speech server's key in secure storage. Its own entry: the
/// story provider's keys are never sent here, and this key is never sent
/// anywhere else.
const speechServerKeyId = 'speech-server';

/// The suffix of the speech endpoint, after the base address.
const _speechPath = '/audio/speech';

/// A base address as the player typed it, checked and tidied (#815).
@immutable
class SpeechServerAddress {
  const SpeechServerAddress._(this.base, this.error);

  /// The address without a trailing slash or a `/audio/speech` ending, or
  /// null when [error] is set.
  final Uri? base;

  /// What is wrong with the address, in words for the player.
  final String? error;

  /// Checks [raw]: http or https, a host, no login in the address, no
  /// query or fragment. A trailing `/` and a trailing `/audio/speech` are
  /// dropped, so the endpoint path is added once.
  static SpeechServerAddress parse(String raw) {
    final text = raw.trim();
    if (text.isEmpty) {
      return const SpeechServerAddress._(
        null,
        'Enter the server address, such as http://127.0.0.1:8880/v1.',
      );
    }
    final uri = Uri.tryParse(text);
    final scheme = uri?.scheme.toLowerCase();
    if (uri == null || (scheme != 'http' && scheme != 'https')) {
      return const SpeechServerAddress._(
        null,
        'The address must start with http:// or https://.',
      );
    }
    if (uri.host.isEmpty) {
      return const SpeechServerAddress._(null, 'The address has no host.');
    }
    if (uri.userInfo.isNotEmpty) {
      return const SpeechServerAddress._(
        null,
        'Leave the name and password out of the address. Use the key field.',
      );
    }
    if (uri.hasQuery || uri.hasFragment) {
      return const SpeechServerAddress._(
        null,
        'The address cannot have a ? or # part.',
      );
    }
    final path = uri.path
        .replaceFirst(RegExp(r'/+$'), '')
        .replaceFirst(RegExp(r'/audio/speech$', caseSensitive: false), '');
    return SpeechServerAddress._(
      Uri(
        scheme: scheme,
        host: uri.host,
        port: uri.hasPort ? uri.port : null,
        path: path,
      ),
      null,
    );
  }

  /// Whether the address is this computer itself.
  bool get isLoopback {
    final host = base?.host.toLowerCase();
    return host == 'localhost' || host == '127.0.0.1' || host == '::1';
  }

  /// Whether text and key would travel unencrypted to another machine.
  bool get isPlainHttpRemote =>
      base != null && base!.scheme == 'http' && !isLoopback;

  Uri _under(String suffix) => base!.replace(path: '${base!.path}$suffix');

  /// Where the text is sent: the base address plus `/audio/speech`.
  Uri get speechUri => _under(_speechPath);

  /// Where the voices are listed.
  Uri get voicesUri => _under('/audio/voices');

  /// Where the models are listed.
  Uri get modelsUri => _under('/models');
}

/// The speech server profile (#815): a name, a base address, a model and a
/// voice. The key is in secure storage under [speechServerKeyId], never
/// here.
@immutable
class SpeechServerProfile {
  const SpeechServerProfile({
    required this.name,
    required this.baseUrl,
    required this.model,
    required this.voice,
  });

  final String name;
  final String baseUrl;
  final String model;
  final String voice;

  static const defaultName = 'Speech server';

  /// The checked address.
  SpeechServerAddress get address => SpeechServerAddress.parse(baseUrl);

  /// Whether the profile can make a request: a good address, a model and a
  /// voice.
  bool get isComplete =>
      address.base != null &&
      model.trim().isNotEmpty &&
      voice.trim().isNotEmpty;

  /// What a confirmation is stored against: the resolved endpoint. A
  /// different address, port or path is a different destination. Null when
  /// the address is not valid.
  String? get destination {
    final parsed = address;
    return parsed.base == null ? null : 'server@${parsed.speechUri}';
  }

  SpeechServerProfile copyWith({
    String? name,
    String? baseUrl,
    String? model,
    String? voice,
  }) => SpeechServerProfile(
    name: name ?? this.name,
    baseUrl: baseUrl ?? this.baseUrl,
    model: model ?? this.model,
    voice: voice ?? this.voice,
  );

  Map<String, Object> toJson() => {
    'name': name,
    'baseUrl': baseUrl,
    'model': model,
    'voice': voice,
  };

  /// The profile saved as [stored], or null when it is not one.
  static SpeechServerProfile? fromJson(Object? stored) {
    if (stored case {
      'name': final String name,
      'baseUrl': final String baseUrl,
      'model': final String model,
      'voice': final String voice,
    }) {
      return SpeechServerProfile(
        name: name,
        baseUrl: baseUrl,
        model: model,
        voice: voice,
      );
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is SpeechServerProfile &&
      other.name == name &&
      other.baseUrl == baseUrl &&
      other.model == model &&
      other.voice == voice;

  @override
  int get hashCode => Object.hash(name, baseUrl, model, voice);
}
