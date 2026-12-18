// The starter-quest chooser (#936, step 2 of #934): on a first install, after
// the key is saved, a D&D adventure, a relationship story, or Skip. Also
// opened from Tools › Starter quests.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_store.dart' show CampaignSummary;
import '../services/starter_quests/starter_quests.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

/// Offers the starter quests. Tapping one makes the campaign and calls
/// [onStarted]; Skip calls [onSkip]. A quest that cannot be made shows why
/// and leaves the page as it was, so the player can try again or skip.
class StarterQuestsPage extends StatefulWidget {
  const StarterQuestsPage({
    required this.quests,
    required this.start,
    required this.onStarted,
    required this.onSkip,
    this.onShown,
    super.key,
  });

  /// Loads the quests.
  final Future<List<StarterQuest>> Function() quests;

  /// Makes the campaign for a quest.
  final Future<CampaignSummary> Function(StarterQuest quest) start;

  final void Function(CampaignSummary campaign) onStarted;
  final VoidCallback onSkip;

  /// Called once when the page first shows, to remember it has been offered.
  final VoidCallback? onShown;

  @override
  State<StarterQuestsPage> createState() => _StarterQuestsPageState();
}

class _StarterQuestsPageState extends State<StarterQuestsPage> {
  late Future<List<StarterQuest>> _quests = widget.quests();
  String? _starting;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.onShown?.call();
  }

  Future<void> _start(StarterQuest quest) async {
    if (_starting != null) return;
    setState(() {
      _starting = quest.id;
      _error = null;
    });
    try {
      final campaign = await widget.start(quest);
      if (mounted) widget.onStarted(campaign);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = describeFailure('Could not start the quest', error),
        );
      }
    } finally {
      if (mounted) setState(() => _starting = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OpenBook.pages(
      title: 'Start a story',
      left: [
        Text(
          'Pick a ready-made story. Its characters are already written, so you '
          'can start playing at once. Or skip this and make your own '
          'campaign.',
          style: theme.textTheme.bodyMedium,
        ),
        FutureBuilder<List<StarterQuest>>(
          future: _quests,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ErrorText(
                    'The starter quests could not be loaded.',
                    key: Key('starter-quests-load-error'),
                  ),
                  TextButton(
                    key: const Key('starter-quests-reload'),
                    onPressed: () => setState(() {
                      _quests = widget.quests();
                    }),
                    child: const Text('Try again'),
                  ),
                ],
              );
            }
            final quests = snapshot.data;
            if (quests == null) {
              return const LinearProgressIndicator(
                semanticsLabel: 'Loading the starter quests',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final quest in quests)
                  _QuestCard(
                    quest: quest,
                    busy: _starting == quest.id,
                    disabled: _starting != null,
                    onTap: () => unawaited(_start(quest)),
                  ),
              ],
            );
          },
        ),
        if (_error case final error?)
          ErrorText(error, key: const Key('starter-quests-error')),
      ],
      footer: TextButton(
        key: const Key('starter-quests-skip'),
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: _starting != null ? null : widget.onSkip,
        child: const Text('Skip'),
      ),
    );
  }
}

/// One quest: its kind, title, summary and who is in it, tappable.
class _QuestCard extends StatelessWidget {
  const _QuestCard({
    required this.quest,
    required this.busy,
    required this.disabled,
    required this.onTap,
  });

  final StarterQuest quest;
  final bool busy, disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: StorybookSpacing.small),
      child: Semantics(
        button: true,
        enabled: !disabled,
        label:
            '${quest.label}. ${quest.title}. ${quest.summary} '
            '${quest.heroName} and ${quest.npcName}.',
        onTap: disabled ? null : onTap,
        excludeSemantics: true,
        child: Card(
          key: Key('starter-quest-${quest.id}'),
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: scheme.outlineVariant),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: disabled ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.all(StorybookSpacing.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quest.label, style: theme.textTheme.labelLarge),
                  Text(quest.title, style: theme.textTheme.titleMedium),
                  const SizedBox(height: StorybookSpacing.small),
                  Text(quest.summary, style: theme.textTheme.bodyMedium),
                  const SizedBox(height: StorybookSpacing.small),
                  Text(
                    'You play ${quest.heroName}. With ${quest.npcName}.',
                    style: theme.textTheme.bodySmall,
                  ),
                  if (busy) ...[
                    const SizedBox(height: StorybookSpacing.small),
                    const LinearProgressIndicator(
                      semanticsLabel: 'Starting the quest',
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
