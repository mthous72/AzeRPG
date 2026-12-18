import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/services/card_import/card_link_importer.dart';
import 'package:azerpg_client/services/card_import/local_card_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/png_fixtures.dart';

/// Importing a character card from a pasted link (#973). No test touches
/// the network: every response comes from a [MockClient].
void main() {
  Uint8List cardPng(String name) =>
      (PngBuilder()
            ..image()
            ..tEXt('chara', charaPayload(charaCardV2(name: name))))
          .build();

  /// The requests made, and an importer whose client answers with
  /// [respond].
  ({List<http.Request> requests, CardLinkImporter importer}) importerFor(
    FutureOr<http.Response> Function(http.Request request) respond, {
    Duration timeout = const Duration(seconds: 30),
    int maxBytes = 20 * 1024 * 1024,
  }) {
    final requests = <http.Request>[];
    final client = MockClient((request) async {
      requests.add(request);
      return respond(request);
    });
    return (
      requests: requests,
      importer: CardLinkImporter(
        client: client,
        timeout: timeout,
        maxBytes: maxBytes,
      ),
    );
  }

  Matcher problem(CardLinkProblem expected) => throwsA(
    isA<CardLinkException>().having((e) => e.problem, 'problem', expected),
  );

  Map<String, dynamic> parsed(CardLinkDownload download) {
    final parser = LocalCardParser();
    final file = download.file;
    return file.extension == 'png'
        ? parser.parsePng(file.bytes!, sourceName: file.name)
        : parser.parseJson(utf8.decode(file.bytes!), sourceName: file.name);
  }

  group('recognise', () {
    CardSite site(String link) => recognizeCardLink(link).site;

    test('each supported site, with or without www', () {
      expect(site('https://chub.ai/characters/ann/mara'), CardSite.chub);
      expect(site('https://www.chub.ai/characters/ann/mara'), CardSite.chub);
      expect(site('https://characterhub.org/ann/mara'), CardSite.chub);
      expect(
        site('https://realm.risuai.net/character/7adb0ed8-d818-55c8'),
        CardSite.risuRealm,
      );
      expect(
        site(
          'https://pygmalion.chat/character/'
          '0f1e2d3c-4b5a-6978-8091-a2b3c4d5e6f7',
        ),
        CardSite.pygmalion,
      );
      expect(
        site('https://aicharactercards.com/charactercards/fantasy/ann/mara/'),
        CardSite.aiCharacterCards,
      );
      expect(site('https://files.catbox.moe/abc.png'), CardSite.direct);
    });

    test('surrounding spaces are ignored', () {
      expect(site('  https://chub.ai/characters/ann/mara \n'), CardSite.chub);
    });

    test('look-alike hosts are direct links, not the site', () {
      expect(site('https://chub.ai.example.com/ann/mara'), CardSite.direct);
      expect(site('https://notchub.ai/characters/ann/mara'), CardSite.direct);
    });

    test('text that is not a link', () {
      for (final text in ['', '   ', 'mara', 'chub.ai/characters/ann/mara']) {
        expect(
          () => recognizeCardLink(text),
          problem(CardLinkProblem.notALink),
          reason: text,
        );
      }
    });

    test('only https links', () {
      expect(
        () => recognizeCardLink('http://chub.ai/characters/ann/mara'),
        problem(CardLinkProblem.notHttps),
      );
      expect(
        () => recognizeCardLink('file:///C:/cards/mara.png'),
        problem(CardLinkProblem.notALink),
      );
    });

    test('a link longer than the source field holds', () {
      final link = 'https://files.catbox.moe/${'a' * maxCardLinkLength}.png';
      expect(() => recognizeCardLink(link), problem(CardLinkProblem.tooLong));
    });

    test('sites that cannot be imported from a link', () {
      for (final link in [
        'https://janitorai.com/characters/0f1e2d3c-4b5a-6978-8091-a2b3c4d5e6f7',
        'https://jannyai.com/characters/abc',
        'https://perchance.org/ai-character-chat?data=Ann~0123.gz',
        'https://chub.ai/lorebooks/ann/world',
      ]) {
        expect(
          () => recognizeCardLink(link),
          problem(CardLinkProblem.unsupported),
          reason: link,
        );
      }
    });

    test('a site page that is not a card', () {
      for (final link in [
        'https://chub.ai/',
        'https://chub.ai/characters/ann',
        'https://realm.risuai.net/',
        'https://realm.risuai.net/character/not-hex!',
        'https://pygmalion.chat/explore',
        'https://aicharactercards.com/',
      ]) {
        expect(
          () => recognizeCardLink(link),
          problem(CardLinkProblem.notACard),
          reason: link,
        );
      }
    });
  });

  group('Chub', () {
    final definition = {
      'name': 'Mara',
      'personality': 'A ferrywoman on the black river.',
      'tavern_personality': 'Wry, patient.',
      'scenario': 'The last crossing.',
      'first_message': 'Coin first.',
      'example_dialogs': '<START>',
      'description': 'Creator blurb.',
      'system_prompt': '',
      'post_history_instructions': '',
      'alternate_greetings': ['Back again?'],
      'embedded_lorebook': {
        'entries': [
          {
            'keys': ['river'],
            'content': 'The river is cold.',
          },
        ],
      },
      'extensions': <String, dynamic>{},
    };

    test('fetches the character and maps it to a V2 card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response(
          jsonEncode({
            'node': {
              'definition': definition,
              'topics': ['fantasy'],
            },
          }),
          200,
        ),
      );
      final download = await importer.fetch(
        'https://chub.ai/characters/ann/mara',
      );

      expect(
        requests.single.url.toString(),
        'https://api.chub.ai/api/characters/ann/mara?full=true',
      );
      expect(requests.single.headers['Accept'], 'application/json');
      expect(download.site, CardSite.chub);
      expect(download.file.name, 'mara.json');
      final data =
          jsonDecode(utf8.decode(download.file.bytes!))['data']
              as Map<String, dynamic>;
      expect(data['name'], 'Mara');
      expect(data['description'], 'A ferrywoman on the black river.');
      expect(data['personality'], 'Wry, patient.');
      expect(data['first_mes'], 'Coin first.');
      expect(data['creator_notes'], 'Creator blurb.');
      expect(data['alternate_greetings'], ['Back again?']);
      expect(data['tags'], ['fantasy']);
      expect(data['creator'], 'ann');
      expect(data['character_book'], definition['embedded_lorebook']);

      final card = parsed(download)['character'] as Map<String, dynamic>;
      expect(card['name'], 'Mara');
      expect(card['description'], contains('ferrywoman'));
    });

    test('a short link has the creator and name only', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response(
          jsonEncode({
            'node': {'definition': definition},
          }),
          200,
        ),
      );
      await importer.fetch('https://characterhub.org/ann/mara');
      expect(requests.single.url.path, '/api/characters/ann/mara');
    });

    test('no lorebook leaves character_book out', () {
      final card = chubCardFromDefinition({
        ...definition,
        'embedded_lorebook': null,
      }, creator: 'ann');
      expect((card['data'] as Map).containsKey('character_book'), isFalse);
    });

    test('a response with no definition is not a card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response(jsonEncode({'node': {}}), 200),
      );
      await expectLater(
        importer.fetch('https://chub.ai/characters/ann/mara'),
        problem(CardLinkProblem.notACard),
      );
    });

    test('a blocked request says the site refused', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response('<html>Blocked</html>', 403),
      );
      await expectLater(
        importer.fetch('https://chub.ai/characters/ann/mara'),
        problem(CardLinkProblem.refused),
      );
    });
  });

  group('RisuRealm', () {
    test('downloads the V3 PNG', () async {
      final png = cardPng('Mara');
      final (:requests, :importer) = importerFor(
        (_) => http.Response.bytes(png, 200),
      );
      final download = await importer.fetch(
        'https://realm.risuai.net/character/7adb0ed8-d818-55c8/',
      );
      expect(
        requests.single.url.toString(),
        'https://realm.risuai.net/api/v1/download/png-v3/7adb0ed8-d818-55c8'
        '?non_commercial=true',
      );
      expect(download.file.name, '7adb0ed8-d818-55c8.png');
      expect(download.file.bytes, png);
      expect((parsed(download)['character'] as Map)['name'], 'Mara');
    });

    test('a page that is not a PNG is not a card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response('<html></html>', 200),
      );
      await expectLater(
        importer.fetch('https://realm.risuai.net/character/7adb0ed8'),
        problem(CardLinkProblem.notACard),
      );
    });
  });

  group('Pygmalion', () {
    const id = '0f1e2d3c-4b5a-6978-8091-a2b3c4d5e6f7';

    test('exports the character as a JSON card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response(
          jsonEncode({'character': charaCardV2(name: 'Mara')}),
          200,
        ),
      );
      final download = await importer.fetch(
        'https://pygmalion.chat/character/$id',
      );
      expect(
        requests.single.url.toString(),
        'https://server.pygmalion.chat/api/export/character/$id/v2',
      );
      expect(download.file.name, '$id.json');
      expect((parsed(download)['character'] as Map)['name'], 'Mara');
    });

    test('a response with no character is not a card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response(jsonEncode({'error': 'x'}), 200),
      );
      await expectLater(
        importer.fetch('https://pygmalion.chat/character/$id'),
        problem(CardLinkProblem.notACard),
      );
    });
  });

  group('AICharacterCards', () {
    test('downloads the PNG for the last two path parts', () async {
      final png = cardPng('Mara');
      final (:requests, :importer) = importerFor(
        (_) => http.Response.bytes(png, 200),
      );
      final download = await importer.fetch(
        'https://aicharactercards.com/charactercards/fantasy/ann/mara/',
      );
      expect(
        requests.single.url.toString(),
        'https://aicharactercards.com/wp-json/pngapi/v1/image/ann/mara',
      );
      expect(download.file.name, 'mara.png');
      expect((parsed(download)['character'] as Map)['name'], 'Mara');
    });
  });

  group('direct link', () {
    test('a PNG card, by its signature', () async {
      final png = cardPng('Mara');
      final (:requests, :importer) = importerFor(
        (_) => http.Response.bytes(png, 200),
      );
      final download = await importer.fetch('https://files.catbox.moe/abc123');
      expect(requests.single.url.toString(), 'https://files.catbox.moe/abc123');
      expect(download.site, CardSite.direct);
      expect(download.file.name, 'abc123.png');
      expect((parsed(download)['character'] as Map)['name'], 'Mara');
    });

    test('a JSON card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response(jsonEncode(charaCardV2(name: 'Mara')), 200),
      );
      final download = await importer.fetch(
        'https://raw.githubusercontent.com/ann/cards/main/mara.json',
      );
      expect(download.file.name, 'mara.json');
      expect((parsed(download)['character'] as Map)['name'], 'Mara');
    });

    test('a web page is not a card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response('<!DOCTYPE html><p>Mara</p>', 200),
      );
      await expectLater(
        importer.fetch('https://example.com/mara'),
        problem(CardLinkProblem.notACard),
      );
    });

    test('a JSON list is not a card', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response('[1, 2]', 200),
      );
      await expectLater(
        importer.fetch('https://example.com/mara.json'),
        problem(CardLinkProblem.notACard),
      );
    });
  });

  group('problems', () {
    Future<void> expectStatus(int status, CardLinkProblem expected) async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response('secret body', status),
      );
      await expectLater(
        importer.fetch('https://files.catbox.moe/abc.png'),
        problem(expected),
        reason: '$status',
      );
    }

    test('statuses', () async {
      await expectStatus(404, CardLinkProblem.notFound);
      await expectStatus(410, CardLinkProblem.notFound);
      await expectStatus(401, CardLinkProblem.refused);
      await expectStatus(403, CardLinkProblem.refused);
      await expectStatus(429, CardLinkProblem.refused);
      await expectStatus(451, CardLinkProblem.refused);
      await expectStatus(500, CardLinkProblem.unreachable);
      await expectStatus(503, CardLinkProblem.unreachable);
      await expectStatus(302, CardLinkProblem.notACard);
    });

    test('a network error', () async {
      final (:requests, :importer) = importerFor(
        (_) => throw http.ClientException('Connection refused'),
      );
      await expectLater(
        importer.fetch('https://files.catbox.moe/abc.png'),
        problem(CardLinkProblem.unreachable),
      );
    });

    test('a timeout', () async {
      final (:requests, :importer) = importerFor(
        (_) => Completer<http.Response>().future,
        timeout: const Duration(milliseconds: 10),
      );
      await expectLater(
        importer.fetch('https://files.catbox.moe/abc.png'),
        problem(CardLinkProblem.unreachable),
      );
    });

    test('a download over the limit', () async {
      final (:requests, :importer) = importerFor(
        (_) => http.Response.bytes(Uint8List(2048), 200),
        maxBytes: 1024,
      );
      await expectLater(
        importer.fetch('https://files.catbox.moe/abc.png'),
        problem(CardLinkProblem.tooLarge),
      );
    });

    test('no message includes the response or the error', () {
      for (final p in CardLinkProblem.values) {
        expect(p.message, isNot(contains('secret')));
        expect(p.message, isNot(contains('Connection')));
        expect(p.message.trim(), isNotEmpty);
      }
    });
  });
}
