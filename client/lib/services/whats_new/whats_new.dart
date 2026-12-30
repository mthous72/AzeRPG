import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The bundled what's-new file (#937, step 3 of #934). It is written by
/// hand for each release: see docs/operations/release-and-rollback.md.
const whatsNewAsset = 'assets/whats_new/whats_new.json';

/// The most releases Settings lists.
const whatsNewListed = 5;

/// What changed in one release, in a few plain lines.
@immutable
class WhatsNewRelease {
  const WhatsNewRelease({
    required this.version,
    required this.lines,
    this.newDots = const [],
  });

  /// A dotted number such as `0.3.0`.
  final String version;

  /// Short lines for a player: at least three, and as many as the release
  /// needs.
  final List<String> lines;

  /// The ids of menu items this release moved or added; each gets a New dot
  /// until it is opened once (see `FirstUseStore`).
  final List<String> newDots;

  /// A release read from the file's JSON, or null when it is not valid: no
  /// version, or no lines.
  static WhatsNewRelease? fromJson(Object? json) {
    if (json is! Map) return null;
    final version = json['version'];
    final lines = json['lines'];
    final dots = json['newDots'];
    if (version is! String || compareVersions(version, '0') < 0) return null;
    if (lines is! List) return null;
    final text = [
      for (final line in lines)
        if (line is String && line.trim().isNotEmpty) line.trim(),
    ];
    if (text.isEmpty) return null;
    return WhatsNewRelease(
      version: version,
      lines: text,
      newDots: [if (dots is List) ...dots.whereType<String>()],
    );
  }
}

/// Compares two dotted versions such as `0.3.0` and `0.10`, ignoring a
/// `+build` or `-pre` suffix. Negative when [a] is older. A part that is not
/// a number counts as 0.
int compareVersions(String a, String b) {
  List<int> parts(String v) => [
    for (final part in v.split(RegExp(r'[+-]')).first.split('.'))
      int.tryParse(part) ?? 0,
  ];
  final left = parts(a), right = parts(b);
  for (var i = 0; i < left.length || i < right.length; i++) {
    final x = i < left.length ? left[i] : 0;
    final y = i < right.length ? right[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

/// The releases in [text], newest first. A release that is not valid is
/// left out; text that is not the file's shape throws a [FormatException].
List<WhatsNewRelease> parseWhatsNew(String text) {
  final decoded = jsonDecode(text);
  final releases = decoded is Map ? decoded['releases'] : null;
  if (releases is! List) throw const FormatException('whats new: no releases');
  return [for (final release in releases) ?WhatsNewRelease.fromJson(release)]
    ..sort((a, b) => compareVersions(b.version, a.version));
}

/// Reads the bundled releases.
class WhatsNewLibrary {
  WhatsNewLibrary({this._bundle});

  final AssetBundle? _bundle;
  Future<List<WhatsNewRelease>>? _releases;

  /// The releases, newest first. A failed read is not kept, so a later call
  /// tries again.
  Future<List<WhatsNewRelease>> load() => _releases ??= _load().then(
    (releases) => releases,
    onError: (Object error, StackTrace stack) {
      _releases = null;
      Error.throwWithStackTrace(error, stack);
    },
  );

  Future<List<WhatsNewRelease>> _load() async =>
      parseWhatsNew(await (_bundle ?? rootBundle).loadString(whatsNewAsset));
}
