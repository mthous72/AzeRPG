// Runs a model on the ONNX Runtime that sherpa_onnx already ships, so the app
// needs no second copy of the runtime (#1085, #1088, #1372).
//
// The function positions in the API table are those of onnxruntime_c_api.h.
// The table only ever grows at its end, so they hold for later versions.
import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

typedef _Ptr = Pointer<Void>;
typedef _Out = Pointer<Pointer<Void>>;
typedef _ReleaseC = Void Function(_Ptr);
typedef _Release = void Function(_Ptr);

final class _ApiBase extends Struct {
  external Pointer<NativeFunction<_Ptr Function(Uint32)>> getApi;
  external Pointer<NativeFunction<Pointer<Utf8> Function()>> getVersion;
}

/// One input of a model: [values], an [Int64List] or a [Float32List], in
/// [shape].
typedef OnnxInput = ({String name, TypedData values, List<int> shape});

/// One loaded model. [run] blocks, so it is called off the UI thread.
class OnnxSession {
  /// The model in the file [path].
  OnnxSession.file(
    String path, {
    String? library,
    int threads = 4,
    bool arena = true,
  }) : this._(library, threads, arena, path: path);

  /// The model [bytes].
  OnnxSession.bytes(Uint8List bytes, {String? library, int threads = 4})
    : this._(library, threads, true, bytes: bytes);

  /// [library] is the runtime's file name, or its full path. With
  /// [keepArena], the runtime keeps freed memory for the next run.
  OnnxSession._(
    String? library,
    int threads,
    bool keepArena, {
    String? path,
    Uint8List? bytes,
  }) {
    final lib = DynamicLibrary.open(
      library ?? (Platform.isWindows ? 'onnxruntime.dll' : 'libonnxruntime.so'),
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

    using((arena) {
      final out = arena<_Ptr>();
      _check(
        _fn<NativeFunction<_Ptr Function(Int32, Pointer<Utf8>, _Out)>>(3)
            .asFunction<_Ptr Function(int, Pointer<Utf8>, _Out)>()(
          3, // errors only
          'azerpg'.toNativeUtf8(allocator: arena),
          out,
        ),
      );
      _env = out.value;
      _check(
        _fn<NativeFunction<_Ptr Function(_Out)>>(10)
            .asFunction<_Ptr Function(_Out)>()(out),
      );
      final options = out.value;
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, Int32)>>(24)
            .asFunction<_Ptr Function(_Ptr, int)>()(options, threads),
      );
      if (!keepArena) {
        final off = _fn<NativeFunction<_Ptr Function(_Ptr)>>(19)
            .asFunction<_Ptr Function(_Ptr)>();
        _check(off(options));
      }
      if (bytes != null) {
        final data = arena<Uint8>(bytes.length)
          ..asTypedList(bytes.length).setAll(0, bytes);
        _check(
          _fn<NativeFunction<_Ptr Function(_Ptr, _Ptr, Size, _Ptr, _Out)>>(8)
              .asFunction<_Ptr Function(_Ptr, _Ptr, int, _Ptr, _Out)>()(
            _env,
            data.cast(),
            bytes.length,
            options,
            out,
          ),
        );
      } else {
        // ORTCHAR_T is UTF-16 on Windows and UTF-8 elsewhere.
        final _Ptr file = Platform.isWindows
            ? path!.toNativeUtf16(allocator: arena).cast()
            : path!.toNativeUtf8(allocator: arena).cast();
        _check(
          _fn<NativeFunction<_Ptr Function(_Ptr, _Ptr, _Ptr, _Out)>>(7)
              .asFunction<_Ptr Function(_Ptr, _Ptr, _Ptr, _Out)>()(
            _env,
            file,
            options,
            out,
          ),
        );
      }
      _session = out.value;
      _release(100, options);
      _check(
        _fn<NativeFunction<_Ptr Function(Int32, Int32, _Out)>>(69)
            .asFunction<_Ptr Function(int, int, _Out)>()(1, 0, out),
      );
      _memory = out.value;
    });
  }

  late final String version;
  late final Pointer<_Ptr> _api;
  late final _Ptr _env;
  late final _Ptr _session;
  late final _Ptr _memory;

  Pointer<T> _fn<T extends NativeType>(int index) =>
      (_api + index).value.cast<T>();

  void _release(int index, _Ptr value) =>
      _fn<NativeFunction<_ReleaseC>>(index).asFunction<_Release>()(value);

  void _check(_Ptr status) {
    if (status == nullptr) return;
    final message = _fn<NativeFunction<Pointer<Utf8> Function(_Ptr)>>(2)
        .asFunction<Pointer<Utf8> Function(_Ptr)>()(status)
        .toDartString();
    _release(93, status);
    throw StateError('ONNX Runtime: $message');
  }

  /// The output [output] of [rank] dimensions for [inputs]: its numbers and
  /// its shape.
  (Float32List, List<int>) run(
    List<OnnxInput> inputs, {
    required String output,
    required int rank,
  }) {
    return using((arena) {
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
                _Ptr Function(_Ptr, _Ptr, int, Pointer<Int64>, int, int, _Out)
              >();
      final inputNames = arena<Pointer<Utf8>>(inputs.length);
      final tensors = arena<_Ptr>(inputs.length);
      final out = arena<_Ptr>();
      for (var i = 0; i < inputs.length; i++) {
        final (:name, :values, shape: sizes) = inputs[i];
        final shape = arena<Int64>(sizes.length)
          ..asTypedList(sizes.length).setAll(0, sizes);
        final bytes = Uint8List.sublistView(values);
        // In 8-byte steps, so the numbers are aligned.
        final data = arena<Int64>((bytes.length + 7) ~/ 8).cast<Uint8>()
          ..asTypedList(bytes.length).setAll(0, bytes);
        _check(
          createTensor(
            _memory,
            data.cast(),
            bytes.length,
            shape,
            sizes.length,
            values is Int64List ? 7 : 1, // int64 or float
            out,
          ),
        );
        tensors[i] = out.value;
        inputNames[i] = name.toNativeUtf8(allocator: arena);
      }
      final outputName = arena<Pointer<Utf8>>()
        ..value = output.toNativeUtf8(allocator: arena);
      final result = arena<_Ptr>()..value = nullptr;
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
          tensors,
          inputs.length,
          outputName,
          1,
          result,
        ),
      );
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, _Out)>>(65)
            .asFunction<_Ptr Function(_Ptr, _Out)>()(result.value, out),
      );
      final info = out.value;
      final dims = arena<Int64>(rank);
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, Pointer<Int64>, Size)>>(62)
            .asFunction<_Ptr Function(_Ptr, Pointer<Int64>, int)>()(
          info,
          dims,
          rank,
        ),
      );
      _release(99, info);
      _check(
        _fn<NativeFunction<_Ptr Function(_Ptr, _Out)>>(51)
            .asFunction<_Ptr Function(_Ptr, _Out)>()(result.value, out),
      );
      final sizes = [for (var i = 0; i < rank; i++) dims[i]];
      final count = sizes.fold(1, (product, size) => product * size);
      final numbers = Float32List.fromList(
        out.value.cast<Float>().asTypedList(count),
      );
      _release(96, result.value);
      for (var i = 0; i < inputs.length; i++) {
        _release(96, tensors[i]);
      }
      return (numbers, sizes);
    });
  }

  void close() {
    _release(94, _memory);
    _release(95, _session);
    _release(92, _env);
  }
}
