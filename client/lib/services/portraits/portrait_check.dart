import 'dart:isolate';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import '../onnx/onnx_session.dart';
import 'portrait_image.dart';

/// What the check says of one picture. One that is not [allowed] is not
/// kept.
enum PortraitVerdict {
  allowed,

  /// It probably shows exposed genitals or breasts, underwear or a sexual act.
  refused,

  /// It could not be checked.
  unchecked,
}

/// How sure the model is, from 0 to 1, of what a picture may not show.
typedef PortraitScores = ({double exposed, double underwear});

/// Looks for sexual pictures (#1372). Only the Google Play build has one.
abstract interface class PortraitCheck {
  /// The verdict on each of [jpegs], kept portraits, in their order. Never
  /// throws.
  Future<List<PortraitVerdict>> check(List<Uint8List> jpegs);
}

/// The check by the model in the Google Play bundle, on the device. Nothing
/// is sent or logged but the kind of an error.
class ModelPortraitCheck implements PortraitCheck {
  const ModelPortraitCheck({this._loadModel = _bundled, this._library});

  /// Holds the model in a Google Play build, where
  /// tool/play_build/prepare_assets.dart puts it, and a line of text in
  /// every other.
  static const modelAsset = 'assets/portrait_check/model.onnx';

  /// The scores from which a picture is refused, from 0 to 1: that genitals
  /// or breasts are exposed or a sexual act is shown, and that underwear is.
  /// How they were chosen: docs/research/issue-1372-portrait-check.md.
  static const exposedThreshold = 0.4;
  static const underwearThreshold = 0.5;

  final Future<Uint8List> Function() _loadModel;
  final String? _library;

  static Future<Uint8List> _bundled() async =>
      Uint8List.sublistView(await rootBundle.load(modelAsset));

  @override
  Future<List<PortraitVerdict>> check(List<Uint8List> jpegs) async {
    if (jpegs.isEmpty) return const [];
    try {
      final scores = await _scores(await _loadModel(), jpegs, _library);
      return [for (final score in scores) verdictOf(score)];
    } catch (error) {
      debugPrint('portraits not checked: ${error.runtimeType}');
      return List.filled(jpegs.length, PortraitVerdict.unchecked);
    }
  }

  static Future<List<PortraitScores?>> _scores(
    Uint8List model,
    List<Uint8List> jpegs,
    String? library,
  ) => Isolate.run(() {
    final session = OnnxSession.bytes(model, library: library);
    try {
      return [for (final jpeg in jpegs) _score(session, jpeg)];
    } finally {
      session.close();
    }
  });

  /// The verdict for a model's [scores]; null, or no number, is unchecked.
  @visibleForTesting
  static PortraitVerdict verdictOf(PortraitScores? scores) => switch (scores) {
    (:final exposed, :final underwear)
        when exposed >= exposedThreshold || underwear >= underwearThreshold =>
      PortraitVerdict.refused,
    (:final exposed, :final underwear)
        when exposed < exposedThreshold && underwear < underwearThreshold =>
      PortraitVerdict.allowed,
    _ => PortraitVerdict.unchecked,
  };

  /// What the picture [jpeg] shows, or null when it cannot be read.
  static PortraitScores? _score(OnnxSession session, Uint8List jpeg) {
    if (!isStoredPortrait(jpeg)) return null;
    final img.Image? image;
    try {
      image = img.decodeJpg(jpeg);
    } catch (_) {
      return null;
    }
    if (image == null) return null;
    final (scores, _) = session.run(
      [
        (
          name: 'pixels',
          values: portraitPixels(image),
          shape: const [1, 3, _side, _side],
        ),
      ],
      output: 'scores',
      rank: 2,
    );
    return (exposed: scores[0], underwear: scores[1]);
  }
}

const _side = 448;

/// The middle and spread of each color in the pictures the model learned
/// from, for colors from 0 to 1.
const _mean = [0.48145466, 0.4578275, 0.40821073];
const _spread = [0.26862954, 0.26130258, 0.27577711];

/// [image] as the model reads it: in the middle of a white square, 448 by
/// 448, with red, green and blue apart. It is resized as Pillow's bicubic
/// filter does, which the thresholds were measured with.
@visibleForTesting
Float32List portraitPixels(img.Image image) {
  final (width, height) = (image.width, image.height);
  final size = math.max(width, height);
  final (left, top) = ((size - width) ~/ 2, (size - height) ~/ 2);
  final colors = image.getBytes(order: img.ChannelOrder.rgb);
  final rgb = Uint8List(size * size * 3)..fillRange(0, size * size * 3, 255);
  for (var y = 0; y < height; y++) {
    rgb.setRange(
      ((top + y) * size + left) * 3,
      ((top + y) * size + left + width) * 3,
      colors,
      y * width * 3,
    );
  }
  final weights = _weights(size);
  final pixels = Float32List(3 * _side * _side);
  final narrow = Float64List(size * _side);
  for (var channel = 0; channel < 3; channel++) {
    for (var y = 0; y < size; y++) {
      for (var x = 0; x < _side; x++) {
        final (from, parts) = weights[x];
        var sum = 0.0;
        for (var i = 0; i < parts.length; i++) {
          sum += parts[i] * rgb[(y * size + from + i) * 3 + channel];
        }
        narrow[y * _side + x] = _byte(sum);
      }
    }
    for (var y = 0; y < _side; y++) {
      final (from, parts) = weights[y];
      for (var x = 0; x < _side; x++) {
        var sum = 0.0;
        for (var i = 0; i < parts.length; i++) {
          sum += parts[i] * narrow[(from + i) * _side + x];
        }
        pixels[(channel * _side + y) * _side + x] =
            (_byte(sum) / 255 - _mean[channel]) / _spread[channel];
      }
    }
  }
  return pixels;
}

double _byte(double value) => value.clamp(0, 255).roundToDouble();

/// For each of the 448 places, the first of [size] pixels it is made from
/// and the weight of each.
List<(int, Float64List)> _weights(int size) {
  final scale = size / _side;
  final stretch = math.max(1.0, scale);
  return List.generate(_side, (place) {
    final center = (place + 0.5) * scale;
    final from = math.max(0, (center - 2 * stretch + 0.5).toInt());
    final to = math.min(size, (center + 2 * stretch + 0.5).toInt());
    final weights = Float64List.fromList([
      for (var i = from; i < to; i++) _cubic((i + 0.5 - center) / stretch),
    ]);
    final sum = weights.reduce((a, b) => a + b);
    for (var i = 0; i < weights.length; i++) {
      weights[i] /= sum;
    }
    return (from, weights);
  });
}

double _cubic(double at) {
  final x = at.abs();
  if (x < 1) return (1.5 * x - 2.5) * x * x + 1;
  if (x < 2) return ((-0.5 * x + 2.5) * x - 4) * x + 2;
  return 0;
}
