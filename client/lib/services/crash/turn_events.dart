import 'dart:async';
import 'dart:convert';

import '../diagnostic_logger.dart';
import '../local_cache.dart';

/// The most turn events kept on the device; older ones are dropped.
const maxTurnEvents = 100;

/// The diagnostic event kept for each turn, however it ended.
const keptTurnEvent = 'turn_stream';

/// The event logged when a campaign's model settings change (#334).
const campaignModelChangedEvent = 'campaign_model_changed';

/// The event logged for each outline generation, however it ended (#408).
const outlineGeneratedEvent = 'outline_generated';

/// The event logged for each story summary request, however it ended
/// (#475).
const storySummaryEvent = 'story_summary';

/// The diagnostic events kept: one per turn, however it ended, each
/// change of a campaign's model, each outline generation and each story
/// summary request.
const keptTurnEvents = {
  keptTurnEvent,
  campaignModelChangedEvent,
  outlineGeneratedEvent,
  storySummaryEvent,
};

/// The latest `turn_stream`, `campaign_model_changed`, `outline_generated`
/// and `story_summary` events, kept on the device so a release build can
/// share them with a problem report (#310, #408, #475).
///
/// Each is the record the [DiagnosticLogger] writes, already redacted and
/// holding no content: request ID, outcome, failure category, model,
/// attempt and counts. Nothing here is sent anywhere: the player reads, copies and
/// clears them on the turn events screen.
class TurnEventStore {
  TurnEventStore(this._cache, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  static const key = 'turn_events';

  final LocalCacheStore _cache;
  final DateTime Function() _clock;
  Future<void> _writes = Future.value();

  /// The stored events, newest first. Ones that cannot be read are left
  /// out, and none are returned when storage cannot be read.
  Future<List<Map<String, Object?>>> load() async {
    try {
      final stored = await _cache.read(key);
      if (stored == null) return const [];
      final decoded = jsonDecode(stored);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map && keptTurnEvents.contains(item['event']))
            Map<String, Object?>.from(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Keeps [record] as the newest if it is one of the [keptTurnEvents], with
  /// the time it was kept. Never throws: an event that cannot be kept is not
  /// kept.
  Future<void> record(DiagnosticRecord record) {
    if (!keptTurnEvents.contains(record.fields['event'])) {
      return Future.value();
    }
    final event = {
      'time': _clock().toUtc().toIso8601String(),
      ...record.fields,
    };
    return _queue(() async {
      final events = [event, ...await load()].take(maxTurnEvents);
      await _cache.write(key, jsonEncode(events.toList()));
    });
  }

  /// Completes when the events recorded so far are written.
  Future<void> flush() => _writes;

  /// Removes every event.
  Future<void> clear() => _queue(() => _cache.write(key, '[]'));

  /// A sink that writes each record to the log as usual and keeps the
  /// [keptTurnEvents] here.
  void sink(DiagnosticRecord record) {
    DiagnosticLogger.writeToLog(record);
    unawaited(this.record(record));
  }

  /// Runs [write] after the writes before it, so none is lost.
  Future<void> _queue(Future<void> Function() write) {
    final next = _writes.then((_) => write()).catchError((Object _) {});
    _writes = next;
    return next;
  }
}

/// [events] as the player copies them: a heading, then one JSON line per
/// event, newest first.
String turnEventsText(List<Map<String, Object?>> events) => [
      'AzeRPG turn events',
      for (final event in events) jsonEncode(event),
    ].join('\n');
