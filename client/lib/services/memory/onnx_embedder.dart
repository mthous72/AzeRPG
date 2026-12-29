// Runs a BERT-style embedding model (bge) on the ONNX Runtime (#1085, #1088).
import 'dart:math' show sqrt;
import 'dart:typed_data';

import '../onnx/onnx_session.dart';

/// The words of a text as the model's vocabulary holds them (BERT WordPiece,
/// lower case). Accents are stripped for Latin letters only.
class BertTokenizer {
  BertTokenizer(List<String> vocabulary)
    : _ids = {for (var i = 0; i < vocabulary.length; i++) vocabulary[i]: i};

  final Map<String, int> _ids;

  static const _accented = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  static const _plain = 'aaaaaaceeeeiiiinooooouuuuyy';
  static final _space = RegExp(r'\s+');
  // BERT counts every ASCII symbol as punctuation, not only Unicode's.
  static final _punctuation = RegExp(
    r'[!-/:-@\[-`{-~]|\p{P}|[\u4e00-\u9fff]',
    unicode: true,
  );

  /// The IDs of [text], with the start and end markers, at most [limit].
  List<int> encode(String text, {int limit = 512}) {
    var lower = text.toLowerCase();
    for (var i = 0; i < _accented.length; i++) {
      lower = lower.replaceAll(_accented[i], _plain[i]);
    }
    final spaced = lower.replaceAllMapped(_punctuation, (m) => ' ${m[0]} ');
    final ids = <int>[_ids['[CLS]']!];
    for (final word in spaced.split(_space)) {
      if (word.isEmpty) continue;
      ids.addAll(_pieces(word));
      if (ids.length >= limit) break;
    }
    if (ids.length >= limit) ids.length = limit - 1;
    return ids..add(_ids['[SEP]']!);
  }

  List<int> _pieces(String word) {
    final unknown = [_ids['[UNK]']!];
    if (word.length > 100) return unknown;
    final pieces = <int>[];
    var start = 0;
    while (start < word.length) {
      var end = word.length;
      int? id;
      while (end > start) {
        final piece = word.substring(start, end);
        id = _ids[start == 0 ? piece : '##$piece'];
        if (id != null) break;
        end--;
      }
      if (id == null) return unknown;
      pieces.add(id);
      start = end;
    }
    return pieces;
  }
}

/// A model that turns a text into a unit vector.
abstract interface class TextEmbedder {
  List<double> embed(String text);
  void close();
}

/// One loaded model. [embed] blocks, so it is called off the UI thread.
class OnnxEmbedder implements TextEmbedder {
  /// [library] is the runtime's file name, or its full path.
  OnnxEmbedder(
    String modelPath,
    this.tokenizer, {
    String? library,
    int threads = 4,
    // The runtime's arena keeps freed memory for the next run.
    bool arena = true,
  }) : _session = OnnxSession.file(
         modelPath,
         library: library,
         threads: threads,
         arena: arena,
       );

  final BertTokenizer tokenizer;
  final OnnxSession _session;

  String get version => _session.version;

  /// The unit vector of [text]: the model's first token, as bge is pooled.
  @override
  List<double> embed(String text) {
    final ids = Int64List.fromList(tokenizer.encode(text));
    final shape = [1, ids.length];
    final (numbers, sizes) = _session.run(
      [
        (name: 'input_ids', values: ids, shape: shape),
        (
          name: 'attention_mask',
          values: Int64List(ids.length)..fillRange(0, ids.length, 1),
          shape: shape,
        ),
        (name: 'token_type_ids', values: Int64List(ids.length), shape: shape),
      ],
      output: 'last_hidden_state',
      rank: 3,
    );
    final vector = Float32List.sublistView(numbers, 0, sizes[2]);
    final norm = sqrt(vector.fold<double>(0, (s, x) => s + x * x));
    return [for (final x in vector) x / norm];
  }

  @override
  void close() => _session.close();
}
