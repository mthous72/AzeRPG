import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/campaigns/campaign_deleter.dart';
import '../services/campaigns/campaign_model_settings_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/default_models_service.dart';
import '../services/campaigns/house_rules_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/campaigns/campaign_store.dart';
import '../services/journal/journal_service.dart';
import '../services/local_cache.dart';
import '../services/model_router.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/outlines/outline_service.dart';
import '../services/places/places_service.dart';
import '../services/portable/campaign_bundle.dart';
import '../services/portable/campaign_porter.dart';
import '../services/portable/safety_copies.dart';
import '../services/portable/story_exporter.dart';
import '../services/secure_key_store.dart';
import '../services/settings/director_mode_store.dart';
import '../services/settings/story_text_size_store.dart';
import '../services/turn_stream_client.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'campaign_characters_page.dart';
import 'conversation_page.dart';
import 'journal_page.dart';
import 'outline_review_page.dart';
import 'safety_copies_page.dart';
import 'snapshot_restore_page.dart';
import 'widgets/backup_restore.dart' show restoredMessage;
import 'widgets/messages.dart';
import 'widgets/play_style_choice.dart' show playStyleLabel;
import 'widgets/save_file.dart';

export 'widgets/save_file.dart' show SaveBundle, fileNameFor;

class ResumeCampaignPage extends StatefulWidget {
  const ResumeCampaignPage(
      {required this.campaignStore,
      required this.streamClient,
      required this.cache,
      this.porter,
      this.deleter,
      this.safetyCopies,
      this.outlines,
      this.npcState,
      this.journal,
      this.places,
      this.cast,
      this.characters,
      this.playStyle,
      this.contentLimits,
      this.houseRules,
      this.modelSettings,
      this.models,
      this.providers,
      this.keyStore,
      this.textSize,
      this.directorMode,
      this.defaultModels,
      this.story,
      this.pickBundle,
      this.saveBundle,
      this.advancedFeatures = true,
      super.key});
  final CampaignStore campaignStore;
  final TurnStreamClient streamClient;

  /// Where the campaign list and conversations are cached.
  final LocalCacheStore cache;

  /// Exports and imports campaigns. Null hides both.
  final CampaignPorter? porter;

  /// Deletes campaigns. Null hides Delete.
  final CampaignDeleter? deleter;

  /// The safety copies kept before a delete, a snapshot restore or a
  /// Replace import (#562), in both modes. Null keeps none before a restore
  /// or an import, and hides Safety copies.
  final SafetyCopies? safetyCopies;

  /// Opens a campaign's outline. Null hides it.
  final OutlineService? outlines;

  /// Passed to the conversation, which shows the primary NPC's state.
  final NpcStateService? npcState;

  /// Opens a campaign's journal, here and from the conversation. Null
  /// when the journal is not kept on this device, which hides it.
  final JournalService? journal;

  /// Passed to the play screen, which opens the campaign's places.
  final PlacesService? places;

  /// Passed to the conversation, which opens the campaign's other NPCs.
  /// With [characters], each campaign also has Edit characters (#515).
  final CampaignCastService? cast;

  /// Passed to the play screen, which shows the campaign's characters'
  /// sheets (#514). With [cast], each campaign has Edit characters (#515).
  final CampaignCharactersService? characters;

  /// Passed to the play screen, where the campaign's play style changes.
  final PlayStyleService? playStyle;

  /// Passed to the play screen, where the campaign's content limits change.
  final ContentLimitsService? contentLimits;

  /// Passed to the play screen: changes a campaign's house rules (#670).
  final HouseRulesService? houseRules;

  /// Passed to the play screen, where the campaign's model changes.
  final CampaignModelSettingsService? modelSettings;

  /// Passed to the play screen, for choosing the model from OpenRouter's
  /// list.
  final OpenRouterModelCatalog? models;

  /// Passed to [ConversationPage]: the campaign's provider choices (#446).
  final ModelRouter? providers;

  /// Passed to the play screen, which checks an OpenRouter key is saved.
  final SecureKeyStore? keyStore;

  /// Passed to the play screen, where the story text size changes (#418).
  final StoryTextSizeStore? textSize;

  /// Passed to the play screen: each campaign's director mode, for Last
  /// prompt (#471).
  final DirectorModeStore? directorMode;

  /// Passed to the play screen, which says when the campaign's models
  /// differ from the default models (#510).
  final DefaultModelsService? defaultModels;

  /// Exports each campaign's story as Markdown (#548), here and from the
  /// play screen, in both modes. Null hides Export story.
  final StoryExporter? story;

  /// Chooses a file to import; the platform file picker by default.
  final Future<PlatformFile?> Function()? pickBundle;

  /// Saves an export, and a story export here and from the play screen
  /// (#548); the platform save dialog by default.
  final SaveBundle? saveBundle;

  /// Whether the advanced features are shown (#430, ADR-013). The full app
  /// by default. Simple mode passes false, which titles the page Continue
  /// and hides Import, Export all, and each campaign's Export, Outline,
  /// Journal and Restore snapshot, keeping tap to play, Edit characters
  /// (#515), Export story (#548) and Delete (#435).
  /// Passed to the play screen.
  final bool advancedFeatures;

  @override
  State<ResumeCampaignPage> createState() => _ResumeCampaignPageState();
}

class _ResumeCampaignPageState extends State<ResumeCampaignPage> {
  LocalCacheStore get _cache => widget.cache;
  late final _campaignList = CampaignListCache(_cache);
  List<CampaignSummary> _campaigns = [];
  bool _loading = true;
  bool _offline = false;
  bool _working = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final campaigns = await widget.campaignStore.listCampaigns();
      try {
        await _campaignList.save(campaigns);
      } catch (_) {/* Server data remains available. */}
      if (mounted) {
        setState(() {
          _campaigns = campaigns;
          _offline = false;
        });
      }
    } catch (_) {
      var saved = const <CampaignSummary>[];
      try {
        saved = await _campaignList.load();
      } catch (_) {/* Nothing saved to show. */}
      if (mounted) {
        setState(() {
          _campaigns = saved;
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

  Future<bool> _save(String fileName, Uint8List bytes) =>
      saveFile(fileName, bytes,
          dialogTitle: 'Export campaign', save: widget.saveBundle);

  /// Exports [campaign]'s story as Markdown (#548). A cancelled save shows
  /// no message.
  Future<void> _exportStory(StoryExporter story, CampaignSummary campaign) =>
      _whileWorking(() async {
        final message =
            await exportStory(story, campaign.id, save: widget.saveBundle);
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
        final export =
            await porter.exportFile([for (final c in campaigns) c.id]);
        final name = campaigns.length == 1
            ? fileNameFor(campaigns.single.title)
            : fileNameFor('azerpg-campaigns');
        if (!await _save(name, export.bytes)) return;
        if (mounted) {
          _show([
            campaigns.length == 1
                ? 'Exported "${campaigns.single.title}".'
                : 'Exported ${campaigns.length} campaigns.',
            if (export.restorePointsLeftOut) CampaignExport.leftOutMessage,
          ].join(' '));
        }
      } on BundleException catch (error) {
        if (mounted) _show(error.message);
      } catch (_) {
        if (mounted) {
          _show('Could not export. Check where it was being saved '
              'and try again.');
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
              'This file is too large to be an AzeRPG campaign export.');
        }
        final bytes = file.bytes ??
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
            context: context, builder: (_) => ImportConflictDialog(plan: plan));
    if (choices == null || !mounted) return;
    // A replaced campaign is copied first (#562).
    var copied = false;
    if (widget.safetyCopies case final safety?) {
      try {
        copied =
            await _whileWorking(() => safety.keepBeforeImport(plan, choices));
      } on SafetyCopyException catch (error) {
        if (!mounted ||
            !await confirmWithoutSafetyCopy(context,
                action: 'Import', reason: error.message)) {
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
          _show([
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
          ].join(' '));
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
            canExport: widget.porter != null && widget.advancedFeatures,
            keepsCopy: deleter.keepsSafetyCopies));
    if (confirmed != true || !mounted) return;
    // With safety copies, a copy is kept first (#562). One that cannot be
    // made deletes nothing: the player chooses, with nothing working.
    var deleted = await _deleteOnce(deleter, campaign);
    if (deleted case final SafetyCopyException error) {
      if (!mounted ||
          !await confirmWithoutSafetyCopy(context,
              action: 'Delete', reason: error.message) ||
          !mounted) {
        return;
      }
      deleted = await _deleteOnce(deleter, campaign, withoutCopy: true);
    }
    if (deleted == true && mounted) await _load();
  }

  /// Deletes [campaign] with [deleter] and says so. Returns whether it was
  /// deleted, or the [SafetyCopyException] when no copy could be kept.
  Future<Object> _deleteOnce(CampaignDeleter deleter, CampaignSummary campaign,
          {bool withoutCopy = false}) =>
      _whileWorking(() async {
        try {
          await deleter.delete(campaign.id, withoutCopy: withoutCopy);
          await _campaignList.forget(campaign.id);
          if (mounted) {
            _show([
              'Deleted "${campaign.title}".',
              if (deleter.keepsSafetyCopies && !withoutCopy)
                SafetyCopies.whereMessage,
            ].join(' '));
          }
          return true;
        } on SafetyCopyException catch (error) {
          return error;
        } catch (_) {
          if (mounted) {
            _show('Could not delete "${campaign.title}". Nothing was '
                'changed. Try again.');
          }
          return false;
        }
      });

  /// Opens the safety copies (#562); the list is reloaded after, since a
  /// copy may have been brought back.
  Future<void> _openSafetyCopies(SafetyCopies safety) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => SafetyCopiesPage(safetyCopies: safety)));
    if (mounted) await _load();
  }

  /// Asks for a new title for [campaign] and saves it (#547).
  Future<void> _rename(CampaignSummary campaign) async {
    final title = await showDialog<String>(
        context: context,
        builder: (_) => RenameCampaignDialog(title: campaign.title));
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
          _show('Could not rename "${campaign.title}". Nothing was changed. '
              'Try again.');
        }
      }
      return false;
    });
    if (renamed && mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final advanced = widget.advancedFeatures;
    // Simple mode hides export and import (#435).
    final portable = widget.porter != null && advanced;
    final idle = !_loading && !_working;
    return OpenBook.pages(
      title: advanced ? 'Resume campaign' : 'Continue',
      actions: [
        if (portable) ...[
          IconButton(
              onPressed: idle ? _import : null,
              tooltip: 'Import campaigns',
              icon: const Icon(Icons.file_open_outlined)),
          IconButton(
              onPressed: idle && _campaigns.isNotEmpty
                  ? () => _export(_campaigns)
                  : null,
              tooltip: 'Export all campaigns',
              icon: const Icon(Icons.save_alt)),
        ],
        if (widget.safetyCopies case final safety?)
          IconButton(
              key: const Key('safety-copies'),
              onPressed: idle ? () => _openSafetyCopies(safety) : null,
              tooltip: 'Safety copies',
              icon: const Icon(Icons.restore_from_trash_outlined)),
        IconButton(
            onPressed: idle ? _load : null,
            tooltip: 'Refresh campaigns',
            icon: const Icon(Icons.refresh)),
      ],
      footer: _working
          ? const LinearProgressIndicator(
              semanticsLabel: 'Working on campaigns')
          : null,
      left: _loading
          ? const [Center(child: CircularProgressIndicator())]
          : [
              Text('Choose a campaign to continue where you left off.',
                  style: Theme.of(context).textTheme.bodyMedium),
              if (_offline)
                const Text('Could not load campaigns from this device — '
                    'showing the last saved list'),
              // Separates the intro from the campaigns when they share one
              // page.
              const SizedBox(height: StorybookSpacing.medium),
            ],
      right: _loading
          ? const []
          : [
              if (_campaigns.isEmpty)
                Text(portable
                    ? 'No saved campaigns found. Import one to '
                        'continue it here.'
                    : 'No saved campaigns found.'),
              for (final campaign in _campaigns)
                _tile(campaign, idle: idle, portable: portable),
            ],
    );
  }

  Widget _tile(CampaignSummary campaign,
          {required bool idle, required bool portable}) =>
      ListTile(
          title: Text(campaign.title),
          // The actions go under the title, not beside it: beside it, on a
          // phone with every action shown, they left the title one letter
          // wide (#483). Above them, when it was last played, its turns and
          // its cast (#547).
          subtitle:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (campaignDetails(campaign, DateTime.now(),
                    playStyle: widget.advancedFeatures)
                case final details?)
              Text(details, key: Key('campaign-details-${campaign.id}')),
            Wrap(children: [
              // In both modes (#547).
              IconButton(
                  key: Key('rename-${campaign.id}'),
                  tooltip: 'Rename ${campaign.title}',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: idle ? () => _rename(campaign) : null),
              // In both modes (#548).
              if (widget.story case final story?)
                IconButton(
                    key: Key('export-story-${campaign.id}'),
                    tooltip: 'Export story of ${campaign.title}',
                    icon: const Icon(Icons.article_outlined),
                    onPressed:
                        idle ? () => _exportStory(story, campaign) : null),
              if (portable)
                IconButton(
                    tooltip: 'Export ${campaign.title}',
                    icon: const Icon(Icons.save_alt),
                    onPressed: idle ? () => _export([campaign]) : null),
              if (widget.outlines case final outlines?
                  when widget.advancedFeatures)
                IconButton(
                    tooltip: 'Outline of ${campaign.title}',
                    icon: const Icon(Icons.account_tree_outlined),
                    onPressed: idle
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => OutlineReviewPage(
                                    campaignId: campaign.id,
                                    outlines: outlines)))
                        : null),
              if (widget.journal case final journal?
                  when widget.advancedFeatures)
                IconButton(
                    tooltip: 'Journal of ${campaign.title}',
                    icon: const Icon(Icons.menu_book_outlined),
                    onPressed: idle
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => JournalPage(
                                    campaignId: campaign.id, journal: journal)))
                        : null),
              if (widget.advancedFeatures)
                IconButton(
                    tooltip: 'Restore snapshot',
                    icon: const Icon(Icons.history),
                    onPressed: idle
                        ? () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                                builder: (_) => SnapshotRestorePage(
                                    campaignId: campaign.id,
                                    campaignStore: widget.campaignStore,
                                    safetyCopies: widget.safetyCopies)))
                        : null),
              // In both modes (#515): it opens the campaign's characters
              // without starting play.
              if ((widget.characters, widget.cast)
                  case (final characters?, final cast?))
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
                                    advancedFeatures: widget.advancedFeatures)))
                        : null),
              if (widget.deleter != null)
                IconButton(
                    tooltip: 'Delete ${campaign.title}',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: idle ? () => _delete(campaign) : null),
            ]),
          ]),
          // Not ListTile(enabled: false), which would grey the title: the
          // disabled buttons show the page is busy (#539).
          onTap: idle ? () => _play(campaign) : null);

  /// Opens [campaign] for play.
  Future<void> _play(CampaignSummary campaign) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => ConversationPage(
              campaignId: campaign.id,
              title: campaign.title,
              streamClient: widget.streamClient,
              cache: _cache,
              outlines: widget.outlines,
              npcState: widget.npcState,
              journal: widget.journal,
              places: widget.places,
              cast: widget.cast,
              characters: widget.characters,
              playStyle: widget.playStyle,
              contentLimits: widget.contentLimits,
              houseRules: widget.houseRules,
              modelSettings: widget.modelSettings,
              models: widget.models,
              providers: widget.providers,
              keyStore: widget.keyStore,
              textSize: widget.textSize,
              directorMode: widget.directorMode,
              defaultModels: widget.defaultModels,
              story: widget.story,
              saveStory: widget.saveBundle,
              playOpening: true,
              advancedFeatures: widget.advancedFeatures)));
}

/// [campaign]'s row details (#547): when it was last played, its turns,
/// with [playStyle] its play style (#668), and its cast, as "Last played
/// today · 12 turns · D&D 5e · Ari, Edrin". Each part is left out when
/// unknown; null when all are. [now] is the current time.
String? campaignDetails(CampaignSummary campaign, DateTime now,
    {bool playStyle = false}) {
  final turns = campaign.turnCount;
  final parts = [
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
                  errorText: _title.isEmpty ? 'Enter a title.' : null),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _save(),
            ),
            const SizedBox(height: StorybookSpacing.small),
            Text(
                'The story model sees the title: it opens the campaign '
                'details sent with each turn.',
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          FilledButton(
              key: const Key('rename-save'),
              onPressed: _title.isEmpty ? null : _save,
              child: const Text('Rename')),
        ],
      );
}

/// Asks whether to delete a campaign for good. Pops true to delete.
class DeleteCampaignDialog extends StatelessWidget {
  const DeleteCampaignDialog(
      {required this.title,
      required this.canExport,
      this.keepsCopy = false,
      super.key});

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
      content: Text([
        'This deletes the campaign and its turns, snapshots, journal, '
            'outline and places from this device.',
        if (keepsCopy)
          'A safety copy is kept for 7 days: Safety copies on this page '
              'brings it back.'
        else
          'It cannot be undone.',
        'Its characters stay on this device.',
        if (canExport && !keepsCopy) 'To keep a copy, export it first.',
      ].join(' ')),
      actions: [
        TextButton(
            key: const Key('delete-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel')),
        FilledButton(
            key: const Key('delete-confirm'),
            style: FilledButton.styleFrom(
                backgroundColor: scheme.error, foregroundColor: scheme.onError),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete')),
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

  static String _explain(PlannedCampaign planned, ImportChoice choice) =>
      switch (choice) {
        ImportChoice.merge => planned.newTurns == 0
            ? 'This device already has every turn; nothing changes.'
            : 'Adds ${planned.newTurns} newer '
                '${planned.newTurns == 1 ? 'turn' : 'turns'} to the campaign '
                'on this device.',
        ImportChoice.newCopy =>
          'Imports a separate copy. The campaign on this device is unchanged.',
        ImportChoice.replace => 'Replaces the campaign on this device, and its '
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
              Text(total == 1
                  ? 'Choose what to do with this campaign.'
                  : 'This file has $total campaigns. Choose what to do with '
                      'the ones this device already has; the rest are added.'),
              for (final planned in widget.plan.conflicts) ...[
                const SizedBox(height: StorybookSpacing.page),
                Semantics(
                    header: true,
                    child: Text(planned.campaign.title,
                        style: theme.textTheme.titleSmall)),
                if (!planned.canMerge)
                  Text(
                      'Merge is not available: the two copies have different '
                      'turns.',
                      style: theme.textTheme.bodySmall),
                const SizedBox(height: StorybookSpacing.small),
                SegmentedButton<ImportChoice>(
                  key: Key('import-choice-${planned.campaign.id}'),
                  segments: [
                    for (final choice in planned.choices)
                      ButtonSegment(value: choice, label: Text(choice.label)),
                  ],
                  selected: {_choices[planned.campaign.id]!},
                  onSelectionChanged: (selected) => setState(
                      () => _choices[planned.campaign.id] = selected.single),
                ),
                const SizedBox(height: 4),
                Text(_explain(planned, _choices[planned.campaign.id]!),
                    style: theme.textTheme.bodySmall),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () => Navigator.of(context).pop(Map.of(_choices)),
            child: const Text('Import')),
      ],
    );
  }
}
