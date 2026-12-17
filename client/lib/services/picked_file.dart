import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

/// A file the player picked: its [name], its [size] in bytes and its
/// content, [bytes] (null when it could not be read).
///
/// The app's own type, so screens and tests never depend on the picker
/// plugin's `PlatformFile`, which a plugin release may change (#849).
class PickedFile {
  const PickedFile({required this.name, required this.size, this.bytes});

  final String name;
  final int size;
  final Uint8List? bytes;

  /// The extension of [name] without the dot, or null when it has none.
  String? get extension {
    final ext = p.extension(name);
    return ext.isEmpty ? null : ext.substring(1);
  }
}

/// Shows the system file picker and returns the file the player chose with
/// its content read, or null when the player cancels. [allowedExtensions]
/// filters by extension when given (without the dot); otherwise any file can
/// be picked, as Android does not filter by a custom extension.
Future<PickedFile?> pickFileWithData({List<String>? allowedExtensions}) async {
  final file = await FilePicker.pickFile(
    type: allowedExtensions == null ? FileType.any : FileType.custom,
    allowedExtensions: allowedExtensions,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  return PickedFile(name: file.name, size: bytes.length, bytes: bytes);
}
