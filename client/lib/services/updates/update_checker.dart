// Asks GitHub whether a newer release than the running build is out (#774).
//
// No download link is built into the app: each check reads the repository's
// releases and takes the link from the newest one on the build's channel. The
// releases page is the only fixed link, kept as a fallback in every result.
// The check sends no key and nothing about the player or their campaigns: an
// unauthenticated request with a generic User-Agent.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../app_build.dart';
import '../device_capacity.dart';

/// The page that lists every release. Set at build time with
/// `--dart-define=AZERPG_RELEASES_URL=<url>`. Empty, as in a Google Play build,
/// hides the link on the Credits and licenses screen.
const releasesPageUrl = String.fromEnvironment(
  'AZERPG_RELEASES_URL',
  defaultValue: 'https://github.com/mthous72/AzeRPG/releases',
);

/// The tag prefix of the releases this build updates from, for example
/// `main-pre`, set by tools/check.ps1 and tools/build_linux.sh with
/// `--dart-define=AZERPG_UPDATE_CHANNEL=<prefix>`. Empty turns the check off:
/// a development build, or a Google Play build, which Play updates itself.
const updateChannel = String.fromEnvironment('AZERPG_UPDATE_CHANNEL');

const _apiBase = 'https://api.github.com/repos/mthous72/AzeRPG';

/// The platform whose release file the download link points at.
enum UpdatePlatform {
  android,
  windows,
  linux,
  other;

  /// The platform the app is running on.
  static UpdatePlatform get current => switch (defaultTargetPlatform) {
    TargetPlatform.android => UpdatePlatform.android,
    TargetPlatform.windows => UpdatePlatform.windows,
    TargetPlatform.linux => UpdatePlatform.linux,
    _ => UpdatePlatform.other,
  };
}

/// The CPU types an APK is built for, by their Android names, each with the
/// name the player sees.
const apkAbis = {
  'arm64-v8a': 'arm64 (64-bit ARM)',
  'armeabi-v7a': 'armeabi-v7a (32-bit ARM)',
  'x86_64': 'x86_64',
};

/// The CPU types this Android device runs, best first: `Build.SUPPORTED_ABIS`,
/// not the running build's own, so a device with the 32-bit APK installed by
/// mistake is offered the 64-bit one (#1015). Empty when it cannot be read.
Future<List<String>> androidSupportedAbis() async {
  try {
    return await deviceCapacityChannel.invokeListMethod<String>(
          'supportedAbis',
        ) ??
        const [];
  } on PlatformException {
    return const [];
  } on MissingPluginException {
    return const [];
  }
}

/// What a check found. Every result carries [releasesPage], the link to all
/// releases, for when the check failed or no file matches.
sealed class UpdateResult {
  const UpdateResult({this.releasesPage = releasesPageUrl});

  final String releasesPage;
}

/// The build is on the newest release of its channel.
class UpToDate extends UpdateResult {
  const UpToDate({required this.tag, super.releasesPage});

  /// The newest release's tag.
  final String tag;
}

/// A newer release is out.
class UpdateAvailable extends UpdateResult {
  const UpdateAvailable({
    required this.tag,
    required this.name,
    required this.publishedAt,
    required this.notes,
    required this.downloadUrl,
    required this.releaseUrl,
    this.diverged = false,
    this.abi,
    super.releasesPage,
  });

  final String tag;
  final String name;
  final DateTime? publishedAt;

  /// The release notes, as written on GitHub.
  final String notes;

  /// The release's file for this platform, or [releaseUrl] when it has none.
  final String downloadUrl;

  /// The CPU type of the APK [downloadUrl] links, a key of [apkAbis]. Null on
  /// other platforms, and when no APK could be matched to the device.
  final String? abi;

  /// The release's own page.
  final String releaseUrl;

  /// The build is from another branch, such as a test build, so the release
  /// from main is offered although it is not a descendant of the build.
  final bool diverged;
}

/// The check could not tell. [message] is for the player.
class UpdateCheckFailed extends UpdateResult {
  const UpdateCheckFailed(this.message, {super.releasesPage});

  final String message;
}

/// The build does not check: a development build, or one with no channel.
/// Nothing was requested, but the releases page link is still available.
class UpdateCheckOff extends UpdateResult {
  const UpdateCheckOff({super.releasesPage});
}

/// Finds the newest release on a channel and whether it is newer than a build.
class UpdateChecker {
  UpdateChecker({
    http.Client? client,
    this.channel = updateChannel,
    this.build = appBuild,
    UpdatePlatform? platform,
    this.releasesPage = releasesPageUrl,
    this.timeout = const Duration(seconds: 10),
    this.apiBase = _apiBase,
    this.supportedAbis = androidSupportedAbis,
  }) : _client = client ?? http.Client(),
       platform = platform ?? UpdatePlatform.current;

  final http.Client _client;

  /// The tag prefix of the releases to follow.
  final String channel;

  /// The running build's commit, empty in a development build.
  final String build;
  final UpdatePlatform platform;
  final String releasesPage;
  final Duration timeout;
  final String apiBase;

  /// The device's CPU types, asked for only on Android.
  final Future<List<String>> Function() supportedAbis;

  /// Whether [check] contacts GitHub at all.
  bool get enabled => channel.isNotEmpty && build.isNotEmpty;

  /// Checks for a newer release. Never throws: a problem comes back as
  /// [UpdateCheckFailed].
  Future<UpdateResult> check() async {
    if (!enabled) return UpdateCheckOff(releasesPage: releasesPage);
    try {
      return await _check();
    } on _CheckFailure catch (e) {
      return UpdateCheckFailed(e.message, releasesPage: releasesPage);
    } on TimeoutException {
      return UpdateCheckFailed(
        'GitHub did not answer in time. Try again later.',
        releasesPage: releasesPage,
      );
    } on http.ClientException {
      return UpdateCheckFailed(
        'Could not reach GitHub. Check your connection and try again.',
        releasesPage: releasesPage,
      );
    } catch (_) {
      return UpdateCheckFailed(_unexpected, releasesPage: releasesPage);
    }
  }

  static const _unexpected =
      'GitHub sent an answer the app could not read. Try again later.';

  Future<UpdateResult> _check() async {
    final releases = await _getJson('$apiBase/releases?per_page=30');
    if (releases is! List) throw const _CheckFailure(_unexpected);

    final candidates = <Map<String, dynamic>>[];
    for (final r in releases) {
      if (r is! Map<String, dynamic>) continue;
      if (r['draft'] == true) continue;
      final tag = r['tag_name'];
      if (tag is String && tag.startsWith(channel)) candidates.add(r);
    }
    if (candidates.isEmpty) {
      throw const _CheckFailure(
        'GitHub has no release for this version of the app yet.',
      );
    }
    // ISO 8601 UTC timestamps sort as text. A release with no date sorts last.
    String published(Map<String, dynamic> r) =>
        r['published_at'] is String ? r['published_at'] as String : '';
    candidates.sort((a, b) => published(b).compareTo(published(a)));
    final release = candidates.first;

    final tag = release['tag_name'] as String;
    final ref = _commitOf(release) ?? tag;
    if (_sameCommit(ref, build)) {
      return UpToDate(tag: tag, releasesPage: releasesPage);
    }

    final comparison = await _getJson('$apiBase/compare/$build...$ref');
    final status = comparison is Map ? comparison['status'] : null;
    switch (status) {
      case 'identical' || 'behind':
        return UpToDate(tag: tag, releasesPage: releasesPage);
      case 'ahead' || 'diverged':
        final abi = platform == UpdatePlatform.android
            ? (await supportedAbis()).where(apkAbis.containsKey).firstOrNull
            : null;
        return _available(release, abi: abi, diverged: status == 'diverged');
      default:
        throw const _CheckFailure(_unexpected);
    }
  }

  UpdateAvailable _available(
    Map<String, dynamic> release, {
    required bool diverged,
    required String? abi,
  }) {
    final tag = release['tag_name'] as String;
    final page = release['html_url'];
    final releaseUrl = page is String && page.isNotEmpty ? page : releasesPage;
    final name = release['name'];
    final notes = release['body'];
    final file = _downloadUrl(release, abi);
    return UpdateAvailable(
      tag: tag,
      name: name is String && name.isNotEmpty ? name : tag,
      publishedAt: DateTime.tryParse('${release['published_at']}'),
      notes: notes is String ? notes : '',
      downloadUrl: file ?? releaseUrl,
      abi: file == null ? null : abi,
      releaseUrl: releaseUrl,
      diverged: diverged,
      releasesPage: releasesPage,
    );
  }

  /// The link to the release's file for this platform, if it has one. On
  /// Android only the APK for [abi] will do: another CPU type's is never
  /// offered in its place.
  String? _downloadUrl(Map<String, dynamic> release, String? abi) {
    final assets = <(String, String)>[];
    final raw = release['assets'];
    if (raw is List) {
      for (final a in raw) {
        if (a is! Map) continue;
        final name = a['name'];
        final url = a['browser_download_url'];
        if (name is String && url is String && url.isNotEmpty) {
          assets.add((name, url));
        }
      }
    }
    String? first(bool Function(String name) test) {
      for (final (name, url) in assets) {
        if (test(name)) return url;
      }
      return null;
    }

    return switch (platform) {
      UpdatePlatform.android =>
        abi == null ? null : first((n) => _isApkFor(n, abi)),
      UpdatePlatform.windows =>
        first((n) => n.contains('-setup-') && n.endsWith('.exe')) ??
            first((n) => n.contains('windows') && n.endsWith('.zip')),
      UpdatePlatform.linux => first((n) => n.endsWith('.tar.gz')),
      UpdatePlatform.other => null,
    };
  }

  Future<Object?> _getJson(String url) async {
    final response = await _client
        .get(
          Uri.parse(url),
          headers: const {
            'User-Agent': 'AzeRPG',
            'Accept': 'application/vnd.github+json',
          },
        )
        .timeout(timeout);
    final code = response.statusCode;
    if (code == 403 || code == 429) {
      throw const _CheckFailure(
        'GitHub is limiting requests for now. Try again later.',
      );
    }
    if (code != 200) throw const _CheckFailure(_unexpected);
    try {
      return jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const _CheckFailure(_unexpected);
    }
  }
}

final _arm64Apk = RegExp(r'^azerpg-android-(?:offline-)?[0-9a-f]{7,40}\.apk$');

/// Whether the release file [name] is the APK for [abi]. The arm64 APK has the
/// plain name; the others end in their CPU type, after a `.`, or after a `-`
/// in releases up to main-pre.11.
bool _isApkFor(String name, String abi) => abi == 'arm64-v8a'
    ? _arm64Apk.hasMatch(name)
    : name.endsWith('.$abi.apk') || name.endsWith('-$abi.apk');

final _commitInFile = RegExp(
  r'^azerpg-(?:android|windows-setup|windows|linux)-(?:offline-)?([0-9a-f]{7,40})\.',
);
final _hex = RegExp(r'^[0-9a-f]{7,40}$');

/// The commit a release was built from: named in its files, else its target
/// when that is a commit and not a branch. Null when neither says.
String? _commitOf(Map<String, dynamic> release) {
  final assets = release['assets'];
  if (assets is List) {
    for (final a in assets) {
      final name = a is Map ? a['name'] : null;
      final m = name is String ? _commitInFile.firstMatch(name) : null;
      if (m != null) return m.group(1);
    }
  }
  final target = release['target_commitish'];
  if (target is String && _hex.hasMatch(target)) return target;
  return null;
}

/// Whether two commit ids, short or full, name the same commit.
bool _sameCommit(String a, String b) =>
    a.isNotEmpty && b.isNotEmpty && (a.startsWith(b) || b.startsWith(a));

class _CheckFailure implements Exception {
  const _CheckFailure(this.message);

  final String message;
}
