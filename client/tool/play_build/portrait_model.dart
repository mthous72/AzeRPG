/// The model the Google Play build checks portraits with (#1372): Marqo's
/// nsfw-image-detection-384 (Apache-2.0). It is published as weights only
/// (safetensors), so its graph is kept here, in portrait_check_graph.onnx,
/// and the weights, whose bytes are used as they are, are joined to it.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const portraitGraph = 'tool/play_build/portrait_check_graph.onnx';

/// The address holds a commit, so the bytes cannot change under us.
final portraitWeights = Uri.parse(
  'https://huggingface.co/Marqo/nsfw-image-detection-384/resolve/'
  '0c26ec22111b83f106d72a55f611ec35962bcb65/model.safetensors',
);
const portraitWeightsSha256 =
    '6bf2e0f64a1d20169736c2836e3a787b12379fdc08ba87f7d94a7a3d58eeefce';

/// The finished model.
const portraitModelSha256 =
    'a6d1324cd5d3c3eafdd414eabe711a8a57abf5e1686a5efb32651b28c4e534a9';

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
///
/// Both messages of a protobuf file written one after the other read as one,
/// so the weights go at the end as a second model with nothing else in it.
Uint8List joinWeights(Uint8List graph, Uint8List safetensors) {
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
  for (final MapEntry(key: name, :value) in header.entries) {
    if (name == '__metadata__') continue;
    final tensor = value as Map<String, dynamic>;
    if (tensor['dtype'] != 'F32') throw FormatException('$name is not F32');
    final [from, to] = (tensor['data_offsets'] as List).cast<int>();
    final proto = BytesBuilder(copy: false);
    for (final size in (tensor['shape'] as List).cast<int>()) {
      proto
        ..add(_varint(1 << 3)) // dims
        ..add(_varint(size));
    }
    proto
      ..add(_varint(2 << 3)) // data_type
      ..add(_varint(1)) // float
      ..add(_field(8, utf8.encode('m.$name'))) // name
      ..add(_field(9, Uint8List.sublistView(data, from, to))); // raw_data
    weights.add(_field(5, proto.takeBytes())); // GraphProto.initializer
  }
  return (BytesBuilder(copy: false)
        ..add(graph)
        ..add(_field(7, weights.takeBytes()))) // ModelProto.graph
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
