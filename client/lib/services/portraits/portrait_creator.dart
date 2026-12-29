import 'dart:typed_data';

import '../openrouter_client.dart';

/// An image model that can create a portrait (#1395).
class PortraitModel {
  const PortraitModel({
    required this.id,
    required this.name,
    required this.maker,
    this.quality,
    this.priceVariant,
  });

  /// OpenRouter's ID.
  final String id;
  final String name;

  /// The company that gets the prompt and the picture from OpenRouter.
  final String maker;
  final String? quality;

  /// Which of its prices is for the pictures asked for.
  final String? priceVariant;
}

/// The models offered, the default first. They were the best two of three
/// low-cost ones compared in #982.
const portraitModels = [
  PortraitModel(id: 'meta/muse-image-2', name: 'Muse Image 2', maker: 'Meta'),
  PortraitModel(
    id: 'black-forest-labs/flux-3-1-image',
    name: 'FLUX 3.1',
    maker: 'Black Forest Labs',
    quality: 'low',
    priceVariant: 'low_1k',
  ),
];

/// Creates portraits through OpenRouter with the player's own key (#1395,
/// ADR-030). Each call to [create] is one paid request.
class PortraitCreator {
  const PortraitCreator(this._client);

  final OpenRouterClient _client;

  /// Whether an OpenRouter key is saved.
  Future<bool> hasKey() => _client.hasKey();

  /// What one picture by [model] costs in US dollars, or null when
  /// OpenRouter does not say.
  Future<double?> price(PortraitModel model) =>
      _client.imagePrice(model.id, variant: model.priceVariant);

  /// One picture made from [prompt], and from [reference], a kept portrait,
  /// when given. The caller checks the prompt first.
  Future<CreatedImage> create(
    PortraitModel model,
    String prompt, {
    Uint8List? reference,
  }) => _client.createImage(
    model: model.id,
    prompt: prompt,
    // The shape a portrait is kept in.
    aspectRatio: '2:3',
    reference: reference,
    quality: model.quality,
  );
}
