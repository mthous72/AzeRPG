// The review of a character card's lorebook (#356): the player ticks the
// entries that are places. Pops a LorebookReview, or null on Skip.
import 'package:material_ui/material_ui.dart';

import '../../services/card_import/lorebook_reader.dart';
import '../../services/characters/lorebook_review.dart';
import '../../theme/storybook_theme.dart';

/// Lists [entries] with a Place tick each, starting from [initial], and
/// **Show all from the start**. Pops a [LorebookReview], or null on Skip.
class LorebookReviewDialog extends StatefulWidget {
  const LorebookReviewDialog({
    required this.characterName,
    required this.entries,
    required this.initial,
    this.showAll = false,
    this.compact = false,
    this.note,
    super.key,
  });

  /// The name of the character whose card it is.
  final String characterName;

  /// The entries to review: [LorebookRead.reviewable].
  final List<LorebookEntry> entries;

  /// The choice each entry starts with, by index; skip when missing.
  final Map<int, LorebookChoice> initial;

  /// Whether **Show all from the start** starts ticked.
  final bool showAll;

  /// Simple mode: names only, one line each, ticked entries first.
  final bool compact;

  /// Shown above the list, such as what was skipped or why nothing is
  /// ticked.
  final String? note;

  @override
  State<LorebookReviewDialog> createState() => _LorebookReviewDialogState();
}

class _LorebookReviewDialogState extends State<LorebookReviewDialog> {
  late final Set<int> _places = {
    for (final entry in widget.entries)
      if (widget.initial[entry.index] == LorebookChoice.place) entry.index,
  };
  late bool _showAll = widget.showAll;

  /// The entries in the order shown: as given, or ticked first when
  /// compact. Fixed when the dialog opens, so a tick does not move a row.
  late final List<LorebookEntry> _order = widget.compact
      ? [
          ...widget.entries.where((entry) => _places.contains(entry.index)),
          ...widget.entries.where((entry) => !_places.contains(entry.index)),
        ]
      : widget.entries;

  void _toggle(int index, bool place) => setState(() {
        if (place) {
          _places.add(index);
        } else {
          _places.remove(index);
        }
      });

  LorebookReview get _result => LorebookReview(
        choices: {
          for (final entry in widget.entries)
            entry.index: _places.contains(entry.index)
                ? LorebookChoice.place
                : LorebookChoice.skip,
        },
        showAll: _showAll,
      );

  @override
  Widget build(BuildContext context) {
    final note = widget.note;
    final small = Theme.of(context).textTheme.bodySmall;
    return AlertDialog(
      title: Text("Places in ${widget.characterName}'s lorebook"),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('Tick the entries that are places. They join every '
                  'campaign this character is in.'),
              if (note != null) ...[
                const SizedBox(height: StorybookSpacing.small),
                Text(note, key: const Key('lorebook-note'), style: small),
              ],
              const SizedBox(height: StorybookSpacing.small),
              for (final entry in _order) _tile(entry),
              const Divider(),
              CheckboxListTile(
                key: const Key('lorebook-show-all'),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Show all from the start'),
                subtitle: const Text(
                    'Off: each place stays hidden until the story reveals it.'),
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
          child: const Text('Keep places'),
        ),
      ],
    );
  }

  Widget _tile(LorebookEntry entry) {
    final ticked = _places.contains(entry.index);
    if (widget.compact) {
      return CheckboxListTile(
        key: Key('lorebook-entry-${entry.index}'),
        contentPadding: EdgeInsets.zero,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(entry.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        value: ticked,
        onChanged: (value) => _toggle(entry.index, value ?? false),
      );
    }
    final content = entry.content.trim();
    return CheckboxListTile(
      key: Key('lorebook-entry-${entry.index}'),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(entry.name),
      subtitle: entry.keys.isEmpty && content.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.keys.isNotEmpty)
                  Text('Also called ${entry.keys.join(', ')}'),
                if (content.isNotEmpty)
                  Text(content, maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
            ),
      value: ticked,
      onChanged: (value) => _toggle(entry.index, value ?? false),
    );
  }
}
