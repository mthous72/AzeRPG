import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show JournalEventType;
import '../services/journal/journal_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/director_mode.dart';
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
    super.key,
  });

  final String campaignId;
  final JournalService journal;

  /// What an entry of [eventType] is marked with, or null for a turn where
  /// only the story went on.
  static String? eventLabel(String eventType) => switch (eventType) {
    JournalEventType.beatFinished => 'A beat finished',
    JournalEventType.relationshipMilestone => 'A milestone in the relationship',
    JournalEventType.stateUpdate => 'The NPC changed',
    JournalEventType.ruleResolution => 'A check was rolled',
    _ => null,
  };

  @override
  State<JournalPage> createState() => _JournalPageState();
}

class _JournalPageState extends State<JournalPage> {
  List<JournalItem>? _items;
  bool _director = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final director = await widget.journal.directorMode.isOn(
        widget.campaignId,
      );
      final items = await widget.journal.load(
        widget.campaignId,
        director: director,
      );
      if (!mounted) return;
      setState(() {
        _items = items;
        _director = director;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _items = null;
        _error = error is JournalException
            ? error.message
            : describeFailure('That did not work', error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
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
        ? (const [Center(child: CircularProgressIndicator())], const <Widget>[])
        : items == null
        ? (
            [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorText(
                    _error ?? 'The journal could not be loaded.',
                    key: const Key('journal-error'),
                  ),
                  const SizedBox(height: StorybookSpacing.medium),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ],
            const <Widget>[],
          )
        : _timeline(items);
    return OpenBook.pages(
      title: 'Journal',
      actions: [
        IconButton(
          onPressed: _loading ? null : _load,
          tooltip: 'Reload journal',
          icon: const Icon(Icons.refresh),
        ),
      ],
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
            : [
                if (item.actTitle case final act?) act,
                item.sceneTitle!,
              ].join(' · ');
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
              if (JournalPage.eventLabel(item.eventType) case final label?)
                label,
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
        for (final group in groups.take(split)) ...group,
      ],
      [for (final group in groups.skip(split)) ...group],
    );
  }
}
