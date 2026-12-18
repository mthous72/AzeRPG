import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../legacy_data_migrator.dart';
import '../local_database.dart';

/// One recorded input (#967): where the player was and what they used, never
/// what they typed or read.
///
/// An event holds a time, the session it belongs to, its kind, the screen
/// (a widget's type name), and for a tap the control's type, its string key
/// and its icon. Nothing else: no text, no values, no names, no paths.
class UsageEvent {
  const UsageEvent({
    required this.time,
    required this.session,
    required this.kind,
    required this.screen,
    this.control,
    this.key,
    this.icon,
    this.within,
  });

  /// A screen or dialog was opened.
  static const open = 'open';

  /// The player went back from a screen or closed a dialog.
  static const back = 'back';

  /// The player tapped a control.
  static const tap = 'tap';

  /// Milliseconds since the epoch, UTC.
  final int time;

  /// Random per launch, so paths do not run across two launches.
  final int session;

  /// [open], [back] or [tap].
  final String kind;

  /// The page, dialog or sheet it happened on.
  final String screen;

  /// The control's widget type, for a tap.
  final String? control;

  /// The control's key when it is a string, for a tap.
  final String? key;

  /// The code point of the control's icon, for a tap on an icon button.
  final int? icon;

  /// The nearest surrounding string key, for a tap (a panel or a section).
  final String? within;

  /// The control as one label: its key, else its type and icon.
  String get controlLabel {
    final parts = [
      ?control,
      if (key != null) '#$key',
      if (icon != null) 'icon:${icon!.toRadixString(16)}',
    ];
    return parts.join(' ');
  }

  Map<String, Object> toJson() => {
    't': time,
    's': session,
    'e': kind,
    'p': screen,
    'w': ?control,
    'k': ?key,
    'i': ?icon,
    'n': ?within,
  };

  String toLine() => jsonEncode(toJson());

  /// An event as stored, or null when [line] is not one.
  static UsageEvent? fromLine(String line) {
    try {
      final json = jsonDecode(line);
      if (json is! Map) return null;
      final time = json['t'];
      final session = json['s'];
      final kind = json['e'];
      final screen = json['p'];
      if (time is! int ||
          session is! int ||
          kind is! String ||
          screen is! String) {
        return null;
      }
      final control = json['w'];
      final key = json['k'];
      final icon = json['i'];
      final within = json['n'];
      return UsageEvent(
        time: time,
        session: session,
        kind: kind,
        screen: screen,
        control: control is String ? control : null,
        key: key is String ? key : null,
        icon: icon is int ? icon : null,
        within: within is String ? within : null,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Where the log's lines are kept.
abstract interface class UsageLogFile {
  /// Whether lines reach the disk. A file that does not is never flushed on
  /// a timer.
  bool get persistent;

  Future<void> append(List<String> lines);

  Future<List<String>> readLines();

  /// Replaces every line.
  Future<void> rewrite(List<String> lines);

  /// Removes the file.
  Future<void> delete();

  Future<int> length();
}

/// Keeps nothing; used where there is no folder to write to (under
/// `flutter test`).
class NoUsageLogFile implements UsageLogFile {
  const NoUsageLogFile();

  @override
  bool get persistent => false;

  @override
  Future<void> append(List<String> lines) async {}

  @override
  Future<List<String>> readLines() async => const [];

  @override
  Future<void> rewrite(List<String> lines) async {}

  @override
  Future<void> delete() async {}

  @override
  Future<int> length() async => 0;
}

/// Keeps the log in a file of the app's own folder on the device.
class DeviceUsageLogFile implements UsageLogFile {
  DeviceUsageLogFile({Future<String?> Function()? root})
    : _root = root ?? _deviceRoot;

  /// The log's file name, inside the app-support folder.
  static const fileName = 'usage_log.jsonl';

  final Future<String?> Function() _root;

  static Future<String?> _deviceRoot() async {
    if (LegacyDataMigrator.underTest(Platform.environment)) return null;
    return (await getApplicationSupportDirectory()).path;
  }

  @override
  bool get persistent => true;

  Future<File?> _file() async {
    final root = await _root();
    return root == null ? null : File(p.join(root, fileName));
  }

  @override
  Future<void> append(List<String> lines) async {
    final file = await _file();
    if (file == null || lines.isEmpty) return;
    await file.parent.create(recursive: true);
    await file.writeAsString(
      '${lines.join('\n')}\n',
      mode: FileMode.append,
      flush: true,
    );
  }

  @override
  Future<List<String>> readLines() async {
    final file = await _file();
    if (file == null || !file.existsSync()) return const [];
    return const LineSplitter().convert(await file.readAsString());
  }

  @override
  Future<void> rewrite(List<String> lines) async {
    final file = await _file();
    if (file == null) return;
    await file.writeAsString(
      lines.isEmpty ? '' : '${lines.join('\n')}\n',
      flush: true,
    );
  }

  @override
  Future<void> delete() async {
    final file = await _file();
    if (file != null && file.existsSync()) await file.delete();
  }

  @override
  Future<int> length() async {
    final file = await _file();
    return file != null && file.existsSync() ? file.length() : 0;
  }
}

/// The usage log (#967): a local record of which screens and controls the
/// player uses, so the most common path can be found and simplified.
///
/// It is **on by default** and the app says so at every launch, with a
/// **Turn off** button there (the notice is [noticeShown]). Turning it off
/// stops all recording at once; [deleteLog] removes what was recorded. It
/// stays on the device: it is not part of any backup or export, and nothing
/// sends it anywhere. It is bounded: [maxBytes] of lines, and nothing older
/// than [maxAge].
class UsageLogStore extends ChangeNotifier {
  UsageLogStore(
    this._database, {
    UsageLogFile? file,
    DateTime Function()? now,
    int? session,
    this.maxBytes = defaultMaxBytes,
    this.maxAge = defaultMaxAge,
    this.flushAfter = 25,
    this.flushDelay = const Duration(seconds: 10),
  }) : _file =
           file ??
           (LegacyDataMigrator.underTest(Platform.environment)
               ? const NoUsageLogFile()
               : DeviceUsageLogFile()),
       _now = now ?? DateTime.now,
       session = session ?? Random().nextInt(1 << 30);

  /// The settings key. A device choice, never part of a backup or export.
  static const enabledKey = 'usage_log_enabled';

  static const defaultMaxBytes = 1024 * 1024;
  static const defaultMaxAge = Duration(days: 90);

  final LocalDatabaseApi _database;
  final UsageLogFile _file;
  final DateTime Function() _now;

  /// The most bytes kept; past it the oldest half is dropped.
  final int maxBytes;

  /// Events older than this are dropped when the log is trimmed.
  final Duration maxAge;

  /// Lines buffered before a write.
  final int flushAfter;

  /// The longest a buffered line waits for a write.
  final Duration flushDelay;

  /// This launch.
  final int session;

  bool _enabled = true;
  bool _noticeShown = true;
  bool _disposed = false;
  bool _setByPlayer = false;
  Future<void>? _loading;
  Future<void> _writing = Future.value();
  final List<String> _buffer = [];
  Timer? _timer;
  int? _knownBytes;

  /// Whether inputs are recorded. On until the player turns it off.
  bool get enabled => _enabled;

  /// Whether this launch still shows the notice that the log is on. It goes
  /// when the player taps either of its buttons, and never shows while the
  /// log is off.
  bool get noticeShown => _enabled && _noticeShown;

  /// Reads the saved choice once. It never fails: anything unreadable leaves
  /// the log on, as it is by default.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(enabledKey);
    } catch (error) {
      debugPrint('usage log setting unreadable: $error');
    }
    if (_setByPlayer || _disposed) return;
    final enabled = stored is bool ? stored : true;
    if (enabled != _enabled) {
      _enabled = enabled;
      notifyListeners();
    }
  }

  /// Turns recording on or off and saves the choice. Off stops it at once
  /// and drops anything waiting to be written.
  Future<void> setEnabled(bool value) {
    _setByPlayer = true;
    if (value != _enabled) {
      _enabled = value;
      if (!value) {
        _buffer.clear();
        _timer?.cancel();
        _timer = null;
      }
      notifyListeners();
    }
    return _database.putSetting(enabledKey, value);
  }

  /// Hides the notice for the rest of this launch; recording goes on.
  void dismissNotice() {
    if (!_noticeShown) return;
    _noticeShown = false;
    notifyListeners();
  }

  /// Records [event] when the log is on. Never throws and never waits: the
  /// line is written a little later.
  void record(UsageEvent event) {
    if (!_enabled || _disposed) return;
    _buffer.add(event.toLine());
    if (_buffer.length >= flushAfter) {
      unawaited(flush());
    } else if (_file.persistent) {
      _timer ??= Timer(flushDelay, () => unawaited(flush()));
    }
  }

  /// A new event for this launch, now.
  UsageEvent event(
    String kind,
    String screen, {
    String? control,
    String? key,
    int? icon,
    String? within,
  }) => UsageEvent(
    time: _now().toUtc().millisecondsSinceEpoch,
    session: session,
    kind: kind,
    screen: screen,
    control: control,
    key: key,
    icon: icon,
    within: within,
  );

  /// Writes what is buffered. Never throws: the log is a convenience and a
  /// full disk must not stop the app.
  Future<void> flush() {
    _timer?.cancel();
    _timer = null;
    if (_buffer.isEmpty) return _writing;
    final lines = List<String>.of(_buffer);
    _buffer.clear();
    return _writing = _writing.then((_) => _write(lines));
  }

  Future<void> _write(List<String> lines) async {
    try {
      await _file.append(lines);
      final bytes = (_knownBytes ??= await _file.length()) + _sizeOf(lines);
      _knownBytes = bytes;
      if (bytes > maxBytes) await _trim();
    } catch (error) {
      debugPrint('usage log not written: $error');
    }
  }

  static int _sizeOf(List<String> lines) =>
      lines.fold(0, (sum, line) => sum + line.length + 1);

  /// Drops events older than [maxAge], then the oldest half while the log is
  /// over [maxBytes].
  Future<void> _trim() async {
    var lines = await _file.readLines();
    final oldest = _now().toUtc().subtract(maxAge).millisecondsSinceEpoch;
    lines = [
      for (final line in lines)
        if ((UsageEvent.fromLine(line)?.time ?? 0) >= oldest) line,
    ];
    while (_sizeOf(lines) > maxBytes ~/ 2 && lines.length > 1) {
      lines = lines.sublist(lines.length ~/ 2);
    }
    await _file.rewrite(lines);
    _knownBytes = _sizeOf(lines);
  }

  /// Every event kept, oldest first, after writing what is buffered.
  Future<List<UsageEvent>> events() async {
    await flush();
    await _writing;
    return [
      for (final line in await _file.readLines()) ?UsageEvent.fromLine(line),
    ];
  }

  /// Removes everything recorded. Recording goes on if it is on.
  Future<void> deleteLog() async {
    _buffer.clear();
    _timer?.cancel();
    _timer = null;
    await _writing;
    _knownBytes = 0;
    await _file.delete();
  }

  @override
  void dispose() {
    // What is waiting still reaches the disk when the app closes.
    if (_buffer.isNotEmpty) unawaited(flush());
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}
