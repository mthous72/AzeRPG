/// Finds stored lines close in meaning to the player's action (#1088), with a
/// model on this device. The model is loaded only while it is used, in an
/// isolate of its own, and unloaded at once, so it holds no memory between
/// turns (#1085).
///
/// Each line's vector is kept in one file a campaign, outside the database:
/// it can be made again, so no export or backup carries it. A file holds
/// hashes and vectors, never the text.
///
/// A turn waits only a short while. Lines not measured by then are filled in
/// afterwards, a few at a time, so the next turn is never held up for long.
// Private fields cannot be named parameters, so the constructor assigns them.
// ignore_for_file: prefer_initializing_formals
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../device_capacity.dart';
import '../local_database.dart';
import '../speech/kokoro/kokoro_runtime.dart' show KokoroFiles;
import '../speech/kokoro/kokoro_voice_store.dart';
import 'memory_model_manifest.dart';
import 'onnx_embedder.dart';

/// Opens the model in [folder]. A top-level function, so an isolate can call
/// it; a test passes its own.
typedef EmbedderFactory = TextEmbedder Function(String folder);

TextEmbedder openMemoryModel(String folder) => OnnxEmbedder(
  p.join(folder, MemoryModelManifest.modelName),
  BertTokenizer(
    File(p.join(folder, MemoryModelManifest.vocabularyName)).readAsLinesSync(),
  ),
  // More threads were slower on the emulator (#1085).
  threads: 2,
);

/// What bge asks to be put before a question, and not before a stored line.
const meaningQueryPrefix =
    'Represent this sentence for searching relevant passages: ';

/// One run of the model.
class MeaningJob {
  const MeaningJob({
    required this.folder,
    required this.cacheFile,
    required this.action,
    required this.texts,
    required this.open,
    this.budget,
    this.limit,
  });

  final String folder;
  final String cacheFile;

  /// The player's action; null to only fill in vectors.
  final String? action;
  final List<String> texts;
  final EmbedderFactory open;

  /// The longest to spend on lines not measured yet, or null.
  final Duration? budget;

  /// The most lines not measured yet to do, or null.
  final int? limit;
}

typedef MeaningResult = ({Map<String, double> scores, int remaining});

/// Runs [job] here; the app calls it in an isolate.
MeaningResult runMeaningJob(MeaningJob job) {
  final file = File(job.cacheFile);
  final cache = _readVectors(file);
  final keys = {for (final text in job.texts) text: _key(text)};
  final missing = [
    for (final text in job.texts)
      if (!cache.containsKey(keys[text])) text,
  ];
  var done = 0;
  Float32List? query;
  if (job.action != null || missing.isNotEmpty) {
    // Left behind only when the load ends the whole app, which turns the
    // feature off at the next start.
    final marker = File(p.join(job.folder, KokoroFiles.loadingMarker))
      ..createSync();
    final TextEmbedder model;
    try {
      model = job.open(job.folder);
    } finally {
      if (marker.existsSync()) marker.deleteSync();
    }
    try {
      if (job.action case final action?) {
        query = Float32List.fromList(model.embed('$meaningQueryPrefix$action'));
      }
      final watch = Stopwatch()..start();
      for (final text in missing) {
        if (job.limit case final limit? when done >= limit) break;
        if (job.budget case final budget? when watch.elapsed >= budget) break;
        cache[keys[text]!] = Float32List.fromList(model.embed(text));
        done++;
      }
    } finally {
      model.close();
    }
  }
  if (done > 0) {
    // Lines long gone are dropped once they outnumber the current ones.
    if (cache.length > 2 * job.texts.length + 100) {
      final current = keys.values.toSet();
      cache.removeWhere((key, _) => !current.contains(key));
    }
    _writeVectors(file, cache);
  }
  final scores = <String, double>{};
  if (query != null) {
    for (final text in job.texts) {
      final vector = cache[keys[text]];
      if (vector == null || vector.length != query.length) continue;
      var dot = 0.0;
      for (var i = 0; i < query.length; i++) {
        dot += query[i] * vector[i];
      }
      scores[text] = dot;
    }
  }
  return (scores: scores, remaining: missing.length - done);
}

String _key(String text) => sha256.convert(utf8.encode(text)).toString();

/// The vectors of [file] by key: records of a 64-character key, a length and
/// that many floats. Anything unreadable is measured again.
Map<String, Float32List> _readVectors(File file) {
  final vectors = <String, Float32List>{};
  if (!file.existsSync()) return vectors;
  final bytes = file.readAsBytesSync();
  final data = ByteData.sublistView(bytes);
  var at = 0;
  while (at + 68 <= bytes.length) {
    final key = String.fromCharCodes(bytes, at, at + 64);
    final length = data.getUint32(at + 64, Endian.little);
    at += 68;
    if (length > 4096 || at + length * 4 > bytes.length) break;
    vectors[key] = Float32List.fromList([
      for (var i = 0; i < length; i++)
        data.getFloat32(at + i * 4, Endian.little),
    ]);
    at += length * 4;
  }
  return vectors;
}

void _writeVectors(File file, Map<String, Float32List> vectors) {
  final size = vectors.values.fold(0, (sum, v) => sum + 68 + v.length * 4);
  final bytes = Uint8List(size);
  final data = ByteData.sublistView(bytes);
  var at = 0;
  for (final MapEntry(:key, value: vector) in vectors.entries) {
    bytes.setAll(at, key.codeUnits);
    data.setUint32(at + 64, vector.length, Endian.little);
    at += 68;
    for (final x in vector) {
      data.setFloat32(at, x, Endian.little);
      at += 4;
    }
  }
  file.parent.createSync(recursive: true);
  final part = File('${file.path}.part')..writeAsBytesSync(bytes, flush: true);
  part.renameSync(file.path);
}

Future<MeaningResult> _inIsolate(MeaningJob job) =>
    Isolate.run(() => runMeaningJob(job));

/// The smallest memory a "4 GB" device reports: it keeps some for itself.
const memoryModelMinRamBytes = 3400 * 1024 * 1024;

class MeaningSearch extends ChangeNotifier {
  MeaningSearch({
    required this.store,
    required LocalDatabaseApi database,
    required Future<String?> Function() root,
    required DeviceCapacity capacity,
    bool? supported,
    Future<MeaningResult> Function(MeaningJob job) run = _inIsolate,
    EmbedderFactory open = openMemoryModel,
  }) : _database = database,
       _root = root,
       _capacity = capacity,
       _supported = supported ?? (Platform.isAndroid || Platform.isWindows),
       _run = run,
       _open = open {
    store.addListener(notifyListeners);
  }

  /// The model's files: downloaded, checked and removed.
  final KokoroVoiceStore store;

  final LocalDatabaseApi _database;
  final Future<String?> Function() _root;
  final DeviceCapacity _capacity;
  final bool _supported;
  final Future<MeaningResult> Function(MeaningJob job) _run;
  final EmbedderFactory _open;

  /// The settings key: whether an installed model is used. Global.
  static const enabledKey = 'meaning_memory';

  /// Whether the player has answered the home screen's offer (#1092). Global.
  static const offerDismissedKey = 'meaning_memory_offer_dismissed';

  /// How long a turn may spend on lines not measured yet.
  static const turnBudget = Duration(seconds: 2);

  /// How many lines one background run measures.
  static const fillStep = 40;

  bool _enabled = true;
  bool _closedTheApp = false;
  bool _offerDismissed = false;
  bool _offerHeld = false;
  bool _loaded = false;
  bool _checked = false;
  bool _disposed = false;
  Future<void>? _loading;
  Future<void> _queue = Future.value();
  int _turns = 0;

  /// Whether an installed model is used.
  bool get enabled => _enabled;

  /// Whether it was turned off because loading it ended the app.
  bool get closedTheApp => _closedTheApp;

  /// Whether the disk and the device have been looked at, so a download may
  /// be offered without taking it back a moment later.
  bool get checked => _checked;

  /// Whether to tell the player the model can be downloaded: this device can
  /// use it, does not have it, and the player has not answered before.
  bool get offered =>
      _loaded &&
      !_offerDismissed &&
      !_offerHeld &&
      store.state is KokoroNotInstalled;

  /// Keeps the home screen's offer away until the app closes: a new install
  /// has just been offered it on Get started (#1167).
  void holdOffer() {
    if (_offerHeld) return;
    _offerHeld = true;
    _changed();
  }

  /// Stops offering it, for good.
  Future<void> dismissOffer() async {
    if (_offerDismissed) return;
    _offerDismissed = true;
    _changed();
    try {
      await _database.putSetting(offerDismissedKey, true);
    } on Object catch (error) {
      debugPrint('memory model offer not saved: ${error.runtimeType}');
    }
  }

  /// Reads the disk, the setting and the device, once.
  Future<void> load() => _loading ??= _load();

  Future<void> _load() async {
    try {
      _enabled = await _database.getSetting<Object>(enabledKey) != false;
      await store.refresh();
      if (await store.takeLoadingMarker()) {
        _closedTheApp = true;
        await _saveEnabled(false);
      }
      if (store.state is! KokoroInstalled) await _checkDevice();
      _offerDismissed =
          await _database.getSetting<Object>(offerDismissedKey) == true;
      _loaded = true;
    } on Object catch (error) {
      debugPrint('memory model check failed: ${error.runtimeType}');
    }
    _checked = true;
    _changed();
  }

  Future<void> _checkDevice() async {
    final folder = await store.location();
    if (!_supported || folder == null) {
      store.markUnavailable(
        'Memory enhancement is only available on Android and Windows.',
      );
      return;
    }
    final ram = await _capacity.totalRamBytes();
    if (ram != null && ram < memoryModelMinRamBytes) {
      store.markUnavailable(
        'Memory enhancement needs a device with at least 4 GB of memory.',
      );
      return;
    }
    final free = await _capacity.freeStorageBytes(folder);
    if (free != null &&
        free < MemoryModelManifest.totalBytes + 50 * 1024 * 1024) {
      store.markUnavailable(
        'Memory enhancement needs about 160 MB of free space.',
      );
    }
  }

  Future<bool> isMetered() => _capacity.isMetered();

  Future<void> setEnabled({required bool on}) async {
    if (on) _closedTheApp = false;
    await _saveEnabled(on);
  }

  Future<void> _saveEnabled(bool on) async {
    _enabled = on;
    _changed();
    try {
      await _database.putSetting(enabledKey, on);
    } on Object catch (error) {
      debugPrint('memory model setting not saved: ${error.runtimeType}');
    }
  }

  Future<void> install() async {
    await store.install();
    if (store.state is KokoroInstalled) {
      await setEnabled(on: true);
      // Having had it, the player knows: removing it brings no banner back.
      await dismissOffer();
    }
  }

  /// Removes the model and every campaign's vectors.
  Future<void> remove() => _locked(() async {
    await dismissOffer();
    await store.remove();
    final folder = await _vectorFolder();
    if (folder != null && await folder.exists()) {
      await folder.delete(recursive: true);
    }
  });

  /// Removes a deleted campaign's vectors.
  Future<void> forget(String campaignId) async {
    try {
      final file = await _cacheFile(campaignId);
      if (file != null && await File(file).exists()) await File(file).delete();
    } on Object catch (error) {
      debugPrint('memory vectors not removed: ${error.runtimeType}');
    }
  }

  Future<Directory?> _vectorFolder() async {
    final root = await _root();
    return root == null ? null : Directory(p.join(root, 'models', 'vectors'));
  }

  Future<String?> _cacheFile(String campaignId) async {
    final folder = await _vectorFolder();
    return folder == null
        ? null
        : p.join(folder.path, '${_key(campaignId)}.bin');
  }

  /// How alike each of [candidates] is to [action] in meaning. Empty when
  /// there is no model, it is off, or it failed: the turn goes on with the
  /// word matches.
  Future<Map<String, double>> similarity(
    String campaignId,
    String action,
    List<String> candidates,
  ) async {
    await load();
    if (!_enabled || candidates.isEmpty || action.trim().isEmpty) return {};
    final folder = await store.installedFolder();
    final cacheFile = await _cacheFile(campaignId);
    if (folder == null || cacheFile == null) return {};
    final turn = ++_turns;
    try {
      final result = await _locked(
        () => _run(
          MeaningJob(
            folder: folder,
            cacheFile: cacheFile,
            action: action,
            texts: candidates,
            open: _open,
            budget: turnBudget,
          ),
        ),
      );
      if (result.remaining > 0) {
        unawaited(_fill(turn, folder, cacheFile, candidates));
      }
      return result.scores;
    } on Object catch (error) {
      debugPrint('memory model failed: ${error.runtimeType}');
      return {};
    }
  }

  /// Measures the lines a turn had no time for, a step at a time, until done
  /// or a newer turn takes over.
  Future<void> _fill(
    int turn,
    String folder,
    String cacheFile,
    List<String> candidates,
  ) async {
    try {
      var remaining = 1;
      while (remaining > 0 && turn == _turns && _enabled && !_disposed) {
        final result = await _locked(() async {
          if (await store.installedFolder() == null) return null;
          return _run(
            MeaningJob(
              folder: folder,
              cacheFile: cacheFile,
              action: null,
              texts: candidates,
              open: _open,
              limit: fillStep,
            ),
          );
        });
        remaining = result?.remaining ?? 0;
      }
    } on Object catch (error) {
      debugPrint('memory model fill failed: ${error.runtimeType}');
    }
  }

  /// One use of the model and its files at a time.
  Future<T> _locked<T>(Future<T> Function() work) {
    final result = _queue.then((_) => work());
    _queue = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    store.removeListener(notifyListeners);
    store.dispose();
    super.dispose();
  }
}
