import 'dart:convert';

import 'package:file_picker/file_picker.dart' show PlatformFile;
import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show maxCampaignNpcs;
import '../services/campaigns/campaign_cast_service.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_import_service.dart';
import '../services/characters/lorebook_review.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_setup_page.dart';
import 'widgets/messages.dart';

/// A campaign's other NPCs, besides its primary NPC.
///
/// With Advanced features on, the player adds a saved NPC or a new one,
/// edits one, or removes one from the campaign. With them off (#436), the
/// page lists the other NPCs and imports one more with **Add NPC card**,
/// the import-only character step (#433), up to [maxCampaignNpcs] NPCs
/// counting the primary NPC.
class CampaignCastPage extends StatefulWidget {
  const CampaignCastPage(
      {required this.campaignId,
      required this.cast,
      this.advancedFeatures = true,
      this.pickFile,
      super.key});

  final String campaignId;
  final CampaignCastService cast;

  /// Whether the advanced features are shown (#430, ADR-013). The full app
  /// by default. Simple mode passes false: the page only lists the NPCs and
  /// adds NPC cards (#436). Passed to each [CharacterSetupPage].
  final bool advancedFeatures;

  /// Picks a card file for **Add NPC card** with Advanced features off;
  /// null uses the platform's file picker. Tests pass their own.
  final Future<PlatformFile?> Function()? pickFile;

  @override
  State<CampaignCastPage> createState() => _CampaignCastPageState();
}

class _CampaignCastPageState extends State<CampaignCastPage> {
  CampaignCast? _view;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final view = await widget.cast.load(widget.campaignId);
      if (!mounted) return;
      setState(() {
        _view = view;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _view = null;
        _error = _describe(error);
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _describe(Object error) => switch (error) {
        // Simple mode cannot rename a character, so it says what #432 says.
        CastNameClash(:final name) when !widget.advancedFeatures =>
          CharacterImportService.nameTaken(name),
        CastException(:final message) => message,
        _ => describeFailure('That did not work', error),
      };

  /// Runs [change], then shows what went wrong or reloads.
  Future<void> _change(Future<void> Function() change) async {
    try {
      await change();
    } catch (error) {
      if (mounted) context.showMessage(_describe(error));
      return;
    }
    if (mounted) await _load();
  }

  /// Offers the saved NPCs that can join, and a new one.
  Future<void> _add(CampaignCast view) async {
    final choice = await showDialog<Object>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Add an NPC'),
        children: [
          for (final candidate in view.candidates)
            SimpleDialogOption(
              key: Key('cast-candidate-${candidate.json['id']}'),
              onPressed: () => Navigator.of(context).pop(candidate),
              child: Text('${candidate.json['name']}'),
            ),
          SimpleDialogOption(
            key: const Key('cast-new'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Create a new NPC'),
          ),
        ],
      ),
    );
    if (!mounted || choice == null) return;
    final SavedCharacter? character = choice is SavedCharacter
        ? choice
        : await Navigator.of(context).push<SavedCharacter>(MaterialPageRoute(
            builder: (_) => CharacterSetupPage(
                campaignStore: widget.cast.characters,
                role: CharacterRole.npc,
                roleLabel: 'NPC',
                generator: widget.cast.generatorFor(widget.campaignId),
                repairer: widget.cast.repairerFor(widget.campaignId),
                lorebookSuggester:
                    widget.cast.lorebookSuggesterFor(widget.campaignId),
                narrative: _view?.narrative ?? false,
                title: 'New NPC',
                attachLabel: 'Add to campaign',
                advancedFeatures: widget.advancedFeatures)));
    if (character == null || !mounted) return;
    await _change(() =>
        widget.cast.add(widget.campaignId, character.json['id'] as String));
  }

  /// Imports an NPC card with the import-only step and adds it (Advanced
  /// features off, #436). A card that cannot join stays on the device.
  Future<void> _addCard(CampaignCast view) async {
    final character = await Navigator.of(context).push<SavedCharacter>(
        MaterialPageRoute(
            builder: (_) => CharacterSetupPage(
                campaignStore: widget.cast.characters,
                role: CharacterRole.npc,
                roleLabel: 'NPC',
                narrative: view.narrative,
                title: 'Add NPC card',
                advancedFeatures: false,
                lorebookSuggester:
                    widget.cast.lorebookSuggesterFor(widget.campaignId),
                pickFile: widget.pickFile)));
    if (character == null || !mounted) return;
    await _change(() => widget.cast.add(
        widget.campaignId, character.json['id'] as String,
        countMainNpc: true));
  }

  /// Edits [member]. A changed review of its lorebook's places (#356)
  /// copies them into this campaign.
  Future<void> _edit(CastNpc member) async {
    final before = StoredLorebookReview.of(member.character.json)?.toJson();
    final saved = await Navigator.of(context).push<SavedCharacter>(
        MaterialPageRoute(
            builder: (_) => CharacterSetupPage(
                campaignStore: widget.cast.characters,
                role: CharacterRole.npc,
                roleLabel: 'NPC',
                generator: widget.cast.generatorFor(widget.campaignId),
                repairer: widget.cast.repairerFor(widget.campaignId),
                lorebookSuggester:
                    widget.cast.lorebookSuggesterFor(widget.campaignId),
                initial: member.character.json,
                narrative: _view?.narrative ?? false,
                title: 'Edit ${member.name}',
                attachLabel: 'Save character',
                advancedFeatures: widget.advancedFeatures)));
    if (saved == null || !mounted) return;
    final after = StoredLorebookReview.of(saved.json)?.toJson();
    if (after != null && jsonEncode(after) != jsonEncode(before)) {
      await _change(
          () => widget.cast.copyCardLorebook(widget.campaignId, member.id));
    } else {
      await _load();
    }
  }

  Future<void> _remove(CastNpc member) async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Remove ${member.name}?'),
        content: Text('${member.name} leaves this campaign\'s story. The '
            'character stays on this device, and what the campaign recorded '
            'about them is kept in case they join again.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove')),
        ],
      ),
    );
    if ((remove ?? false) && mounted) {
      await _change(() => widget.cast.remove(widget.campaignId, member.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = _view;
    final (left, right) = _loading
        ? (const [Center(child: CircularProgressIndicator())], const <Widget>[])
        : view == null
            ? (
                [
                  Column(mainAxisSize: MainAxisSize.min, children: [
                    ErrorText(_error ?? 'The NPCs could not be loaded.',
                        key: const Key('cast-error')),
                    const SizedBox(height: StorybookSpacing.medium),
                    FilledButton(
                        onPressed: _load, child: const Text('Try again')),
                  ]),
                ],
                const <Widget>[],
              )
            : _cast(view);
    return OpenBook.pages(
      title: 'Campaign NPCs',
      actions: [
        IconButton(
            onPressed: _loading ? null : _load,
            tooltip: 'Reload NPCs',
            icon: const Icon(Icons.refresh)),
      ],
      left: left,
      right: right,
    );
  }

  /// The intro on the left page; the NPCs and "Add an NPC" on the right,
  /// or "Add NPC card" with Advanced features off (#436).
  (List<Widget>, List<Widget>) _cast(CampaignCast view) {
    final theme = Theme.of(context);
    final advanced = widget.advancedFeatures;
    final full = advanced ? view.isFull : view.isFullCountingMainNpc;
    final primary = view.primaryNpcName.isEmpty
        ? 'The primary NPC'
        : 'The primary NPC, ${view.primaryNpcName},';
    const others = 'Other NPCs join the story when it calls for them; those '
        'the current scene names are described to the narrator in more detail.';
    return (
      [
        Text(
            view.hasPrimaryNpc
                ? '$primary is in every scene. $others'
                // A simple-mode campaign may have no primary NPC (#432).
                : 'This campaign has no main NPC. $others',
            key: const Key('cast-intro'),
            style: theme.textTheme.bodyMedium),
        // Separates the intro from the NPCs when they share one page.
        const SizedBox(height: StorybookSpacing.medium),
      ],
      [
        if (view.members.isEmpty)
          const Text('This campaign has no other NPCs yet.',
              key: Key('cast-empty')),
        for (final member in view.members)
          ListTile(
            key: Key('cast-member-${member.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(member.name),
            subtitle: member.status == null ? null : Text(member.status!),
            // Edit and Remove are Advanced features (#436).
            trailing: !advanced
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    IconButton(
                        tooltip: 'Edit ${member.name}',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _edit(member)),
                    IconButton(
                        tooltip: 'Remove ${member.name}',
                        icon: const Icon(Icons.person_remove_outlined),
                        onPressed: () => _remove(member)),
                  ]),
          ),
        const SizedBox(height: StorybookSpacing.medium),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('cast-add'),
            onPressed: full
                ? null
                : advanced
                    ? () => _add(view)
                    : () => _addCard(view),
            icon: const Icon(Icons.person_add_alt_outlined),
            label: Text(advanced ? 'Add an NPC' : 'Add NPC card'),
          ),
        ),
        if (full)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: Text(
                advanced
                    ? 'A campaign can have at most $maxCampaignNpcs other NPCs.'
                    : 'A campaign can have at most $maxCampaignNpcs NPCs.',
                style: theme.textTheme.bodySmall),
          ),
      ],
    );
  }
}
