/// What the on-device Kokoro voice is made of, and where it comes from (#898).
///
/// The files are the English part of `kokoro-int8-multi-lang-v1_0`, published
/// by the sherpa-onnx maintainer on Hugging Face. The address holds a commit,
/// so the bytes cannot change under us, and every file's size and sha256 are
/// fixed here: a file that does not match is thrown away.
library;

import 'kokoro_runtime.dart';

/// One file of the voice.
class KokoroVoiceFile {
  const KokoroVoiceFile(this.name, this.bytes, this.sha256);

  final String name;
  final int bytes;

  /// Lower-case hex.
  final String sha256;
}

abstract final class KokoroVoiceManifest {
  /// Changes when the set of files or their bytes change. Written to
  /// `installed.json`, so an older install is seen as out of date.
  static const tag = 'kokoro-int8-multi-lang-v1_0@57adb37f';

  /// The folder name under the app's `voices` folder.
  static const folderName = 'kokoro-v1_0-int8';

  static const _commit = '57adb37fc0e8d4bd430cfc1b8f8c2294945b9af2';
  static const baseUrl =
      'https://huggingface.co/csukuangfj/kokoro-int8-multi-lang-v1_0/'
      'resolve/$_commit';

  static const files = <KokoroVoiceFile>[
    KokoroVoiceFile(
      KokoroFiles.model,
      114202993,
      '75635ea3b85a32d00094dcdd61a258aba87c160f7c264c304a7b3ae9d734195e',
    ),
    KokoroVoiceFile(
      KokoroFiles.voices,
      28200960,
      '1c5a5b983d3d50d8586d437a51f3faa2da7919ce76a013c081e65671a3447c29',
    ),
    KokoroVoiceFile(
      KokoroFiles.lexiconUs,
      5956885,
      '7daaab53a181be9885b853a8582bf1838186317e5dadacbcef9c426d6fa0da14',
    ),
    KokoroVoiceFile(
      KokoroFiles.lexiconGb,
      6366635,
      'c4cbb37316f62210dff52718a7afcaae24f50c032cc75ab47ae67b831d1049e7',
    ),
    KokoroVoiceFile(
      KokoroFiles.tokens,
      687,
      '6ebb6bb288f20f3ae8d004d3c2ca27697da27c037d75e81a60e2a6a663f95425',
    ),
    KokoroVoiceFile(
      'LICENSE',
      11358,
      'cfc7749b96f63bd31c3c42b5c471bf756814053e847c10f3eb003417bc523d30',
    ),
  ];

  static int get totalBytes => files.fold(0, (sum, f) => sum + f.bytes);

  static Uri urlOf(KokoroVoiceFile file) => Uri.parse('$baseUrl/${file.name}');
}
