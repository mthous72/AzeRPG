import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart';
import '../services/outlines/outline_service.dart';
import '../services/provider_mode.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/director_mode.dart';
import 'widgets/hub_tab_body.dart';
import 'widgets/messages.dart';
import 'widgets/confirm_dialog.dart';

/// A campaign's outline, for the player to review: its acts, scenes and
/// beats, with what the player may know of each. The player can edit a
/// beat's title and summary, change the place a scene is set at, approve
/// the outline, or generate a new one.
///
/// Director notes, and the names of places the player has not found yet,
/// are shown only while the campaign's director mode is on, each marked as
/// director-only. The player turns it on and off here.
class OutlineReviewPage extends StatefulWidget {
  const OutlineReviewPage({
    required this.campaignId,
    required this.outlines,
    this.embedded = false,
    super.key,
  });

  final String campaignId;
  final OutlineService outlines;

  /// Built as a tab of the Story page (#955): a scrolling column, not an
  /// open book.
  final bool embedded;

  /// Recorded as the reason when the player approves an outline.
  static const approvedReason = 'Approved by the player.';

  @override
  State<OutlineReviewPage> createState() => _OutlineReviewPageState();
}

class _OutlineReviewPageState extends State<OutlineReviewPage> {
  static const _modeLabels = {
    OutlineMode.guided: 'Guided',
    OutlineMode.freeform: 'Freeform',
    OutlineMode.surpriseMe: 'Surprise me',
  };

  static const _modeHelp = {
    OutlineMode.guided: 'Follows your brief and the sizes below closely.',
    OutlineMode.freeform:
        'Takes your brief as the main idea and fills in '
        'the rest.',
    OutlineMode.surpriseMe:
        'Adds twists you did not ask for that still fit '
        'the campaign.',
  };

  final _brief = TextEditingController();
  String _mode = OutlineMode.guided;
  int _acts = 1;
  int _scenes = 2;
  int _beats = 3;

  CampaignOutlines? _data;
  bool _loading = true;

  /// Whether the campaign's director mode is on.
  bool _director = false;
  bool _formOpen = false;

  /// What is being done, such as "Generating…" or "Writing act 2 of 3…"
  /// (#412), or null when idle.
  String? _working;
  String? _error;

  /// The provider that writes the outline, when it is known (#541).
  String? _providerName;

  bool get _direct => widget.outlines.mode == ProviderMode.direct;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _brief.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await widget.outlines.load(widget.campaignId);
      final director = await widget.outlines.directorMode.isOn(
        widget.campaignId,
      );
      final providerName = await widget.outlines.providerName(
        widget.campaignId,
      );
      if (!mounted) return;
      setState(() {
        _data = data;
        _director = director;
        _providerName = providerName;
        _error = null;
      });
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _describe(Object error) => error is OutlineException
      ? error.message
      : describeFailure('That did not work', error);

  /// Runs [action] with [label] shown and the buttons off. An outline that
  /// is gone (a snapshot was restored, say) reloads what is there now.
  Future<void> _run(String label, Future<void> Function() action) async {
    setState(() {
      _working = label;
      _error = null;
    });
    try {
      await action();
    } on OutlineException catch (error) {
      if (!mounted) return;
      if (error.code == OutlineException.outlineNotFound) await _load();
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  /// The page's data with [latest] as the newest outline. The approved
  /// version and the places are kept unless given.
  CampaignOutlines _withLatest(
    OutlineDraft latest, {
    int? approvedVersion,
    List<Location>? places,
  }) => CampaignOutlines(
    latest: latest,
    approvedVersion: approvedVersion ?? _data?.approvedVersion,
    places: places ?? _data?.places ?? const [],
  );

  Future<void> _setDirector(bool on) async {
    try {
      await widget.outlines.directorMode.set(widget.campaignId, on: on);
      if (mounted) setState(() => _director = on);
    } catch (error) {
      if (mounted) setState(() => _error = _describe(error));
    }
  }

  /// [notes] marked as director-only, or nothing when director mode is
  /// off or there are none.
  List<Widget> _directorNotes(String notes, List<PossibleOutcome> outcomes) => [
    if (_director) ...[
      if (notes.trim().isNotEmpty) DirectorOnly(notes.trim()),
      for (final outcome in outcomes)
        if (outcome.directorNotes.trim().isNotEmpty)
          DirectorOnly(
            'if "${outcome.label}": '
            '${outcome.directorNotes.trim()}',
          ),
    ],
  ];

  Future<void> _generate() async {
    if (_brief.text.trim().isEmpty) {
      setState(() => _error = 'Describe the campaign you want in the brief.');
      return;
    }
    await _run('Generating…', () async {
      final draft = await widget.outlines.generate(
        widget.campaignId,
        {
          'mode': _mode,
          'brief': _brief.text.trim(),
          'act_count': _acts,
          'scenes_per_act': _scenes,
          'beats_per_scene': _beats,
        },
        onProgress: (act, total) {
          if (mounted) setState(() => _working = 'Writing act $act of $total…');
        },
      );
      // Generating can add places, so they are read again.
      final places = (await widget.outlines.load(widget.campaignId)).places;
      if (!mounted) return;
      setState(() {
        _data = _withLatest(draft, places: places);
        _formOpen = false;
      });
      context.showMessage(
        'Outline version ${draft.version} is ready to '
        'review.',
      );
    });
  }

  /// Opens the form with the sizes and brief of [outline].
  void _regenerate(OutlineDraft outline) {
    final scenes = {for (final scene in outline.scenes) scene.id: scene};
    final firstAct = outline.acts.first;
    final firstScene = scenes[firstAct.sceneIds.firstOrNull];
    setState(() {
      _brief.text = outline.brief;
      _mode = outline.mode;
      // An outline saved with more acts (before #410) regenerates with the most
      // allowed.
      _acts = outline.acts.length.clamp(1, maxOutlineActs);
      _scenes = firstAct.sceneIds.length.clamp(1, 8);
      _beats = (firstScene?.beatIds.length ?? 3).clamp(1, 12);
      _formOpen = true;
      _error = null;
    });
  }

  Future<void> _approve(OutlineDraft outline) async {
    final inPlay = _data?.approvedVersion;
    if (inPlay != null && inPlay != outline.version) {
      final confirmed = await confirm(
        context,
        dialogKey: const ValueKey('replace-outline'),
        title: 'Replace the outline in play?',
        message:
            'The campaign is being played by version $inPlay. '
            'Approving version ${outline.version} replaces it, and play '
            'continues from the first beat of the new outline.',
        confirmLabel: 'Approve',
        filledConfirm: true,
      );
      if (confirmed != true || !mounted) return;
    }
    await _run('Approving…', () async {
      final approved = await widget.outlines.review(
        widget.campaignId,
        outline.version,
        accept: true,
        reason: OutlineReviewPage.approvedReason,
      );
      if (!mounted) return;
      setState(
        () => _data = _withLatest(approved, approvedVersion: approved.version),
      );
      final start = outlinePosition(approved);
      context.showMessage(
        start == null
            ? 'Outline approved.'
            : 'Outline approved. Play starts at "${start.beat.title}".',
      );
    });
  }

  Future<void> _edit(OutlineDraft outline, Beat beat) async {
    final edit = await showDialog<({String title, String summary})>(
      context: context,
      builder: (_) => _BeatEditDialog(beat: beat),
    );
    if (edit == null || !mounted) return;
    await _run('Saving…', () async {
      final edited = await widget.outlines.editBeat(
        widget.campaignId,
        outline.version,
        beat.id,
        title: edit.title,
        playerSummary: edit.summary,
      );
      if (!mounted) return;
      setState(() => _data = _withLatest(edited));
    });
  }

  /// Lets the player pick the place [scene] of [outline] is set at, and
  /// saves it to the same version.
  Future<void> _changePlace(OutlineDraft outline, Scene scene) async {
    final choice = await showDialog<_PlaceChoice>(
      context: context,
      builder: (_) => _ScenePlaceDialog(
        scene: scene,
        places: _data?.places ?? const [],
        director: _director,
      ),
    );
    if (choice == null || !mounted) return;
    await _run('Saving…', () async {
      final changed = await widget.outlines.setScenePlace(
        widget.campaignId,
        outline.version,
        scene.id,
        choice.placeId,
      );
      if (!mounted) return;
      setState(() => _data = _withLatest(changed));
    });
  }

  /// The line naming the place [scene] is set at, with the button that
  /// changes it. A place the player has not found yet is named only in
  /// director mode.
  Widget _scenePlace(OutlineDraft outline, Scene scene, bool busy) {
    final place = (_data?.places ?? const <Location>[])
        .where((place) => place.id == scene.locationId)
        .firstOrNull;
    final Widget line = place == null
        ? const Text('Place: none')
        : place.playerVisible
        ? Text('Place: ${place.name}')
        : _director
        ? DirectorOnly('Place: ${place.name}')
        : const Text('Place: not found yet');
    return Row(
      key: Key('scene-place-${scene.id}'),
      children: [
        Expanded(child: line),
        IconButton(
          key: Key('scene-place-edit-${scene.id}'),
          tooltip: 'Change place of ${scene.title}',
          icon: const Icon(Icons.place_outlined),
          onPressed: busy ? null : () => _changePlace(outline, scene),
        ),
      ],
    );
  }

  /// Shows [changed], a new version made from [from], and says so. A
  /// version made from the outline in play is the outline in play.
  void _showReshaped(OutlineDraft from, OutlineDraft changed, String what) {
    setState(
      () => _data = _withLatest(
        changed,
        approvedVersion: changed.reviewStatus == OutlineReviewStatus.accepted
            ? changed.version
            : null,
      ),
    );
    context.showMessage(
      '$what Saved as version ${changed.version}; '
      'version ${from.version} is kept.',
    );
  }

  Future<void> _split(OutlineDraft outline, Beat beat) async {
    final added = await showDialog<_NewBeat>(
      context: context,
      builder: (_) => _NewBeatDialog(
        heading: 'Split beat',
        note:
            '"${beat.title}" stays as it is. The new beat follows it in '
            'the scene.',
      ),
    );
    if (added == null || !mounted) return;
    await _run('Saving…', () async {
      final changed = await widget.outlines.splitBeat(
        widget.campaignId,
        outline.version,
        beat.id,
        title: added.title,
        objective: added.objective,
        playerSummary: added.summary,
      );
      if (!mounted) return;
      _showReshaped(outline, changed, 'Beat split.');
    });
  }

  Future<void> _replace(OutlineDraft outline, Beat beat) async {
    final added = await showDialog<_NewBeat>(
      context: context,
      builder: (_) => _NewBeatDialog(
        heading: 'Replace beat',
        note: beat.status == BeatStatus.active
            ? '"${beat.title}" is the current beat. The new beat takes its '
                  'place, and play continues with it.'
            : 'The new beat takes the place of "${beat.title}".',
      ),
    );
    if (added == null || !mounted) return;
    await _run('Saving…', () async {
      final changed = await widget.outlines.replaceBeat(
        widget.campaignId,
        outline.version,
        beat.id,
        title: added.title,
        objective: added.objective,
        playerSummary: added.summary,
      );
      if (!mounted) return;
      _showReshaped(outline, changed, 'Beat replaced.');
    });
  }

  Future<void> _move(
    OutlineDraft outline,
    Beat beat, {
    required bool earlier,
  }) async {
    await _run('Saving…', () async {
      final changed = await widget.outlines.moveBeat(
        widget.campaignId,
        outline.version,
        beat.id,
        earlier: earlier,
      );
      if (!mounted) return;
      _showReshaped(outline, changed, 'Beat moved.');
    });
  }

  /// The menu of what may be done to the shape of [beat], or null when
  /// nothing may.
  Widget? _beatMenu(OutlineDraft outline, Beat beat, bool busy) {
    final edits = beatEdits(outline, beat.id);
    final actions = <String, VoidCallback>{
      if (edits.split) 'Split': () => _split(outline, beat),
      if (edits.replace) 'Replace': () => _replace(outline, beat),
      if (edits.moveEarlier)
        'Move earlier': () => _move(outline, beat, earlier: true),
      if (edits.moveLater)
        'Move later': () => _move(outline, beat, earlier: false),
    };
    if (actions.isEmpty) return null;
    return PopupMenuButton<String>(
      key: Key('beat-menu-${beat.id}'),
      tooltip: 'More for ${beat.title}',
      enabled: !busy,
      onSelected: (chosen) => actions[chosen]?.call(),
      itemBuilder: (_) => [
        for (final label in actions.keys)
          PopupMenuItem(value: label, child: Text(label)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final latest = _data?.latest;
    // The same book in every state, so it keeps its scroll positions.
    final ({List<Widget> left, List<Widget> right}) pages = _loading
        ? (
            left: [const Center(child: CircularProgressIndicator())],
            right: const <Widget>[],
          )
        : _data == null
        ? (
            left: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ErrorText(_error ?? 'The outline could not be loaded.'),
                  const SizedBox(height: StorybookSpacing.medium),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ],
            right: const <Widget>[],
          )
        : latest == null || _formOpen
        ? _form(latest)
        : _outline(latest);
    if (widget.embedded) {
      return hubTabBody(null, [...pages.left, ...pages.right]);
    }
    return OpenBook.pages(
      title: 'Campaign outline',
      left: pages.left,
      right: pages.right,
    );
  }

  Widget _sizeField(
    String label,
    String key,
    int value,
    int max,
    ValueChanged<int> onChanged,
  ) => Row(
    children: [
      Expanded(child: Text(label)),
      DropdownButton<int>(
        key: Key(key),
        value: value,
        items: [
          for (var n = 1; n <= max; n++)
            DropdownMenuItem(value: n, child: Text('$n')),
        ],
        onChanged: _working != null
            ? null
            : (chosen) {
                if (chosen != null) setState(() => onChanged(chosen));
              },
      ),
    ],
  );

  /// The generation form: the brief and the mode on the left page, the
  /// sizes and Generate on the right.
  ({List<Widget> left, List<Widget> right}) _form(OutlineDraft? existing) {
    final theme = Theme.of(context);
    final busy = _working != null;
    return (
      left: [
        Text(
          existing == null
              ? 'This campaign has no outline yet. An outline plans its '
                    'acts, scenes and beats, and guides each turn once you '
                    'approve it.'
              : 'A new outline is saved as the next version for you to '
                    'review. Version ${existing.version} is kept.',
          key: const Key('outline-form-intro'),
        ),
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          key: const Key('outline-brief'),
          controller: _brief,
          enabled: !busy,
          maxLines: 4,
          maxLength: 10000,
          decoration: const InputDecoration(
            labelText: 'Brief',
            helperText: 'What should this campaign be about?',
          ),
        ),
        const SizedBox(height: StorybookSpacing.medium),
        SegmentedButton<String>(
          key: const Key('outline-mode'),
          segments: [
            for (final mode in OutlineMode.values)
              ButtonSegment(value: mode, label: Text(_modeLabels[mode]!)),
          ],
          selected: {_mode},
          onSelectionChanged: busy
              ? null
              : (chosen) => setState(() => _mode = chosen.single),
        ),
        const SizedBox(height: 4),
        Text(_modeHelp[_mode]!, style: theme.textTheme.bodySmall),
        // On one page, the gap before the sizes.
        const SizedBox(height: StorybookSpacing.medium),
      ],
      right: [
        _sizeField(
          'Acts',
          'outline-acts',
          _acts,
          maxOutlineActs,
          (n) => _acts = n,
        ),
        _sizeField(
          'Scenes in each act',
          'outline-scenes',
          _scenes,
          8,
          (n) => _scenes = n,
        ),
        _sizeField(
          'Beats in each scene',
          'outline-beats',
          _beats,
          12,
          (n) => _beats = n,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        Text(
          _direct
              ? 'A model writes the outline one act at a time with your '
                    '${_providerName ?? 'provider\'s'} key. A large outline '
                    'can take a minute or more.'
              : 'Offline mode makes a template outline with no network. Its '
                    'text does not reflect your brief; edit the beats to make '
                    'it yours.',
          key: const Key('outline-mode-note'),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        if (_error case final error?) ErrorText(error),
        // Wraps, so Cancel moves under Generate on a narrow page.
        Wrap(
          spacing: StorybookSpacing.medium,
          runSpacing: StorybookSpacing.small,
          children: [
            FilledButton(
              onPressed: busy ? null : _generate,
              child: Text(_working ?? 'Generate outline'),
            ),
            if (existing != null) ...[
              TextButton(
                onPressed: busy
                    ? null
                    : () => setState(() {
                        _formOpen = false;
                        _error = null;
                      }),
                child: const Text('Cancel'),
              ),
            ],
          ],
        ),
      ],
    );
  }

  static String _statusLine(OutlineDraft outline) =>
      'Version ${outline.version}: '
      '${switch (outline.reviewStatus) {
        OutlineReviewStatus.accepted => 'approved',
        OutlineReviewStatus.rejected => 'rejected',
        _ => 'draft, not yet approved',
      }}';

  String? _playNote(OutlineDraft outline) {
    final inPlay = _data?.approvedVersion;
    if (inPlay == outline.version) {
      return 'The campaign is played by this outline.';
    }
    return inPlay == null
        ? 'Until you approve an outline, none guides play.'
        : 'The campaign is being played by version $inPlay.';
  }

  static String? _beatStatus(Beat beat) => switch (beat.status) {
    BeatStatus.planned => null,
    BeatStatus.active => 'Current beat',
    BeatStatus.completed => 'Completed',
    BeatStatus.skipped => 'Skipped',
    BeatStatus.invalidated => 'No longer applies',
    _ => 'Replaced',
  };

  /// The outline as a table of contents: the overview leads the left page,
  /// then the acts continue onto the right page, split between acts (the
  /// first half, rounded up, on the left). Approve and Regenerate end the
  /// right page.
  ({List<Widget> left, List<Widget> right}) _outline(OutlineDraft outline) {
    final theme = Theme.of(context);
    final busy = _working != null;
    final scenes = {for (final scene in outline.scenes) scene.id: scene};
    final beats = {for (final beat in outline.beats) beat.id: beat};
    final accepted = outline.reviewStatus == OutlineReviewStatus.accepted;
    final blocks = [
      for (final act in outline.acts) _actBlock(outline, act, scenes, beats),
    ];
    final split = (blocks.length + 1) ~/ 2;
    return (
      left: [
        Text(
          _statusLine(outline),
          key: const Key('outline-status'),
          style: theme.textTheme.titleMedium,
        ),
        if (_playNote(outline) case final note?)
          Text(note, key: const Key('outline-play-note')),
        const SizedBox(height: StorybookSpacing.small),
        DirectorModeSwitch(
          value: _director,
          onChanged: busy ? null : _setDirector,
          reveals: "this outline's director notes",
        ),
        Text('Brief: ${outline.brief}'),
        for (final block in blocks.take(split)) ...block,
      ],
      right: [
        for (final block in blocks.skip(split)) ...block,
        const SizedBox(height: StorybookSpacing.medium),
        if (_error case final error?) ErrorText(error),
        Wrap(
          spacing: StorybookSpacing.medium,
          runSpacing: StorybookSpacing.small,
          children: [
            if (!accepted)
              FilledButton(
                onPressed: busy ? null : () => _approve(outline),
                child: Text(
                  _working == 'Approving…' ? 'Approving…' : 'Approve',
                ),
              ),
            OutlinedButton(
              onPressed: busy ? null : () => _regenerate(outline),
              child: const Text('Regenerate'),
            ),
          ],
        ),
      ],
    );
  }

  /// One act as a chapter of the contents: its heading over a rule, its
  /// purpose, then its scenes and their beats set in beneath it. A scene
  /// never leaves its act, nor a beat its scene.
  List<Widget> _actBlock(
    OutlineDraft outline,
    Act act,
    Map<String, Scene> scenes,
    Map<String, Beat> beats,
  ) {
    final theme = Theme.of(context);
    final busy = _working != null;
    return [
      const SizedBox(height: StorybookSpacing.page),
      Semantics(
        header: true,
        child: Text(act.title, style: theme.textTheme.titleLarge),
      ),
      // A contents rule under each chapter.
      Divider(
        height: StorybookSpacing.small,
        color: theme.colorScheme.outlineVariant,
      ),
      if (act.purpose.trim().isNotEmpty) Text(act.purpose),
      for (final scene in [for (final id in act.sceneIds) ?scenes[id]])
        Padding(
          // Scenes and their beats are set in under the act, as in a table
          // of contents.
          padding: const EdgeInsets.only(left: StorybookSpacing.page),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: StorybookSpacing.medium),
              Semantics(
                header: true,
                child: Text(scene.title, style: theme.textTheme.titleMedium),
              ),
              if (scene.objective.trim().isNotEmpty)
                Text('Objective: ${scene.objective}'),
              _scenePlace(outline, scene, busy),
              ..._directorNotes(scene.directorNotes, scene.possibleOutcomes),
              for (final beat in [for (final id in scene.beatIds) ?beats[id]])
                ListTile(
                  key: Key('beat-${beat.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(beat.title),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        [
                          ?_beatStatus(beat),
                          if (beat.playerSummary.trim().isNotEmpty)
                            beat.playerSummary,
                          'Objective: ${beat.objective}',
                        ].join('\n'),
                      ),
                      ..._directorNotes(
                        beat.directorNotes,
                        beat.possibleOutcomes,
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Edit ${beat.title}',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: busy ? null : () => _edit(outline, beat),
                      ),
                      ?_beatMenu(outline, beat, busy),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ];
  }
}

/// The place picked for a scene: [placeId] is null for no place.
typedef _PlaceChoice = ({String? placeId});

/// Picks the place [scene] is set at: no place, a place the player knows,
/// or, in [director] mode, a place the player has not found yet. Pops the
/// choice, or null when cancelled.
class _ScenePlaceDialog extends StatefulWidget {
  const _ScenePlaceDialog({
    required this.scene,
    required this.places,
    required this.director,
  });

  final Scene scene;
  final List<Location> places;
  final bool director;

  @override
  State<_ScenePlaceDialog> createState() => _ScenePlaceDialogState();
}

class _ScenePlaceDialogState extends State<_ScenePlaceDialog> {
  late String? _chosen = widget.scene.locationId;

  List<Location> _sorted(bool visible) => [
    for (final place in widget.places)
      if (place.playerVisible == visible) place,
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  Widget _choice(String? id, String name, {bool hidden = false}) {
    final selected = _chosen == id;
    return ListTile(
      key: Key('scene-place-choice-${id ?? 'none'}'),
      selected: selected,
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
      ),
      title: Text(name),
      subtitle: hidden ? const Text('Director only') : null,
      onTap: () => setState(() => _chosen = id),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Place of ${widget.scene.title}'),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _choice(null, 'No place'),
            for (final place in _sorted(true)) _choice(place.id, place.name),
            if (widget.director)
              for (final place in _sorted(false))
                _choice(place.id, place.name, hidden: true),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('scene-place-save'),
        onPressed: () => Navigator.of(context).pop((placeId: _chosen)),
        child: const Text('Save'),
      ),
    ],
  );
}

/// The text of a beat to add.
typedef _NewBeat = ({String title, String objective, String summary});

/// Asks for the text of a new beat. Pops it, or null when cancelled.
class _NewBeatDialog extends StatefulWidget {
  const _NewBeatDialog({required this.heading, required this.note});

  final String heading;
  final String note;

  @override
  State<_NewBeatDialog> createState() => _NewBeatDialogState();
}

class _NewBeatDialogState extends State<_NewBeatDialog> {
  final _title = TextEditingController();
  final _objective = TextEditingController();
  final _summary = TextEditingController();
  String? _titleError;
  String? _objectiveError;

  @override
  void dispose() {
    _title.dispose();
    _objective.dispose();
    _summary.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    final objective = _objective.text.trim();
    if (title.isEmpty || objective.isEmpty) {
      setState(() {
        _titleError = title.isEmpty ? 'Give the beat a title.' : null;
        _objectiveError = objective.isEmpty
            ? 'Say what the beat is for.'
            : null;
      });
      return;
    }
    Navigator.of(
      context,
    ).pop((title: title, objective: objective, summary: _summary.text.trim()));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.heading),
    content: SizedBox(
      width: 480,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.note, key: const Key('new-beat-note')),
            TextField(
              key: const Key('new-beat-title'),
              controller: _title,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: 'Title of the new beat',
                errorText: _titleError,
              ),
            ),
            TextField(
              key: const Key('new-beat-objective'),
              controller: _objective,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Objective',
                helperText: 'What the beat is for.',
                errorText: _objectiveError,
              ),
            ),
            TextField(
              key: const Key('new-beat-summary'),
              controller: _summary,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Summary (optional)',
                helperText: 'What you may be told about this beat.',
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}

/// Edits a beat's title and what the player may be told of it. Pops the
/// new text, or null when cancelled.
class _BeatEditDialog extends StatefulWidget {
  const _BeatEditDialog({required this.beat});

  final Beat beat;

  @override
  State<_BeatEditDialog> createState() => _BeatEditDialogState();
}

class _BeatEditDialogState extends State<_BeatEditDialog> {
  late final _title = TextEditingController(text: widget.beat.title);
  late final _summary = TextEditingController(text: widget.beat.playerSummary);
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _summary.dispose();
    super.dispose();
  }

  void _save() {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Give the beat a title.');
      return;
    }
    Navigator.of(context).pop((title: title, summary: _summary.text.trim()));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit beat'),
    content: SizedBox(
      width: 480,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('beat-title'),
            controller: _title,
            maxLength: 200,
            decoration: InputDecoration(labelText: 'Title', errorText: _error),
          ),
          TextField(
            key: const Key('beat-summary'),
            controller: _summary,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Summary',
              helperText: 'What you may be told about this beat.',
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save')),
    ],
  );
}
