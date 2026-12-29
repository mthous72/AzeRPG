// Creating a portrait with an image model (#1395): the prompt, the check on
// it, the request, its failures and the crop. No test calls a paid model.
import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:azerpg_client/services/portraits/portrait_creator.dart';
import 'package:azerpg_client/services/portraits/portrait_image.dart';
import 'package:azerpg_client/services/portraits/portrait_prompt.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/fakes.dart';
import 'support/portraits.dart';

Map<String, dynamic> _card(
  String description, {
  Object? age,
  String name = 'Mara Vale',
}) => {
  'name': name,
  'description': description,
  'extensions': {
    'story': {'age': ?age},
  },
};

const _ozren =
    'Ozren is a former siege captain who walked away.\n\n'
    'Appearance: Six foot six, with grey-green skin and one tusk capped in '
    'silver.\n\nAge: 46\nPronouns: he/him\nSpecies: Orc\nClass: Paladin 4\n'
    'Background: Soldier';

void main() {
  group('the prompt', () {
    test('uses the appearance and facts, not the story', () {
      final prompt = portraitPrompt(_card(_ozren));
      expect(prompt, contains('Six foot six, with grey-green skin'));
      expect(
        prompt,
        contains('Age: 46. Species: Orc. Class: Paladin. Pronouns: he/him.'),
      );
      expect(prompt, isNot(contains('siege captain')));
      expect(prompt, isNot(contains('Background')));
      expect(prompt, contains('head and shoulders'));
    });

    test('reads a Markdown appearance heading', () {
      final prompt = portraitPrompt(
        _card('## Appearance\nTall, red hair.\n\n## History\nBorn at sea.'),
      );
      expect(prompt, contains('Tall, red hair.'));
      expect(prompt, isNot(contains('Born at sea')));
    });

    test('uses the description when there is no appearance', () {
      final prompt = portraitPrompt(
        _card('{{char}} is a tall fisher who knows {{user}}.'),
      );
      expect(prompt, contains('Mara Vale is a tall fisher who knows someone.'));
    });

    test('takes the species from the sheet', () {
      final card = _card('A quiet scout.')
        ..['mechanical'] = {
          'sheet': {'species': 'half-elf'},
        };
      expect(portraitPrompt(card), contains('Species: half elf.'));
    });

    test('is still a prompt for an empty card', () {
      final prompt = portraitPrompt(const {});
      expect(prompt, contains('Character portrait'));
      expect(prompt, isNot(contains('\n\n\n')));
    });

    test('a very long card fits the limit', () {
      final prompt = portraitPrompt(_card('She has a red coat. ' * 900));
      expect(prompt.length, lessThan(maxPortraitPrompt));
      expect(prompt, contains('She has a red coat.\n\nStyle'));
      expect(
        portraitPrompt(_card('x' * 9000)).length,
        lessThan(maxPortraitPrompt),
      );
    });

    test('a cut never splits an emoji', () {
      // No space, and the emoji on the limit.
      final prompt = portraitPrompt(_card('x' * 1199 + '\u{1F525}' * 40));
      expect(utf8.decode(utf8.encode(prompt)), prompt);
    });

    test('the reference line comes and goes with the choice', () {
      final on = withReferenceLine('A sailor.', reference: true);
      expect(on, 'A sailor.\n\n$portraitReferenceLine');
      expect(withReferenceLine(on, reference: true), on);
      expect(withReferenceLine(on, reference: false), 'A sailor.');
    });
  });

  group('a sexual prompt', () {
    const nude = 'Portrait of her nude on a bed.';
    final adult = _card('A sailor.', age: 30);

    String? problem(String prompt, Map<String, dynamic> card, bool explicit) =>
        portraitPromptProblem(prompt, card, explicitModeAllowed: explicit);

    test('is refused for everyone in a build without Explicit mode', () {
      expect(problem(nude, adult, false), portraitSexualMessage);
      expect(problem('She is topless.', adult, false), portraitSexualMessage);
    });

    test('is refused in every build under 18 or with no known age', () {
      for (final card in [
        _card('A sailor.', age: 17),
        _card('A sailor.'),
        _card('Mara Vale is a 16-year-old sailor.'),
        _card('Mara Vale is a high school student.', age: 30),
      ]) {
        expect(problem(nude, card, true), portraitAgeMessage);
        expect(
          problem('She wears only a bikini.', card, true),
          portraitAgeMessage,
        );
      }
    });

    test('is refused when the prompt makes the character a child', () {
      for (final prompt in [
        '$nude She is a teenager.',
        '$nude A 15-year-old girl.',
        '$nude\nAge: 12',
      ]) {
        expect(problem(prompt, adult, true), portraitAgeMessage);
      }
    });

    test('is left to the image service for a known adult elsewhere', () {
      expect(problem(nude, adult, true), isNull);
    });

    test('an ordinary prompt passes for everyone', () {
      for (final explicit in [true, false]) {
        for (final card in [
          _card(_ozren),
          _card('A boy with a kite.', age: 9),
          _card('A sailor.'),
          _card('A smith with a naked blade by a bottomless pit.', age: 40),
        ]) {
          expect(problem(portraitPrompt(card), card, explicit), isNull);
        }
      }
    });
  });

  group('the request', () {
    late List<http.Request> sent;
    late Uint8List picture;

    setUp(() async {
      sent = [];
      picture = await picturePng();
    });

    PortraitCreator creator(
      http.Response Function(http.Request request) reply, {
      String? key = 'sk-or-v1-test',
    }) => PortraitCreator(
      OpenRouterClient(
        keyStore: FakeKeyStore(key: key),
        baseUrl: 'https://example.test/api/v1',
        httpClient: MockClient((request) async {
          sent.add(request);
          return reply(request);
        }),
      ),
    );

    http.Response made(http.Request _) => http.Response(
      jsonEncode({
        'data': [
          {'b64_json': base64Encode(picture), 'media_type': 'image/jpeg'},
        ],
        'usage': {'prompt_tokens': 5, 'completion_tokens': 9, 'cost': 0.01},
      }),
      200,
    );

    test('sends the prompt once with the key, and reads the picture', () async {
      final image = await creator(made)
          .create(portraitModels.first, 'A sailor.');
      expect(image.bytes, picture);
      expect(image.cost, 0.01);
      expect(sent.single.url.path, '/api/v1/images');
      expect(sent.single.headers['authorization'], 'Bearer sk-or-v1-test');
      final body = jsonDecode(sent.single.body) as Map;
      expect(body['model'], portraitModels.first.id);
      expect(body['prompt'], 'A sailor.');
      expect(body['n'], 1);
      expect(body.containsKey('input_references'), isFalse);
      expect(body.containsKey('quality'), isFalse);
    });

    test('sends the reference and the quality when there are any', () async {
      final reference = await portraitJpeg();
      await creator(made)
          .create(portraitModels.last, 'A sailor.', reference: reference);
      final body = jsonDecode(sent.single.body) as Map;
      expect(body['quality'], 'low');
      expect(((body['input_references'] as List).single as Map)['image_url'], {
        'url': 'data:image/jpeg;base64,${base64Encode(reference)}',
      });
    });

    test('nothing is sent without a key', () async {
      final none = creator(made, key: null);
      expect(await none.hasKey(), isFalse);
      await expectLater(
        none.create(portraitModels.first, 'A sailor.'),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            InferenceException.keyMissing,
          ),
        ),
      );
      expect(sent, isEmpty);
    });

    test('each failure is told apart, sent once, and hides the reply', () async {
      const upstream = 'SECRET upstream words';
      for (final (status, body, code) in [
        (400, 'flagged by moderation', OpenRouterClient.imageRefused),
        // Word for word from a live refusal (#1395).
        (
          400,
          'Black Forest Labs blocked this request: it was flagged for graphic '
              'violence.',
          OpenRouterClient.imageRefused,
        ),
        (403, 'Input was moderated', OpenRouterClient.imageRefused),
        (400, 'bad size', 'provider_rejected'),
        (401, 'no', 'provider_auth'),
        (402, 'no', 'provider_payment_required'),
        (500, 'no', 'provider_unavailable'),
        (200, '{"data":[]}', 'provider_malformed'),
        (200, '{"data":[{"b64_json":"%%%"}]}', 'provider_malformed'),
        (200, 'not json', 'provider_malformed'),
      ]) {
        sent.clear();
        await expectLater(
          creator(
            (_) => http.Response(
              body.startsWith('{') ? body : '$body $upstream',
              status,
            ),
          ).create(portraitModels.first, 'A sailor.'),
          throwsA(
            isA<InferenceException>()
                .having((e) => e.code, '$status $body', code)
                .having((e) => e.message, 'message', isNot(contains('SECRET'))),
          ),
        );
        expect(sent, hasLength(1), reason: '$status $body');
      }
    });

    test('no network is said as such', () async {
      await expectLater(
        creator((_) => throw http.ClientException('down'))
            .create(portraitModels.first, 'A sailor.'),
        throwsA(
          isA<InferenceException>().having(
            (e) => e.code,
            'code',
            'provider_network',
          ),
        ),
      );
    });

    Future<double?> price(PortraitModel model, Object endpoints) =>
        creator((_) => http.Response(jsonEncode({'endpoints': endpoints}), 200))
            .price(model);

    Map<String, Object> pricing(List<Map<String, Object>> items) => {
      'pricing': items,
    };
    Map<String, Object> output(double cost, [String? variant]) => {
      'billable': 'output_image',
      'unit': 'image',
      'cost_usd': cost,
      'variant': ?variant,
    };

    test('reads the price per picture without the key', () async {
      expect(
        await price(portraitModels.first, [
          pricing([output(0.01)]),
        ]),
        0.01,
      );
      expect(sent.single.headers.containsKey('authorization'), isFalse);
      expect(
        await price(portraitModels.last, [
          pricing([output(0.0225, 'high_1k'), output(0.01125, 'low_1k')]),
        ]),
        0.01125,
      );
    });

    test('takes the dearest host, and a charge for the reference', () async {
      expect(
        await price(portraitModels.first, [
          pricing([output(0.01)]),
          pricing([
            output(0.03),
            {'billable': 'input_image', 'unit': 'image', 'cost_usd': 0.01},
          ]),
        ]),
        closeTo(0.04, 1e-9),
      );
    });

    test('gives no price when one host is priced another way', () async {
      expect(
        await price(portraitModels.first, [
          pricing([output(0.01)]),
          pricing([
            {'billable': 'output_image', 'unit': 'token', 'cost_usd': 0.00003},
          ]),
        ]),
        isNull,
      );
      expect(await price(portraitModels.first, const <Object>[]), isNull);
    });
  });

  test('a crop keeps only that part, at full size', () async {
    // The top quarter is white, the rest blue.
    final file = await picturePng(width: 1024, height: 1536);
    Future<(int, int, int)> read(ui.Rect? crop) async {
      final jpeg = (await preparePortrait(file, crop: crop))!;
      expect(isStoredPortrait(jpeg), isTrue);
      final codec = await ui.instantiateImageCodec(jpeg);
      final image = (await codec.getNextFrame()).image;
      final data = (await image.toByteData())!;
      return (image.width, image.height, data.getUint8(0));
    }

    final whole = await read(null);
    expect((whole.$1, whole.$2), (512, 768));
    expect(whole.$3, greaterThan(240));
    final (width, height, red) = await read(
      const ui.Rect.fromLTRB(0.25, 0.2, 0.75, 0.7),
    );
    expect((width, height), (512, 768));
    expect(red, greaterThan(240));
    final lower = await preparePortrait(
      file,
      crop: const ui.Rect.fromLTRB(0, 0.5, 0.5, 1),
    );
    // One flat colour: none of the white band is left.
    expect(lower, isNull);
  });
}
