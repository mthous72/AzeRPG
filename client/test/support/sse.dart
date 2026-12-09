/// Server-sent event bodies for the backend turn stream and OpenRouter.
///
/// Tests of the parser itself keep their raw strings, since the exact bytes
/// are what they check.
library;

import 'dart:convert';

import 'package:http/http.dart' as http;

/// Joins [events] into one SSE body, each event ending in a blank line.
String sseBody(List<String> events) => events.map((e) => '$e\n\n').join();

/// A streamed HTTP response whose body is [events].
http.StreamedResponse sseResponse(
  List<String> events, {
  int status = 200,
  Map<String, String> headers = const {},
}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(sseBody(events))),
      status,
      headers: headers,
    );

/// One OpenRouter streaming chunk carrying [content].
String openRouterDelta(String content, {String? finishReason}) =>
    'data: ${jsonEncode({
          'choices': [
            {
              'delta': {'content': content},
              if (finishReason != null) 'finish_reason': finishReason,
            }
          ],
        })}';

/// OpenRouter's end-of-stream marker.
const openRouterDone = 'data: [DONE]';

/// One backend narration chunk.
String turnText(String text) => 'data: ${jsonEncode({'text': text})}';

/// The backend's final event for a turn.
String turnComplete([String turnId = 't']) =>
    'event: complete\ndata: ${jsonEncode({'turn_id': turnId})}';
