import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../engine/engine.dart' show cutText;
import '../diagnostic_logger.dart';
import '../local_cache.dart';

/// The most reports kept on the device; older ones are dropped.
const maxCrashReports = 20;

/// The most stack frames kept in a report.
const maxCrashFrames = 20;

/// The longest stack frame kept, in characters.
const maxFrameLength = 300;

/// Where an uncaught error was caught.
abstract final class CrashKind {
  /// Reported by the Flutter framework, such as an error while building.
  static const flutter = 'flutter';

  /// Uncaught by the framework: an error in an async callback or the
  /// platform's own code.
  static const platform = 'platform';
}

/// An uncaught error, as the device keeps it.
///
/// It holds only what cannot carry the player's content: the error's type,
/// where it was caught, and the stack frames, with file paths cut to their
/// file name and key-like text redacted. An error's message is never kept,
/// since it may quote a prompt, a card or narration.
class CrashReport {
  const CrashReport({
    required this.time,
    required this.kind,
    required this.errorType,
    this.library,
    this.frames = const [],
  });

  /// A report of [error], caught as [kind] at [time].
  factory CrashReport.of(
    Object error,
    StackTrace? stack, {
    required String kind,
    required DateTime time,
    String? library,
  }) =>
      CrashReport(
        time: time.toUtc().toIso8601String(),
        kind: kind,
        errorType: _clean(error.runtimeType.toString()),
        library: library == null ? null : _clean(library),
        frames: crashFrames(stack),
      );

  /// A stored report, or null when it cannot be read.
  static CrashReport? fromJson(Object? json) {
    if (json is! Map) return null;
    final time = json['time'];
    final kind = json['kind'];
    final errorType = json['error_type'];
    final library = json['library'];
    final frames = json['frames'];
    if (time is! String || kind is! String || errorType is! String) {
      return null;
    }
    return CrashReport(
      time: time,
      kind: kind,
      errorType: errorType,
      library: library is String ? library : null,
      frames: [
        if (frames is List)
          for (final frame in frames)
            if (frame is String) frame,
      ],
    );
  }

  /// When the error was caught, as an ISO 8601 UTC time.
  final String time;

  /// One of [CrashKind]'s values.
  final String kind;

  /// The error's type, such as `StateError`.
  final String errorType;

  /// The Flutter library that reported it, such as `widgets library`.
  final String? library;
  final List<String> frames;

  Map<String, Object?> toJson() => {
        'time': time,
        'kind': kind,
        'error_type': errorType,
        if (library != null) 'library': library,
        'frames': frames,
      };

  /// The report as the player copies it.
  String get text => [
        'AzeRPG crash report',
        'Time: $time',
        'Caught: $kind${library == null ? '' : ' ($library)'}',
        'Error: $errorType',
        if (frames.isNotEmpty) ...['Stack:', ...frames],
      ].join('\n');
}

/// The first frames of [stack], each with file paths cut to the file name
/// and key-like text redacted.
List<String> crashFrames(StackTrace? stack) {
  if (stack == null) return const [];
  return [
    for (final line in stack.toString().split('\n'))
      if (line.trim().isNotEmpty) _clean(line.trim()),
  ].take(maxCrashFrames).toList();
}

/// A `file:` URI or an absolute path, which may name the player's account,
/// such as `file:///C:/Users/ana/app/lib/main.dart` or `/home/ana/x.dart`.
final _path = RegExp(
    r'(?:file:///?|[A-Za-z]:[\\/]|(?<![\w.:])/(?=[^\s/]+/))[^\s():]*[\\/]');

String _clean(String text) {
  final cleaned = DiagnosticLogger.redact(text.replaceAll(_path, ''));
  return cleaned.length <= maxFrameLength
      ? cleaned
      : '${cutText(cleaned, maxFrameLength)}...';
}

/// The crash reports kept on the device, newest first. Nothing here is
/// sent anywhere: the player reads and copies them on the crash reports
/// screen.
class CrashReportStore {
  CrashReportStore(this._cache);

  static const key = 'crash_reports';

  final LocalCacheStore _cache;
  Future<void> _writes = Future.value();

  /// The stored reports, newest first. Ones that cannot be read are left
  /// out, and none are returned when storage cannot be read.
  Future<List<CrashReport>> load() async {
    try {
      final stored = await _cache.read(key);
      if (stored == null) return const [];
      final decoded = jsonDecode(stored);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (CrashReport.fromJson(item) case final report?) report,
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Keeps [report] as the newest. Never throws: a crash that cannot be
  /// recorded is not recorded.
  Future<void> record(CrashReport report) => _queue(() async {
        final reports = [report, ...await load()].take(maxCrashReports);
        await _cache.write(
            key, jsonEncode([for (final item in reports) item.toJson()]));
      });

  /// Removes every report.
  Future<void> clear() => _queue(() => _cache.write(key, '[]'));

  /// Runs [write] after the writes before it, so none is lost.
  Future<void> _queue(Future<void> Function() write) {
    final next = _writes.then((_) => write()).catchError((Object _) {});
    _writes = next;
    return next;
  }
}

/// Records uncaught errors in a [CrashReportStore].
class CrashReporter {
  CrashReporter(this.store,
      {this.logger = const DiagnosticLogger(), DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final CrashReportStore store;
  final DiagnosticLogger logger;
  final DateTime Function() _clock;

  /// Records [error] and logs its type.
  Future<void> record(Object error, StackTrace? stack,
      {required String kind, String? library}) {
    final report = CrashReport.of(error, stack,
        kind: kind, time: _clock(), library: library);
    logger.event(
        'crash',
        {
          'kind': report.kind,
          'error_type': report.errorType,
          if (report.library != null) 'library': report.library,
        },
        level: 'error');
    return store.record(report);
  }

  /// Handles an error the Flutter framework reports: shows it as Flutter
  /// does, then records it.
  void handleFlutterError(FlutterErrorDetails details) {
    FlutterError.presentError(details);
    unawaited(record(details.exception, details.stack,
        kind: CrashKind.flutter, library: details.library));
  }

  /// Handles an error nothing else caught. Returns true: it was handled,
  /// so the app keeps running.
  bool handlePlatformError(Object error, StackTrace stack) {
    unawaited(record(error, stack, kind: CrashKind.platform));
    return true;
  }

  /// Makes this the handler of Flutter's and the platform's uncaught
  /// errors.
  void install() {
    FlutterError.onError = handleFlutterError;
    PlatformDispatcher.instance.onError = handlePlatformError;
  }
}
