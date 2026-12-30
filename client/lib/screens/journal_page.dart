import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show
        Commitment,
        CommitmentStatus,
        JournalEventType,
        RelationshipStatus,
        WorldClock;
import '../services/journal/journal_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/director_mode.dart';
import 'widgets/hub_tab_body.dart';
import 'widgets/loader.dart';
import 'widgets/messages.dart';

/// A campaign's journal, in order: its timeline. Each turn is one entry,
/// under the scene the campaign was at when it was played.
///
/// It shows what the player did and was told. With the campaign's
/// director mode on, each entry also shows the director's notes on its
/// scene and beat, marked as director only.
class JournalPage extends StatefulWidget {
  const JournalPage({
    required this.campaignId,
    required this.journal,
    this.embedded = false,
    super.key,
  });

  final String campaignId;
  final JournalService journal;

  /// Built as a tab of the Story page (#955): a scrolling column with the
  /// reload button, not an open book.
  final bool embedded;

  /// What an entry of [eventType] is marked with, or null for a turn where
  /// only the story went on.
  static String? eventLabel(String eventType) => switch (eventType) {
    JournalEventType.beatFinished => 'A beat finished',
    JournalEventType.promiseBroken => 'A promise was broken',
    JournalEventType.relationshipMilestone => 'A milestone in the relationship',
    JournalEventType.relationshipSetback => 'A setback in the relationship',
    JournalEventType.relationshipRecovery => 'The relationship is mending',
    JournalEventType.stateUpdate => 'The NPC changed',
    JournalEventType.ruleResolution => 'A check was rolled',
    _ => switch (JournalEventType.statusOf(eventType)) {
      final status? => 'They are now ${RelationshipStatus.words(status)}',
      null => null,
    },
  };

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage>
    with LoaderState<JournalPage, List<JournalItem>> {
  List<JournalItem>? get _items => loaded;
  ({List<Commitment> list, WorldClock clock})? _promises;
  bool _director = false;
  bool get _loading => loading;
  String? get _error => loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() {
    var director = false;
    ({List<Commitment> list, WorldClock clock})? promises;
    return runLoad(
      () async {
        promises = await widget.journal.commitments(widget.campaignId);
        director = await widget.journal.directorMode.isOn(widget.campaignId);
        return widget.journal.load(widget.campaignId, director: director);
      },
      describe: (error) => error is JournalException
          ? error.message
          : describeFailure('That did not work', error),
      onLoaded: (_) {
        _director = director;
        _promises = promises;
      },
    );
  }

  Future<void> _removePromise(Commitment one) async {
    try {
      await widget.journal.removeCommitment(widget.campaignId, one);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(
        error is JournalException
            ? error.message
            : describeFailure('That did not work', error),
      );
      return;
    }
    if (mounted) await _load();
  }

  /// The promises and plans (#1152), the open ones first, each with a button
  /// that removes it.
  List<Widget> _promiseSection(ThemeData theme) {
    final promises = _promises;
    if (promises == null || promises.list.isEmpty) return const [];
    final open = [
      for (final one in promises.list)
        if (one.status == CommitmentStatus.open) one,
    ];
    final closed = [
      for (final one in promises.list)
        if (one.status != CommitmentStatus.open) one,
    ];
    return [
      Padding(
        padding: const EdgeInsets.only(top: StorybookSpacing.large),
        child: Semantics(
          header: true,
          child: Text(
            'Promises and plans',
            key: const Key('journal-promises'),
            style: theme.textTheme.titleLarge,
          ),
        ),
      ),
      for (final one in [...open, ...closed.reversed])
        ListTile(
          key: Key('journal-promise-${one.number}'),
          contentPadding: EdgeInsets.zero,
          title: Text('${one.by} to ${one.to}: ${one.what}'),
          subtitle: Text(switch (one.status) {
            CommitmentStatus.kept => 'Kept',
            CommitmentStatus.broken => 'Broken',
            CommitmentStatus.open => switch (one.dueText(promises.clock)) {
              '' => 'Open',
              final due => 'Due $due',
            },
          }),
          trailing: IconButton(
            key: Key('journal-promise-remove-${one.number}'),
            onPressed: () => _removePromise(one),
            tooltip: 'Remove this promise: ${one.what}',
            icon: const Icon(Icons.close),
          ),
        ),
    ];
  }

  Future<void> _setDirector(bool on) async {
    try {
      await widget.journal.directorMode.set(widget.campaignId, on: on);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(describeFailure('That did not work', error));
      return;
    }
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final (left, right) = _loading
        ? (const [LoadingSpinner()], const <Widget>[])
        : items == null
        ? (
            [
              LoadFailure(
                message: _error ?? 'The journal could not be loaded.',
                errorKey: const Key('journal-error'),
                onRetry: _load,
              ),
            ],
            const <Widget>[],
          )
        : _timeline(items);
    final reload = IconButton(
      onPressed: _loading ? null : _load,
      tooltip: 'Reload journal',
      icon: const Icon(Icons.refresh),
    );
    if (widget.embedded) return hubTabBody(reload, [...left, ...right]);
    return OpenBook.pages(
      title: 'Journal',
      actions: [reload],
      left: left,
      right: right,
    );
  }

  /// The entries as a diary, oldest first, continuing from the left page
  /// onto the right. Each scene heading stays with its entry.
  (List<Widget>, List<Widget>) _timeline(List<JournalItem> items) {
    final theme = Theme.of(context);
    final directorSwitch = DirectorModeSwitch(
      value: _director,
      onChanged: _setDirector,
      reveals: "the director's notes on each entry's scene and beat",
    );
    if (items.isEmpty) {
      return (
        [
          directorSwitch,
          const Padding(
            padding: EdgeInsets.all(StorybookSpacing.large),
            child: Text(
              'Nothing has happened yet. Each turn you play is added '
              'here, in order.',
              key: Key('journal-empty'),
            ),
          ),
        ],
        const <Widget>[],
      );
    }
    String? scene;
    var first = true;
    // One group per entry: its scene heading, if any, the entry and its
    // director's notes, kept together on one page.
    final groups = <List<Widget>>[];
    for (final item in items) {
      final group = <Widget>[];
      // A heading where the scene changes, and where turns stop having one.
      if (first || item.sceneId != scene) {
        final heading = item.sceneTitle == null
            ? (first ? null : 'Not in a scene of the outline')
            : [?item.actTitle, item.sceneTitle!].join(' · ');
        if (heading != null) {
          // A chapter heading, in the book face.
          group.add(
            Padding(
              padding: const EdgeInsets.only(
                top: StorybookSpacing.large,
                bottom: StorybookSpacing.small,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  heading,
                  key: Key('journal-scene-${item.turnId}'),
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ),
          );
        }
      }
      first = false;
      scene = item.sceneId;
      group.add(
        ListTile(
          key: Key('journal-entry-${item.turnId}'),
          contentPadding: EdgeInsets.zero,
          leading: Text('${item.sequence}', style: theme.textTheme.titleMedium),
          title: Text(item.title),
          subtitle: Text(
            [
              if (item.placeName case final place?) 'Place: $place',
              if (item.beatTitle case final beat?) 'Beat: $beat',
              ?JournalPage.eventLabel(item.eventType),
              item.summary,
            ].join('\n'),
          ),
        ),
      );
      if (item.directorNotes.isNotEmpty) {
        group.add(
          Column(
            key: Key('journal-director-${item.turnId}'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final notes in item.directorNotes) DirectorOnly(notes),
            ],
          ),
        );
      }
      groups.add(group);
    }
    final split = (groups.length + 1) ~/ 2;
    return (
      [
        Text(
          'The campaign so far, oldest turn first. To go back to an earlier '
          'turn, restore its snapshot from the campaign list.',
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: StorybookSpacing.small),
        directorSwitch,
        ..._promiseSection(theme),
        for (final group in groups.take(split)) ...group,
      ],
      [for (final group in groups.skip(split)) ...group],
    );
  }
}
