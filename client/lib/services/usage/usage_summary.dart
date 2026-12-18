import 'usage_log.dart';

/// What the usage log says (#967): the screens opened most, the controls
/// used most, and the runs of three steps that repeat most, which is the
/// path worth simplifying.
class UsageSummary {
  const UsageSummary({
    required this.events,
    required this.sessions,
    required this.screens,
    required this.controls,
    required this.paths,
  });

  /// How many of each list [of] keeps.
  static const top = 10;

  final int events;
  final int sessions;

  /// Screens opened, most first, as (name, count).
  final List<(String, int)> screens;

  /// Controls tapped with the screen they are on, most first.
  final List<(String, int)> controls;

  /// Three steps in a row that happened more than once, most first.
  final List<(String, int)> paths;

  bool get isEmpty => events == 0;

  /// The summary of [events], oldest first.
  factory UsageSummary.of(List<UsageEvent> events) {
    final screens = <String, int>{};
    final controls = <String, int>{};
    final paths = <String, int>{};
    final bySession = <int, List<String>>{};
    for (final event in events) {
      final steps = bySession.putIfAbsent(event.session, () => []);
      switch (event.kind) {
        case UsageEvent.open:
          screens.update(event.screen, (n) => n + 1, ifAbsent: () => 1);
          steps.add('open ${event.screen}');
        case UsageEvent.back:
          steps.add('back from ${event.screen}');
        case UsageEvent.tap:
          final label = '${event.screen}: ${event.controlLabel}';
          controls.update(label, (n) => n + 1, ifAbsent: () => 1);
          steps.add(label);
      }
    }
    for (final steps in bySession.values) {
      for (var i = 0; i + 2 < steps.length; i++) {
        final path = '${steps[i]}  →  ${steps[i + 1]}  →  ${steps[i + 2]}';
        paths.update(path, (n) => n + 1, ifAbsent: () => 1);
      }
    }
    paths.removeWhere((_, count) => count < 2);
    return UsageSummary(
      events: events.length,
      sessions: bySession.length,
      screens: _top(screens),
      controls: _top(controls),
      paths: _top(paths),
    );
  }

  static List<(String, int)> _top(Map<String, int> counts) {
    final entries = counts.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.compareTo(a.value);
        return byCount != 0 ? byCount : a.key.compareTo(b.key);
      });
    return [for (final e in entries.take(top)) (e.key, e.value)];
  }

  /// The summary as text, to copy.
  String toText() {
    final out = StringBuffer(
      '$events inputs in $sessions launches (usage log, #967)\n',
    );
    void section(String title, List<(String, int)> rows) {
      out.writeln('\n$title');
      if (rows.isEmpty) out.writeln('  none yet');
      for (final (name, count) in rows) {
        out.writeln('  $count×  $name');
      }
    }

    section('Screens opened most', screens);
    section('Controls used most', controls);
    section('Steps that repeat most', paths);
    return out.toString();
  }
}

/// [events] as CSV, with a header row, to copy or save.
String usageEventsCsv(List<UsageEvent> events) {
  String cell(Object? value) {
    final text = value?.toString() ?? '';
    return text.contains(RegExp('[",\n]'))
        ? '"${text.replaceAll('"', '""')}"'
        : text;
  }

  final out = StringBuffer(
    'time,session,kind,screen,control,key,icon,within\n',
  );
  for (final e in events) {
    final time = DateTime.fromMillisecondsSinceEpoch(
      e.time,
      isUtc: true,
    ).toIso8601String();
    out.writeln(
      [
        time,
        e.session,
        e.kind,
        e.screen,
        e.control,
        e.key,
        e.icon,
        e.within,
      ].map(cell).join(','),
    );
  }
  return out.toString();
}
