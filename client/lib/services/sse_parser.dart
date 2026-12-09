import 'dart:async';
import 'dart:convert';

/// One server-sent event: its type (`message` when none was given) and data.
class SseEvent {
  const SseEvent({required this.event, required this.data});

  final String event;
  final String data;

  @override
  String toString() => 'SseEvent($event, $data)';
}

/// Parses a server-sent event stream, following the field rules of the HTML
/// event-stream format:
///
/// - A blank line ends an event; an event with no `data` is dropped.
/// - `field:value` and `field: value` are the same (one leading space is
///   removed from the value).
/// - Several `data` lines join with a newline.
/// - Lines starting with `:` are comments.
/// - CRLF, LF and CR line endings are all accepted.
///
/// Unlike a browser, an event still pending when the stream ends is
/// delivered, so a server that omits the final blank line is not cut short.
class SseParser extends StreamTransformerBase<List<int>, SseEvent> {
  const SseParser();

  @override
  Stream<SseEvent> bind(Stream<List<int>> stream) async* {
    String? event;
    final data = <String>[];

    SseEvent? dispatch() {
      final type = event;
      event = null;
      if (data.isEmpty) return null;
      final result = SseEvent(
          event: type == null || type.isEmpty ? 'message' : type,
          data: data.join('\n'));
      data.clear();
      return result;
    }

    await for (final line
        in stream.transform(utf8.decoder).transform(const LineSplitter())) {
      if (line.isEmpty) {
        final ready = dispatch();
        if (ready != null) yield ready;
        continue;
      }
      if (line.startsWith(':')) continue;
      final colon = line.indexOf(':');
      final field = colon == -1 ? line : line.substring(0, colon);
      var value = colon == -1 ? '' : line.substring(colon + 1);
      if (value.startsWith(' ')) value = value.substring(1);
      switch (field) {
        case 'event':
          event = value;
        case 'data':
          data.add(value);
      }
    }
    final pending = dispatch();
    if (pending != null) yield pending;
  }
}
