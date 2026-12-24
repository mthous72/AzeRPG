/// The on-device model that finds memories by meaning (#1088): an int8 copy
/// of BAAI's bge-base-en-v1.5 (MIT), as Xenova publishes it on Hugging Face.
/// The address holds a commit, so the bytes cannot change under us, and each
/// file's size and sha256 are fixed here, as for the Kokoro voice.
library;

import '../speech/kokoro/kokoro_voice_manifest.dart' show KokoroVoiceFile;

abstract final class MemoryModelManifest {
  static const modelName = 'model.onnx';
  static const vocabularyName = 'vocab.txt';

  /// Written to `installed.json`, so an older install is seen as out of date.
  static const tag = 'bge-base-en-v1.5-int8@4d6cd88e';

  /// The folder name under the app's `models` folder.
  static const folderName = 'bge-base-en-v1.5-int8';

  static const _base =
      'https://huggingface.co/Xenova/bge-base-en-v1.5/'
      'resolve/4d6cd88e18e51a5e020c2c305726d76ada9c03cf';

  static const files = <KokoroVoiceFile>[
    KokoroVoiceFile(
      modelName,
      110083337,
      'c9729cc84cbd0e9fecc759505d2be65916c9fe05222d7ea26c65fcb3382af38d',
    ),
    KokoroVoiceFile(
      vocabularyName,
      231508,
      '07eced375cec144d27c900241f3e339478dec958f92fddbc551f295c992038a3',
    ),
  ];

  static int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);

  static Uri urlOf(KokoroVoiceFile file) => Uri.parse(
    file.name == modelName
        ? '$_base/onnx/model_quantized.onnx'
        : '$_base/${file.name}',
  );
}
