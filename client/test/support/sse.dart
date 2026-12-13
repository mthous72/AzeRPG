/// Server-sent event bodies for OpenRouter.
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

/// OpenRouter's usage-only final chunk: what the request used and cost.
String openRouterUsage(
        {int promptTokens = 0, int completionTokens = 0, double? cost}) =>
    'data: ${jsonEncode({
          'choices': [],
          'usage': {
            'prompt_tokens': promptTokens,
            'completion_tokens': completionTokens,
            'total_tokens': promptTokens + completionTokens,
            if (cost != null) 'cost': cost,
          },
        })}';

/// OpenRouter's end-of-stream marker.
const openRouterDone = 'data: [DONE]';

/// A story reply with [narration] and no proposals, as the output contract
/// asks for it. A plain-prose reply would get a follow-up request for its
/// state updates (#694).
String storyReply(String narration) =>
    jsonEncode({'narration': narration, 'proposals': []});

/// One Anthropic Messages API stream event (#508): its `event:` line and
/// its JSON data, which names the type too.
String anthropicEvent(String type, [Map<String, Object?> data = const {}]) =>
    'event: $type\ndata: ${jsonEncode({'type': type, ...data})}';

/// An Anthropic stream that writes [texts] and stops for [stopReason], with
/// [inputTokens] read and [outputTokens] written.
List<String> anthropicStream(
  List<String> texts, {
  String stopReason = 'end_turn',
  int inputTokens = 50,
  int outputTokens = 7,
}) =>
    [
      anthropicEvent('message_start', {
        'message': {
          'id': 'msg_1',
          'type': 'message',
          'role': 'assistant',
          'content': [],
          'usage': {'input_tokens': inputTokens, 'output_tokens': 1},
        },
      }),
      anthropicEvent('content_block_start', {
        'index': 0,
        'content_block': {'type': 'text', 'text': ''},
      }),
      anthropicEvent('ping'),
      for (final text in texts)
        anthropicEvent('content_block_delta', {
          'index': 0,
          'delta': {'type': 'text_delta', 'text': text},
        }),
      anthropicEvent('content_block_stop', {'index': 0}),
      anthropicEvent('message_delta', {
        'delta': {'stop_reason': stopReason},
        'usage': {'output_tokens': outputTokens},
      }),
      anthropicEvent('message_stop'),
    ];
