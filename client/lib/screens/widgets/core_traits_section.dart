import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart'
    show CoreTrait, maxCoreTraitName, maxCoreTraitShows, maxCoreTraits;
import '../../services/characters/character_card_editor.dart';
import '../../theme/storybook_theme.dart';

/// The core traits of an NPC's card (#1400): a row for each, which opens it
/// to edit and has a menu to move or delete it.
class CoreTraitsSection extends StatelessWidget {
  const CoreTraitsSection({
    required this.editor,
    required this.enabled,
    super.key,
  });

  final CharacterCardEditor editor;
  final bool enabled;

  Future<CoreTrait?> _ask(BuildContext context, CoreTrait? trait) =>
      showDialog<CoreTrait>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _TraitDialog(trait: trait),
      );

  Future<void> _add(BuildContext context) async {
    if (await _ask(context, null) case final trait?) {
      editor.addCoreTrait(trait);
    }
  }

  Future<void> _edit(BuildContext context, int index) async {
    if (await _ask(context, editor.coreTraits[index]) case final trait?) {
      editor.setCoreTrait(index, trait);
    }
  }

  @override
  Widget build(BuildContext context) {
    final traits = editor.coreTraits;
    final full = traits.length >= maxCoreTraits;
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              'Core traits',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const Text(
            'Up to $maxCoreTraits traits, each with an example of how it '
            'shows. The narrator plays the character by them.',
          ),
          for (final (index, trait) in traits.indexed)
            ListTile(
              key: Key('core-trait-$index'),
              contentPadding: EdgeInsets.zero,
              enabled: enabled,
              title: Text(trait.name),
              subtitle: Text(trait.shows),
              onTap: () => _edit(context, index),
              trailing: PopupMenuButton<String>(
                key: Key('core-trait-menu-$index'),
                enabled: enabled,
                tooltip: 'Move or delete ${trait.name}',
                onSelected: (action) => switch (action) {
                  'up' => editor.swapCoreTraits(index, index - 1),
                  'down' => editor.swapCoreTraits(index, index + 1),
                  _ => editor.removeCoreTrait(index),
                },
                itemBuilder: (_) => [
                  if (index > 0)
                    const PopupMenuItem(value: 'up', child: Text('Move up')),
                  if (index < traits.length - 1)
                    const PopupMenuItem(
                      value: 'down',
                      child: Text('Move down'),
                    ),
                  const PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          const SizedBox(height: StorybookSpacing.small),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              key: const Key('add-core-trait'),
              onPressed: enabled && !full ? () => _add(context) : null,
              icon: const Icon(Icons.add),
              label: const Text('Add core trait'),
            ),
          ),
        ],
      ),
    );
  }
}

/// One core trait, returned by Done once both fields are filled; null on
/// Cancel.
class _TraitDialog extends StatefulWidget {
  const _TraitDialog({required this.trait});
  final CoreTrait? trait;

  @override
  State<_TraitDialog> createState() => _TraitDialogState();
}

class _TraitDialogState extends State<_TraitDialog> {
  late final _name = TextEditingController(text: widget.trait?.name);
  late final _shows = TextEditingController(text: widget.trait?.shows);

  @override
  void dispose() {
    _name.dispose();
    _shows.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trait = (name: _name.text.trim(), shows: _shows.text.trim());
    final done = trait.name.isNotEmpty && trait.shows.isNotEmpty;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(StorybookSpacing.medium),
      scrollable: true,
      title: Text(widget.trait == null ? 'New core trait' : 'Core trait'),
      content: SizedBox(
        width: 640,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('core-trait-name'),
              controller: _name,
              maxLength: maxCoreTraitName,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Trait',
                helperText: 'Such as: Laconic',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: StorybookSpacing.small),
            TextField(
              key: const Key('core-trait-shows'),
              controller: _shows,
              maxLength: maxCoreTraitShows,
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.text,
              decoration: const InputDecoration(
                labelText: 'How it shows',
                helperText: 'Such as: answers a long question with one word',
                helperMaxLines: 2,
              ),
              onChanged: (_) => setState(() {}),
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
          key: const Key('core-trait-done'),
          onPressed: done ? () => Navigator.of(context).pop(trait) : null,
          child: const Text('Done'),
        ),
      ],
    );
  }
}
