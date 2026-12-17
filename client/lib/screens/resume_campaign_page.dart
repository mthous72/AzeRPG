import 'dart:async';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_deleter.dart';
import '../services/campaigns/campaign_duplicator.dart';
import '../services/campaigns/campaign_store.dart';
import '../services/portable/campaign_bundle.dart';
import '../services/portable/campaign_porter.dart';
import '../services/portable/safety_copies.dart';
import '../services/portable/story_exporter.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'campaign_characters_page.dart';
import 'journal_page.dart';
import 'outline_review_page.dart';
import 'play_services.dart';
import 'safety_copies_page.dart';
import 'snapshot_restore_page.dart';
import 'widgets/backup_restore.dart' show restoredMessage;
import 'widgets/messages.dart';
import 'widgets/play_style_choice.dart' show playStyleLabel;
import 'widgets/confirm_dialog.dart';
import 'widgets/save_file.dart';
import 'widgets/selection_mode.dart';

export 'play_services.dart' show PlayServices;
export 'widgets/save_file.dart' show SaveBundle, fileNameFor;

class ResumeCampaignPage extends StatefulWidget {
  const ResumeCampaignPage({
    required this.campaignStore,
    required this.play,
    this.porter,
    this.deleter,
    this.duplicator,
    this.safetyCopies,
    this.pickBundle,
    this.saveBundle,
    super.key,
  });
  final CampaignStore campaignStore;

  /// Opens a campaign for play (#573). Its cache keeps the campaign list
  /// too. Its outline, journal, cast and characters services, story
  /// exporter and advanced features also serve this page: each campaign's
  /// Outline, Journal, Edit characters (#515) and Export story (#548), each
  /// hidden when its service is null. With advanced features off (#430,
  /// ADR-013), the page is titled Continue and hides Import, Export all,
  /// and each campaign's Export, Outline, Journal and Restore snapshot,
  /// keeping tap to play, Edit characters, Export story and Delete (#435).
  final PlayServices play;

  /// Exports and imports campaigns. Null hides both.
  final CampaignPorter? porter;

  /// Deletes campaigns. Null hides Delete.
  final CampaignDeleter? deleter;

  /// Duplicates campaigns, in both modes, and branches them from a
  /// bookmark of Restore snapshot (#563). Null hides both.
  final CampaignDuplicator? duplicator;

  /// The safety copies kept before a delete, a snapshot restore or a
  /// Replace import (#562), in both modes. Null keeps none before a restore
  /// or an import, and hides Safety copies.
  final SafetyCopies? safetyCopies;

  /// Chooses a file to import; the platform file picker by default.
  final Future<PlatformFile?> Function()? pickBundle;

  /// Saves an export and a story export from this page (#548); the
  /// platform save dialog by default. The play screen saves with the
  /// [play] services' own.
  final SaveBundle? saveBundle;

  @override
  State<ResumeCampaignPage> createState() => _ResumeCampaignPageState();
}

class _ResumeCampaignPageState extends State<ResumeCampaignPage> {
  List<CampaignSummary> _campaigns = [];
  bool _loading = true;
  bool _offline = false;
  bool _working = false;
  final _selection = SelectionController();

  @override
  void dispose() {
    _selection.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final campaigns = await widget.campaignStore.listCampaigns();
      if (mounted) {
        setState(() {
          _campaigns = campaigns;
          _offline = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _campaigns = const [];
          _offline = true;
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _show(String message) => context.showMessage(message);

  Future<T> _whileWorking<T>(Future<T> Function() action) async {
    setState(() => _working = true);
    try {
      return await action();
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<bool> _save(String fileName, Uint8List bytes) => saveFile(
    fileName,
    bytes,
    dialogTitle: 'Export campaign',
    save: widget.saveBundle,
  );

  /// Exports [campaign]'s story as Markdown (#548). A cancelled save shows
  /// no message.
  Future<void> _exportStory(StoryExporter story, CampaignSummary campaign) =>
      _whileWorking(() async {
        final message = await exportStory(
          story,
          campaign.id,
          save: widget.saveBundle,
        );
        if (message != null && mounted) _show(message);
      });

  Future<PlatformFile?> _pick() async {
    if (widget.pickBundle case final pick?) return pick();
    // Any file type: Android does not filter by a custom extension.
    final result = await FilePicker.platform.pickFiles(withData: true);
    return result?.files.single;
  }

  Future<void> _export(List<CampaignSummary> campaigns) async {
    final porter = widget.porter;
    if (porter == null || campaigns.isEmpty) return;
    await _whileWorking(() async {
      try {
        // A file too large to import again throws before it is saved (#552).
        final export = await porter.exportFile([
          for (final c in campaigns) c.id,
        ]);
        final name = campaigns.length == 1
            ? fileNameFor(campaigns.single.title)
            : fileNameFor('azerpg-campaigns');
        if (!await _save(name, export.bytes)) return;
        if (mounted) {
          _show(
            [
              campaigns.length == 1
                  ? 'Exported "${campaigns.single.title}".'
                  : 'Exported ${campaigns.length} campaigns.',
              if (export.restorePointsLeftOut) CampaignExport.leftOutMessage,
            ].join(' '),
          );
        }
      } on BundleException catch (error) {
        if (mounted) _show(error.message);
      } catch (_) {
        if (mounted) {
          _show(
            'Could not export. Check where it was being saved '
            'and try again.',
          );
        }
      }
    });
  }

  Future<void> _import() async {
    final porter = widget.porter;
    if (porter == null) return;
    final plan = await _whileWorking(() async {
      try {
        final file = await _pick();
        if (file == null) return null;
        if (file.size > CampaignBundle.maxBytes) {
          throw const BundleException(
            'This file is too large to be an AzeRPG campaign export.',
          );
        }
        final bytes =
            file.bytes ??
            (throw const BundleException('This file could not be read.'));
        return await porter.plan(CampaignBundle.decode(bytes));
      } on BundleException catch (error) {
        if (mounted) _show(error.message);
      } catch (_) {
        if (mounted) _show('This file could not be read. Try again.');
      }
      return null;
    });
    if (plan == null || !mounted) return;
    // Nothing is working while the player chooses.
    final choices = plan.conflicts.isEmpty
        ? const <String, ImportChoice>{}
        : await showDialog<Map<String, ImportChoice>>(
            context: context,
            builder: (_) => ImportConflictDialog(plan: plan),
          );
    if (choices == null || !mounted) return;
    // A replaced campaign is copied first (#562).
    var copied = false;
    if (widget.safetyCopies case final safety?) {
      try {
        copied = await _whileWorking(
          () => safety.keepBeforeImport(plan, choices),
        );
      } on SafetyCopyException catch (error) {
        if (!mounted ||
            !await confirmWithoutSafetyCopy(
              context,
              action: 'Import',
              reason: error.message,
            )) {
          return;
        }
      } catch (_) {
        if (mounted) {
          _show('The import failed and nothing was changed. Try again.');
        }
        return;
      }
      if (!mounted) return;
    }
    final imported = await _whileWorking(() async {
      try {
        final result = await porter.apply(plan, choices: choices);
        // A full backup imported here says what a restore says (#560).
        if (mounted && result.backup) {
          _show(restoredMessage(result));
        } else if (mounted) {
          _show(
            [
              result.titles.length == 1
                  ? 'Imported "${result.titles.single}".'
                  : 'Imported ${result.titles.length} campaigns.',
              if (result.settingsImported)
                'Its default campaign settings were saved.',
              if (result.customProvidersAdded.isNotEmpty)
                'Custom providers added: '
                    '${result.customProvidersAdded.join(', ')}. Keys are not '
                    'exported: add any key on the Providers page.',
              if (result.explicitModeMessage case final message?) message,
              if (copied) SafetyCopies.whereMessage,
            ].join(' '),
          );
        }
        return true;
      } catch (_) {
        if (mounted) {
          _show('The import failed and nothing was changed. Try again.');
        }
        return false;
      }
    });
    if (imported && mounted) await _load();
  }

  Future<void> _delete(CampaignSummary campaign) async {
    final deleter = widget.deleter;
    if (deleter == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => DeleteCampaignDialog(
        title: campaign.title,
        canExport: widget.porter != null && widget.play.advancedFeatures,
        keepsCopy: deleter.keepsSafetyCopies,
      ),
    );
    if (confirmed != true || !mounted) return;
    // With safety copies, a copy is kept first (#562). One that cannot be
    // made deletes nothing: the player chooses, with nothing working.
    var deleted = await _deleteOnce(deleter, campaign);
    if (deleted case final SafetyCopyException error) {
      if (!mounted ||
          !await confirmWithoutSafetyCopy(
            context,
            action: 'Delete',
            reason: error.message,
          ) ||
          !mounted) {
        return;
      }
      deleted = await _deleteOnce(deleter, campaign, withoutCopy: true);
    }
    if (deleted == true && mounted) await _load();
  }

  /// Deletes [campaign] with [deleter] and says so. Returns whether it was
  /// deleted, or the [SafetyCopyException] when no copy could be kept.
  Future<Object> _deleteOnce(
    CampaignDeleter deleter,
    CampaignSummary campaign, {
    bool withoutCopy = false,
  }) => _whileWorking(() async {
    try {
      await deleter.delete(campaign.id, withoutCopy: withoutCopy);
      if (mounted) {
        _show(
          [
            'Deleted "${campaign.title}".',
            if (deleter.keepsSafetyCopies && !withoutCopy)
              SafetyCopies.whereMessage,
          ].join(' '),
        );
      }
      return true;
    } on SafetyCopyException catch (error) {
      return error;
    } catch (_) {
      if (mounted) {
        _show(
          'Could not delete "${campaign.title}". Nothing was '
          'changed. Try again.',
        );
      }
      return false;
    }
  });

  /// Deletes the selected campaigns after one confirmation (#810): all of
  /// them with one safety copy, or none.
  Future<void> _deleteSelected() async {
    final deleter = widget.deleter;
    if (deleter == null) return;
    final chosen = [
      for (final campaign in _campaigns)
        if (_selection.isSelected(campaign.id)) campaign,
    ];
    if (chosen.isEmpty) return;
    final keeps = deleter.keepsSafetyCopies;
    final confirmed = await confirm(
      context,
      title: deleteSelectionTitle(chosen.length, 'campaign'),
      message: [
        '${namesSummary([for (final c in chosen) c.title])}.',
        'This deletes ${chosen.length == 1 ? 'it' : 'them'} and the turns, '
            'snapshots, journal, outline and places from this device.',
        if (keeps)
          'A safety copy is kept for 7 days: Safety copies on this page '
              'brings them back.'
        else
          'It cannot be undone.',
        'Their characters stay on this device.',
      ].join(' '),
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      confirmKey: const Key('selection-confirm'),
    );
    if (!confirmed || !mounted) return;
    var deleted = await _deleteAllOnce(deleter, chosen);
    if (deleted case final SafetyCopyException error) {
      if (!mounted ||
          !await confirmWithoutSafetyCopy(
            context,
            action: 'Delete',
            reason: error.message,
          ) ||
          !mounted) {
        return;
      }
      deleted = await _deleteAllOnce(deleter, chosen, withoutCopy: true);
    }
    if (deleted == true) _selection.exit();
    if (mounted) await _load();
  }

  Future<Object> _deleteAllOnce(
    CampaignDeleter deleter,
    List<CampaignSummary> campaigns, {
    bool withoutCopy = false,
  }) => _whileWorking(() async {
    try {
      await deleter.deleteAll([
        for (final c in campaigns) c.id,
      ], withoutCopy: withoutCopy);
      final safety = widget.safetyCopies;
      if (mounted) {
        context.showMessage(
          [
            '${countOf(campaigns.length, 'campaign')} deleted.',
            if (deleter.keepsSafetyCopies && !withoutCopy)
              'Safety copies were kept for 7 days.',
          ].join(' '),
          action: safety != null && deleter.keepsSafetyCopies && !withoutCopy
              ? SnackBarAction(
                  label: 'Safety copies',
                  onPressed: () => _openSafetyCopies(safety),
                )
              : null,
        );
      }
      return true;
    } on SafetyCopyException catch (error) {
      return error;
    } catch (_) {
      if (mounted) {
        _show(
          'Could not delete the campaigns. Nothing was changed. '
          'Try again.',
        );
      }
      return false;
    }
  });

  /// Opens the safety copies (#562); the list is reloaded after, since a
  /// copy may have been brought back.
  Future<void> _openSafetyCopies(SafetyCopies safety) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SafetyCopiesPage(safetyCopies: safety),
      ),
    );
    if (mounted) await _load();
  }

  /// Makes a copy of [campaign] with all of its story (#563); the list
  /// shows it after.
  Future<void> _duplicate(
    CampaignDuplicator duplicator,
    CampaignSummary campaign,
  ) async {
    final copied = await _whileWorking(() async {
      try {
        final copy = await duplicator.duplicate(campaign.id);
        if (mounted) _show('Duplicated as "${copy.title}".');
        return true;
      } on CampaignApiException catch (error) {
        if (mounted) _show(error.message);
      } catch (_) {
        if (mounted) {
          _show(
            'Could not duplicate "${campaign.title}". Nothing was '
            'changed. Try again.',
          );
        }
      }
      return false;
    });
    if (copied && mounted) await _load();
  }

  /// Opens [campaign]'s bookmarks; the list is reloaded after, since a
  /// branch adds a campaign (#563) and a restore changes its turns.
  Future<void> _openSnapshots(CampaignSummary campaign) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SnapshotRestorePage(
          campaignId: campaign.id,
          campaignStore: widget.campaignStore,
          safetyCopies: widget.safetyCopies,
          duplicator: widget.duplicator,
        ),
      ),
    );
    if (mounted) await _load();
  }

  /// Asks for a new title for [campaign] and saves it (#547).
  Future<void> _rename(CampaignSummary campaign) async {
    final title = await showDialog<String>(
      context: context,
      builder: (_) => RenameCampaignDialog(title: campaign.title),
    );
    if (title == null || title == campaign.title || !mounted) return;
    final renamed = await _whileWorking(() async {
      try {
        await widget.campaignStore.renameCampaign(campaign.id, title);
        if (mounted) _show('Renamed to "$title".');
        return true;
      } on CampaignApiException catch (error) {
        if (mounted) _show(error.message);
      } catch (_) {
        if (mounted) {
          _show(
            'Could not rename "${campaign.title}". Nothing was changed. '
            'Try again.',
          );
        }
      }
      return false;
    });
    if (renamed && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final advanced = widget.play.advancedFeatures;
    // Simple mode hides export and import (#435).
    final portable = widget.porter != null && advanced;
    final idle = !_loading && !_working;
    return SelectionScope(
      controller: _selection,
      child: ListenableBuilder(
        listenable: _selection,
        builder: (context, _) => _page(context, advanced, portable, idle),
      ),
    );
  }

  Widget _page(BuildContext context, bool advanced, bool portable, bool idle) {
    return OpenBook.pages(
      title: advanced ? 'Resume campaign' : 'Continue',
      actions: [
        if (widget.deleter != null &&
            !_selection.active &&
            _campaigns.isNotEmpty)
          TextButton.icon(
            key: const Key('campaigns-select'),
            onPressed: idle ? _selection.enter : null,
            icon: const Icon(Icons.checklist),
            label: const Text('Select'),
          ),
        if (portable) ...[
          IconButton(
            onPressed: idle ? _import : null,
            tooltip: 'Import campaigns',
            icon: const Icon(Icons.file_open_outlined),
          ),
          IconButton(
            onPressed: idle && _campaigns.isNotEmpty
                ? () => _export(_campaigns)
                : null,
            tooltip: 'Export all campaigns',
            icon: const Icon(Icons.save_alt),
          ),
        ],
        if (widget.safetyCopies case final safety?)
          IconButton(
            key: const Key('safety-copies'),
            onPressed: idle ? () => _openSafetyCopies(safety) : null,
            tooltip: 'Safety copies',
            icon: const Icon(Icons.restore_from_trash_outlined),
          ),
        IconButton(
          onPressed: idle ? _load : null,
          tooltip: 'Refresh campaigns',
          icon: const Icon(Icons.refresh),
        ),
      ],
      footer: _selection.active
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_working)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Working on campaigns',
                  ),
                SelectionBar(
                  controller: _selection,
                  noun: 'campaign',
                  selectable: [for (final c in _campaigns) c.id],
                  onDelete: idle ? _deleteSelected : () {},
                ),
              ],
            )
          : _working
          ? const LinearProgressIndicator(
              semanticsLabel: 'Working on campaigns',
            )
          : null,
      left: _loading
          ? const [Center(child: CircularProgressIndicator())]
          : [
              Text(
                'Choose a campaign to continue where you left off.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (_offline)
                const Text(
                  'Could not load campaigns from this device — '
                  'showing the last saved list',
                ),
              // Separates the intro from the campaigns when they share one
              // page.
              const SizedBox(height: StorybookSpacing.medium),
            ],
      right: _loading
          ? const []
          : [
              if (_campaigns.isEmpty)
                Text(
                  portable
                      ? 'No saved campaigns found. Import one to '
                            'continue it here.'
                      : 'No saved campaigns found.',
                ),
              for (final campaign in _campaigns)
                _tile(campaign, idle: idle, portable: portable),
            ],
    );
  }

  Widget _tile(
    CampaignSummary campaign, {
    required bool idle,
    required bool portable,
  }) {
    if (_selection.active) return _selectTile(campaign, idle: idle);
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      // A long press (touch) or a right click (desktop) starts selecting
      // (#810).
      onLongPress: widget.deleter == null
          ? null
          : () => _selection.enter(campaign.id),
      onSecondaryTap: widget.deleter == null
          ? null
          : () => _selection.enter(campaign.id),
      child: _fullTile(campaign, idle: idle, portable: portable),
    );
  }

  /// A row while selecting: a checkbox and the details, none of the actions.
  Widget _selectTile(CampaignSummary campaign, {required bool idle}) {
    final details = campaignDetails(
      campaign,
      DateTime.now(),
      playStyle: widget.play.advancedFeatures,
    );
    return ListTile(
      key: Key('campaign-row-${campaign.id}'),
      leading: Checkbox(
        key: Key('campaign-select-${campaign.id}'),
        semanticLabel: 'Select ${campaign.title}',
        value: _selection.isSelected(campaign.id),
        onChanged: idle ? (_) => _selection.toggle(campaign.id) : null,
      ),
      title: Text(campaign.title),
      subtitle: details == null ? null : Text(details),
      onTap: idle ? () => _selection.toggle(campaign.id) : null,
    );
  }

  Widget _fullTile(
    CampaignSummary campaign, {
    required bool idle,
    required bool portable,
  }) => ListTile(
    title: Text(campaign.title),
    // The actions go under the title, not beside it: beside it, on a
    // phone with every action shown, they left the title one letter
    // wide (#483). Above them, when it was last played, its turns and
    // its cast (#547).
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (campaignDetails(
              campaign,
              DateTime.now(),
              playStyle: widget.play.advancedFeatures,
            )
            case final details?)
          Text(details, key: Key('campaign-details-${campaign.id}')),
        Wrap(
          children: [
            // In both modes (#547).
            IconButton(
              key: Key('rename-${campaign.id}'),
              tooltip: 'Rename ${campaign.title}',
              icon: const Icon(Icons.edit_outlined),
              onPressed: idle ? () => _rename(campaign) : null,
            ),
            // In both modes (#548).
            if (widget.play.story case final story?)
              IconButton(
                key: Key('export-story-${campaign.id}'),
                tooltip: 'Export story of ${campaign.title}',
                icon: const Icon(Icons.article_outlined),
                onPressed: idle ? () => _exportStory(story, campaign) : null,
              ),
            if (portable)
              IconButton(
                tooltip: 'Export ${campaign.title}',
                icon: const Icon(Icons.save_alt),
                onPressed: idle ? () => _export([campaign]) : null,
              ),
            if (widget.play.outlines case final outlines?
                when widget.play.advancedFeatures)
              IconButton(
                tooltip: 'Outline of ${campaign.title}',
                icon: const Icon(Icons.account_tree_outlined),
                onPressed: idle
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => OutlineReviewPage(
                            campaignId: campaign.id,
                            outlines: outlines,
                          ),
                        ),
                      )
                    : null,
              ),
            if (widget.play.journal case final journal?
                when widget.play.advancedFeatures)
              IconButton(
                tooltip: 'Journal of ${campaign.title}',
                icon: const Icon(Icons.menu_book_outlined),
                onPressed: idle
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => JournalPage(
                            campaignId: campaign.id,
                            journal: journal,
                          ),
                        ),
                      )
                    : null,
              ),
            if (widget.play.advancedFeatures)
              IconButton(
                tooltip: 'Restore snapshot',
                icon: const Icon(Icons.history),
                onPressed: idle ? () => _openSnapshots(campaign) : null,
              ),
            // In both modes (#515): it opens the campaign's characters
            // without starting play.
            if ((widget.play.characters, widget.play.cast) case (
              final characters?,
              final cast?,
            ))
              IconButton(
                key: Key('edit-characters-${campaign.id}'),
                tooltip: 'Edit characters of ${campaign.title}',
                icon: const Icon(Icons.manage_accounts_outlined),
                onPressed: idle
                    ? () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CampaignCharactersPage(
                            campaignId: campaign.id,
                            title: campaign.title,
                            characters: characters,
                            cast: cast,
                            advancedFeatures: widget.play.advancedFeatures,
                          ),
                        ),
                      )
                    : null,
              ),
            // In both modes (#563).
            if (widget.duplicator case final duplicator?)
              IconButton(
                key: Key('duplicate-${campaign.id}'),
                tooltip: 'Duplicate ${campaign.title}',
                icon: const Icon(Icons.copy_all_outlined),
                onPressed: idle ? () => _duplicate(duplicator, campaign) : null,
              ),
            if (widget.deleter != null)
              IconButton(
                tooltip: 'Delete ${campaign.title}',
                icon: const Icon(Icons.delete_outline),
                onPressed: idle ? () => _delete(campaign) : null,
              ),
          ],
        ),
      ],
    ),
    // Not ListTile(enabled: false), which would grey the title: the
    // disabled buttons show the page is busy (#539).
    onTap: idle ? () => _play(campaign) : null,
  );

  /// Opens [campaign] for play.
  Future<void> _play(CampaignSummary campaign) =>
      widget.play.open(context, campaign.id, title: campaign.title);
}

/// [campaign]'s row details (#547): when it was last played, its turns,
/// with [playStyle] its play style (#668), and its cast, as "Last played
/// today · 12 turns · D&D 5e · Ari, Edrin". Each part is left out when
/// unknown; null when all are. [now] is the current time.
String? campaignDetails(
  CampaignSummary campaign,
  DateTime now, {
  bool playStyle = false,
}) {
  final turns = campaign.turnCount;
  final parts = [
    if (campaign.isGameMaster) 'Directed story',
    if (campaign.lastPlayed case final played?)
      'Last played ${lastPlayedText(played, now)}',
    if (turns != null) '$turns ${turns == 1 ? 'turn' : 'turns'}',
    if (campaign.playStyle case final style? when playStyle)
      playStyleLabel(style),
    if (campaign.cast.isNotEmpty) campaign.cast.join(', '),
  ];
  return parts.isEmpty ? null : parts.join(' · ');
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// [played] relative to [now], by local calendar day (#547): "today",
/// "yesterday", "3 days ago" within a week, else "on 4 Dec 2026".
String lastPlayedText(DateTime played, DateTime now) {
  final local = played.toLocal();
  final day = DateTime.utc(local.year, local.month, local.day);
  final nowLocal = now.toLocal();
  final today = DateTime.utc(nowLocal.year, nowLocal.month, nowLocal.day);
  final days = today.difference(day).inDays;
  return switch (days) {
    <= 0 => 'today',
    1 => 'yesterday',
    < 7 => '$days days ago',
    _ => 'on ${local.day} ${_months[local.month - 1]} ${local.year}',
  };
}

/// Asks for a campaign's new title (#547). Pops the trimmed title, or null
/// when cancelled. A blank title cannot be saved.
class RenameCampaignDialog extends StatefulWidget {
  const RenameCampaignDialog({required this.title, super.key});

  /// The current title.
  final String title;

  @override
  State<RenameCampaignDialog> createState() => _RenameCampaignDialogState();
}

class _RenameCampaignDialogState extends State<RenameCampaignDialog> {
  late final _controller = TextEditingController(text: widget.title);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _title => _controller.text.trim();

  void _save() {
    if (_title.isNotEmpty) Navigator.of(context).pop(_title);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Rename campaign'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('rename-title'),
          controller: _controller,
          autofocus: true,
          decoration: InputDecoration(
            labelText: 'Title',
            errorText: _title.isEmpty ? 'Enter a title.' : null,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => _save(),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Text(
          'The story model sees the title: it opens the campaign '
          'details sent with each turn.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('rename-save'),
        onPressed: _title.isEmpty ? null : _save,
        child: const Text('Rename'),
      ),
    ],
  );
}

/// Asks whether to delete a campaign for good. Pops true to delete.
class DeleteCampaignDialog extends StatelessWidget {
  const DeleteCampaignDialog({
    required this.title,
    required this.canExport,
    this.keepsCopy = false,
    super.key,
  });

  final String title;

  /// Whether to suggest exporting first.
  final bool canExport;

  /// Whether a safety copy is kept (#562), which can bring it back.
  final bool keepsCopy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text('Delete "$title"?'),
      content: Text(
        [
          'This deletes the campaign and its turns, snapshots, journal, '
              'outline and places from this device.',
          if (keepsCopy)
            'A safety copy is kept for 7 days: Safety copies on this page '
                'brings it back.'
          else
            'It cannot be undone.',
          'Its characters stay on this device.',
          if (canExport && !keepsCopy) 'To keep a copy, export it first.',
        ].join(' '),
      ),
      actions: [
        TextButton(
          key: const Key('delete-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('delete-confirm'),
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Delete'),
        ),
      ],
    );
  }
}

/// Asks what to do with each imported campaign that is already on this
/// device. Pops the choices by campaign ID, or null when cancelled.
class ImportConflictDialog extends StatefulWidget {
  const ImportConflictDialog({required this.plan, super.key});

  final ImportPlan plan;

  @override
  State<ImportConflictDialog> createState() => _ImportConflictDialogState();
}

class _ImportConflictDialogState extends State<ImportConflictDialog> {
  late final Map<String, ImportChoice> _choices = {
    for (final c in widget.plan.conflicts) c.campaign.id: c.suggested!,
  };

  static String _explain(
    PlannedCampaign planned,
    ImportChoice choice,
  ) => switch (choice) {
    ImportChoice.merge =>
      planned.newTurns == 0
          ? 'This device already has every turn; nothing changes.'
          : 'Adds ${planned.newTurns} newer '
                '${planned.newTurns == 1 ? 'turn' : 'turns'} to the campaign '
                'on this device.',
    ImportChoice.newCopy =>
      'Imports a separate copy. The campaign on this device is unchanged.',
    ImportChoice.replace =>
      'Replaces the campaign on this device, and its '
          '${planned.localTurns} ${planned.localTurns == 1 ? 'turn' : 'turns'}, '
          'with the imported one.',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = widget.plan.campaigns.length;
    return AlertDialog(
      title: const Text('Campaigns already on this device'),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                total == 1
                    ? 'Choose what to do with this campaign.'
                    : 'This file has $total campaigns. Choose what to do with '
                          'the ones this device already has; the rest are added.',
              ),
              for (final planned in widget.plan.conflicts) ...[
                const SizedBox(height: StorybookSpacing.page),
                Semantics(
                  header: true,
                  child: Text(
                    planned.campaign.title,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                if (!planned.canMerge)
                  Text(
                    'Merge is not available: the two copies have different '
                    'turns.',
                    style: theme.textTheme.bodySmall,
                  ),
                const SizedBox(height: StorybookSpacing.small),
                SegmentedButton<ImportChoice>(
                  key: Key('import-choice-${planned.campaign.id}'),
                  segments: [
                    for (final choice in planned.choices)
                      ButtonSegment(value: choice, label: Text(choice.label)),
                  ],
                  selected: {_choices[planned.campaign.id]!},
                  onSelectionChanged: (selected) => setState(
                    () => _choices[planned.campaign.id] = selected.single,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _explain(planned, _choices[planned.campaign.id]!),
                  style: theme.textTheme.bodySmall,
                ),
              ],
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
          onPressed: () => Navigator.of(context).pop(Map.of(_choices)),
          child: const Text('Import'),
        ),
      ],
    );
  }
}
