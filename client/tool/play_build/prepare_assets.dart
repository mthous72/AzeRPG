// Cuts the bundled provider list and What's New down for a Google Play build
// (#251), in place, and puts in the model that checks portraits (#1372), which
// needs the network. Run by tools/check.ps1 -Play in the build worktree, whose
// next build checks the files out again. Do not commit what it writes.
import 'dart:io';

import 'play_build.dart';
import 'portrait_model.dart';

Future<void> main() async {
  for (final (path, cut) in [
    (providersAsset, playProviders),
    (whatsNewAsset, playWhatsNew),
  ]) {
    final file = File(path);
    file.writeAsStringSync(cut(file.readAsStringSync()));
    stdout.writeln('Prepared $path for Google Play.');
  }
  File(portraitModelAsset).writeAsBytesSync(await buildPortraitModel());
  stdout.writeln('Prepared $portraitModelAsset for Google Play.');
}
