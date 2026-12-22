// The fact contract wording #1007 tests. The app's `campaignFactsContract`
// is a const, so a playtest tries other wording by rewriting the request on
// its way out: nothing the app sends changes.
import 'dart:convert';

import 'package:http/http.dart' as http;

/// The contract's sentence the added wording goes in front of.
const _anchor = 'Pin a fact only when';

/// The wording under test.
const smallDetailsWording =
    'A small named detail lasts too, because someone may ask for it much later: '
    'a name, a number, an amount or price, a password, what an object is and '
    'where it was put or hidden, what something is paid with. '
    'When this turn\'s narration or the player\'s action establishes one, '
    'record it, unpinned, even if the story does not yet depend on it. '
    'Do not record passing scenery or what only matters to this turn. ';

/// Sends each request on to [_inner] with [smallDetailsWording] added to the
/// fact contract, where the request has one.
class FactWordingClient extends http.BaseClient {
  FactWordingClient(this._inner);

  final http.Client _inner;

  /// The requests the wording was added to.
  var rewritten = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request is! http.Request || !request.body.contains(_anchor)) {
      return _inner.send(request);
    }
    Object? add(Object? node) => switch (node) {
      final String text => text.replaceFirst(
        _anchor,
        '$smallDetailsWording$_anchor',
      ),
      final List<Object?> list => [for (final item in list) add(item)],
      final Map<String, Object?> map => {
        for (final MapEntry(:key, :value) in map.entries) key: add(value),
      },
      _ => node,
    };
    rewritten++;
    final copy = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..body = jsonEncode(add(jsonDecode(request.body)));
    return _inner.send(copy);
  }

  @override
  void close() => _inner.close();
}
