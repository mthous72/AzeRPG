import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_store.dart';
import '../services/card_import/card_link_importer.dart';
import '../services/character_generator.dart';
import '../services/characters/card_character_service.dart';
import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_card_png.dart';
import '../services/characters/character_kind.dart';
import '../services/characters/character_library_service.dart';
import '../services/characters/saved_from.dart';
import '../services/characters/library_edit_store.dart';
import '../services/characters/lorebook_suggester.dart';
import '../services/picked_file.dart';
import '../services/portraits/portrait_image.dart';
import '../services/portraits/portrait_ref.dart';
import '../services/settings/favorite_characters_store.dart';
import '../services/starter_characters/starter_character_ids.dart';
import '../services/starter_characters/starter_characters.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_setup_page.dart';
import 'starter_characters_page.dart';
import 'widgets/card_characters_review_dialog.dart';
import 'widgets/character_portrait.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/favorite_star.dart';
import 'widgets/messages.dart';
import 'widgets/save_file.dart';
import 'widgets/selection_mode.dart';

/// The characters saved on this device (#561): search them, add (#1320) or
/// edit one (#1311, with [campaignStore]), delete one no campaign uses, and export one
/// as a JSON or PNG card. With
/// [cardCharacters], find the characters a saved card describes and save
/// them as characters of their own (#785).
class CharacterLibraryPage extends StatefulWidget {
  const CharacterLibraryPage({
    required this.library,
    this.cardCharacters,
    this.starters,
    this.saveFile,
    this.campaignStore,
    this.generator,
    this.repairer,
    this.lorebookSuggester,
    this.cardLinks,
    this.pickFile,
    this.advancedFeatures = true,
    super.key,
  });

  /// Reads imported cards; null hides adding and editing.
  final CampaignStore? campaignStore;

  /// The editor's model helpers, as on the New campaign page.
  final CharacterGenerator? generator;
  final CardRepairer? repairer;
  final LorebookSuggester? lorebookSuggester;
  final CardLinkImporter? cardLinks;

  /// Picks a card file; the platform's picker when null.
  final Future<PickedFile?> Function()? pickFile;

  /// Off, a new character is import-only, as elsewhere (#433).
  final bool advancedFeatures;

  final CharacterLibraryService library;

  /// Pulls the characters a card describes into the library (#785); null
  /// hides the find button.
  final CardCharacterService? cardCharacters;

  /// The ready-made characters that ship with the app; null hides their
  /// button.
  final StarterCharacterLibrary? starters;

  /// Saves an exported card; null uses the platform's save dialog. Tests
  /// pass their own.
  final SaveBundle? saveFile;

  @override
  State<CharacterLibraryPage> createState() => _CharacterLibraryPageState();
}

enum _ExportFormat { json, png }

class _CharacterLibraryPageState extends State<CharacterLibraryPage> {
  final _search = TextEditingController();
  List<LibraryCharacter>? _characters;
  String? _error;
  final _selection = SelectionController();

  /// Shows only the starred characters (#787).
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    unawaited(widget.library.favorites?.load());
    unawaited(_load());
  }

  @override
  void dispose() {
    _search.dispose();
    _selection.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final characters = await widget.library.list();
      if (!mounted) return;
      setState(() {
        _characters = characters;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _characters = null;
        _error = describeFailure('The characters could not be loaded', error);
      });
    }
  }

  Future<void> _delete(LibraryCharacter character) async {
    final delete = await confirm(
      context,
      dialogKey: const ValueKey('delete-character'),
      title: 'Delete ${character.name}?',
      message: character.inUse
          ? _keptMessage(character.usedBy, one: true)
          : 'This removes the character from this device. A full backup '
                'made earlier still has it.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
    );
    if (!delete || !mounted) return;
    try {
      await widget.library.delete(character.id);
    } catch (error) {
      if (mounted) {
        context.showMessage(describeFailure('Could not delete', error));
      }
    }
    if (mounted) await _load();
  }

  /// What a delete does to characters the campaigns [titles] use.
  static String _keptMessage(List<String> titles, {required bool one}) =>
      '${one ? 'It leaves' : 'They leave'} your library, and new campaigns '
      'cannot choose ${one ? 'it' : 'them'}. ${titles.join(', ')} '
      '${titles.length == 1 ? 'keeps' : 'keep'} playing as before. '
      '${one ? 'It is' : 'Each is'} removed from this device once no campaign '
      'uses it.';

  /// Deletes the selected characters after one confirmation (#786). All of
  /// them go, or none.
  Future<void> _deleteSelected() async {
    final chosen = [
      for (final character in _characters ?? const <LibraryCharacter>[])
        if (_selection.isSelected(character.id)) character,
    ];
    if (chosen.isEmpty) return;
    final used = [
      for (final c in chosen)
        if (c.inUse) c,
    ];
    final titles = {for (final c in used) ...c.usedBy}.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    final free = chosen.length - used.length;
    final delete = await confirm(
      context,
      dialogKey: const ValueKey('delete-characters'),
      title: deleteSelectionTitle(chosen.length, 'character'),
      message: [
        '${namesSummary([for (final c in chosen) c.name])}.',
        if (used.isEmpty)
          'This removes ${free == 1 ? 'it' : 'them'} from this device. '
              'A full backup made earlier still has '
              '${free == 1 ? 'it' : 'them'}.'
        else ...[
          if (free > 0)
            'In use: ${namesSummary([for (final c in used) c.name])}.',
          _keptMessage(titles, one: used.length == 1),
          if (free > 0)
            'The ${free == 1 ? 'other is' : 'others are'} removed from this '
                'device now.',
        ],
      ].join(' '),
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      confirmKey: const Key('selection-confirm'),
    );
    if (!delete || !mounted) return;
    try {
      await widget.library.deleteAll([for (final c in chosen) c.id]);
      _selection.exit();
      if (mounted) {
        context.showMessage('${countOf(chosen.length, 'character')} deleted.');
      }
    } catch (error) {
      if (mounted) {
        context.showMessage(describeFailure('Could not delete', error));
      }
    }
    if (mounted) await _load();
  }

  /// [character]'s portrait as a PNG file (#1365), or null when it has none
  /// that can be read.
  Future<Uint8List?> _picture(LibraryCharacter character) async {
    final id = portraitIdOf(character.character.json);
    final store = PortraitScope.maybeOf(context);
    if (id == null || store == null) return null;
    final kept = await store.read(id);
    return kept == null ? null : portraitPng(kept);
  }

  Future<void> _export(LibraryCharacter character, _ExportFormat format) async {
    try {
      final card = CharacterLibraryService.cardJson(character.character.json);
      final (extension, Uint8List bytes) = switch (format) {
        _ExportFormat.json => (
          '.json',
          CharacterLibraryService.cardJsonBytes(character.character.json),
        ),
        _ExportFormat.png => (
          '.png',
          cardPng(card, picture: await _picture(character)),
        ),
      };
      final saved = await saveFile(
        fileNameFor(
          character.name,
          extension: extension,
          fallback: 'character',
        ),
        bytes,
        dialogTitle: 'Export character',
        save: widget.saveFile,
      );
      if (saved && mounted) context.showMessage('Exported ${character.name}.');
    } catch (error) {
      if (mounted) {
        context.showMessage(describeFailure('Could not export', error));
      }
    }
  }

  /// Finds the characters [character]'s card describes and saves the kept
  /// ones (#785), then lists the library again.
  Future<void> _findCharacters(
    CardCharacterService service,
    LibraryCharacter character,
  ) async {
    final saved = await findCardCharacters(
      context,
      service,
      Map<String, dynamic>.from(character.character.json),
    );
    if (saved != null && mounted) await _load();
  }

  Future<void> _openStarters(StarterCharacterLibrary starters) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StarterCharactersPage(starters: starters),
      ),
    );
    if (mounted) await _load();
  }

  /// Edits [character]'s card (#1311). No campaign changes: one that reads
  /// this card keeps it as it was, as its own copy.
  Future<void> _edit(CampaignStore store, LibraryCharacter character) async {
    final role = character.character.role == CharacterRole.user.wire
        ? CharacterRole.user
        : CharacterRole.npc;
    final saved = await Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
        builder: (_) => CharacterSetupPage(
          campaignStore: LibraryEditStore(store, widget.library, character.id),
          role: role,
          roleLabel: _roleLabel(character),
          generator: widget.generator,
          repairer: widget.repairer,
          lorebookSuggester: widget.lorebookSuggester,
          cardCharacters: widget.cardCharacters,
          cardLinks: widget.cardLinks,
          initial: character.character.json,
          title: 'Edit ${character.name}',
          attachLabel: 'Save character',
        ),
      ),
    );
    if (!mounted) return;
    // Find characters in the editor saves to the library by itself.
    await _load();
    if (saved != null && mounted && character.inUse) {
      context.showMessage(
        'Saved. These campaigns keep the character as it was; edit it there '
        'to change them: ${character.usedBy.join(', ')}.',
      );
    }
  }

  /// Adds a new character to the library (#1320), from a card or, with
  /// advanced features, written here.
  Future<void> _add(CampaignStore store, CharacterRole role) async {
    final saved = await Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
        builder: (_) => CharacterSetupPage(
          campaignStore: LibraryEditStore(store, widget.library),
          role: role,
          generator: widget.generator,
          repairer: widget.repairer,
          lorebookSuggester: widget.lorebookSuggester,
          cardCharacters: widget.cardCharacters,
          cardLinks: widget.cardLinks,
          pickFile: widget.pickFile,
          advancedFeatures: widget.advancedFeatures,
          attachLabel: 'Save character',
        ),
      ),
    );
    if (!mounted) return;
    await _load();
    if (saved != null && mounted) {
      context.showMessage('Saved ${saved.name}.');
    }
  }

  static String _roleLabel(LibraryCharacter character) =>
      switch (character.character.role) {
        'user' => 'Player character',
        'npc' => 'NPC',
        _ => 'Character',
      };

  @override
  Widget build(BuildContext context) {
    final favorites = widget.library.favorites;
    return SelectionScope(
      controller: _selection,
      child: ListenableBuilder(
        listenable: Listenable.merge([_selection, ?favorites]),
        builder: (context, _) => _page(context, favorites),
      ),
    );
  }

  Widget _page(BuildContext context, FavoriteCharactersStore? favorites) {
    final characters = _characters;
    final query = _search.text.trim().toLowerCase();
    final onlyStarred = _favoritesOnly && favorites != null;
    final shown = characters == null
        ? const <LibraryCharacter>[]
        : [
            for (final character in characters)
              if ((query.isEmpty ||
                      character.name.toLowerCase().contains(query)) &&
                  (!onlyStarred || favorites.isFavorite(character.id)))
                character,
          ];
    return OpenBook.pages(
      title: 'Characters',
      footer: _selection.active
          ? SelectionBar(
              controller: _selection,
              noun: 'character',
              selectable: [
                for (final character
                    in _characters ?? const <LibraryCharacter>[])
                  character.id,
              ],
              onDelete: _deleteSelected,
            )
          : null,
      actions: [
        if (!_selection.active && (_characters?.isNotEmpty ?? false))
          TextButton.icon(
            key: const Key('library-select'),
            onPressed: _selection.enter,
            icon: const Icon(Icons.checklist),
            label: const Text('Select'),
          ),
        IconButton(
          onPressed: _load,
          tooltip: 'Reload characters',
          icon: const Icon(Icons.refresh),
        ),
      ],
      left: [
        Text(
          'The characters saved on this device. '
          '${widget.campaignStore == null ? '' : 'Tap one to edit it. '}'
          'Delete one no campaign uses, or export one as a card to import '
          'again.',
        ),
        if (widget.campaignStore case final store?) ...[
          const SizedBox(height: StorybookSpacing.medium),
          Wrap(
            spacing: StorybookSpacing.small,
            runSpacing: StorybookSpacing.small,
            children: [
              FilledButton.icon(
                key: const Key('library-add-npc'),
                onPressed: () => _add(store, CharacterRole.npc),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add NPC'),
              ),
              OutlinedButton.icon(
                key: const Key('library-add-player'),
                onPressed: () => _add(store, CharacterRole.user),
                icon: const Icon(Icons.person_add_alt),
                label: const Text('Add player character'),
              ),
            ],
          ),
        ],
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          key: const Key('library-search'),
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Search characters',
            prefixIcon: Icon(Icons.search),
          ),
        ),
        if (favorites != null)
          SwitchListTile(
            key: const Key('library-favorites-only'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Favorites only'),
            value: _favoritesOnly,
            onChanged: (on) => setState(() => _favoritesOnly = on),
          ),
        if (widget.starters case final starters? when !_selection.active) ...[
          const SizedBox(height: StorybookSpacing.medium),
          OutlinedButton.icon(
            key: const Key('library-starters'),
            onPressed: () => _openStarters(starters),
            icon: const Icon(Icons.auto_stories_outlined),
            label: const Text('Starter characters'),
          ),
        ],
        const SizedBox(height: StorybookSpacing.page),
      ],
      right: characters == null
          ? [
              if (_error == null)
                const Center(child: CircularProgressIndicator())
              else ...[
                ErrorText(_error!, key: const Key('library-error')),
                const SizedBox(height: StorybookSpacing.medium),
                FilledButton(onPressed: _load, child: const Text('Try again')),
              ],
            ]
          : [
              if (characters.isEmpty)
                const Text(
                  'No saved characters yet.',
                  key: Key('library-empty'),
                )
              else if (shown.isEmpty)
                Text(
                  onlyStarred && query.isEmpty
                      ? 'No favorite characters yet. Star one to see it '
                            'here.'
                      : 'No characters match the search.',
                  key: const Key('library-no-match'),
                ),
              for (final (index, character) in shown.indexed) ...[
                if (isStarterCharacterId(character.id) &&
                    (index == 0 || !isStarterCharacterId(shown[index - 1].id)))
                  Padding(
                    padding: const EdgeInsets.only(
                      top: StorybookSpacing.medium,
                    ),
                    child: Text(
                      starterCharactersHeading,
                      key: const Key('library-starters-heading'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                _tile(character),
              ],
            ],
    );
  }

  Widget _tile(LibraryCharacter character) {
    final description =
        character.character.json['description']?.toString().trim() ?? '';
    final lines = [
      _roleLabel(character),
      if (description.isNotEmpty) description.split('\n').first,
    ].join(' · ');
    final selecting = _selection.active;
    // On a phone the buttons go under the text: beside the portrait (#1365)
    // they would leave the name no room.
    final narrow = MediaQuery.sizeOf(context).width < 600;
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.library.favorites case final favorites?)
          FavoriteStar(
            favorites: favorites,
            characterId: character.id,
            name: character.name,
          ),
        // A narrow page has no room for it: the row itself edits.
        if (widget.campaignStore case final store? when !narrow)
          IconButton(
            key: Key('library-edit-${character.id}'),
            tooltip: 'Edit ${character.name}',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(store, character),
          ),
        if (widget.cardCharacters case final service?
            when character.sourceCard == null)
          IconButton(
            key: Key('library-find-${character.id}'),
            tooltip: 'Find characters in ${character.name}',
            icon: const Icon(Icons.group_add_outlined),
            onPressed: () => _findCharacters(service, character),
          ),
        PopupMenuButton<_ExportFormat>(
          key: Key('library-export-${character.id}'),
          tooltip: 'Export ${character.name}',
          icon: const Icon(Icons.file_download_outlined),
          onSelected: (format) => _export(character, format),
          itemBuilder: (context) => [
            PopupMenuItem(
              key: Key('library-export-json-${character.id}'),
              value: _ExportFormat.json,
              child: const Text('Export as JSON'),
            ),
            PopupMenuItem(
              key: Key('library-export-png-${character.id}'),
              value: _ExportFormat.png,
              child: const Text('Export as PNG card'),
            ),
          ],
        ),
        IconButton(
          key: Key('library-delete-${character.id}'),
          tooltip: 'Delete ${character.name}',
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _delete(character),
        ),
      ],
    );
    final tile = ListTile(
      key: Key('library-${character.id}'),
      contentPadding: EdgeInsets.zero,
      // A character a campaign uses cannot be selected: the reason is in its
      // subtitle and the checkbox is disabled (#786).
      leading: selecting
          ? Checkbox(
              key: Key('library-select-${character.id}'),
              semanticLabel: 'Select ${character.name}',
              value: _selection.isSelected(character.id),
              onChanged: (_) => _selection.toggle(character.id),
            )
          : PortraitScope.maybeOf(context) == null
          ? null
          : CharacterPortrait.of(
              character.character.json,
              key: Key('library-portrait-${character.id}'),
              name: character.name,
            ),
      onTap: selecting
          ? () => _selection.toggle(character.id)
          : switch (widget.campaignStore) {
              final store? => () => _edit(store, character),
              null => null,
            },
      title: Text(character.name),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(lines, maxLines: 1, overflow: TextOverflow.ellipsis),
          Text(
            characterKindLine(character.character.json, character.usedInKinds),
            key: Key('library-kind-${character.id}'),
          ),
          if (SavedFrom.of(character.character.json) case final origin?)
            Text(
              origin.line,
              key: Key('library-origin-${character.id}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (character.sourceName case final source?)
            Text(
              'From $source',
              key: Key('library-source-${character.id}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (character.inUse)
            Text(
              'In use: ${character.usedBy.join(', ')}',
              key: Key('library-in-use-${character.id}'),
            ),
          if (narrow && !selecting) actions,
        ],
      ),
      trailing: selecting || narrow ? null : actions,
    );
    if (selecting) return tile;
    // A long press (touch) or a right click (desktop) starts selecting.
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onLongPress: () => _selection.enter(character.id),
      onSecondaryTap: () => _selection.enter(character.id),
      child: tile,
    );
  }
}
