// The fact contract as it was before #1007, for comparing with the app's.
// The app's `campaignFactsContract` is a const, so a playtest takes the
// added wording out of each request on its way out: nothing the app sends
// changes.
import 'dart:convert';

import 'package:azerpg_client/engine/engine.dart' show smallDetailsContract;
import 'package:http/http.dart' as http;

/// Sends each request on to [_inner] with [smallDetailsContract] taken out of
/// the fact contract, where the request has it.
class OldContractClient extends http.BaseClient {
  OldContractClient(this._inner);

  final http.Client _inner;

  /// The requests the wording was taken out of.
  var rewritten = 0;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    // The body is JSON, so look for the sentence as JSON writes it.
    final encoded = jsonEncode(smallDetailsContract);
    final sentence = encoded.substring(1, encoded.length - 1);
    if (request is! http.Request || !request.body.contains(sentence)) {
      return _inner.send(request);
    }
    rewritten++;
    final copy = http.Request(request.method, request.url)
      ..headers.addAll(request.headers)
      ..body = request.body.replaceFirst(sentence, '');
    return _inner.send(copy);
  }

  @override
  void close() => _inner.close();
}
