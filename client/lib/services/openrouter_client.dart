import 'dart:convert';
import 'dart:typed_data';

import 'campaign_prompt_settings.dart'
    show defaultMaxOutputTokens, defaultModel, defaultTemperature;
import 'inference_client.dart';
import 'json_http.dart';
import 'secure_key_store.dart';

export 'inference_client.dart';

/// The older name of [InferenceException], from when OpenRouter was the only
/// provider. Kept so the rename can land in steps (#442).
typedef OpenRouterException = InferenceException;

/// The older name of [InferenceUsage] (#442).
typedef OpenRouterUsage = InferenceUsage;

/// The OpenRouter API the app talks to. Set at build time with
/// `--dart-define=AZERPG_OPENROUTER_BASE_URL=<url>` only for a smoke run
/// against a fake (see docs/operations/release-recovery-smoke.md): the
/// player's key goes there.
const configuredOpenRouterBaseUrl = String.fromEnvironment(
  'AZERPG_OPENROUTER_BASE_URL',
  defaultValue: InferenceProvider.openRouterBaseUrl,
);

/// The [InferenceClient] for [InferenceProvider.openRouter], with the
/// OpenRouter key from the [SecureKeyStore]. [baseUrl] moves it to a fake
/// for tests and smoke runs; it keeps OpenRouter's key check, usage request,
/// cost and headers.
class OpenRouterClient extends InferenceClient {
  OpenRouterClient({
    required SecureKeyStore keyStore,
    super.httpClient,
    String baseUrl = InferenceProvider.openRouterBaseUrl,
    super.model = defaultModel,
    super.temperature = defaultTemperature,
    super.maxOutputTokens = defaultMaxOutputTokens,
    super.timeout,
    super.refusesSexualContent,
  }) : super(
         provider: baseUrl == InferenceProvider.openRouterBaseUrl
             ? InferenceProvider.openRouter
             : InferenceProvider.openRouter.withBaseUrl(baseUrl),
         readKey: keyStore.readOpenRouterKey,
       );

  /// Whether a key is saved.
  Future<bool> hasKey() async {
    try {
      await readKey();
      return true;
    } on InferenceException catch (error) {
      if (error.code == InferenceException.keyMissing) return false;
      rethrow;
    }
  }

  /// How long to wait for a picture. The slowest of 24 measured took 55
  /// seconds (#1395).
  static const imageTimeout = Duration(minutes: 3);

  /// The largest picture read from a reply.
  static const _maxImageBytes = 20 * 1024 * 1024;

  /// What one picture by [model] costs in US dollars, from OpenRouter's
  /// public price list, or null when it does not give a price per picture.
  /// [variant] is the price to read where the model has several. Of several
  /// hosts, the dearest counts: OpenRouter chooses the host. A charge for a
  /// picture sent along is always included. No key is sent.
  Future<double?> imagePrice(String model, {String? variant}) => requestJson(
    () => httpClient.get(Uri.parse('$baseUrl/images/models/$model/endpoints')),
    timeout: timeout,
    onFailure: errorForFailure,
    anyError: true,
    read: (json) {
      double? dearest;
      for (final endpoint in jsonObjectList(jsonObject(json)['endpoints'])) {
        double? price;
        var sent = 0.0;
        for (final item in jsonObjectList(endpoint['pricing'])) {
          final cost = item['cost_usd'];
          if (item['billable'] == 'input_image' && cost is num) {
            sent = cost.toDouble();
          }
          if (item['billable'] == 'output_image' &&
              item['unit'] == 'image' &&
              (item['variant'] == null || item['variant'] == variant) &&
              cost is num) {
            price = cost.toDouble();
          }
        }
        // A host with no such price could cost anything.
        if (price == null) return null;
        price += sent;
        if (dearest == null || price > dearest) dearest = price;
      }
      return dearest;
    },
  );

  /// One picture made by [model] from [prompt], with the stored key.
  /// [reference], a JPEG, is sent for it to go by. The request is sent once:
  /// a failed one is never repeated, as it may have been charged.
  Future<CreatedImage> createImage({
    required String model,
    required String prompt,
    required String aspectRatio,
    Uint8List? reference,
    String? quality,
  }) async {
    final key = await readKey();
    return requestJson(
      () => httpClient.post(
        Uri.parse('$baseUrl/images'),
        headers: requestHeaders(key),
        body: jsonEncode({
          'model': model,
          'prompt': prompt,
          'n': 1,
          'aspect_ratio': aspectRatio,
          'resolution': '1K',
          'output_format': 'jpeg',
          'response_format': 'b64_json',
          'quality': ?quality,
          if (reference != null)
            'input_references': [
              {
                'type': 'image_url',
                'image_url': {
                  'url': 'data:image/jpeg;base64,${base64Encode(reference)}',
                },
              },
            ],
        }),
      ),
      timeout: imageTimeout,
      onFailure: _imageError,
      anyError: true,
      read: (json) {
        final reply = jsonObject(json);
        final images = jsonObjectList(reply['data']);
        final encoded = images.isEmpty ? null : images.first['b64_json'];
        if (encoded is! String ||
            encoded.isEmpty ||
            encoded.length > _maxImageBytes * 4 / 3 + 4) {
          throw const FormatException('Expected a picture');
        }
        return CreatedImage(
          base64Decode(encoded),
          cost: InferenceUsage.fromJson(reply['usage'])?.cost,
        );
      },
    );
  }

  /// The words of a reply that turns a prompt or picture down for what it
  /// shows. The body is only classified, never shown or logged.
  static final _refusal = RegExp(
    'moderat|flagged|content.{0,3}(?:polic|filter|violat)|safety|'
    'prohibited|sensitive|nsfw',
    caseSensitive: false,
  );

  InferenceException _imageError(FailedRequest failed) {
    final status = failed.statusCode;
    if (failed.reason == RequestFailure.status &&
        const {400, 403, 422, 451}.contains(status) &&
        _refusal.hasMatch(failed.response!.body)) {
      return InferenceException(
        'The image service turned this down for what it asks for or shows. '
        'Change the prompt, or choose the other model.',
        code: imageRefused,
        httpStatus: status,
      );
    }
    return switch (failed.reason) {
      // Sent, so it may have been made.
      RequestFailure.timeout => const InferenceException(
        'The picture took too long. You may still have been charged for it.',
        code: 'provider_timeout',
      ),
      RequestFailure.malformed => const InferenceException(
        'No picture came back. You may still have been charged for it.',
        code: 'provider_malformed',
      ),
      _ => errorForFailure(failed),
    };
  }

  /// The [InferenceException.code] of a picture the service would not make.
  static const imageRefused = 'image_refused';

  /// The error for an HTTP error status from OpenRouter.
  static OpenRouterException statusError(int status) =>
      InferenceException.forStatus(status, InferenceProvider.openRouter.name);
}

/// A picture a model made, as the file it sent, and what it cost in US
/// dollars when OpenRouter says.
class CreatedImage {
  const CreatedImage(this.bytes, {this.cost});

  final Uint8List bytes;
  final double? cost;
}
