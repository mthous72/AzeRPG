// An outline request asks for light reasoning and a reply shape.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/reasoning_forms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/sse.dart';

void main() {
  late List<Map<String, dynamic>> requests;

  setUp(() => requests = []);

  /// A client whose provider answers with each of [statuses] in turn.
  OpenRouterClient client(List<int> statuses) => OpenRouterClient(
    keyStore: FakeKeyStore(key: 'sk-test'),
    httpClient: MockClient.streaming((request, body) async {
      requests.add(
        jsonDecode(await utf8.decoder.bind(body).join())
            as Map<String, dynamic>,
      );
      final status = statuses[requests.length - 1];
      return status == 200
          ? sseResponse([openRouterDelta('{}'), openRouterDone])
          : sseResponse(const ['{"error":{}}'], status: status);
    }),
  );

  Future<String> ask(OpenRouterClient client) => client
      .streamStructured(
        messages: [
          {'role': 'user', 'content': 'Plan.'},
        ],
        schema: const {'type': 'object'},
        lightReasoning: true,
      )
      .join();

  test('the schema and reasoning off are sent', () async {
    expect(await ask(client([200])), '{}');

    final sent = requests.single;
    expect(sent['reasoning'], {'enabled': false});
    expect(sent['response_format']['json_schema']['schema'], {
      'type': 'object',
    });
    expect(sent.containsKey('provider'), isFalse);
  });

  for (final status in [400, 404, 422]) {
    test(
      'a $status is asked again without the schema, and remembered',
      () async {
        final asking = client([status, 200, 200]);

        expect(await ask(asking), '{}');
        await ask(asking);

        expect(requests, hasLength(3));
        for (final sent in requests.skip(1)) {
          expect(sent.containsKey('response_format'), isFalse);
          expect(sent.containsKey('provider'), isFalse);
          expect(sent['reasoning'], {'enabled': false});
        }
      },
    );
  }

  test('another failure is not asked again', () async {
    await expectLater(ask(client([500])), throwsException);

    expect(requests, hasLength(1));
  });

  test('only a Claude model keeps its reasoning for an outline', () {
    for (final claude in [
      'anthropic/claude-haiku-5.5',
      '~anthropic/claude-sonnet-latest',
      'claude-opus-5-6',
    ]) {
      expect(outlineKeepsReasoning(claude), isTrue, reason: claude);
    }
    for (final other in ['qwen/qwen4-35b-a3b', 'deepseek/deepseek-v4']) {
      expect(outlineKeepsReasoning(other), isFalse, reason: other);
    }
  });

  test('the schema asks for the counts of the request', () {
    final schema = outlineReplySchema(
      const OutlineRequest.raw({
        'act_count': 1,
        'scenes_per_act': 2,
        'beats_per_scene': 4,
      }),
    );

    final act = (schema['properties'] as Map)['acts'] as Map;
    final scenes =
        ((act['items'] as Map)['properties'] as Map)['scenes'] as Map;
    final beats =
        ((scenes['items'] as Map)['properties'] as Map)['beats'] as Map;
    expect((act['minItems'], act['maxItems']), (1, 1));
    expect((scenes['minItems'], scenes['maxItems']), (2, 2));
    expect((beats['minItems'], beats['maxItems']), (4, 4));
  });

  test('a relationship outline asks for each beat\'s direction', () {
    const request = OutlineRequest.raw({
      'act_count': 1,
      'scenes_per_act': 1,
      'beats_per_scene': 1,
    });
    const field = '"relationship_direction"';
    expect(jsonEncode(outlineReplySchema(request)), isNot(contains(field)));
    expect(
      jsonEncode(outlineReplySchema(request, directed: true)),
      contains(field),
    );
  });
}
