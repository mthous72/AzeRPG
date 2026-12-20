import '../../engine/engine.dart'
    show
        ChatMessage,
        ContextAssembly,
        PromptLayerName,
        hiddenFactsHeading,
        hiddenPinnedFactsHeading,
        knownMemoriesHeading,
        knownRelationshipsHeading,
        knownWorldFactsHeading,
        npcPrivateNotesHeading,
        pinnedFactsHeading,
        searchedMemoryHeading,
        TurnPrompt,
        estimateTokens,
        stripSpeakerTags;

/// The prompt a story turn sent, by message and layer, with approximate
/// token counts (#471). Built from the [TurnPrompt] itself, so [text] is
/// exactly what the model was sent.
///
/// Held only in memory: it can name hidden places, so it is never saved,
/// cached, exported, logged or put in a crash report.
class LastPrompt {
  factory LastPrompt.of(TurnPrompt prompt) => LastPrompt._([
    for (final message in prompt.messages) PromptMessage.of(message),
  ], prompt.text);

  const LastPrompt._(this.messages, this.text);

  final List<PromptMessage> messages;

  /// The whole prompt as `TurnPrompt.text` renders it: what Copy puts on
  /// the clipboard and what the long-campaign fixture records.
  final String text;

  /// The sum of the messages' estimates.
  int get tokens => messages.fold(0, (sum, message) => sum + message.tokens);

  /// What the prompt spends on what the story remembers (#985).
  PromptMemory get memory => PromptMemory.of(this);

  @override
  String toString() => 'LastPrompt(${messages.length} messages)'; // no content
}

/// One message of a [LastPrompt]: its role, its layers and its size.
class PromptMessage {
  PromptMessage.of(ChatMessage message)
    : role = message.role,
      tokens = estimateTokens(message.content),
      // Each part on its own (#527): the user message's context, earlier
      // turns and action, and the system message's check result.
      layers = [
        for (final part in message.parts)
          for (final layer in promptLayers(part))
            // Earlier narration is sent with its hidden speaker tags
            // (#895), but is shown without them. The engine's own text,
            // which explains the tags, is shown as sent.
            if (layer.name == 'Recent turns' || layer.name == 'Story so far')
              PromptLayerPart(layer.name, stripSpeakerTags(layer.content))
            else
              layer,
      ];

  /// `system` or `user`.
  final String role;

  /// About how many tokens the whole message is.
  final int tokens;
  final List<PromptLayerPart> layers;

  @override
  String toString() => 'PromptMessage($role, $tokens tokens)'; // no content
}

/// One layer of a message. [name] is the heading as sent, without brackets
/// (`engine`, `Story so far`), or null for text with no heading, such as
/// "Player action: …".
class PromptLayerPart {
  const PromptLayerPart(this.name, this.content);

  final String? name;

  /// The layer's text, without its heading line.
  final String content;

  /// About how many tokens [content] is.
  int get tokens => estimateTokens(content);

  @override
  String toString() => 'PromptLayerPart($name)'; // no content
}

/// The headings a prompt message can hold, in the order the engine joins
/// them (`ContextAssembly._join`, `TurnHistory.text`,
/// `checkResultInstruction`).
const promptHeadings = [
  ...PromptLayerName
      .values, // engine, sx5, campaign, character, scene, rules, safety
  // The engine's per-turn instructions, after the fixed text (#532).
  ContextAssembly.turnHeading,
  'Story so far',
  'Recent turns',
  // The check result, last in the system message (#527).
  'rules result',
];

/// [content] split at its layer headings.
///
/// A heading is `[name]` on a line of its own, at the start of [content] or
/// after a blank line. The first heading is the one that comes first in
/// [content]. After it, each later heading in [promptHeadings] is looked
/// for in that order, at most once and only after the one found before it.
/// So text a layer quotes, such as narration holding `[scene]` or campaign
/// text holding `[engine]`, cannot split it when the heading belongs
/// earlier. Text before the first heading, or a message with none, is one
/// part with no name. Only the heading lines and the blank lines between
/// layers are left out, never a layer's own text.
List<PromptLayerPart> promptLayers(String content) {
  /// Where the line of heading [name] starts, at or after [from].
  int? headingAt(String name, int from) {
    final heading = '[$name]\n';
    if (from == 0 && content.startsWith(heading)) return 0;
    final index = content.indexOf('\n\n$heading', from);
    return index < 0 ? null : index + 2;
  }

  // The heading that comes first in the text.
  int? first;
  int? firstAt;
  for (final (i, name) in promptHeadings.indexed) {
    final at = headingAt(name, 0);
    if (at != null && (firstAt == null || at < firstAt)) {
      first = i;
      firstAt = at;
    }
  }
  // Each heading found: its name, where its line starts and where its
  // text starts.
  final found = <({String name, int at, int text})>[];
  if (first != null) {
    var from = 0;
    for (final name in promptHeadings.skip(first)) {
      final at = headingAt(name, from);
      if (at == null) continue;
      final text = at + name.length + 3; // "[", "]" and the line break
      found.add((name: name, at: at, text: text));
      from = text;
    }
  }
  if (found.isEmpty) return [PromptLayerPart(null, content)];
  return [
    if (found.first.at > 0)
      PromptLayerPart(null, content.substring(0, found.first.at - 2)),
    for (var i = 0; i < found.length; i++)
      PromptLayerPart(
        found[i].name,
        content.substring(
          found[i].text,
          i + 1 < found.length ? found[i + 1].at - 2 : content.length,
        ),
      ),
  ];
}

/// What a prompt spends on what the story remembers (#985): the facts of the
/// scene, the director-only facts, and the story so far (the older turns,
/// rolled into a summary). The Last prompt view otherwise shows the scene as
/// one number, with the cast and the places.
///
/// Like [LastPrompt], held in memory only: the director-only facts are
/// hidden from the player.
class PromptMemory {
  factory PromptMemory.of(LastPrompt prompt) {
    int under(String heading) {
      final lines = <String>[];
      for (final message in prompt.messages) {
        for (final layer in message.layers) {
          final all = layer.content.split('\n');
          final start = all.indexOf(heading);
          if (start < 0) continue;
          lines.addAll(
            all.skip(start + 1).takeWhile((line) => line.startsWith('- ')),
          );
        }
      }
      return lines.isEmpty ? 0 : estimateTokens([heading, ...lines].join('\n'));
    }

    int layerTokens(String name) => [
      for (final message in prompt.messages)
        for (final layer in message.layers)
          if (layer.name == name) layer.tokens,
    ].fold(0, (sum, tokens) => sum + tokens);

    return PromptMemory._(
      [
        PromptMemoryPart('Pinned facts', under(pinnedFactsHeading)),
        PromptMemoryPart('Memories', under(knownMemoriesHeading)),
        PromptMemoryPart('Relationships', under(knownRelationshipsHeading)),
        PromptMemoryPart('World facts', under(knownWorldFactsHeading)),
        PromptMemoryPart('Found by search', under(searchedMemoryHeading)),
        PromptMemoryPart(
          'Director-only facts',
          under(hiddenPinnedFactsHeading) +
              under(hiddenFactsHeading) +
              under(npcPrivateNotesHeading),
        ),
        PromptMemoryPart('Story so far', layerTokens('Story so far')),
      ],
      prompt.tokens,
      layerTokens('Recent turns'),
    );
  }

  const PromptMemory._(this.parts, this.promptTokens, this.recentTurnsTokens);

  /// Each kind of memory with its size, in the order the prompt sends them;
  /// the kinds the prompt has none of are included with 0.
  final List<PromptMemoryPart> parts;

  /// The whole prompt's estimate.
  final int promptTokens;

  /// The latest turns, word for word, which memory shares the prompt with.
  final int recentTurnsTokens;

  /// All the memory parts together.
  int get tokens => parts.fold(0, (sum, part) => sum + part.tokens);

  /// [tokens] as a share of the prompt, rounded; 0 for an empty prompt.
  int get percent =>
      promptTokens == 0 ? 0 : (100 * tokens / promptTokens).round();
}

/// One kind of memory in a [PromptMemory].
class PromptMemoryPart {
  const PromptMemoryPart(this.label, this.tokens);

  final String label;

  /// About how many tokens it is.
  final int tokens;
}
