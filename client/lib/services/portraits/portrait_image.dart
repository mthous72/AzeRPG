import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

/// A picture that cannot be used as a portrait. [message] is shown to the
/// player.
class PortraitException implements Exception {
  const PortraitException(this.message);

  final String message;

  @override
  String toString() => 'PortraitException: $message';
}

/// The size and limits of a portrait (#1365). A picked or imported image is
/// untrusted: its file size, format and pixel size are checked before it is
/// decoded.
abstract final class PortraitLimits {
  /// The largest file read, as for a character card.
  static const maxFileBytes = 20 * 1024 * 1024;

  /// The most pixels decoded: 128 MB of memory for a moment.
  static const maxPixels = 32 * 1000 * 1000;

  /// The longest side decoded.
  static const maxSide = 16384;

  /// The box a kept portrait fits in.
  static const width = 512;
  static const height = 768;

  /// The largest kept portrait. One made here is far smaller.
  static const maxStoredBytes = 512 * 1024;
}

const _unreadable = PortraitException('This picture cannot be read.');

/// [bytes], a PNG, JPEG, WebP or GIF file, as a kept portrait: a JPEG that
/// fits [PortraitLimits.width] by [PortraitLimits.height], with none of the
/// file's metadata. Transparent parts become parchment, and an animation its
/// first frame.
///
/// Null for a picture of one flat colour, such as the blank image of a card
/// AzeRPG exported without a portrait. Throws a [PortraitException].
///
/// With [crop], only that part of the picture is kept: its edges as shares
/// of the width and height, from 0 to 1.
Future<Uint8List?> preparePortrait(Uint8List bytes, {ui.Rect? crop}) async {
  if (bytes.length > PortraitLimits.maxFileBytes) {
    throw const PortraitException('This picture is too large (limit 20 MB).');
  }
  if (!_isPicture(bytes)) {
    throw const PortraitException('Choose a PNG, JPEG, WebP or GIF picture.');
  }
  final (pixels, width, height) = await _decode(
    bytes,
    crop ?? const ui.Rect.fromLTWH(0, 0, 1, 1),
  );
  if (_isFlat(pixels)) return null;
  return Isolate.run(() => _jpeg(pixels, width, height));
}

/// The kept portrait [jpeg] as a PNG file, for a PNG character card, or null
/// when it cannot be read.
Future<Uint8List?> portraitPng(Uint8List jpeg) async {
  if (!isStoredPortrait(jpeg)) return null;
  ui.Codec? codec;
  try {
    codec = await ui.instantiateImageCodec(jpeg);
    final image = (await codec.getNextFrame()).image;
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data?.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } on Exception {
    return null;
  } finally {
    codec?.dispose();
  }
}

/// Whether [bytes] are a portrait as [preparePortrait] makes them: a small
/// JPEG whose header gives a size within the limits. An imported file's are
/// checked with this before they are kept.
bool isStoredPortrait(Uint8List bytes) {
  if (bytes.length > PortraitLimits.maxStoredBytes || !_isJpeg(bytes)) {
    return false;
  }
  var at = 2;
  var sized = false;
  while (at + 4 <= bytes.length) {
    if (bytes[at] != 0xFF) return false;
    final marker = bytes[at + 1];
    // The picture's data starts: its size must have been given.
    if (marker == 0xDA) return sized;
    final length = bytes[at + 2] << 8 | bytes[at + 3];
    if (length < 2 || at + 2 + length > bytes.length) return false;
    final frame =
        marker >= 0xC0 &&
        marker <= 0xCF &&
        marker != 0xC4 &&
        marker != 0xC8 &&
        marker != 0xCC;
    if (frame) {
      if (sized || length < 8) return false;
      final height = bytes[at + 5] << 8 | bytes[at + 6];
      final width = bytes[at + 7] << 8 | bytes[at + 8];
      if (width < 1 ||
          height < 1 ||
          width > PortraitLimits.width ||
          height > PortraitLimits.height) {
        return false;
      }
      sized = true;
    }
    at += 2 + length;
  }
  return false;
}

/// Decodes [bytes] with the platform's decoder, which reads the size from
/// the header first, and puts its part [crop] onto parchment at the kept
/// size: RGBA pixels, width and height.
Future<(Uint8List, int, int)> _decode(Uint8List bytes, ui.Rect crop) async {
  ui.ImmutableBuffer? buffer;
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  ui.Image? source;
  ui.Picture? picture;
  ui.Image? flat;
  try {
    buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final (from, to) = (descriptor.width, descriptor.height);
    if (from < 1 || to < 1) throw _unreadable;
    if (from > PortraitLimits.maxSide ||
        to > PortraitLimits.maxSide ||
        from * to > PortraitLimits.maxPixels) {
      throw const PortraitException(
        'This picture has too many pixels. Choose a smaller one.',
      );
    }
    final scale = math.min(
      1.0,
      math.min(
        PortraitLimits.width / (from * crop.width),
        PortraitLimits.height / (to * crop.height),
      ),
    );
    final width = math.max(1, (from * crop.width * scale).round());
    final height = math.max(1, (to * crop.height * scale).round());
    codec = await descriptor.instantiateCodec(
      targetWidth: math.max(1, (from * scale).round()),
      targetHeight: math.max(1, (to * scale).round()),
    );
    source = (await codec.getNextFrame()).image;
    final recorder = ui.PictureRecorder();
    final box = ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
    ui.Canvas(recorder)
      ..drawRect(box, ui.Paint()..color = const ui.Color(0xFFF3E9D2))
      ..drawImageRect(
        source,
        ui.Rect.fromLTRB(
          crop.left * source.width,
          crop.top * source.height,
          crop.right * source.width,
          crop.bottom * source.height,
        ),
        box,
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
    picture = recorder.endRecording();
    flat = await picture.toImage(width, height);
    final data = await flat.toByteData();
    if (data == null) throw _unreadable;
    return (data.buffer.asUint8List(), width, height);
  } on PortraitException {
    rethrow;
  } on Exception {
    throw _unreadable;
  } finally {
    flat?.dispose();
    picture?.dispose();
    source?.dispose();
    codec?.dispose();
    descriptor?.dispose();
    buffer?.dispose();
  }
}

Uint8List _jpeg(Uint8List pixels, int width, int height) {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: pixels.buffer,
    bytesOffset: pixels.offsetInBytes,
    numChannels: 4,
  );
  final jpeg = img.encodeJpg(image, quality: 85);
  return jpeg.length <= PortraitLimits.maxStoredBytes
      ? jpeg
      : img.encodeJpg(image, quality: 50);
}

/// Whether every pixel of [rgba] is the same.
bool _isFlat(Uint8List rgba) {
  for (var i = 4; i < rgba.length; i++) {
    if (rgba[i] != rgba[i - 4]) return false;
  }
  return true;
}

bool _isJpeg(Uint8List bytes) => _has(bytes, 0, const [0xFF, 0xD8, 0xFF]);

bool _isPicture(Uint8List bytes) =>
    _isJpeg(bytes) ||
    _has(bytes, 0, const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]) ||
    _has(bytes, 0, 'GIF8'.codeUnits) ||
    (_has(bytes, 0, 'RIFF'.codeUnits) && _has(bytes, 8, 'WEBP'.codeUnits));

bool _has(Uint8List bytes, int at, List<int> expected) {
  if (bytes.length < at + expected.length) return false;
  for (var i = 0; i < expected.length; i++) {
    if (bytes[at + i] != expected[i]) return false;
  }
  return true;
}

/// The width of [jpeg], a prepared portrait, for each unit of its height.
Future<double> pictureAspect(Uint8List jpeg) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(jpeg);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  final aspect = descriptor.width / descriptor.height;
  descriptor.dispose();
  buffer.dispose();
  return aspect;
}
