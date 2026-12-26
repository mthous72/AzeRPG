// Fails when an app bundle or APK holds what a Google Play build may not
// (#251): dart run tool/play_build/check_bundle.dart <file>
import 'dart:io';

import 'play_build.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: check_bundle.dart <app bundle or APK>');
    exitCode = 64;
    return;
  }
  final problems = bundleProblems(File(args.single).readAsBytesSync());
  if (problems.isEmpty) {
    stdout.writeln('${args.single}: nothing a Play build may not hold.');
    return;
  }
  stderr.writeln('${args.single} must not go to Google Play:');
  problems.forEach(stderr.writeln);
  exitCode = 1;
}
