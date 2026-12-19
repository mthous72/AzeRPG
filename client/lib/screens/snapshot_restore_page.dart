import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show stripSpeakerTags;
import '../services/campaigns/campaign_duplicator.dart';
import '../services/campaigns/campaign_store.dart';
import '../services/portable/safety_copies.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'safety_copies_page.dart' show confirmWithoutSafetyCopy;
import 'widgets/confirm_dialog.dart';

/// The longest action a bookmark quotes, in characters (#550).
const snapshotActionLength = 80;

/// [action] as a bookmark quotes it: on one line, at most
/// [snapshotActionLength] characters, ellipsized, in quotes (#550).
String snapshotActionExcerpt(String action) {
  final line = action.trim().replaceAll(RegExp(r'\s+'), ' ');
  final chars = line.characters;
  final shown = chars.length <= snapshotActionLength
      ? line
      : '${chars.take(snapshotActionLength - 1).toString().trimRight()}…';
  return '“$shown”';
}

/// What a bookmark calls [snapshot]'s point in the story: "turn 3", or
/// "before the first turn" when it has no turn (#550).
String _point(CampaignSnapshot snapshot) =>
    snapshot.hasTurn ? 'turn ${snapshot.sequence}' : 'before the first turn';

class SnapshotRestorePage extends StatefulWidget {
  const SnapshotRestorePage({
    required this.campaignId,
    required this.campaignStore,
    this.safetyCopies,
    this.duplicator,
    super.key,
  });

  final String campaignId;
  final CampaignStore campaignStore;

  /// Branches the campaign from a bookmark as a new campaign (#563). Null
  /// hides Branch.
  final CampaignDuplicator? duplicator;

  /// Keeps a safety copy before each restore (#562). Null keeps none.
  final SafetyCopies? safetyCopies;

  @override
  State<SnapshotRestorePage> createState() => _SnapshotRestorePageState();
}

class _SnapshotRestorePageState extends State<SnapshotRestorePage> {
  late Future<List<CampaignSnapshot>> _snapshots;
  String? _message;
  bool _isRestoring = false;

  @override
  void initState() {
    super.initState();
    _snapshots = widget.campaignStore.listSnapshots(widget.campaignId);
  }

  Future<void> _restore(CampaignSnapshot snapshot) async {
    final confirmed = await confirm(
      context,
      dialogKey: const ValueKey('restore-snapshot'),
      title: 'Restore snapshot?',
      message:
          'This will replace the current campaign state with the state '
          "${snapshot.hasTurn ? 'at ' : ''}${_point(snapshot)}.",
      confirmLabel: 'Restore',
      filledConfirm: true,
    );
    if (!mounted || confirmed != true || _isRestoring) return;
    setState(() {
      _isRestoring = true;
      _message = null;
    });
    try {
      // The later turns go: a safety copy keeps them first (#562).
      var copied = false;
      if (widget.safetyCopies case final safety?) {
        try {
          await safety.keep([widget.campaignId], SafetyCopyReason.restore);
          copied = true;
        } on SafetyCopyException catch (error) {
          if (!mounted ||
              !await confirmWithoutSafetyCopy(
                context,
                action: 'Restore',
                reason: error.message,
              )) {
            if (mounted) setState(() => _message = 'Nothing was restored.');
            return;
          }
        }
      }
      await widget.campaignStore.restoreSnapshot(
        campaignId: widget.campaignId,
        snapshotId: snapshot.id,
      );
      if (mounted) {
        setState(() {
          _message = [
            'Restored to ${_point(snapshot)}.',
            if (copied) SafetyCopies.whereMessage,
          ].join(' ');
          // Snapshots after the restored turn are gone; reload the list.
          _snapshots = widget.campaignStore.listSnapshots(widget.campaignId);
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _message = describeFailure('Restore failed', error));
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  /// Starts a new campaign from [snapshot]: the story up to it, and the
  /// state it kept (#563). This campaign is unchanged.
  Future<void> _branch(
    CampaignDuplicator duplicator,
    CampaignSnapshot snapshot,
  ) async {
    if (_isRestoring) return;
    setState(() {
      _isRestoring = true;
      _message = null;
    });
    try {
      final branch = await duplicator.branch(
        widget.campaignId,
        sequence: snapshot.sequence,
      );
      if (mounted) {
        setState(
          () => _message =
              'Started "${branch.title}". This campaign '
              'is unchanged.',
        );
      }
    } on CampaignApiException catch (error) {
      if (mounted) setState(() => _message = error.message);
    } catch (error) {
      if (mounted) {
        setState(() => _message = describeFailure('Branch failed', error));
      }
    } finally {
      if (mounted) setState(() => _isRestoring = false);
    }
  }

  /// [time] in the reader's own words: "Monday, December 7, 2026 · 7:00 AM".
  static String _when(BuildContext context, DateTime time) {
    final local = time.toLocal();
    final words = MaterialLocalizations.of(context);
    final clock = words.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return '${words.formatFullDate(local)} · $clock';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return FutureBuilder<List<CampaignSnapshot>>(
      future: _snapshots,
      builder: (context, snapshot) => OpenBook.pages(
        title: 'Restore snapshot',
        left: [
          Text(
            'Every turn leaves a bookmark. Restoring one puts the campaign '
            'back as it was at that turn; the bookmarks after it are '
            'removed.${widget.duplicator == null ? '' : ' Branching '
                      'starts a new campaign from it instead, and keeps this '
                      'one as it is.'}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          // Separates the intro from the bookmarks when they share one page.
          const SizedBox(height: StorybookSpacing.medium),
        ],
        right: _bookmarks(context, snapshot, colors),
        footer: _message == null
            ? null
            : Semantics(
                liveRegion: true,
                child: Material(
                  color: colors.secondaryContainer,
                  borderRadius: const BorderRadius.all(StorybookRadii.small),
                  child: Padding(
                    padding: const EdgeInsets.all(StorybookSpacing.medium),
                    child: Text(
                      _message!,
                      style: TextStyle(color: colors.onSecondaryContainer),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  /// One bookmark per snapshot, or what stands in for them.
  List<Widget> _bookmarks(
    BuildContext context,
    AsyncSnapshot<List<CampaignSnapshot>> snapshot,
    ColorScheme colors,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const [Center(child: CircularProgressIndicator())];
    }
    if (snapshot.hasError) {
      return [
        Text(describeFailure('Unable to load snapshots', snapshot.error!)),
      ];
    }
    final snapshots = snapshot.data ?? const <CampaignSnapshot>[];
    if (snapshots.isEmpty) {
      return const [Text('No snapshots have been created yet.')];
    }
    // Newest first (#550).
    final newestFirst = [...snapshots]
      ..sort((a, b) => b.sequence.compareTo(a.sequence));
    return [
      for (final item in newestFirst)
        Card(
          child: ListTile(
            leading: Icon(Icons.bookmark, color: colors.primary),
            title: Text(
              item.hasTurn ? 'Turn ${item.sequence}' : 'Before the first turn',
            ),
            subtitle: _excerpt(context, item),
            isThreeLine: item.hasTurn,
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.duplicator case final duplicator?)
                  IconButton(
                    key: Key('branch-${item.id}'),
                    tooltip: item.hasTurn
                        ? 'Branch from turn ${item.sequence}'
                        : 'Branch from before the first turn',
                    icon: const Icon(Icons.call_split),
                    onPressed: _isRestoring
                        ? null
                        : () => _branch(duplicator, item),
                  ),
                FilledButton(
                  onPressed: _isRestoring ? null : () => _restore(item),
                  child: const Text('Restore'),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  /// What happened at [item], from the text the player saw: the action as a
  /// one-line quote (none for the opening scene), up to two lines of
  /// narration, then the date (#550).
  Widget _excerpt(BuildContext context, CampaignSnapshot item) {
    final action = item.playerInput?.trim() ?? '';
    // Paragraph breaks would spend the two lines on blank space.
    final narration = stripSpeakerTags(item.narration ?? '')
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (action.isNotEmpty)
          Text(
            snapshotActionExcerpt(action),
            key: const Key('snapshot-action'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontStyle: FontStyle.italic),
          ),
        if (narration.isNotEmpty)
          Text(
            narration,
            key: const Key('snapshot-narration'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        Text(_when(context, item.createdAt), key: const Key('snapshot-date')),
      ],
    );
  }
}
