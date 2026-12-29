import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../engine/src/content_limits.dart' show explicitModeBuild;
import '../legacy_data_migrator.dart';
import 'portrait_check.dart';
import 'portrait_image.dart';
import 'portrait_ref.dart';

/// The portraits kept on this device (#1365, ADR-028): image files outside
/// the database, each named by the SHA-256 of its bytes. So a portrait is
/// never changed, only added or removed, and characters and campaign copies
/// with the same picture share one file.
class PortraitStore {
  /// [rootFor] gives the folder, or null where portraits cannot be kept.
  /// With a [check], only pictures it allows are kept (#1372).
  PortraitStore({required this._rootFor, this._check});

  /// The device's store, in the app's own data folder. Off under `flutter
  /// test`, as the speech clip cache is (#392): tests give their own root.
  factory PortraitStore.forDevice() => PortraitStore(
    rootFor: () async {
      if (LegacyDataMigrator.underTest(Platform.environment)) return null;
      final support = await getApplicationSupportDirectory();
      return p.join(support.path, 'portraits');
    },
    // Read here, so other builds do not hold the check's code.
    check: explicitModeBuild ? null : const ModelPortraitCheck(),
  );

  final Future<String?> Function() _rootFor;
  final PortraitCheck? _check;

  /// The pictures the check has allowed since the app started, by ID.
  final _allowed = <String>{};
  late final Future<String?> _root = _rootFor();

  static const _extension = '.jpg';

  Future<File?> _file(String id) async {
    if (!isPortraitId(id)) return null;
    final root = await _root;
    return root == null ? null : File(p.join(root, '$id$_extension'));
  }

  /// The ID [jpeg] is kept under.
  static String idOf(Uint8List jpeg) => sha256.convert(jpeg).toString();

  /// The verdict on each of [jpegs]. A file already kept proves nothing: it
  /// may be from before the check, or from another version of it.
  Future<List<PortraitVerdict>> _verdicts(List<Uint8List> jpegs) async {
    final check = _check;
    final verdicts = List.filled(jpegs.length, PortraitVerdict.allowed);
    if (check == null) return verdicts;
    final ids = [for (final jpeg in jpegs) idOf(jpeg)];
    final asked = [
      for (final (i, id) in ids.indexed)
        if (!_allowed.contains(id)) i,
    ];
    if (asked.isEmpty) return verdicts;
    final found = await check.check([for (final i in asked) jpegs[i]]);
    for (final (at, i) in asked.indexed) {
      verdicts[i] = found[at];
      if (found[at] == PortraitVerdict.allowed) _allowed.add(ids[i]);
    }
    return verdicts;
  }

  /// Throws a [PortraitException] when this build may not show or keep
  /// [jpeg], made by `preparePortrait` (#1372). Called before a new picture
  /// is shown; [save] checks it too.
  Future<void> ensureAllowed(Uint8List jpeg) async {
    switch ((await _verdicts([jpeg])).single) {
      case PortraitVerdict.allowed:
        return;
      case PortraitVerdict.refused:
        throw const PortraitException(
          'This picture looks sexual, so it is not used. The check can be '
          'wrong: try another picture.',
        );
      case PortraitVerdict.unchecked:
        throw const PortraitException(
          'This picture could not be checked, so it is not used.',
        );
    }
  }

  /// Keeps those of [jpegs] this build may, and returns how many it may
  /// not. They are checked together, as the check is slow to start.
  Future<int> saveAll(List<Uint8List> jpegs) async {
    final verdicts = await _verdicts(jpegs);
    var refused = 0;
    for (final (i, jpeg) in jpegs.indexed) {
      if (verdicts[i] == PortraitVerdict.allowed) {
        await _write(jpeg);
      } else {
        refused++;
      }
    }
    return refused;
  }

  /// Keeps [jpeg], made by `preparePortrait`, and returns its ID. It is
  /// written beside its place and moved there, so a stopped write leaves no
  /// half picture.
  Future<String> save(Uint8List jpeg) async {
    await ensureAllowed(jpeg);
    return _write(jpeg);
  }

  Future<String> _write(Uint8List jpeg) async {
    if (!isStoredPortrait(jpeg)) {
      throw const PortraitException('This picture cannot be kept.');
    }
    final id = idOf(jpeg);
    final file = await _file(id);
    if (file == null) {
      throw const PortraitException('Pictures cannot be kept here.');
    }
    if (await file.exists() && await file.length() == jpeg.length) return id;
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsBytes(jpeg, flush: true);
    await part.rename(file.path);
    return id;
  }

  /// The portrait [id], or null when it is missing or damaged.
  Future<Uint8List?> read(String id) async {
    final file = await _file(id);
    if (file == null) return null;
    try {
      if (await file.length() > PortraitLimits.maxStoredBytes) return null;
      final bytes = await file.readAsBytes();
      return idOf(bytes) == id && isStoredPortrait(bytes) ? bytes : null;
    } on FileSystemException {
      return null;
    }
  }

  /// The IDs of the portraits kept, and what a stopped write left.
  Future<List<File>> _files() async {
    final root = await _root;
    if (root == null) return const [];
    final folder = Directory(root);
    if (!await folder.exists()) return const [];
    return [
      await for (final entry in folder.list())
        if (entry is File) entry,
    ];
  }

  /// Whether any file is kept.
  Future<bool> get isEmpty async => (await _files()).isEmpty;

  /// Deletes every kept file whose ID is not in [used]; with [only], none
  /// but those.
  Future<void> removeUnused(Set<String> used, {Set<String>? only}) async {
    for (final file in await _files()) {
      final id = p.basenameWithoutExtension(file.path);
      if (used.contains(id) || (only != null && !only.contains(id))) continue;
      await file.delete();
    }
  }
}
