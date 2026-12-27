/// Light reasoning (#481) in each provider's own form (#508, ADR-015).
///
/// A model that reasons before it answers is asked to reason as little as
/// it can: its reasoning counts toward the output limit, and the player
/// never sees it. Each provider asks for that differently, and each model
/// accepts different values, so the values here are a small table by model
/// ID. A model that rejects the value gets the request again once without
/// it (`ChatClient`), so an unknown or newer model is still safe.
///
/// Checked 2026-12-12 against:
/// - OpenAI: https://developers.openai.com/api/docs/guides/reasoning
/// - xAI: https://docs.grok.com/docs/guides/reasoning
/// - Anthropic: https://platform.claude.com/docs/en/build-with-claude/thinking
library;

import 'inference_provider.dart';

/// The body fields that ask for light reasoning with [control] for
/// [model]; empty when nothing should be sent.
///
/// [offRefused] is for OpenRouter only: the model refused reasoning turned
/// off (#705), so it is asked for the lowest effort instead.
Map<String, Object> lightReasoningFields(
  ReasoningControl control,
  String model, {
  bool offRefused = false,
}) => switch (control) {
  ReasoningControl.none => const {},
  ReasoningControl.openRouter => openRouterLightReasoning(
    model,
    offRefused: offRefused,
  ),
  ReasoningControl.openAiEffort => switch (openAiLightestEffort(model)) {
    final effort? => {'reasoning_effort': effort},
    null => const {},
  },
  ReasoningControl.xaiEffort => switch (xaiLightestEffort(model)) {
    final effort? => {'reasoning_effort': effort},
    null => const {},
  },
  ReasoningControl.anthropicThinking => anthropicLightThinking(model),
  ReasoningControl.googleEffort => {
    'reasoning_effort': googleLightestEffort(model),
  },
};

/// OpenRouter's light-reasoning field for [model] (#705).
///
/// Reasoning is turned off for every model: `minimal` still left some
/// models reasoning for thousands of tokens, which use up the output limit
/// (DeepSeek V4 Pro 0813 returned nothing on 9 of 12 story replies), and
/// OpenRouter turns any `effort` into a thinking budget for a Claude model
/// (#694). A model that must reason answers 400 ("Reasoning is mandatory")
/// to that; the client then asks again with [offRefused], which is the
/// lowest effort, not "none", and remembers the model
/// (`ProviderRequests.sendWithLightReasoning`).
Map<String, Object> openRouterLightReasoning(
  String model, {
  bool offRefused = false,
}) => offRefused
    ? const {
        'reasoning': {'effort': 'minimal'},
      }
    : const {
        'reasoning': {'enabled': false},
      };

/// Whether an outline is asked for with [model]'s own reasoning: a Claude
/// model left to reason writes the whole outline within the output limit,
/// and with reasoning off it often writes fewer scenes or beats than asked.
/// Others (Qwen4 35B) can reason until the limit is used up.
bool outlineKeepsReasoning(String model) => _bare(model).contains('claude');

/// [model] lower-case and without any `provider/` prefix.
String _bare(String model) {
  final lower = model.trim().toLowerCase();
  final slash = lower.lastIndexOf('/');
  return slash < 0 ? lower : lower.substring(slash + 1);
}

final _gpt5Point = RegExp(r'^gpt-5\.(\d+)');
final _gpt5Base = RegExp(r'^gpt-5(-mini|-nano)?(-\d{4}-\d{2}-\d{2})?$');

/// The lowest `reasoning_effort` OpenAI's [model] accepts, or null for a
/// model that takes none: `none` for GPT-5.1 and later, `minimal` for the
/// first GPT-5 models, `low` for the o-series.
String? openAiLightestEffort(String model) {
  final id = _bare(model);
  if (id.startsWith('gpt-5-pro')) return null;
  if (_gpt5Point.firstMatch(id) case final match?) {
    return int.parse(match.group(1)!) >= 1 ? 'none' : null;
  }
  if (_gpt5Base.hasMatch(id)) return 'minimal';
  if (id.startsWith('o1') || id.startsWith('o3') || id.startsWith('o4')) {
    return 'low';
  }
  return null;
}

/// The lowest `reasoning_effort` xAI's [model] accepts, or null for a
/// model that takes none, such as a `non-reasoning` one.
String? xaiLightestEffort(String model) {
  final id = _bare(model);
  if (id.contains('non-reasoning')) return null;
  if (id.startsWith('grok-4.3')) return 'none';
  for (final prefix in const ['grok-4.5', 'grok-4.6', 'grok-4.7']) {
    if (id.startsWith(prefix)) return 'low';
  }
  if (id.startsWith('grok-3-mini')) return 'low';
  return null;
}

/// The lowest `reasoning_effort` Google AI Studio's [model] accepts (#1164),
/// measured on 2026-12-25: `minimal`, which stops the thinking, for Gemma 4
/// and most Flash models; `low` for Gemini 3.8 Flash and Gemini 4, which
/// refuse `minimal`, and for a model not measured.
String googleLightestEffort(String model) {
  final id = _bare(model);
  for (final prefix in const [
    'gemma-4',
    'gemini-3-flash',
    'gemini-3.1-flash-lite',
    'gemini-3.5-flash-lite',
    'gemini-3.6-flash',
  ]) {
    if (id.startsWith(prefix)) return 'minimal';
  }
  return 'low';
}

/// Whether [model] is a Claude model that refuses any request to turn
/// thinking off, `between_tools` included. Takes Anthropic's names and
/// OpenRouter's, such as `anthropic/claude-opus-5.6`.
bool claudeAlwaysThinks(String model) => const [
  'claude-opus-5-5',
  'claude-opus-5-6',
  'claude-sonnet-5-6',
  'claude-fable-',
].any(_bare(model).replaceAll('.', '-').startsWith);

/// The fields that keep Anthropic's [model] from thinking at length:
/// thinking off where the model allows it, otherwise the lowest effort.
Map<String, Object> anthropicLightThinking(String model) {
  final id = _bare(model);
  if (claudeAlwaysThinks(model)) {
    return const {
      'output_config': {'effort': 'low'},
    };
  }
  if (id.startsWith('claude-sonnet-5-5')) {
    return const {
      'thinking': {'type': 'between_tools'},
      'output_config': {'effort': 'low'},
    };
  }
  if (id.startsWith('claude-')) {
    return const {
      'thinking': {'type': 'disabled'},
    };
  }
  return const {};
}
