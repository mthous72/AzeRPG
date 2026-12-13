// Light reasoning in each provider's own form (#508).
import 'package:azerpg_client/services/inference_provider.dart';
import 'package:azerpg_client/services/reasoning_forms.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OpenAI: the lowest effort each model accepts', () {
    for (final (model, effort) in [
      ('gpt-5.1', 'none'),
      ('gpt-5.4-mini', 'none'),
      ('gpt-5.6-terra', 'none'),
      ('gpt-5', 'minimal'),
      ('gpt-5-mini', 'minimal'),
      ('gpt-5-nano', 'minimal'),
      ('gpt-5-mini-2025-08-07', 'minimal'),
      ('gpt-5-pro', null),
      ('gpt-5-pro-2025-10-06', null),
      ('o1', 'low'),
      ('o3-mini', 'low'),
      ('o4-mini', 'low'),
      ('gpt-4.1-mini', null),
      ('chatgpt-4o-latest', null),
      ('gpt-5-chat-latest', null),
    ]) {
      expect(openAiLightestEffort(model), effort, reason: model);
    }
  });

  test('xAI: the lowest effort each model accepts', () {
    for (final (model, effort) in [
      ('grok-4.3', 'none'),
      ('grok-4.3-latest', 'none'),
      ('grok-4.5', 'low'),
      ('grok-4.6-fast', 'low'),
      ('grok-4.7', 'low'),
      ('grok-3-mini', 'low'),
      ('grok-4.20-0309-non-reasoning', null),
      ('grok-4.7-non-reasoning', null),
      ('grok-4', null),
      ('grok-3', null),
    ]) {
      expect(xaiLightestEffort(model), effort, reason: model);
    }
  });

  test('Anthropic: thinking off, or the lowest effort', () {
    expect(anthropicLightThinking('claude-haiku-5-5'), {
      'thinking': {'type': 'disabled'}
    });
    expect(anthropicLightThinking('claude-opus-5-5'), {
      'output_config': {'effort': 'low'}
    });
    expect(anthropicLightThinking('claude-fable-1'), {
      'output_config': {'effort': 'low'}
    });
    expect(anthropicLightThinking('claude-sonnet-5-5-20261001'), {
      'thinking': {'type': 'between_tools'},
      'output_config': {'effort': 'low'},
    });
    expect(anthropicLightThinking('claude-sonnet-4-5'), {
      'thinking': {'type': 'disabled'}
    });
    expect(anthropicLightThinking('gpt-5'), isEmpty);
  });

  test('IDs are compared lower-case, without a provider/ prefix', () {
    expect(openAiLightestEffort('openai/GPT-5.4-Mini'), 'none');
    expect(xaiLightestEffort('x-ai/Grok-4.3'), 'none');
    expect(anthropicLightThinking('anthropic/Claude-Opus-5-5'), {
      'output_config': {'effort': 'low'}
    });
  });

  test('OpenRouter: thinking off for a Claude model that allows it (#694)', () {
    for (final model in [
      'anthropic/claude-haiku-5.5',
      'Anthropic/Claude-Haiku-5.5',
      'anthropic/claude-sonnet-4.5',
    ]) {
      expect(
          openRouterLightReasoning(model),
          {
            'reasoning': {'enabled': false}
          },
          reason: model);
    }
    for (final model in [
      // Thinking cannot be turned off: the lowest effort.
      'anthropic/claude-opus-5.5',
      'anthropic/claude-sonnet-5.5',
      'anthropic/claude-fable-1',
      // Not Claude, or not Anthropic's.
      'deepseek/deepseek-v4-flash-0731',
      'openai/gpt-5-mini',
      'claude-haiku-5-5',
    ]) {
      expect(
          openRouterLightReasoning(model),
          {
            'reasoning': {'effort': 'minimal'}
          },
          reason: model);
    }
  });

  test('each control gives its own fields', () {
    expect(
        lightReasoningFields(ReasoningControl.none, 'gpt-5.4-mini'), isEmpty);
    expect(lightReasoningFields(ReasoningControl.openRouter, 'anything'), {
      'reasoning': {'effort': 'minimal'}
    });
    expect(lightReasoningFields(ReasoningControl.openAiEffort, 'gpt-5.4-mini'),
        {'reasoning_effort': 'none'});
    expect(lightReasoningFields(ReasoningControl.openAiEffort, 'gpt-4.1'),
        isEmpty);
    expect(lightReasoningFields(ReasoningControl.xaiEffort, 'grok-4.7'),
        {'reasoning_effort': 'low'});
    expect(
        lightReasoningFields(
            ReasoningControl.anthropicThinking, 'claude-haiku-5-5'),
        {
          'thinking': {'type': 'disabled'}
        });
  });
}
