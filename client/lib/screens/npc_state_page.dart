import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show RelationshipBand, RelationshipKind, maxPinnedFacts;
import '../services/npc_state/npc_state_service.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/director_mode.dart';
import 'widgets/guarded_topics_section.dart' show guardedOpensLabel;
import 'widgets/hub_tab_body.dart';
import 'widgets/loader.dart';
import 'widgets/messages.dart';
import 'widgets/relationship_start_choice.dart';

/// What the player may know of a campaign's primary NPC: their goals,
/// knowledge, emotions, relationships, memories and world facts, as the
/// turns so far have left them.
///
/// The NPC's private notes and director-only entries are shown only while
/// the campaign's director mode is on, each marked as director-only. The
/// player turns it on and off here.
///
/// Each campaign fact listed (the NPC's memories and relationships, and the
/// world facts) has a Pin / Unpin button (#487); a hidden one only while
/// director mode is on, as it is listed only then. A pinned fact says
/// whether every prompt sends it or it is over the limit of
/// [maxPinnedFacts], and the left page counts them.
///
/// In a relationship campaign the left page says how the NPC feels about
/// the player character, and lets the player set it to any band (#648),
/// which the next turn plays from.
class NpcStatePage extends StatefulWidget {
  const NpcStatePage({
    required this.campaignId,
    required this.npcState,
    this.embedded = false,
    super.key,
  });

  final String campaignId;
  final NpcStateService npcState;

  /// Whether the page is a tab of the Characters hub (#954): its content
  /// without the book around it.
  final bool embedded;

  /// [value], a score from -1.0 to 1.0, as the player reads it: always
  /// signed, to two places.
  static String score(double value) {
    final text = value.abs().toStringAsFixed(2);
    // A value that rounds to zero has no sign.
    if (double.parse(text) == 0) return '0.00';
    return value < 0 ? '-$text' : '+$text';
  }

  @override
  State<NpcStatePage> createState() => _NpcStatePageState();
}

class _NpcStatePageState extends State<NpcStatePage>
    with LoaderState<NpcStatePage, NpcStateView> {
  NpcStateView? get _view => loaded;
  bool get _loading => loading;
  bool _pinning = false;
  bool _setting = false;
  String? get _error => loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() => runLoad(
    () => widget.npcState.load(widget.campaignId),
    describe: (error) => error is NpcStateException
        ? error.message
        : describeFailure('That did not work', error),
  );

  Future<void> _setDirector(bool on) async {
    try {
      await widget.npcState.directorMode.set(widget.campaignId, on: on);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(describeFailure('That did not work', error));
      return;
    }
    if (mounted) await _load();
  }

  Future<void> _setPinned(FactPin pin) async {
    setState(() => _pinning = true);
    try {
      await widget.npcState.setPinned(
        widget.campaignId,
        pin.factId,
        pinned: !pin.pinned,
      );
    } catch (error) {
      if (!mounted) return;
      context.showMessage(
        error is NpcStateException
            ? error.message
            : describeFailure('That did not work', error),
      );
      return;
    } finally {
      if (mounted) setState(() => _pinning = false);
    }
    if (mounted) await _load();
  }

  /// Sets the relationship to [band] (#648), then shows it.
  Future<void> _setRelationship(String band) async {
    if (band == _view?.relationshipBand) return;
    setState(() => _setting = true);
    try {
      await widget.npcState.setRelationship(widget.campaignId, band);
    } catch (error) {
      if (!mounted) return;
      context.showMessage(
        error is NpcStateException
            ? error.message
            : describeFailure('That did not work', error),
      );
      return;
    } finally {
      if (mounted) setState(() => _setting = false);
    }
    if (!mounted) return;
    await _load();
    if (mounted) {
      context.showMessage('Saved. The next turn plays from it.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final (left, right) = _loading
        ? (const [LoadingSpinner()], const <Widget>[])
        : view == null
        ? (
            [
              LoadFailure(
                message: _error ?? 'The NPC state could not be loaded.',
                errorKey: const Key('npc-error'),
                onRetry: _load,
              ),
            ],
            const <Widget>[],
          )
        : _state(view);
    final reload = IconButton(
      onPressed: _loading ? null : _load,
      tooltip: 'Reload NPC state',
      icon: const Icon(Icons.refresh),
    );
    if (widget.embedded) return hubTabBody(reload, [...left, ...right]);
    return OpenBook.pages(
      title: 'NPC state',
      actions: [reload],
      left: left,
      right: right,
    );
  }

  /// What the player may know on the left page; the director switch and
  /// what is hidden from the player on the right.
  (List<Widget>, List<Widget>) _state(NpcStateView view) {
    final theme = Theme.of(context);
    return (
      [
        Text(
          view.name,
          key: const Key('npc-name'),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: 4),
        Text(
          'What you know of ${view.name}, as the turns so far left it.',
          style: theme.textTheme.bodySmall,
        ),
        if (view.relationshipBand case final band?)
          ..._relationship(view.name, band, view.relationshipKind),
        if (view.pinnedCount > 0) ...[
          const SizedBox(height: 4),
          Text(
            'Pinned facts are sent to the story in every turn, the latest '
            '$maxPinnedFacts at most. ${view.sentPinnedCount} of '
            '${view.pinnedCount} pinned are sent.',
            key: const Key('npc-pins'),
            style: theme.textTheme.bodySmall,
          ),
        ],
        if (view.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.page),
            child: Text(
              'Nothing is recorded yet. A turn played with a model can '
              'change what ${view.name} wants, knows, feels and remembers; '
              'what you may know of it shows here.',
              key: const Key('npc-empty'),
            ),
          ),
        ..._texts('Doing now', 'npc-activity', [?view.currentActivity]),
        ..._texts('Pursuing', 'npc-pursuit', [?view.pursuit]),
        ..._texts('Goals', 'npc-goals', view.goals),
        ..._texts('Knowledge', 'npc-knowledge', view.knowledge),
        ..._scores('Emotions', 'npc-emotions', [
          for (final (:name, :value) in view.emotions)
            (name: name, value: value, pin: null),
        ]),
        ..._scores('Relationships', 'npc-relationships', view.relationships),
        ..._entries('Memories', 'npc-memories', view.memories),
        ..._entries('World facts', 'npc-facts', view.worldFacts),
        // Sets the director switch off from the sections above it when
        // they share one page.
        const SizedBox(height: StorybookSpacing.page),
      ],
      [
        DirectorModeSwitch(
          value: view.director,
          onChanged: _setDirector,
          reveals:
              "${view.name}'s private notes and guarded topics, and the "
              'memories, relationships and world facts hidden from you',
        ),
        ..._directorTexts(
          'Private notes',
          'npc-private-notes',
          view.privateNotes,
        ),
        ..._directorTexts('Guarded topics', 'npc-guarded-topics', [
          for (final (:topic, :guarded) in view.guardedTopics)
            '${topic.topic}: ${guarded ? 'guarded' : 'may come up now'}. '
                '${guardedOpensLabel(topic.opens)}.'
                '${topic.instead.isEmpty ? '' : ' Instead: ${topic.instead}'}',
        ]),
        ..._directorEntries(
          'Hidden relationships',
          'npc-director-relationships',
          [
            for (final item in view.directorRelationships)
              (
                text: '${item.name}: ${NpcStatePage.score(item.value)}',
                pin: item.pin,
              ),
          ],
        ),
        ..._directorEntries(
          'Hidden memories',
          'npc-director-memories',
          view.directorMemories,
        ),
        ..._directorEntries(
          'Hidden world facts',
          'npc-director-facts',
          view.directorWorldFacts,
        ),
      ],
    );
  }

  /// How [name] feels about the player character, in [band], and the
  /// choice that sets it (#648), in words that fit the [kind] (#1147).
  List<Widget> _relationship(String name, String band, String kind) => [
    const SizedBox(height: StorybookSpacing.medium),
    Text(
      '$name ${RelationshipBand.phrase(band, kind: kind)}',
      key: const Key('npc-relationship-status'),
      style: Theme.of(context).textTheme.titleMedium,
    ),
    const SizedBox(height: 4),
    Text(
      'Set how $name feels about you. The story plays from it from '
      'the next turn. Undoing that turn, or restoring an earlier '
      'point, puts back the status from before.',
      style: Theme.of(context).textTheme.bodySmall,
    ),
    const SizedBox(height: 4),
    RelationshipStartChoice(
      value: band,
      title: 'How $name feels about you',
      help: kind == RelationshipKind.open
          ? RelationshipStartChoice.playHelp
          : {
              for (final one in RelationshipBand.values)
                one: '$name ${RelationshipBand.phrase(one, kind: kind)}.',
            },
      enabled: !_setting && !_loading,
      onChanged: (chosen) {
        if (chosen != null) unawaited(_setRelationship(chosen));
      },
    ),
  ];

  List<Widget> _section(String title, String key, List<Widget> rows) => [
    const SizedBox(height: StorybookSpacing.page),
    Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    ),
    const SizedBox(height: 4),
    Column(
      key: Key(key),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: rows,
    ),
  ];

  /// A titled list of [items], or nothing when there are none.
  List<Widget> _texts(String title, String key, List<String> items) =>
      _entries(title, key, [for (final item in items) (text: item, pin: null)]);

  /// A titled list of [items], each campaign fact with its pin, or nothing
  /// when there are none.
  List<Widget> _entries(String title, String key, List<NpcEntry> items) =>
      items.isEmpty
      ? const []
      : _section(title, key, [
          for (final item in items)
            _pinnable(
              item.pin,
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text('• ${item.text}${_pinNote(item.pin)}'),
              ),
            ),
        ]);

  /// A titled list of director-only [items], each marked as such, or
  /// nothing when there are none.
  List<Widget> _directorTexts(String title, String key, List<String> items) =>
      _directorEntries(title, key, [
        for (final item in items) (text: item, pin: null),
      ]);

  /// [_directorTexts] of entries that may be campaign facts with a pin.
  List<Widget> _directorEntries(
    String title,
    String key,
    List<NpcEntry> items,
  ) => items.isEmpty
      ? const []
      : _section(title, key, [
          for (final item in items)
            _pinnable(
              item.pin,
              DirectorOnly('${item.text}${_pinNote(item.pin)}'),
            ),
        ]);

  /// A titled list of scores from -1.0 to 1.0, or nothing when there are
  /// none.
  List<Widget> _scores(String title, String key, List<NpcScoreEntry> items) =>
      items.isEmpty
      ? const []
      : _section(title, key, [
          for (final item in items)
            _pinnable(
              item.pin,
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.name}: '
                        '${NpcStatePage.score(item.value)}'
                        '${_pinNote(item.pin)}',
                      ),
                      const SizedBox(height: 2),
                      ExcludeSemantics(
                        child: LinearProgressIndicator(
                          value: ((item.value + 1) / 2).clamp(0, 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ]);

  /// What an entry's text ends with for its [pin] (#487): whether a pinned
  /// fact is sent, or nothing.
  static String _pinNote(FactPin? pin) => switch (pin) {
    FactPin(pinned: true, sent: true) => ' · pinned',
    FactPin(pinned: true) =>
      ' · pinned, not sent (over the limit of $maxPinnedFacts)',
    _ => '',
  };

  /// [child] with a Pin / Unpin button beside it when it is a campaign
  /// fact ([pin] is not null).
  Widget _pinnable(FactPin? pin, Widget child) {
    if (pin == null) return child;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(child: child),
        IconButton(
          key: Key('pin-${pin.factId}'),
          tooltip: pin.pinned ? 'Unpin' : 'Pin',
          onPressed: _pinning || _loading ? null : () => _setPinned(pin),
          icon: Icon(pin.pinned ? Icons.push_pin : Icons.push_pin_outlined),
        ),
      ],
    );
  }
}
