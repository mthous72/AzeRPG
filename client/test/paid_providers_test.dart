// The built-in paid providers' registry (#508).
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/custom_providers.dart';
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:azerpg_client/services/paid_providers.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('IDs are valid, unique, reserved and never custom', () {
    final ids = [for (final provider in paidProviders) provider.id];
    expect(ids, ['anthropic', 'openai', 'xai']);
    expect(ids.toSet(), paidProviderIds);
    for (final id in ids) {
      expect(InferenceProvider.idPattern.hasMatch(id), isTrue, reason: id);
      expect(CustomProvider.isCustomId(id), isFalse, reason: id);
      expect(paidProvider(id)!.id, id);
    }
    expect(paidProvider('openrouter'), isNull);
  });

  test('no bundled catalog provider takes a paid ID', () {
    final catalog = jsonDecode(
            File('assets/providers/free-providers.json').readAsStringSync())
        as Map<String, dynamic>;
    final catalogIds = {
      for (final provider in catalog['providers'] as List)
        (provider as Map<String, dynamic>)['id'] as String,
    };
    expect(catalogIds, isNotEmpty);
    expect(catalogIds.intersection(paidProviderIds), isEmpty);
  });

  test('each is a paid account whose default is its first suggestion', () {
    for (final provider in paidProviders) {
      expect(provider.provider.paidAccount, isTrue, reason: provider.id);
      expect(provider.provider.reportsRefusals, isTrue, reason: provider.id);
      expect(provider.defaultModel, provider.suggested.first.id);
      expect(provider.keysUrl, startsWith('https://'));
      expect(provider.website, startsWith('https://'));
      expect(provider.provider.baseUrl, startsWith('https://'));
    }
    expect(anthropicPaid.defaultModel, 'claude-haiku-5-5');
    expect(openAiPaid.defaultModel, 'gpt-5.4-mini');
    expect(xaiPaid.defaultModel, 'grok-4.3');
  });

  test('live lists keep chat models only', () {
    for (final (provider, id, kept) in [
      (anthropicPaid, 'claude-haiku-5-5', true),
      (anthropicPaid, 'not-claude', false),
      (openAiPaid, 'gpt-5.6-terra', true),
      (openAiPaid, 'o4-mini', true),
      (openAiPaid, 'chatgpt-4o-latest', true),
      (openAiPaid, 'gpt-4o-audio-preview', false),
      (openAiPaid, 'gpt-realtime', false),
      (openAiPaid, 'gpt-4o-mini-tts', false),
      (openAiPaid, 'gpt-4o-transcribe', false),
      (openAiPaid, 'gpt-image-1', false),
      (openAiPaid, 'text-embedding-3-small', false),
      (openAiPaid, 'gpt-4o-search-preview', false),
      (openAiPaid, 'omni-moderation-latest', false),
      (openAiPaid, 'gpt-5-codex', false),
      (openAiPaid, 'dall-e-3', false),
      (xaiPaid, 'grok-4.7', true),
      (xaiPaid, 'grok-imagine-image', false),
      (xaiPaid, 'grok-2-image', false),
      (xaiPaid, 'grok-video-1', false),
    ]) {
      expect(provider.offers(id), kept, reason: '${provider.id} $id');
    }
  });
}
