/// The model the Google Play build checks portraits with (#1372): JoyTag by
/// fpgaminer (Apache-2.0), which names what a picture shows. It is published
/// as weights (safetensors). Its graph is kept here, in
/// portrait_check_graph.onnx, made by make_portrait_graph.py; the weights are
/// made four times smaller and joined to it.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const portraitGraph = 'tool/play_build/portrait_check_graph.onnx';

/// The address holds a commit, so the bytes cannot change under us.
final portraitWeights = Uri.parse(
  'https://huggingface.co/fancyfeast/joytag/resolve/'
  '6b7f16331a6ccf0fdce37d5a9564715f6e772b22/model.safetensors',
);
const portraitWeightsSha256 =
    '5304065c0e4fb26b265194fa2209b8dddfa2b9a7239397c1ae0f47649f91e293';

/// The finished model.
const portraitModelSha256 =
    '68972b040806a0140b6d0adfe58c00c1deaf451944c15169b5fbd02fcf132819';

/// What a portrait may not show, as the model's tags and their places in its
/// top_tags.txt, from 0: exposed genitals or breasts and sexual acts. The
/// graph's first score is the highest of these. Their number is also in
/// make_portrait_graph.py.
const exposedTags = {
  'nipples': 52,
  'pussy': 137,
  'penis': 128,
  'anus': 424,
  'nude': 97,
  'completely_nude': 662,
  'topless': 443,
  'bottomless': 396,
  'sex': 195,
  'vaginal': 250,
  'oral': 555,
  'fellatio': 663,
  'cum': 167,
  'masturbation': 964,
  'sex_toy': 744,
  'fingering': 1060,
  'paizuri': 859,
};

/// The same for underwear, the second score.
const underwearTags = {
  'panties': 54,
  'bra': 185,
  'lingerie': 469,
  'underwear_only': 471,
  'thong': 971,
};

/// Downloads the weights and makes the model. Throws when either is not the
/// one named here.
Future<Uint8List> buildPortraitModel() async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  try {
    final response = await (await client.getUrl(portraitWeights)).close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: portraitWeights);
    }
    final bytes = BytesBuilder(copy: false);
    await response.timeout(const Duration(minutes: 2)).forEach(bytes.add);
    final weights = bytes.takeBytes();
    _expect(weights, portraitWeightsSha256, 'The downloaded weights');
    final model = joinWeights(File(portraitGraph).readAsBytesSync(), weights);
    _expect(model, portraitModelSha256, 'The finished model');
    return model;
  } finally {
    client.close(force: true);
  }
}

void _expect(Uint8List bytes, String sha, String what) {
  final found = sha256.convert(bytes).toString();
  if (found != sha) throw StateError('$what: SHA-256 $found, not $sha');
}

/// The ONNX model [graph] with the tensors of [safetensors] as its weights.
/// Those of a linear layer are kept as whole numbers from 0 to 255, turned as
/// the graph multiplies them. Of the last layer, `head`, only [tags] are kept.
///
/// Both messages of a protobuf file written one after the other read as one,
/// so the weights go at the end as a second model with nothing else in it.
Uint8List joinWeights(
  Uint8List graph,
  Uint8List safetensors, {
  List<int>? tags,
}) {
  tags ??= [...exposedTags.values, ...underwearTags.values];
  final length = ByteData.sublistView(
    safetensors,
    0,
    8,
  ).getUint64(0, Endian.little);
  final header = jsonDecode(
    utf8.decode(Uint8List.sublistView(safetensors, 8, 8 + length)),
  ) as Map<String, dynamic>;
  final data = Uint8List.sublistView(safetensors, 8 + length);
  final weights = BytesBuilder(copy: false);
  void add(String name, List<int> shape, TypedData values) =>
      weights.add(_field(5, _tensor(name, shape, values)));
  for (final MapEntry(key: name, :value) in header.entries) {
    if (name == '__metadata__') continue;
    final tensor = value as Map<String, dynamic>;
    if (tensor['dtype'] != 'F32') throw FormatException('$name is not F32');
    final [from, to] = (tensor['data_offsets'] as List).cast<int>();
    final shape = (tensor['shape'] as List).cast<int>();
    // Copied, so the numbers are aligned.
    final values = Uint8List.fromList(Uint8List.sublistView(data, from, to))
        .buffer
        .asFloat32List();
    if (name.startsWith('head.')) {
      final width = values.length ~/ shape.first;
      add(
        name,
        [tags.length, ...shape.skip(1)],
        Float32List.fromList([
          for (final tag in tags)
            ...values.getRange(tag * width, (tag + 1) * width),
        ]),
      );
    } else if (shape case [final rows, final columns]) {
      final (small, scale, zero) = _small(values, rows, columns);
      add(name, [columns, rows], small);
      add('$name.scale', const [], Float32List.fromList([scale]));
      add('$name.zero', const [], Uint8List.fromList([zero]));
    } else {
      add(name, shape, values);
    }
  }
  return (BytesBuilder(copy: false)
        ..add(graph)
        ..add(_field(7, weights.takeBytes()))) // ModelProto.graph
      .takeBytes();
}

/// [values], [rows] by [columns], turned to [columns] by [rows], each as a
/// whole number `n` from 0 to 255 that stands for `(n - zero) * scale`.
(Uint8List, double, int) _small(Float32List values, int rows, int columns) {
  var (low, high) = (0.0, 0.0);
  for (final value in values) {
    low = math.min(low, value);
    high = math.max(high, value);
  }
  final scale = high == low ? 1.0 : (high - low) / 255;
  final zero = (-low / scale).round();
  final small = Uint8List(values.length);
  for (var row = 0; row < rows; row++) {
    for (var column = 0; column < columns; column++) {
      small[column * rows +
          row] = ((values[row * columns + column] / scale).round() + zero)
          .clamp(0, 255);
    }
  }
  return (small, scale, zero);
}

/// A TensorProto of floats or of bytes.
Uint8List _tensor(String name, List<int> shape, TypedData values) {
  final proto = BytesBuilder(copy: false);
  for (final size in shape) {
    proto
      ..add(_varint(1 << 3)) // dims
      ..add(_varint(size));
  }
  return (proto
        ..add(_varint(2 << 3)) // data_type
        ..add(_varint(values is Float32List ? 1 : 2)) // float or uint8
        ..add(_field(8, utf8.encode(name)))
        ..add(_field(9, Uint8List.sublistView(values)))) // raw_data
      .takeBytes();
}

/// The protobuf field [number] holding [bytes].
Uint8List _field(int number, List<int> bytes) => Uint8List.fromList([
  ..._varint(number << 3 | 2),
  ..._varint(bytes.length),
  ...bytes,
]);

List<int> _varint(int value) => [
  for (; value > 127; value >>= 7) value & 127 | 128,
  value,
];
