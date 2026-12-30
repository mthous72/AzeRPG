import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show
        GuardedTopic,
        RelationshipBand,
        guardedNever,
        guardedOpens,
        maxGuardedInstead,
        maxGuardedTopic,
        maxGuardedTopics;
import '../../services/characters/character_card_editor.dart';
import '../../theme/storybook_theme.dart';

/// When an NPC may open up about a topic, for the player to read.
String guardedOpensLabel(String opens) => switch (opens) {
  RelationshipBand.wary => 'Opens unless they are hostile',
  RelationshipBand.uncertain => 'Opens once they are not wary of you',
  RelationshipBand.warming => 'Opens once they warm to you',
  RelationshipBand.close => 'Opens once they are close to you',
  _ => 'Never opens',
};

/// The guarded topics of an NPC's card (#1401): a row for each, which opens
/// it to edit and has a button to delete it. Those the card came with are
/// hidden until asked for, as the editor can be opened during play.
class GuardedTopicsSection extends StatefulWidget {
  const GuardedTopicsSection({
    required this.editor,
    required this.enabled,
    super.key,
  });

  final CharacterCardEditor editor;
  final bool enabled;

  @override
  State<GuardedTopicsSection> createState() => _GuardedTopicsSectionState();
}

class _GuardedTopicsSectionState extends State<GuardedTopicsSection> {
  late bool _shown = widget.editor.guardedTopics.isEmpty;

  Future<void> _edit([int? index]) async {
    final editor = widget.editor;
    final topic = await showDialog<GuardedTopic>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _TopicDialog(
        topic: index == null ? null : editor.guardedTopics[index],
      ),
    );
    if (topic == null) return;
    index == null
        ? editor.addGuardedTopic(topic)
        : editor.setGuardedTopic(index, topic);
  }

  @override
  Widget build(BuildContext context) {
    final topics = widget.editor.guardedTopics;
    final enabled = widget.enabled;
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Guarded topics',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Text(
            'Up to $maxGuardedTopics things they avoid talking about until '
            'you are close enough. Used when they are the main NPC. In a '
            'story that keeps no relationship, they count as unsure about '
            'you.',
          ),
          const SizedBox(height: StorybookSpacing.small),
          if (!_shown)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const Key('show-guarded-topics'),
                onPressed: () => setState(() => _shown = true),
                icon: const Icon(Icons.visibility_outlined),
                label: Text('Show ${topics.length} (may spoil the story)'),
              ),
            )
          else ...[
            for (final (index, topic) in topics.indexed)
              ListTile(
                key: Key('guarded-topic-$index'),
                contentPadding: EdgeInsets.zero,
                enabled: enabled,
                title: Text(topic.topic),
                subtitle: Text(
                  [
                    if (topic.instead.isNotEmpty) topic.instead,
                    guardedOpensLabel(topic.opens),
                  ].join('\n'),
                ),
                onTap: () => _edit(index),
                trailing: IconButton(
                  key: Key('guarded-topic-delete-$index'),
                  tooltip: 'Delete ${topic.topic}',
                  onPressed: enabled
                      ? () => widget.editor.removeGuardedTopic(index)
                      : null,
                  icon: const Icon(Icons.delete_outline),
                ),
              ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                key: const Key('add-guarded-topic'),
                onPressed: enabled && topics.length < maxGuardedTopics
                    ? _edit
                    : null,
                icon: const Icon(Icons.add),
                label: const Text('Add guarded topic'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One guarded topic, returned by Done once both texts are filled; null on
/// Cancel.
class _TopicDialog extends StatefulWidget {
  const _TopicDialog({required this.topic});
  final GuardedTopic? topic;

  @override
  State<_TopicDialog> createState() => _TopicDialogState();
}

class _TopicDialogState extends State<_TopicDialog> {
  late final _topic = TextEditingController(text: widget.topic?.topic);
  late final _instead = TextEditingController(text: widget.topic?.instead);
  late String _opens = widget.topic?.opens ?? RelationshipBand.close;

  @override
  void dispose() {
    _topic.dispose();
    _instead.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topic = (
      topic: _topic.text.trim(),
      instead: _instead.text.trim(),
      opens: _opens,
    );
    final done = topic.topic.isNotEmpty && topic.instead.isNotEmpty;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(StorybookSpacing.medium),
      scrollable: true,
      title: Text(widget.topic == null ? 'New guarded topic' : 'Guarded topic'),
      content: SizedBox(
        width: 640,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('guarded-topic-topic'),
              controller: _topic,
              maxLength: maxGuardedTopic,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Topic',
                helperText: 'Such as: how her brother died',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: StorybookSpacing.small),
            TextField(
              key: const Key('guarded-topic-instead'),
              controller: _instead,
              maxLength: maxGuardedInstead,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'What they do instead',
                helperText: 'Such as: changes the subject to the hens',
                helperMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: StorybookSpacing.small),
            DropdownButtonFormField<String>(
              key: const Key('guarded-topic-opens'),
              initialValue: _opens,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'When'),
              items: [
                for (final opens in guardedOpens)
                  DropdownMenuItem(
                    value: opens,
                    child: Text(
                      guardedOpensLabel(opens),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (opens) =>
                  setState(() => _opens = opens ?? guardedNever),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('guarded-topic-done'),
          onPressed: done ? () => Navigator.of(context).pop(topic) : null,
          child: const Text('Done'),
        ),
      ],
    );
  }
}
