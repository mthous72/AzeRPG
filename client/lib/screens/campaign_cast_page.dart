import 'dart:async';

import '../services/picked_file.dart';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show maxCampaignNpcs, maxFollowedNpcs;
import '../services/campaigns/campaign_cast_service.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_import_service.dart';
import '../services/user_messages.dart';
import '../services/starter_characters/starter_character_ids.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'campaign_character_editing.dart';
import 'character_setup_page.dart';
import 'widgets/character_portrait.dart';
import 'widgets/loader.dart';
import 'widgets/messages.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/favorite_star.dart';
import 'widgets/hub_tab_body.dart';
import 'widgets/picker_dialog.dart';

/// A campaign's other NPCs, besides its primary NPC.
///
/// With Advanced features on, the player adds a saved NPC or a new one,
/// edits one, or removes one from the campaign. With them off (#436), the
/// page lists the other NPCs, edits or removes one (#551), and imports one
/// more with **Add NPC card**, the import-only character step (#433), up
/// to [maxCampaignNpcs] NPCs counting the primary NPC. Editing an NPC
/// changes only this campaign's copy (#515). The primary NPC is not in the
/// list, so it cannot be removed.
class CampaignCastPage extends StatefulWidget {
  const CampaignCastPage({
    required this.campaignId,
    required this.cast,
    this.advancedFeatures = true,
    this.pickFile,
    this.embedded = false,
    super.key,
  });

  /// Whether the page is a tab of the Characters hub (#954): its content
  /// without the book around it.
  final bool embedded;

  final String campaignId;
  final CampaignCastService cast;

  /// Whether the advanced features are shown (#430, ADR-013). The full app
  /// by default. Simple mode passes false: the page lists the NPCs, edits
  /// (#515) and removes (#551) them, and adds NPC cards (#436). Passed to each
  /// [CharacterSetupPage].
  final bool advancedFeatures;

  /// Picks a card file for **Add NPC card** with Advanced features off;
  /// null uses the platform's file picker. Tests pass their own.
  final Future<PickedFile?> Function()? pickFile;

  @override
  State<CampaignCastPage> createState() => _CampaignCastPageState();
}

class _CampaignCastPageState extends State<CampaignCastPage>
    with LoaderState<CampaignCastPage, CampaignCast> {
  CampaignCast? get _view => loaded;
  bool get _loading => loading;
  String? get _error => loadError;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() =>
      runLoad(() => widget.cast.load(widget.campaignId), describe: _describe);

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
    // The starred characters come first (#787).
    final favorites = widget.cast.favorites;
    await favorites?.load();
    if (!mounted) return;
    bool isFavorite(SavedCharacter c) =>
        favorites?.isFavorite('${c.json['id']}') ?? false;
    final choice = await showDialog<Object>(
      context: context,
      builder: (context) => SearchablePickerDialog<SavedCharacter>(
        title: 'Add an NPC',
        searchKey: const Key('cast-search'),
        searchLabel: 'Search saved NPCs',
        noMatchesText: 'No saved NPCs match the search.',
        note: const Text('Saved NPCs not already in this campaign.'),
        search: (query) {
          final needle = query.trim().toLowerCase();
          return favoritesFirst([
            for (final candidate in view.candidates)
              if (needle.isEmpty ||
                  candidate.name.toLowerCase().contains(needle))
                candidate,
          ], isFavorite);
        },
        rebuildOn: favorites,
        sectionOf: (candidate) =>
            isStarterCharacterId(candidate.id) && !isFavorite(candidate)
            ? starterCharactersHeading
            : favoriteSection(
                candidate,
                view.candidates,
                isFavorite,
                'All NPCs',
              ),
        leadingRow: (context) => ListTile(
          key: const Key('cast-new'),
          title: const Text('Create a new NPC'),
          onTap: () => Navigator.of(context).pop(true),
        ),
        tileBuilder: (context, candidate) => ListTile(
          key: Key('cast-candidate-${candidate.json['id']}'),
          leading: PortraitScope.maybeOf(context) == null
              ? null
              : CharacterPortrait.of(candidate.json, name: candidate.name),
          title: Text(candidate.name),
          trailing: favorites == null
              ? null
              : FavoriteStar(
                  favorites: favorites,
                  characterId: '${candidate.json['id']}',
                  name: candidate.name,
                ),
          onTap: () => Navigator.of(context).pop(candidate),
        ),
      ),
    );
    if (!mounted || choice == null) return;
    final SavedCharacter? character = choice is SavedCharacter
        ? choice
        : await Navigator.of(context).push<SavedCharacter>(
            MaterialPageRoute(
              builder: (_) => CharacterSetupPage(
                campaignStore: widget.cast.characters,
                role: CharacterRole.npc,
                roleLabel: 'NPC',
                generator: widget.cast.generatorFor(widget.campaignId),
                repairer: widget.cast.repairerFor(widget.campaignId),
                lorebookSuggester: widget.cast.lorebookSuggesterFor(
                  widget.campaignId,
                ),
                cardCharacters: widget.cast.cardCharacters,
                narrative: _view?.narrative ?? false,
                title: 'New NPC',
                attachLabel: 'Add to campaign',
                advancedFeatures: widget.advancedFeatures,
              ),
            ),
          );
    if (character == null || !mounted) return;
    await _change(
      () => widget.cast.add(widget.campaignId, character.json['id'] as String),
    );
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
          lorebookSuggester: widget.cast.lorebookSuggesterFor(
            widget.campaignId,
          ),
          cardCharacters: widget.cast.cardCharacters,
          pickFile: widget.pickFile,
        ),
      ),
    );
    if (character == null || !mounted) return;
    await _change(
      () => widget.cast.add(
        widget.campaignId,
        character.json['id'] as String,
        countMainNpc: true,
      ),
    );
  }

  /// Edits [member]: only this campaign's copy changes (#515), never the
  /// saved character or another campaign. A changed review of its
  /// lorebook's places (#356) copies them into this campaign.
  /// What the tile says under the name: their hit points and conditions,
  /// and what the story has them doing and pursuing (#923); null when none.
  Widget? _memberLines(CastNpc member) {
    final lines = [
      ?member.status,
      if (member.currentActivity.isNotEmpty)
        'Doing now: ${member.currentActivity}',
      if (member.pursuit.isNotEmpty) 'Pursuing: ${member.pursuit}',
    ];
    return lines.isEmpty ? null : Text(lines.join('\n'));
  }

  Future<void> _edit(CastNpc member) async {
    final saved = await editCampaignCharacter(
      context,
      campaignId: widget.campaignId,
      characterId: member.id,
      role: CharacterRole.npc,
      roleLabel: 'NPC',
      narrative: _view?.narrative ?? false,
      cast: widget.cast,
      advancedFeatures: widget.advancedFeatures,
    );
    if (saved && mounted) await _load();
  }

  Future<void> _remove(CastNpc member) async {
    final remove = await confirm(
      context,
      dialogKey: const ValueKey('remove-cast-member'),
      title: 'Remove ${member.name}?',
      message: member.deleted
          ? '${member.name} leaves this campaign\'s story. You deleted them '
                'from your library, so they go for good once no other '
                'campaign uses them.'
          : '${member.name} leaves this campaign\'s story. The '
                'character stays on this device, and what the campaign '
                'recorded about them is kept in case they join again.',
      confirmLabel: 'Remove',
      cancelLabel: 'Keep',
    );
    if (remove && mounted) {
      await _change(() => widget.cast.remove(widget.campaignId, member.id));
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
                message: _error ?? 'The NPCs could not be loaded.',
                errorKey: const Key('cast-error'),
                onRetry: _load,
              ),
            ],
            const <Widget>[],
          )
        : _cast(view);
    final reload = IconButton(
      onPressed: _loading ? null : _load,
      tooltip: 'Reload NPCs',
      icon: const Icon(Icons.refresh),
    );
    if (widget.embedded) return hubTabBody(reload, [...left, ...right]);
    return OpenBook.pages(
      title: 'Campaign NPCs',
      actions: [reload],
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
        ? 'The main NPC'
        : 'The main NPC, ${view.primaryNpcName},';
    const others =
        'Other NPCs join the story when it calls for them; those '
        'the current scene names are described to the narrator in more detail.';
    return (
      [
        Text(
          view.hasPrimaryNpc
              ? '$primary is in every scene. $others'
              // A simple-mode campaign may have no primary NPC (#432).
              : 'This campaign has no main NPC. $others',
          key: const Key('cast-intro'),
          style: theme.textTheme.bodyMedium,
        ),
        // Separates the intro from the NPCs when they share one page.
        const SizedBox(height: StorybookSpacing.medium),
      ],
      [
        if (view.members.isEmpty)
          const Text(
            'This campaign has no other NPCs yet.',
            key: Key('cast-empty'),
          ),
        for (final member in view.members)
          ListTile(
            key: Key('cast-member-${member.id}'),
            contentPadding: EdgeInsets.zero,
            leading: PortraitScope.maybeOf(context) == null
                ? null
                : CharacterPortrait.of(
                    member.character.json,
                    key: Key('cast-portrait-${member.id}'),
                    name: member.name,
                  ),
            title: Text(member.name),
            subtitle: _memberLines(member),
            // Edit (#515) and Remove (#551) show in both modes, so a
            // simple-mode player can take back a card added by mistake.
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Edit ${member.name}',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _edit(member),
                ),
                IconButton(
                  tooltip: 'Remove ${member.name}',
                  icon: const Icon(Icons.person_remove_outlined),
                  onPressed: () => _remove(member),
                ),
              ],
            ),
          ),
        if (view.canFollow && view.members.isNotEmpty) ...[
          const SizedBox(height: StorybookSpacing.medium),
          Text(
            'Follow how up to $maxFollowedNpcs of them feel about you, as '
            'the main NPC is followed.',
            style: theme.textTheme.bodySmall,
          ),
          for (final member in view.members)
            SwitchListTile(
              key: Key('cast-follow-${member.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text('Follow ${member.name}'),
              value: view.followed.contains(member.id),
              onChanged:
                  view.followed.contains(member.id) ||
                      view.followed.length < maxFollowedNpcs
                  ? (on) => _change(
                      () => widget.cast.follow(
                        widget.campaignId,
                        member.id,
                        following: on,
                      ),
                    )
                  : null,
            ),
        ],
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
              style: theme.textTheme.bodySmall,
            ),
          ),
      ],
    );
  }
}
