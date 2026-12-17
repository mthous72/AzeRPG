/// A disk cache of spoken clips (#813), so a passage plays again without a
/// new request.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../legacy_data_migrator.dart';
import 'wav_clip.dart';

/// [text] as the cache compares it: runs of white space as one space, and
/// none at the ends. Case and punctuation stay; a voice reads them.
String normalizeSpokenText(String text) =>
    text.replaceAll(RegExp(r'\s+'), ' ').trim();

/// What a clip was made from. Two keys with the same [digest] sound the
/// same.
///
/// There is no field for a secret (an API key) or for the player's volume:
/// neither changes the clip.
@immutable
class ClipKey {
  ClipKey({
    required String? campaignId,
    required String text,
    required this.profileId,
    required this.profileRevision,
    required this.model,
    required this.voice,
    required Map<String, Object?> settings,
    required this.format,
  }) : campaignId = campaignId ?? '',
       text = normalizeSpokenText(text),
       settings = Map.unmodifiable(settings);

  /// The version of the key's input set. Raising it makes every clip cached
  /// before a miss.
  static const version = 1;

  /// The campaign the clip belongs to; empty for none (such as **Try it**).
  final String campaignId;

  /// The spoken text, normalized.
  final String text;

  /// The speech profile and its revision, which changes whenever the
  /// profile does.
  final String profileId;
  final int profileRevision;
  final String model;

  /// The voice used, after defaults are applied.
  final String voice;

  /// Synthesis settings such as speed: JSON values only.
  final Map<String, Object?> settings;
  final ClipFormat format;

  /// The key as one opaque string: the SHA-256 of a canonical JSON form.
  late final String digest = sha256
      .convert(
        utf8.encode(
          _canonicalJson({
            'v': version,
            'campaign': campaignId,
            'text': text,
            'profile': profileId,
            'revision': profileRevision,
            'model': model,
            'voice': voice,
            'settings': settings,
            'format': format.name,
          }),
        ),
      )
      .toString();

  /// The folder of [campaignId]'s clips.
  String get campaignFolder => campaignFolderFor(campaignId);

  /// The folder name for campaign [campaignId] (null or empty for none).
  static String campaignFolderFor(String? campaignId) => [
    // The first 16 bytes of the digest, as 32 hex digits.
    for (final byte
        in sha256
            .convert(utf8.encode('campaign:${campaignId ?? ''}'))
            .bytes
            .take(16))
      byte.toRadixString(16).padLeft(2, '0'),
  ].join();

  @override
  bool operator ==(Object other) => other is ClipKey && other.digest == digest;

  @override
  int get hashCode => digest.hashCode;
}

/// JSON with every map's keys sorted, so equal values encode the same.
String _canonicalJson(Object? value) => jsonEncode(_sorted(value));

Object? _sorted(Object? value) => switch (value) {
  Map() => {
    for (final key in value.keys.map((k) => '$k').toList()..sort())
      key: _sorted(value[key]),
  },
  List() => [for (final item in value) _sorted(item)],
  _ => value,
};

/// The file operations [ClipCache] uses. Tests use a fake.
abstract interface class ClipFiles {
  Future<void> createDirectory(String path);

  /// Writes [bytes] to [path] and flushes them to disk.
  Future<void> writeBytes(String path, List<int> bytes);

  /// Moves [from] to [to], replacing [to] if it exists.
  Future<void> rename(String from, String to);

  /// Deletes the file at [path]. A missing file is not an error.
  Future<void> delete(String path);

  /// Deletes [path] and everything in it. A missing folder is not an error.
  Future<void> deleteDirectory(String path);

  /// The file's size, or null when there is no such file.
  Future<int?> length(String path);

  /// The file's text, or null when there is no such file.
  Future<String?> readString(String path);

  /// Every file under [path], at any depth. Empty when it does not exist.
  Future<List<String>> listFiles(String path);
}

/// [ClipFiles] on the device's file system.
class IoClipFiles implements ClipFiles {
  const IoClipFiles();

  @override
  Future<void> createDirectory(String path) =>
      Directory(path).create(recursive: true);

  @override
  Future<void> writeBytes(String path, List<int> bytes) =>
      File(path).writeAsBytes(bytes, flush: true);

  @override
  Future<void> rename(String from, String to) => File(from).rename(to);

  @override
  Future<void> delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> deleteDirectory(String path) async {
    final dir = Directory(path);
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  @override
  Future<int?> length(String path) async {
    final file = File(path);
    return await file.exists() ? file.length() : null;
  }

  @override
  Future<String?> readString(String path) async {
    final file = File(path);
    return await file.exists() ? file.readAsString() : null;
  }

  @override
  Future<List<String>> listFiles(String path) async {
    final dir = Directory(path);
    if (!await dir.exists()) return const [];
    return [
      await for (final entity in dir.list(recursive: true))
        if (entity is File) entity.path,
    ];
  }
}

/// A clip in the cache: the file to play and how long it lasts.
typedef CachedClip = ({String path, Duration duration});

class _Entry {
  _Entry({
    required this.campaign,
    required this.bytes,
    required this.used,
    required this.duration,
    required this.format,
  });

  final String campaign;
  final int bytes;
  int used;
  final Duration duration;
  final ClipFormat format;

  Map<String, Object> toJson() => {
    'campaign': campaign,
    'bytes': bytes,
    'used': used,
    'durationUs': duration.inMicroseconds,
    'format': format.name,
  };

  static _Entry? fromJson(Object? json) {
    if (json case {
      'campaign': final String campaign,
      'bytes': final int bytes,
      'used': final int used,
      'durationUs': final int duration,
      'format': final String format,
    }) {
      final known = ClipFormat.values.where((f) => f.name == format);
      if (known.isEmpty) return null;
      return _Entry(
        campaign: campaign,
        bytes: bytes,
        used: used,
        duration: Duration(microseconds: duration),
        format: known.single,
      );
    }
    return null;
  }
}

class _Manifest {
  _Manifest(this.campaign, this.clips);

  final String campaign;
  final List<String> clips;
}

/// Spoken clips kept on disk (#813), scoped by [ClipKey].
///
/// Under its root folder:
/// - `clips/<campaign folder>/<digest>.<ext>`: the clips;
/// - `tmp/`: writes in progress, swept when the cache opens;
/// - `index.json`: each clip's campaign, size, last use and duration, and
///   each passage's ordered clips (its manifest).
///
/// A clip is written to `tmp/` first and moved into place only if neither
/// its campaign was purged nor its key removed meanwhile, so no partial file
/// and no removed entry is ever left. The cache holds at most [maxBytes];
/// the least recently used clips not [pin]ned go first.
///
/// It never throws: any failure is logged and the clip is a miss, so speech
/// can go on from the returned bytes. A cache that cannot open stays off
/// for the session. It lives outside the database, so no export or backup
/// carries it.
class ClipCache {
  ClipCache({
    required Future<String?> Function() root,
    this._files = const IoClipFiles(),
    this.maxBytes = defaultMaxBytes,
    DateTime Function()? now,
  }) : _rootFor = root,
       _now = now ?? DateTime.now;

  /// The cache in the app's cache folder: `%LOCALAPPDATA%\<company>\<app>`
  /// on Windows, the app's `cacheDir` on Android (which Android may clear,
  /// and never backs up).
  factory ClipCache.forDevice() => ClipCache(root: _deviceRoot);

  static Future<String?> _deviceRoot() async {
    // Under `flutter test` the device cache is off: on Windows
    // path_provider would create and return a real folder (#392). Tests
    // give their own root.
    if (LegacyDataMigrator.underTest(Platform.environment)) return null;
    final cache = await getApplicationCacheDirectory();
    return p.join(cache.path, 'speech_clips');
  }

  static const defaultMaxBytes = 200 * 1024 * 1024;
  static const _indexVersion = 1;

  final Future<String?> Function() _rootFor;
  final ClipFiles _files;
  final DateTime Function() _now;

  /// The most bytes of clips the cache keeps.
  final int maxBytes;

  final Map<String, _Entry> _entries = {};
  final Map<String, _Manifest> _manifests = {};
  final Map<String, int> _pins = {};
  final Map<String, int> _campaignEpochs = {};
  final Map<String, int> _keyEpochs = {};
  Future<bool>? _opening;
  String? _root;
  int _tempCount = 0;
  Future<void> _lock = Future.value();

  /// The bytes of clips held.
  int get totalBytes => _entries.values.fold(0, (sum, e) => sum + e.bytes);

  /// The digests of the clips held.
  @visibleForTesting
  Set<String> get digests => _entries.keys.toSet();

  /// Runs [body] after every earlier locked step, one at a time.
  Future<T> _locked<T>(Future<T> Function() body) {
    final result = _lock.then((_) => body());
    _lock = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<bool> _open() => _opening ??= _locked(_load);

  String _clipsDir(String root) => p.join(root, 'clips');
  String _tmpDir(String root) => p.join(root, 'tmp');
  String _indexFile(String root) => p.join(root, 'index.json');
  String _clipPath(String root, String digest, _Entry entry) =>
      _pathFor(root, entry.campaign, digest, entry.format);
  String _pathFor(
    String root,
    String campaign,
    String digest,
    ClipFormat format,
  ) => p.join(_clipsDir(root), campaign, '$digest.${format.extension}');

  Future<bool> _load() async {
    try {
      final root = await _rootFor();
      if (root == null) return false;
      await _files.createDirectory(root);
      await _files.deleteDirectory(_tmpDir(root));
      await _files.createDirectory(_tmpDir(root));
      _root = root;
      var changed = false;
      try {
        changed = _readIndex(await _files.readString(_indexFile(root)));
      } catch (error) {
        debugPrint('speech clip cache: index unreadable, emptied: $error');
        _entries.clear();
        _manifests.clear();
        await _files.deleteDirectory(_clipsDir(root));
        changed = true;
      }
      // Keep only entries whose file is there in full, and only files an
      // entry lists.
      final listed = <String, String>{
        for (final e in _entries.entries)
          p.normalize(_clipPath(root, e.key, e.value)): e.key,
      };
      final present = <String>{};
      for (final file in await _files.listFiles(_clipsDir(root))) {
        final digest = listed[p.normalize(file)];
        if (digest == null) {
          await _files.delete(file);
          continue;
        }
        if (await _files.length(file) == _entries[digest]!.bytes) {
          present.add(digest);
        } else {
          await _files.delete(file);
        }
      }
      final before = _entries.length;
      _entries.removeWhere((digest, _) => !present.contains(digest));
      final manifests = _manifests.length;
      _manifests.removeWhere((_, m) => !m.clips.any(_entries.containsKey));
      if (changed ||
          before != _entries.length ||
          manifests != _manifests.length) {
        await _saveIndex();
      }
      return true;
    } catch (error) {
      debugPrint('speech clip cache off: $error');
      _root = null;
      return false;
    }
  }

  /// Reads the index text; true when it had to be changed. Throws on an
  /// index that is not ours.
  bool _readIndex(String? text) {
    _entries.clear();
    _manifests.clear();
    if (text == null) return false;
    final json = jsonDecode(text);
    if (json case {
      'version': _indexVersion,
      'clips': final Map<String, Object?> clips,
      'passages': final Map<String, Object?> passages,
    }) {
      var changed = false;
      clips.forEach((digest, value) {
        final entry = _Entry.fromJson(value);
        if (entry == null) {
          changed = true;
        } else {
          _entries[digest] = entry;
        }
      });
      passages.forEach((digest, value) {
        if (value
            case {
              'campaign': final String campaign,
              'clips': final List<Object?> list,
            }
            when list.every((c) => c is String)) {
          _manifests[digest] = _Manifest(campaign, list.cast<String>());
        } else {
          changed = true;
        }
      });
      return changed;
    }
    throw const FormatException('not a clip cache index');
  }

  Future<void> _saveIndex() async {
    final root = _root!;
    final text = jsonEncode({
      'version': _indexVersion,
      'clips': {for (final e in _entries.entries) e.key: e.value.toJson()},
      'passages': {
        for (final m in _manifests.entries)
          m.key: {'campaign': m.value.campaign, 'clips': m.value.clips},
      },
    });
    final temp = p.join(_tmpDir(root), 'index-${_tempCount++}.part');
    await _files.writeBytes(temp, utf8.encode(text));
    await _files.rename(temp, _indexFile(root));
  }

  /// The cached clip for [key], or null. A hit counts as a use.
  Future<CachedClip?> lookup(ClipKey key) => lookupDigest(key.digest);

  /// The cached clip whose key has [digest], or null.
  Future<CachedClip?> lookupDigest(String digest) async {
    try {
      if (!await _open()) return null;
      return await _locked(() async {
        final entry = _entries[digest];
        final root = _root;
        if (entry == null || root == null) return null;
        final path = _clipPath(root, digest, entry);
        if (await _files.length(path) != entry.bytes) {
          _entries.remove(digest);
          await _files.delete(path);
          await _saveIndex();
          return null;
        }
        entry.used = _now().millisecondsSinceEpoch;
        await _saveIndex();
        return (path: path, duration: entry.duration);
      });
    } catch (error) {
      debugPrint('speech clip cache lookup failed: $error');
      return null;
    }
  }

  /// Keeps [clip] as [key]'s and returns where it is, or null when it could
  /// not be kept: the cache is off, the disk refused, the clip is larger
  /// than the cache allows, or [key]'s campaign was purged or the key
  /// removed while it was written. Nothing partial is left either way.
  Future<CachedClip?> put(ClipKey key, ValidClip clip) async {
    String? temp;
    try {
      if (!await _open()) return null;
      final root = _root!;
      final digest = key.digest;
      final campaign = key.campaignFolder;
      final campaignEpoch = _campaignEpochs[campaign] ?? 0;
      final keyEpoch = _keyEpochs[digest] ?? 0;
      if (clip.bytes.length > maxBytes) return null;
      temp = p.join(_tmpDir(root), 'clip-${_tempCount++}.part');
      await _files.writeBytes(temp, clip.bytes);
      final written = temp;
      return await _locked(() async {
        if ((_campaignEpochs[campaign] ?? 0) != campaignEpoch ||
            (_keyEpochs[digest] ?? 0) != keyEpoch ||
            _root != root) {
          await _files.delete(written);
          return null;
        }
        if (!await _makeRoom(clip.bytes.length, replacing: digest)) {
          await _files.delete(written);
          return null;
        }
        final path = _pathFor(root, campaign, digest, clip.format);
        await _files.createDirectory(p.dirname(path));
        await _files.rename(written, path);
        _entries[digest] = _Entry(
          campaign: campaign,
          bytes: clip.bytes.length,
          used: _now().millisecondsSinceEpoch,
          duration: clip.duration,
          format: clip.format,
        );
        await _saveIndex();
        return (path: path, duration: clip.duration);
      });
    } catch (error) {
      debugPrint('speech clip not cached: $error');
      if (temp != null) {
        try {
          await _files.delete(temp);
        } catch (_) {
          // Swept when the cache next opens.
        }
      }
      return null;
    }
  }

  /// Evicts the least recently used clips that are not pinned until
  /// [bytes] more fit. False when they cannot.
  Future<bool> _makeRoom(int bytes, {required String replacing}) async {
    final root = _root!;
    int held() =>
        totalBytes - (_entries[replacing]?.bytes ?? 0) + bytes; // after put
    if (held() <= maxBytes) return true;
    final candidates =
        _entries.entries
            .where((e) => e.key != replacing && (_pins[e.key] ?? 0) == 0)
            .toList()
          ..sort((a, b) => a.value.used.compareTo(b.value.used));
    for (final candidate in candidates) {
      if (held() <= maxBytes) break;
      _entries.remove(candidate.key);
      await _files.delete(_clipPath(root, candidate.key, candidate.value));
    }
    if (held() <= maxBytes) return true;
    await _saveIndex();
    return false;
  }

  /// Drops [key]'s clip. A write of it in progress is not kept either.
  Future<void> remove(ClipKey key) => removeDigest(key.digest);

  /// Drops the clip whose key has [digest].
  Future<void> removeDigest(String digest) async {
    _keyEpochs[digest] = (_keyEpochs[digest] ?? 0) + 1;
    try {
      if (!await _open()) return;
      await _locked(() async {
        final entry = _entries.remove(digest);
        final root = _root;
        if (entry == null || root == null) return;
        await _files.delete(_clipPath(root, digest, entry));
        await _saveIndex();
      });
    } catch (error) {
      debugPrint('speech clip not removed: $error');
    }
  }

  /// Drops every clip and manifest of campaign [campaignId], when it is
  /// deleted. Writes of its clips in progress are not kept either.
  Future<void> purgeCampaign(String campaignId) async {
    final campaign = ClipKey.campaignFolderFor(campaignId);
    _campaignEpochs[campaign] = (_campaignEpochs[campaign] ?? 0) + 1;
    try {
      if (!await _open()) return;
      await _locked(() async {
        final root = _root;
        if (root == null) return;
        _entries.removeWhere((_, entry) => entry.campaign == campaign);
        _manifests.removeWhere((_, m) => m.campaign == campaign);
        await _files.deleteDirectory(p.join(_clipsDir(root), campaign));
        await _saveIndex();
      });
    } catch (error) {
      debugPrint('speech clips of a deleted campaign not purged: $error');
    }
  }

  /// Keeps the ordered clips of passage [passageDigest] in [campaignId], so
  /// a replay plays the same clips in the same order.
  Future<void> putManifest(
    String? campaignId,
    String passageDigest,
    List<String> clipDigests,
  ) async {
    final campaign = ClipKey.campaignFolderFor(campaignId);
    final epoch = _campaignEpochs[campaign] ?? 0;
    try {
      if (!await _open()) return;
      await _locked(() async {
        if (_root == null || (_campaignEpochs[campaign] ?? 0) != epoch) {
          return;
        }
        _manifests[passageDigest] = _Manifest(campaign, [...clipDigests]);
        await _saveIndex();
      });
    } catch (error) {
      debugPrint('speech passage manifest not kept: $error');
    }
  }

  /// The clips of passage [passageDigest], in order, or null.
  Future<List<String>?> manifest(String passageDigest) async {
    try {
      if (!await _open()) return null;
      final clips = _manifests[passageDigest]?.clips;
      return clips == null ? null : List.unmodifiable(clips);
    } catch (error) {
      debugPrint('speech passage manifest unreadable: $error');
      return null;
    }
  }

  /// Keeps the clip with [digest] from eviction while it plays.
  void pin(String digest) => _pins[digest] = (_pins[digest] ?? 0) + 1;

  /// Undoes one [pin].
  void unpin(String digest) {
    final count = (_pins[digest] ?? 0) - 1;
    if (count <= 0) {
      _pins.remove(digest);
    } else {
      _pins[digest] = count;
    }
  }
}
