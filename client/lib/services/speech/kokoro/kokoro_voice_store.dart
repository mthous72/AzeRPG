/// Installs, checks and removes the on-device Kokoro voice files (#898).
// Private fields cannot be named parameters, so the constructor assigns them.
// ignore_for_file: prefer_initializing_formals
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../legacy_data_migrator.dart';
import 'kokoro_runtime.dart' show KokoroFiles;
import 'kokoro_voice_manifest.dart';

/// Why an install or the start-up check failed. The message is fit to show
/// the player: no URL, path or response body.
enum KokoroInstallProblem {
  network('The download failed. Check your connection and try again.'),
  badFile('A downloaded file did not match what was expected. Try again.'),
  noRoom('There is not enough free space for the Kokoro voice.'),
  broken('The installed voice is damaged. Install it again.');

  const KokoroInstallProblem(this.message);
  final String message;
}

sealed class KokoroVoiceState {
  const KokoroVoiceState();
}

/// This device cannot use the voice. [reason] is text for the player.
class KokoroUnavailable extends KokoroVoiceState {
  const KokoroUnavailable(this.reason);
  final String reason;
}

class KokoroNotInstalled extends KokoroVoiceState {
  const KokoroNotInstalled();
}

class KokoroDownloading extends KokoroVoiceState {
  const KokoroDownloading(this.doneBytes, this.totalBytes);
  final int doneBytes;
  final int totalBytes;
}

class KokoroInstalled extends KokoroVoiceState {
  const KokoroInstalled();
}

class KokoroInstallFailed extends KokoroVoiceState {
  const KokoroInstallFailed(this.problem);
  final KokoroInstallProblem problem;
}

/// Removing got past the marker but some files could not be deleted. The
/// voice counts as not installed, so it is not used; Remove again finishes
/// the job.
class KokoroRemoveFailed extends KokoroVoiceState {
  const KokoroRemoveFailed();
}

/// Text for the player when a remove could not finish (#975).
const kokoroRemoveProblem =
    'Some Kokoro files could not be deleted because another program is '
    'using them. Wait a moment, then try again.';

Future<void> _deleteEntity(FileSystemEntity entity) =>
    entity.delete(recursive: true);

/// The app-support folder, or null where there is none (under `flutter
/// test`, where path_provider would create a real folder).
Future<String?> kokoroDeviceRoot() async {
  if (LegacyDataMigrator.underTest(Platform.environment)) return null;
  final support = await getApplicationSupportDirectory();
  return support.path;
}

class KokoroVoiceStore extends ChangeNotifier {
  KokoroVoiceStore({
    Future<String?> Function() root = kokoroDeviceRoot,
    http.Client? client,
    List<KokoroVoiceFile> files = KokoroVoiceManifest.files,
    // What is installed, and where it goes: the memory model (#1088) is
    // downloaded, checked and removed the same way as the voice.
    String group = 'voices',
    String folderName = KokoroVoiceManifest.folderName,
    String tag = KokoroVoiceManifest.tag,
    Uri Function(KokoroVoiceFile file) urlOf = KokoroVoiceManifest.urlOf,
    Future<void> Function()? beforeRemove,
    Future<void> Function()? afterRemove,
    Future<void> Function(FileSystemEntity entity) delete = _deleteEntity,
    List<Duration> removeRetries = defaultRemoveRetries,
  }) : _root = root,
       _client = client ?? http.Client(),
       _ownsClient = client == null,
       _files = files,
       _group = group,
       _folderName = folderName,
       _tag = tag,
       _urlOf = urlOf,
       _beforeRemove = beforeRemove,
       _afterRemove = afterRemove,
       _delete = delete,
       _removeRetries = removeRetries;

  final Future<String?> Function() _root;
  final http.Client _client;
  final bool _ownsClient;
  final List<KokoroVoiceFile> _files;
  final String _group;
  final String _folderName;
  final String _tag;
  final Uri Function(KokoroVoiceFile file) _urlOf;

  /// Runs before the folder is deleted (frees the engine, which holds the
  /// files open).
  final Future<void> Function()? _beforeRemove;

  /// Runs after (switches the provider off Kokoro).
  final Future<void> Function()? _afterRemove;

  /// Deletes one file or folder. A seam for tests.
  final Future<void> Function(FileSystemEntity entity) _delete;

  /// The waits between delete attempts. Windows refuses to delete a file
  /// another process holds open; antivirus and the search indexer often do,
  /// briefly, right after the file was written (#975).
  final List<Duration> _removeRetries;

  static const defaultRemoveRetries = [
    Duration(milliseconds: 250),
    Duration(milliseconds: 500),
    Duration(seconds: 1),
    Duration(seconds: 2),
  ];

  static const markerName = 'installed.json';

  bool _removeFailed = false;

  /// Whether the last remove stopped before it deleted anything: the voice
  /// is still installed and selected. Cleared by the next remove or install.
  bool get removeFailed => _removeFailed;

  KokoroVoiceState _state = const KokoroNotInstalled();
  KokoroVoiceState get state => _state;

  bool _cancel = false;
  bool _busy = false;
  bool _disposed = false;

  int get _total => _files.fold(0, (sum, f) => sum + f.bytes);

  void _set(KokoroVoiceState next) {
    _state = next;
    if (!_disposed) notifyListeners();
  }

  /// Marks the voice unusable here, with [reason] for the player.
  void markUnavailable(String reason) => _set(KokoroUnavailable(reason));

  /// The folder of the installed voice, or null when it is not installed.
  Future<String?> installedFolder() async {
    if (_state is! KokoroInstalled) return null;
    return _folder();
  }

  /// Where the voice is (or will be), or null where there is no storage.
  Future<String?> location() => _folder();

  /// Whether the last load did not finish (the marker is there). Removes
  /// the marker, so the next start does not report it again.
  Future<bool> takeLoadingMarker() async {
    final folder = await _folder();
    if (folder == null) return false;
    final marker = File(p.join(folder, KokoroFiles.loadingMarker));
    try {
      if (!await marker.exists()) return false;
      await marker.delete();
      return true;
    } on Object {
      return false;
    }
  }

  Future<String?> _folder() async {
    final root = await _root();
    if (root == null) return null;
    return p.join(root, _group, _folderName);
  }

  /// Reads the disk and sets [state]: installed when the marker is there
  /// and every file has its size, broken when files are there without
  /// that, not installed when the folder is empty or missing. The hashes
  /// were checked at install, so this stays fast.
  Future<void> refresh() async {
    if (_busy) return;
    final folder = await _folder();
    if (folder == null || !await Directory(folder).exists()) {
      _set(const KokoroNotInstalled());
      return;
    }
    final entries = await Directory(folder).list().toList();
    final leftovers = entries.where(
      (e) => !p.basename(e.path).endsWith('.part'),
    );
    if (leftovers.isEmpty) {
      _set(const KokoroNotInstalled());
      return;
    }
    _set(
      await _looksInstalled(folder)
          ? const KokoroInstalled()
          : const KokoroInstallFailed(KokoroInstallProblem.broken),
    );
  }

  Future<bool> _looksInstalled(String folder) async {
    try {
      final marker = File(p.join(folder, markerName));
      if (!await marker.exists()) return false;
      final json = jsonDecode(await marker.readAsString());
      if (json is! Map || json['tag'] != _tag) return false;
      for (final f in _files) {
        final file = File(p.join(folder, f.name));
        if (!await file.exists() || await file.length() != f.bytes) {
          return false;
        }
      }
      return true;
    } on Object {
      return false;
    }
  }

  /// Downloads every file that is not already there and correct, checks
  /// each, and writes the marker last.
  Future<void> install() async {
    if (_busy || _state is KokoroUnavailable) return;
    final folder = await _folder();
    if (folder == null) return;
    _busy = true;
    _cancel = false;
    _removeFailed = false;
    var done = 0;
    try {
      await Directory(folder).create(recursive: true);
      final marker = File(p.join(folder, markerName));
      if (await marker.exists()) await marker.delete();
      _set(KokoroDownloading(0, _total));
      for (final f in _files) {
        if (_cancel) throw const _Cancelled();
        if (await _passes(File(p.join(folder, f.name)), f)) {
          done += f.bytes;
          _set(KokoroDownloading(done, _total));
          continue;
        }
        final base = done;
        await _fetch(
          f,
          folder,
          (n) => _set(KokoroDownloading(base + n, _total)),
        );
        done += f.bytes;
      }
      await marker.writeAsString(
        jsonEncode({
          'tag': _tag,
          'files': {for (final f in _files) f.name: f.sha256},
        }),
        flush: true,
      );
      _set(const KokoroInstalled());
    } on _Cancelled {
      await _clearParts(folder);
      _set(const KokoroNotInstalled());
    } on _Bad catch (e) {
      await _clearParts(folder);
      _set(KokoroInstallFailed(e.problem));
    } on FileSystemException {
      await _clearParts(folder);
      _set(const KokoroInstallFailed(KokoroInstallProblem.noRoom));
    } on Object {
      await _clearParts(folder);
      _set(const KokoroInstallFailed(KokoroInstallProblem.network));
    } finally {
      _busy = false;
    }
  }

  /// Stops a running install. Nothing half-written stays.
  void cancelInstall() => _cancel = true;

  Future<bool> _passes(File file, KokoroVoiceFile f) async {
    try {
      if (!await file.exists() || await file.length() != f.bytes) return false;
      final digest = await sha256.bind(file.openRead()).first;
      return digest.toString() == f.sha256;
    } on Object {
      return false;
    }
  }

  Future<void> _fetch(
    KokoroVoiceFile f,
    String folder,
    void Function(int) onBytes,
  ) async {
    final part = File(p.join(folder, '${f.name}.part'));
    IOSink? sink;
    try {
      // Only the manifest's address is asked for. Redirects are followed
      // (the host serves files from a CDN); the hash is what makes that
      // safe.
      final request = http.Request('GET', _urlOf(f))
        ..followRedirects = true
        ..maxRedirects = 5;
      final response = await _client.send(request);
      if (_cancel) throw const _Cancelled();
      if (response.statusCode != 200) {
        throw const _Bad(KokoroInstallProblem.network);
      }
      sink = part.openWrite();
      final output = _DigestCatcher();
      final hash = sha256.startChunkedConversion(output);
      var got = 0;
      await for (final chunk in response.stream) {
        if (_cancel) throw const _Cancelled();
        got += chunk.length;
        if (got > f.bytes) throw const _Bad(KokoroInstallProblem.badFile);
        hash.add(chunk);
        sink.add(chunk);
        onBytes(got);
      }
      hash.close();
      await sink.flush();
      await sink.close();
      sink = null;
      if (got != f.bytes || output.digest.toString() != f.sha256) {
        throw const _Bad(KokoroInstallProblem.badFile);
      }
      final target = File(p.join(folder, f.name));
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
    } finally {
      try {
        await sink?.close();
      } on Object {
        // The write already failed; the .part goes next.
      }
      if (await part.exists()) await part.delete();
    }
  }

  Future<void> _clearParts(String folder) async {
    try {
      final dir = Directory(folder);
      if (!await dir.exists()) return;
      await for (final e in dir.list()) {
        if (e is File && e.path.endsWith('.part')) await e.delete();
      }
    } on Object {
      // A leftover .part is deleted by the next install.
    }
  }

  /// Frees the engine, deletes the marker, then the folder, then lets the
  /// caller reset the provider. Each delete is retried while another
  /// process holds a file (#975).
  ///
  /// The voice is never left half-removed and in use: if the marker cannot
  /// be deleted nothing else is touched and the voice stays installed
  /// ([removeFailed]); once the marker is gone the voice counts as not
  /// installed and is not used, and a folder that will not go ends in
  /// [KokoroRemoveFailed], with the provider left for Remove again.
  Future<void> remove() async {
    if (_busy) return;
    _busy = true;
    _removeFailed = false;
    try {
      await _beforeRemove?.call();
      final folder = await _folder();
      if (folder == null || !await Directory(folder).exists()) {
        _set(const KokoroNotInstalled());
        await _afterRemove?.call();
        return;
      }
      final marker = File(p.join(folder, markerName));
      if (!await _deleteWithRetries(marker)) {
        _removeFailed = true;
        _set(const KokoroInstalled());
        return;
      }
      if (!await _deleteWithRetries(Directory(folder))) {
        _set(const KokoroRemoveFailed());
        return;
      }
      _set(const KokoroNotInstalled());
      await _afterRemove?.call();
    } finally {
      _busy = false;
    }
  }

  /// Deletes [entity] if it is there, retrying a refused delete. False when
  /// every attempt failed.
  Future<bool> _deleteWithRetries(FileSystemEntity entity) async {
    for (var attempt = 0; ; attempt++) {
      try {
        if (await entity.exists()) await _delete(entity);
        return true;
      } on FileSystemException {
        if (attempt >= _removeRetries.length) return false;
        await Future<void>.delayed(_removeRetries[attempt]);
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _cancel = true;
    if (_ownsClient) _client.close();
    super.dispose();
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

class _Bad implements Exception {
  const _Bad(this.problem);
  final KokoroInstallProblem problem;
}

/// Receives the one digest a chunked hash produces.
class _DigestCatcher implements Sink<Digest> {
  Digest? _digest;
  Digest get digest => _digest!;
  @override
  void add(Digest data) => _digest = data;
  @override
  void close() {}
}
