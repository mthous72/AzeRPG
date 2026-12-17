import 'package:material_ui/material_ui.dart';

import '../services/journal/journal_service.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'journal_page.dart';
import 'widgets/director_mode.dart';

/// One journal entry in full (#349), opened from a place's page. Worded as
/// the journal words it.
class JournalEntryPage extends StatelessWidget {
  const JournalEntryPage({required this.item, super.key});

  final JournalItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scene = [
      if (item.actTitle case final act?) act,
      if (item.sceneTitle case final scene?) scene,
    ].join(' · ');
    final details = [
      if (item.placeName case final place?) 'Place: $place',
      if (scene.isNotEmpty) scene,
      if (item.beatTitle case final beat?) 'Beat: $beat',
      if (JournalPage.eventLabel(item.eventType) case final label?) label,
    ];
    return OpenBook.flow(
      title: 'Turn ${item.sequence}',
      // In a spread the turn is on the left, what happened on the right.
      splitAt: details.isEmpty ? 1 : 2,
      children: [
        Text(
          item.title,
          key: const Key('journal-entry-title'),
          style: theme.textTheme.titleMedium,
        ),
        if (details.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: Text(
              details.join('\n'),
              key: const Key('journal-entry-details'),
              style: theme.textTheme.bodySmall,
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: StorybookSpacing.small),
          child: Text(item.summary, key: const Key('journal-entry-summary')),
        ),
        for (final notes in item.directorNotes) DirectorOnly(notes),
      ],
    );
  }
}
