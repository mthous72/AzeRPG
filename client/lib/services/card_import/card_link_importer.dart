import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../characters/character_import_service.dart';
import '../picked_file.dart';

/// A public card site a pasted link can come from (#973).
enum CardSite {
  chub('Chub'),
  risuRealm('RisuRealm'),
  pygmalion('Pygmalion'),
  aiCharacterCards('AICharacterCards'),
  direct('Direct link');

  const CardSite(this.label);

  /// The site's name, as shown.
  final String label;
}

/// Why a link did not give a character card, in the words the player sees.
/// None of them includes the response or an exception's text.
enum CardLinkProblem {
  notALink('Paste a link that starts with https://.'),
  notHttps('Only https:// links can be imported.'),
  tooLong(
    'This link is too long. Download the card and import the file instead.',
  ),
  unsupported(
    'Cards from this site cannot be imported from a link. Download the card '
    'from the site and import the file instead.',
  ),
  notFound(
    'No card was found at this link. Check that the link is right and the '
    'card is public.',
  ),
  refused(
    'The site refused the download. Download the card from the site and '
    'import the file instead.',
  ),
  unreachable(
    'The site could not be reached. Check the connection and try again.',
  ),
  notACard(
    'This link does not lead to a character card. Use a link to the card '
    'itself, or download it and import the file.',
  ),
  tooLarge('This card is too large to import (limit 20 MB).');

  const CardLinkProblem(this.message);

  /// The one sentence the player is shown.
  final String message;
}

/// A link that could not be imported, and why.
class CardLinkException implements Exception {
  const CardLinkException(this.problem);

  final CardLinkProblem problem;

  String get message => problem.message;

  @override
  String toString() => 'CardLinkException(${problem.name})';
}

/// A recognised link: the [site], the [link] as pasted, and how to fetch
/// the card.
class CardLink {
  const CardLink._(this.site, this.link, this._fetch);

  final CardSite site;
  final Uri link;
  final Future<PickedFile> Function(_Downloader download) _fetch;
}

/// A card downloaded from a link: the [file] to import as a picked one,
/// the [link] it came from and its [site].
class CardLinkDownload {
  const CardLinkDownload({
    required this.file,
    required this.link,
    required this.site,
  });

  final PickedFile file;
  final Uri link;
  final CardSite site;
}

/// The longest link kept: `provenance.source_name` holds at most 300
/// characters.
const maxCardLinkLength = 300;

/// The site and download for a pasted [text], or a [CardLinkException]
/// thrown when it cannot be imported. Nothing is fetched here.
CardLink recognizeCardLink(String text) {
  final trimmed = text.trim();
  final uri = Uri.tryParse(trimmed);
  if (trimmed.isEmpty || uri == null || !uri.hasScheme || uri.host.isEmpty) {
    throw const CardLinkException(CardLinkProblem.notALink);
  }
  if (uri.scheme != 'https') {
    throw const CardLinkException(CardLinkProblem.notHttps);
  }
  if (trimmed.length > maxCardLinkLength) {
    throw const CardLinkException(CardLinkProblem.tooLong);
  }
  final host = uri.host.startsWith('www.') ? uri.host.substring(4) : uri.host;
  final path = [
    for (final segment in uri.pathSegments)
      if (segment.isNotEmpty) segment,
  ];
  return switch (host) {
    'chub.ai' || 'characterhub.org' => _chub(uri, path),
    'realm.risuai.net' => _risu(uri, path),
    'pygmalion.chat' => _pygmalion(uri),
    'aicharactercards.com' => _aiCharacterCards(uri, path),
    _ when _unsupportedHosts.any((h) => host == h || host.endsWith('.$h')) =>
      throw const CardLinkException(CardLinkProblem.unsupported),
    _ => CardLink._(CardSite.direct, uri, (download) => _direct(download, uri)),
  };
}

/// Sites whose cards cannot be fetched from a link: JanitorAI has no
/// export (JannyAI is a third-party archive of it), and Perchance needs a
/// converter of its own.
const _unsupportedHosts = ['janitorai.com', 'jannyai.com', 'perchance.org'];

/// `chub.ai/characters/{creator}/{name}` or `chub.ai/{creator}/{name}`.
/// Lorebook links are refused.
CardLink _chub(Uri uri, List<String> path) {
  final rest = path.isNotEmpty && path.first.toLowerCase() == 'characters'
      ? path.sublist(1)
      : path;
  if (path.isNotEmpty && path.first.toLowerCase() == 'lorebooks') {
    throw const CardLinkException(CardLinkProblem.unsupported);
  }
  if (rest.length != 2) throw const CardLinkException(CardLinkProblem.notACard);
  final [creator, name] = rest;
  return CardLink._(CardSite.chub, uri, (download) async {
    final body = await download(
      Uri.https('api.chub.ai', '/api/characters/$creator/$name', {
        'full': 'true',
      }),
      accept: 'application/json',
    );
    final node = _jsonObject(body)['node'];
    final definition = node is Map ? node['definition'] : null;
    if (definition is! Map) {
      throw const CardLinkException(CardLinkProblem.notACard);
    }
    final card = chubCardFromDefinition(
      Map<String, dynamic>.from(definition),
      creator: creator,
      topics: node is Map ? node['topics'] : null,
    );
    return _file('$name.json', utf8.encode(jsonEncode(card)));
  });
}

/// A Tavern Card V2 from a Chub character's `definition`, with the fields
/// Chub names its own way mapped onto the card's.
Map<String, dynamic> chubCardFromDefinition(
  Map<String, dynamic> definition, {
  required String creator,
  Object? topics,
}) => {
  'spec': 'chara_card_v2',
  'spec_version': '2.0',
  'data': {
    'name': definition['name'],
    // Chub keeps the card's description in `personality`, its own blurb
    // in `description`, and the card's personality in
    // `tavern_personality`.
    'description': definition['personality'],
    'personality': definition['tavern_personality'],
    'scenario': definition['scenario'],
    'first_mes': definition['first_message'],
    'mes_example': definition['example_dialogs'],
    'creator_notes': definition['description'],
    'system_prompt': definition['system_prompt'],
    'post_history_instructions': definition['post_history_instructions'],
    'alternate_greetings': definition['alternate_greetings'],
    'tags': topics,
    'creator': creator,
    'character_book': ?definition['embedded_lorebook'],
    'extensions': definition['extensions'] ?? const <String, dynamic>{},
  },
};

/// `realm.risuai.net/character/{id}`: a V3 card PNG.
CardLink _risu(Uri uri, List<String> path) {
  if (path.length != 2 ||
      path.first != 'character' ||
      !RegExp(r'^[a-fA-F0-9-]+$').hasMatch(path[1])) {
    throw const CardLinkException(CardLinkProblem.notACard);
  }
  final id = path[1];
  return CardLink._(CardSite.risuRealm, uri, (download) async {
    final body = await download(
      Uri.https('realm.risuai.net', '/api/v1/download/png-v3/$id', {
        'non_commercial': 'true',
      }),
    );
    return _png('$id.png', body);
  });
}

/// A Pygmalion link with the character's UUID in its path.
CardLink _pygmalion(Uri uri) {
  final match = RegExp(
    r'[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
  ).firstMatch(uri.path);
  if (match == null) throw const CardLinkException(CardLinkProblem.notACard);
  final id = match.group(0)!;
  return CardLink._(CardSite.pygmalion, uri, (download) async {
    final body = await download(
      Uri.https('server.pygmalion.chat', '/api/export/character/$id/v2'),
      accept: 'application/json',
    );
    final character = _jsonObject(body)['character'];
    if (character is! Map) {
      throw const CardLinkException(CardLinkProblem.notACard);
    }
    return _file('$id.json', utf8.encode(jsonEncode(character)));
  });
}

/// `aicharactercards.com/.../{author}/{card}`: a card PNG.
CardLink _aiCharacterCards(Uri uri, List<String> path) {
  if (path.length < 2) throw const CardLinkException(CardLinkProblem.notACard);
  final author = path[path.length - 2];
  final card = path.last;
  return CardLink._(CardSite.aiCharacterCards, uri, (download) async {
    final body = await download(
      Uri.https(
        'aicharactercards.com',
        '/wp-json/pngapi/v1/image/$author/$card',
      ),
    );
    return _png('$card.png', body);
  });
}

/// Any other `https` link: a PNG card, or a JSON object.
Future<PickedFile> _direct(_Downloader download, Uri uri) async {
  final body = await download(uri);
  final segments = uri.pathSegments.where((s) => s.isNotEmpty);
  final stem = segments.isEmpty
      ? 'card'
      : segments.last.replaceFirst(RegExp(r'\.[A-Za-z0-9]+$'), '');
  if (_isPng(body)) return _file('$stem.png', body);
  _jsonObject(body);
  return _file('$stem.json', body);
}

final _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];

bool _isPng(Uint8List bytes) {
  if (bytes.length < _pngSignature.length) return false;
  for (var i = 0; i < _pngSignature.length; i++) {
    if (bytes[i] != _pngSignature[i]) return false;
  }
  return true;
}

PickedFile _png(String name, Uint8List body) {
  if (!_isPng(body)) throw const CardLinkException(CardLinkProblem.notACard);
  return _file(name, body);
}

PickedFile _file(String name, List<int> bytes) {
  final data = bytes is Uint8List ? bytes : Uint8List.fromList(bytes);
  return PickedFile(name: name, size: data.length, bytes: data);
}

/// [body] read as a JSON object, or a [CardLinkException] when it is not one.
Map<String, dynamic> _jsonObject(Uint8List body) {
  try {
    final value = jsonDecode(utf8.decode(body));
    if (value is Map<String, dynamic>) return value;
  } on FormatException {
    // Not JSON: reported below.
  }
  throw const CardLinkException(CardLinkProblem.notACard);
}

typedef _Downloader = Future<Uint8List> Function(Uri url, {String? accept});

/// Downloads character cards from pasted links (#973).
///
/// The download is cut off at [maxBytes] and [timeout], and every failure
/// is a [CardLinkException] whose message is safe to show.
class CardLinkImporter {
  CardLinkImporter({
    http.Client? client,
    this.timeout = const Duration(seconds: 30),
    this.maxBytes = CharacterImportService.maxCardFileBytes,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;
  final int maxBytes;

  /// The card at the link in [text].
  Future<CardLinkDownload> fetch(String text) async {
    final link = recognizeCardLink(text);
    final file = await link._fetch(_download);
    return CardLinkDownload(file: file, link: link.link, site: link.site);
  }

  Future<Uint8List> _download(Uri url, {String? accept}) async {
    try {
      return await _get(url, accept: accept).timeout(timeout);
    } on CardLinkException {
      rethrow;
    } on TimeoutException {
      throw const CardLinkException(CardLinkProblem.unreachable);
    } on http.ClientException {
      throw const CardLinkException(CardLinkProblem.unreachable);
    }
  }

  Future<Uint8List> _get(Uri url, {String? accept}) async {
    final request = http.Request('GET', url);
    if (accept != null) request.headers['Accept'] = accept;
    final response = await _client.send(request);
    final status = response.statusCode;
    if (status != 200) {
      // The body is never read or shown.
      unawaited(response.stream.listen(null).cancel());
      throw CardLinkException(switch (status) {
        404 || 410 => CardLinkProblem.notFound,
        401 || 403 || 429 || 451 => CardLinkProblem.refused,
        >= 500 => CardLinkProblem.unreachable,
        _ => CardLinkProblem.notACard,
      });
    }
    final declared = response.contentLength;
    if (declared != null && declared > maxBytes) {
      unawaited(response.stream.listen(null).cancel());
      throw const CardLinkException(CardLinkProblem.tooLarge);
    }
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response.stream) {
      builder.add(chunk);
      if (builder.length > maxBytes) {
        throw const CardLinkException(CardLinkProblem.tooLarge);
      }
    }
    return builder.takeBytes();
  }
}
