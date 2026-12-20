import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/conversation/conversation_controller.dart';
import '../services/settings/director_mode_store.dart';
import '../services/turns/last_prompt.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/director_mode.dart';
import 'widgets/messages.dart';

/// The prompt the latest story turn of this campaign sent to the model
/// (#471): its messages and layers, with approximate token counts, and a
/// copy of the exact text.
///
/// The prompt can name hidden places and holds the director's layer, so it
/// is shown only with the campaign's director mode on. It is read from
/// [controller], which holds it in memory only, and the page follows it:
/// a turn that finishes while the page is open shows its prompt.
class LastPromptPage extends StatefulWidget {
  const LastPromptPage({
    required this.campaignId,
    required this.controller,
    required this.directorMode,
    super.key,
  });

  final String campaignId;
  final ConversationController controller;
  final DirectorModeStore directorMode;

  @override
  State<LastPromptPage> createState() => _LastPromptPageState();
}

class _LastPromptPageState extends State<LastPromptPage> {
  /// Whether director mode is on: null while it loads.
  bool? _director;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    bool on;
    try {
      on = await widget.directorMode.isOn(widget.campaignId);
    } catch (_) {
      on = false;
    }
    if (mounted) setState(() => _director = on);
  }

  Future<void> _setDirector(bool on) async {
    final was = _director;
    setState(() => _director = on);
    try {
      await widget.directorMode.set(widget.campaignId, on: on);
    } catch (error) {
      if (!mounted) return;
      setState(() => _director = was);
      context.showMessage(describeFailure('That did not work', error));
    }
  }

  Future<void> _copy(LastPrompt prompt) async {
    await Clipboard.setData(ClipboardData(text: prompt.text));
    if (!mounted) return;
    context.showMessage('Prompt copied.');
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final director = _director;
      final prompt = director == true ? widget.controller.lastPrompt : null;
      return OpenBook.pages(
        title: 'Last prompt',
        actions: [
          IconButton(
            key: const Key('last-prompt-copy'),
            tooltip: 'Copy prompt',
            onPressed: prompt == null ? null : () => _copy(prompt),
            icon: const Icon(Icons.copy),
          ),
        ],
        left: director == null
            ? const [Center(child: CircularProgressIndicator())]
            : [
                DirectorModeSwitch(
                  value: director,
                  onChanged: (on) => _setDirector(on),
                  reveals:
                      'the prompt the latest story turn sent to the '
                      'model, which can name hidden places and the '
                      "director's layer",
                ),
                const SizedBox(height: StorybookSpacing.medium),
                if (!director)
                  const Text(
                    'Turn on director mode to see the prompt.',
                    key: Key('last-prompt-off'),
                  )
                else if (prompt == null)
                  const Text(
                    'No story turn has sent a prompt since this '
                    'campaign was opened. Play a turn to see it here.',
                    key: Key('last-prompt-none'),
                  )
                else ...[
                  const DirectorOnly(
                    'The prompt can name hidden places and other '
                    'spoilers.',
                  ),
                  const SizedBox(height: StorybookSpacing.small),
                  Text(
                    'About ${SessionCost.formatTokens(prompt.tokens)} '
                    'pieces of text in ${prompt.messages.length} messages. '
                    'Kept only while this campaign is open.',
                    key: const Key('last-prompt-total'),
                  ),
                  const SizedBox(height: StorybookSpacing.small),
                  _MemorySummary(prompt.memory),
                  // Separates the summary from the messages when they
                  // share one page.
                  const SizedBox(height: StorybookSpacing.page),
                ],
              ],
        right: prompt == null
            ? const []
            : [
                for (final (i, message) in prompt.messages.indexed)
                  Card(
                    child: ExpansionTile(
                      key: Key('last-prompt-message-$i'),
                      title: Text('${i + 1}. ${message.role}'),
                      subtitle: Text(
                        'About '
                        '${SessionCost.formatTokens(message.tokens)} '
                        'pieces of text',
                      ),
                      childrenPadding: const EdgeInsets.all(
                        StorybookSpacing.medium,
                      ),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final layer in message.layers)
                          _Layer(
                            layer,
                            key: Key(
                              'last-prompt-layer-$i-'
                              '${layer.name ?? 'text'}',
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
      );
    },
  );
}

/// One layer of a message: its heading and size, and its text.
class _Layer extends StatelessWidget {
  const _Layer(this.layer, {super.key});

  final PromptLayerPart layer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = layer.name;
    final size =
        'about ${SessionCost.formatTokens(layer.tokens)} pieces of text';
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name == null ? size : '[$name] · $size',
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: StorybookSpacing.small),
          SelectableText(layer.content, style: theme.textTheme.code),
        ],
      ),
    );
  }
}

/// How much of the prompt is memory (#985): the facts the story remembers
/// and the older turns rolled into the story so far, apart from the scene's
/// other text and the latest turns.
class _MemorySummary extends StatelessWidget {
  const _MemorySummary(this.memory);

  final PromptMemory memory;

  @override
  Widget build(BuildContext context) {
    String size(int tokens) =>
        'about ${SessionCost.formatTokens(tokens)} pieces of text';
    return Column(
      key: const Key('last-prompt-memory'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Memory: ${size(memory.tokens)}, ${memory.percent}% of the '
          'prompt.',
          key: const Key('last-prompt-memory-total'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        for (final part in memory.parts)
          if (part.tokens > 0)
            Text(
              '${part.label}: ${size(part.tokens)}',
              key: Key('last-prompt-memory-${part.label}'),
            ),
        Text(
          'For comparison, the latest turns: '
          '${size(memory.recentTurnsTokens)}.',
          key: const Key('last-prompt-memory-recent'),
        ),
      ],
    );
  }
}
