import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:azerpg_client/services/portraits/portrait_check.dart';
import 'package:azerpg_client/services/portraits/portrait_image.dart';
import 'package:azerpg_client/services/portraits/portrait_store.dart';
import 'package:flutter_test/flutter_test.dart';

/// A PNG picture of [width] by [height]: [color] with a white band, so it is
/// not flat. In a widget test, call it in `tester.runAsync`.
Future<Uint8List> picturePng({
  int width = 300,
  int height = 400,
  ui.Color color = const ui.Color(0xFF336699),
  bool flat = false,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)
    ..drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = color,
    );
  if (!flat) {
    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height / 4),
      ui.Paint()..color = const ui.Color(0xFFFFFFFF),
    );
  }
  final image = await recorder.endRecording().toImage(width, height);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

/// A kept portrait of [color].
Future<Uint8List> portraitJpeg([
  ui.Color color = const ui.Color(0xFF336699),
]) async => (await preparePortrait(await picturePng(color: color)))!;

/// A store in a new temporary folder, deleted after the test.
(PortraitStore, Directory) tempPortraits({PortraitCheck? check}) {
  final dir = Directory.systemTemp.createTempSync('azerpg-portraits-');
  addTearDown(() => dir.deleteSync(recursive: true));
  return (PortraitStore(rootFor: () async => dir.path, check: check), dir);
}

/// A portrait check that gives [verdict] for every picture, or [verdictOf]
/// it, and remembers what it was asked.
class FakePortraitCheck implements PortraitCheck {
  FakePortraitCheck(this.verdict, {this.verdictOf});

  final PortraitVerdict verdict;
  final PortraitVerdict Function(Uint8List jpeg)? verdictOf;

  /// The pictures of each call.
  final calls = <List<Uint8List>>[];

  @override
  Future<List<PortraitVerdict>> check(List<Uint8List> jpegs) async {
    calls.add(jpegs);
    return [for (final jpeg in jpegs) verdictOf?.call(jpeg) ?? verdict];
  }
}
