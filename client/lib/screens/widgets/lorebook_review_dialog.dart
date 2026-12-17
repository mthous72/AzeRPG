// The review of a character card's lorebook, or of a lorebook file imported
// into a campaign (#357): the player sets each entry to Place (#356), Lore
// (#474), Character (#785, a card's only) or Skip. Pops a LorebookReview, or
// null on Skip.
import 'package:material_ui/material_ui.dart';

import '../../services/card_import/lorebook_reader.dart';
import '../../services/characters/lorebook_review.dart';
import '../../theme/storybook_theme.dart';

/// Lists [entries] with a Place / Lore / Skip choice each, starting from
/// [initial], and **Show places from the start**. Pops a [LorebookReview],
/// or null on Skip.
class LorebookReviewDialog extends StatefulWidget {
  const LorebookReviewDialog({
    this.characterName = '',
    this.lorebookName,
    required this.entries,
    required this.initial,
    this.showAll = false,
    this.compact = false,
    this.note,
    this.allowCharacters = false,
    super.key,
  });

  /// The name of the character whose card it is.
  final String characterName;

  /// The name of a lorebook file imported into a campaign (#357); when set,
  /// it is the title in place of [characterName]'s lorebook.
  final String? lorebookName;

  /// The entries to review: [LorebookRead.reviewable].
  final List<LorebookEntry> entries;

  /// The choice each entry starts with, by index; lore when missing.
  final Map<int, LorebookChoice> initial;

  /// Whether **Show places from the start** starts ticked.
  final bool showAll;

  /// Simple mode: one dense row per entry, names only, places first, then
  /// lore, then skipped entries.
  final bool compact;

  /// Shown above the list, such as what was skipped or why the entries were
  /// not sorted.
  final String? note;

  /// Offers a Character choice (#785): the entry is saved to the library as
  /// a character of its own. Off, an initial character choice shows as
  /// lore.
  final bool allowCharacters;

  @override
  State<LorebookReviewDialog> createState() => _LorebookReviewDialogState();
}

class _LorebookReviewDialogState extends State<LorebookReviewDialog> {
  late final Map<int, LorebookChoice> _choices = {
    for (final entry in widget.entries)
      entry.index: switch (widget.initial[entry.index]) {
        null => LorebookChoice.lore,
        LorebookChoice.character when !widget.allowCharacters =>
          LorebookChoice.lore,
        final choice => choice,
      },
  };
  late bool _showAll = widget.showAll;

  /// The entries in the order shown: as given, or by choice (places, lore,
  /// skip) when compact. Fixed when the dialog opens, so a change does not
  /// move a row.
  late final List<LorebookEntry> _order = widget.compact
      ? [
          for (final choice in LorebookChoice.values)
            ...widget.entries.where((entry) => _choices[entry.index] == choice),
        ]
      : widget.entries;

  LorebookReview get _result =>
      LorebookReview(choices: Map.of(_choices), showAll: _showAll);

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final small = Theme.of(context).textTheme.bodySmall;
    return AlertDialog(
      title: Text(widget.lorebookName ?? "${widget.characterName}'s lorebook"),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.lorebookName == null
                    ? 'Choose what each entry is. Places go on the map. '
                          'Lore is what the character knows: the story gets it '
                          'when its keywords come up, without showing it to the '
                          'player. Both join every campaign this character is '
                          'in.${widget.allowCharacters ? ' Characters are saved '
                                    'to your library as characters of their '
                                    'own.' : ''}'
                    : 'Choose what each entry is. Places go on this '
                          "campaign's map. Lore is what the story knows: it gets "
                          'it when its keywords come up, without showing it to '
                          'the player.',
              ),
              if (note != null) ...[
                const SizedBox(height: StorybookSpacing.small),
                Text(note, key: const Key('lorebook-note'), style: small),
              ],
              const SizedBox(height: StorybookSpacing.small),
              for (final entry in _order) _tile(entry, small),
              const Divider(),
              CheckboxListTile(
                key: const Key('lorebook-show-all'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Show places from the start'),
                subtitle: const Text(
                  'Off: each place stays hidden until the story reveals it. '
                  'Lore stays hidden either way, except entries the card '
                  'marks as always known.',
                ),
                value: _showAll,
                onChanged: (value) => setState(() => _showAll = value ?? false),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('lorebook-skip'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Skip'),
        ),
        FilledButton(
          key: const Key('lorebook-keep'),
          onPressed: () => Navigator.of(context).pop(_result),
          child: const Text('Keep'),
        ),
      ],
    );
  }

  /// The Place / Lore / (Character) / Skip control of [entry].
  Widget _choice(LorebookEntry entry) => SegmentedButton<LorebookChoice>(
    showSelectedIcon: false,
    style: widget.compact
        ? const ButtonStyle(visualDensity: VisualDensity.compact)
        : null,
    segments: [
      for (final (choice, label) in [
        (LorebookChoice.place, 'Place'),
        (LorebookChoice.lore, 'Lore'),
        if (widget.allowCharacters) (LorebookChoice.character, 'Character'),
        (LorebookChoice.skip, 'Skip'),
      ])
        ButtonSegment(
          value: choice,
          label: Text(
            label,
            key: Key('lorebook-entry-${entry.index}-${choice.wire}'),
          ),
        ),
    ],
    selected: {_choices[entry.index]!},
    onSelectionChanged: (selected) =>
        setState(() => _choices[entry.index] = selected.single),
  );

  Widget _tile(LorebookEntry entry, TextStyle? small) {
    if (widget.compact) {
      // A Wrap, so four segments fit beside or under the name at 360 dp.
      return Padding(
        key: Key('lorebook-entry-${entry.index}'),
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Wrap(
          spacing: StorybookSpacing.small,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            _choice(entry),
          ],
        ),
      );
    }
    final content = entry.content.trim();
    return Padding(
      key: Key('lorebook-entry-${entry.index}'),
      padding: const EdgeInsets.symmetric(vertical: StorybookSpacing.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(entry.name, style: Theme.of(context).textTheme.titleSmall),
          if (entry.keys.isNotEmpty)
            Text('Keywords: ${entry.keys.join(', ')}', style: small),
          if (content.isNotEmpty)
            Text(
              content,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: small,
            ),
          if (entry.constant)
            Text(
              'Always known',
              key: Key('lorebook-entry-${entry.index}-constant'),
              style: small,
            ),
          const SizedBox(height: 4),
          _choice(entry),
        ],
      ),
    );
  }
}
