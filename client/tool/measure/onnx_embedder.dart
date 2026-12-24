// Runs a BERT-style embedding model (bge) on the ONNX Runtime that
// sherpa_onnx already ships, so the app needs no second copy of the runtime
// (#1085). A spike: nothing in the app uses it.
//
// The function positions in the API table are those of onnxruntime_c_api.h.
// The table only ever grows at its end, so they hold for later versions.
import 'dart:ffi';
import 'dart:io';
import 'dart:math' show sqrt;

import 'package:ffi/ffi.dart';

typedef _Ptr = Pointer<Void>;
typedef _Out = Pointer<Pointer<Void>>;
typedef _ReleaseC = Void Function(_Ptr);
typedef _Release = void Function(_Ptr);

final class _ApiBase extends Struct {
  external Pointer<NativeFunction<_Ptr Function(Uint32)>> getApi;
  external Pointer<NativeFunction<Pointer<Utf8> Function()>> getVersion;
}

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

/// One loaded model. [embed] blocks, so an app would call it off the UI
/// thread.
class OnnxEmbedder {
  /// [library] is the runtime's file name, or its full path.
  OnnxEmbedder(
    String modelPath,
    this.tokenizer, {
    String? library,
    int threads = 4,
    // The runtime's arena keeps freed memory for the next run.
    bool arena = true,
  }) {
    final lib = DynamicLibrary.open(
      library ??
          (Platform.isWindows ? 'onnxruntime.dll' : 'libonnxruntime.so'),
    );
    final base = lib
        .lookupFunction<
          Pointer<_ApiBase> Function(),
          Pointer<_ApiBase> Function()
        >('OrtGetApiBase')();
    version = base.ref.getVersion
        .asFunction<Pointer<Utf8> Function()>()()
        .toDartString();
    // API version 17 has all that is used here.
    _api = base.ref.getApi.asFunction<_Ptr Function(int)>()(17).cast();
    if (_api == nullptr) throw StateError('ONNX Runtime $version is too old');

    final keepArena = arena;
    using((arena) {
      final out = arena<_Ptr>();
      _check(
        _fn<NativeFunction<_Ptr Function(Int32, Pointer<Utf8>, _Out)>>(3)
            .asFunction<_Ptr Function(int, Pointer<Utf8>, _Out)>()(
          3, // errors only
          'embed'.toNativeUtf8(allocator: arena),
          out,
        ),
      );
      _env = out.value;
      _check(
        _fn<NativeFunction<_Ptr Function(_Out)>>(
          10,
        ).asFunction<_Ptr Function(_Out)>()(out),
      );
      final options = out.value;
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, Int32)>>(
          24,
        ).asFunction<_Ptr Function(_Ptr, int)>()(options, threads),
      );
      if (!keepArena) {
        final off = _fn<NativeFunction<_Ptr Function(_Ptr)>>(
          19,
        ).asFunction<_Ptr Function(_Ptr)>();
        _check(off(options));
      }
      // ORTCHAR_T is UTF-16 on Windows and UTF-8 elsewhere.
      final _Ptr path = Platform.isWindows
          ? modelPath.toNativeUtf16(allocator: arena).cast()
          : modelPath.toNativeUtf8(allocator: arena).cast();
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, _Ptr, _Ptr, _Out)>>(7)
            .asFunction<_Ptr Function(_Ptr, _Ptr, _Ptr, _Out)>()(
          _env,
          path,
          options,
          out,
        ),
      );
      _session = out.value;
      _release(100, options);
      _check(
        _fn<NativeFunction<_Ptr Function(Int32, Int32, _Out)>>(
          69,
        ).asFunction<_Ptr Function(int, int, _Out)>()(1, 0, out),
      );
      _memory = out.value;
    });
  }

  final BertTokenizer tokenizer;
  late final String version;
  late final Pointer<_Ptr> _api;
  late final _Ptr _env;
  late final _Ptr _session;
  late final _Ptr _memory;

  Pointer<T> _fn<T extends NativeType>(int index) =>
      (_api + index).value.cast<T>();

  void _release(int index, _Ptr value) => _fn<NativeFunction<_ReleaseC>>(
    index,
  ).asFunction<_Release>()(value);

  void _check(_Ptr status) {
    if (status == nullptr) return;
    final message = _fn<NativeFunction<Pointer<Utf8> Function(_Ptr)>>(
      2,
    ).asFunction<Pointer<Utf8> Function(_Ptr)>()(status).toDartString();
    _release(93, status);
    throw StateError('ONNX Runtime: $message');
  }

  /// The unit vector of [text]: the model's first token, as bge is pooled.
  List<double> embed(String text) {
    final ids = tokenizer.encode(text);
    return using((arena) {
      final shape = arena<Int64>(2)
        ..[0] = 1
        ..[1] = ids.length;
      final createTensor =
          _fn<
                NativeFunction<
                  _Ptr Function(
                    _Ptr,
                    _Ptr,
                    Size,
                    Pointer<Int64>,
                    Size,
                    Int32,
                    _Out,
                  )
                >
              >(49)
              .asFunction<
                _Ptr Function(
                  _Ptr,
                  _Ptr,
                  int,
                  Pointer<Int64>,
                  int,
                  int,
                  _Out,
                )
              >();
      const names = ['input_ids', 'attention_mask', 'token_type_ids'];
      final inputNames = arena<Pointer<Utf8>>(names.length);
      final inputs = arena<_Ptr>(names.length);
      final out = arena<_Ptr>();
      for (var i = 0; i < names.length; i++) {
        final data = arena<Int64>(ids.length);
        for (var j = 0; j < ids.length; j++) {
          data[j] = switch (i) {
            0 => ids[j],
            1 => 1,
            _ => 0,
          };
        }
        _check(
          createTensor(
            _memory,
            data.cast(),
            ids.length * sizeOf<Int64>(),
            shape,
            2,
            7, // int64
            out,
          ),
        );
        inputs[i] = out.value;
        inputNames[i] = names[i].toNativeUtf8(allocator: arena);
      }
      final outputName = arena<Pointer<Utf8>>()
        ..value = 'last_hidden_state'.toNativeUtf8(allocator: arena);
      final output = arena<_Ptr>()..value = nullptr;
      _check(
        _fn<
              NativeFunction<
                _Ptr Function(
                  _Ptr,
                  _Ptr,
                  Pointer<Pointer<Utf8>>,
                  _Out,
                  Size,
                  Pointer<Pointer<Utf8>>,
                  Size,
                  _Out,
                )
              >
            >(9)
            .asFunction<
              _Ptr Function(
                _Ptr,
                _Ptr,
                Pointer<Pointer<Utf8>>,
                _Out,
                int,
                Pointer<Pointer<Utf8>>,
                int,
                _Out,
              )
            >()(
          _session,
          nullptr,
          inputNames,
          inputs,
          names.length,
          outputName,
          1,
          output,
        ),
      );
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, _Out)>>(
          65,
        ).asFunction<_Ptr Function(_Ptr, _Out)>()(output.value, out),
      );
      final info = out.value;
      final dims = arena<Int64>(3);
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, Pointer<Int64>, Size)>>(
          62,
        ).asFunction<_Ptr Function(_Ptr, Pointer<Int64>, int)>()(info, dims, 3),
      );
      final width = dims[2];
      _release(99, info);
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, _Out)>>(
          51,
        ).asFunction<_Ptr Function(_Ptr, _Out)>()(output.value, out),
      );
      final first = out.value.cast<Float>();
      final vector = [for (var i = 0; i < width; i++) first[i]];
      _release(96, output.value);
      for (var i = 0; i < names.length; i++) {
        _release(96, inputs[i]);
      }
      final norm = sqrt(vector.fold<double>(0, (s, x) => s + x * x));
      return [for (final x in vector) x / norm];
    });
  }

  void close() {
    _release(94, _memory);
    _release(95, _session);
    _release(92, _env);
  }
}
