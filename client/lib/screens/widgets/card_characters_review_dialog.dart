// The review of the characters one card describes (#785): the player keeps
// or unticks each, edits it, adds one by hand, and saves the kept ones to
// the library as characters of their own.
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../services/characters/card_character_service.dart';
import '../../services/characters/card_character_suggester.dart';
import '../../services/characters/card_characters.dart';
import '../../services/characters/character_card.dart';
import '../../services/json_coerce.dart';
import '../../services/user_messages.dart';
import '../../theme/storybook_theme.dart';
import 'messages.dart';

/// Finds the characters [card] describes and saves the ones the player
/// keeps (#785), shared by the character step and the library.
///
/// [seeds], such as lorebook entries marked Character, come first. Without
/// seeds and with a suggester, the model is asked first; [onBusy] is told
/// while it runs. The review then opens, with [portrait] at its head, and
/// the kept characters are saved in one transaction. The result is shown in
/// a message. Returns what was saved, or null when the player cancelled or
/// the save failed.
Future<CardCharactersSaved?> findCardCharacters(
  BuildContext context,
  CardCharacterService service,
  Map<String, dynamic> card, {
  List<ExtractedCharacter> seeds = const [],
  Uint8List? portrait,
  void Function(bool busy)? onBusy,
}) async {
  final notes = <String>[];
  var found = const <ExtractedCharacter>[];
  final suggester = service.suggester;
  if (seeds.isEmpty) {
    if (suggester == null) {
      notes.add('Add the characters this card describes.');
    } else {
      onBusy?.call(true);
      try {
        final suggestions = await suggester.suggest(card);
        found = suggestions.characters;
        if (suggestions.dropped > 0) {
          notes.add('Some suggestions could not be read and were left out.');
        }
        if (found.isEmpty) {
          notes.add('No other characters were found in this card.');
        }
      } catch (_) {
        notes.add('Could not find the characters. Add them yourself.');
      } finally {
        onBusy?.call(false);
      }
    }
  }
  if (!context.mounted) return null;
  final keys = <String>{};
  final merged = [
    for (final character in [...seeds, ...found])
      if (keys.add(character.nameKey)) character,
  ];
  final List<ExtractedCharacter> candidates;
  try {
    candidates = await service.markSaved(card, merged);
  } catch (error) {
    if (context.mounted) {
      context.showMessage(
        describeFailure('Could not read your library', error),
      );
    }
    return null;
  }
  if (!context.mounted) return null;
  final kept = await showDialog<List<ExtractedCharacter>>(
    context: context,
    builder: (_) => CardCharactersReviewDialog(
      cardName: jsonText(card['name']),
      candidates: candidates,
      portrait: portrait,
      note: notes.isEmpty ? null : notes.join(' '),
    ),
  );
  if (kept == null || !context.mounted) return null;
  try {
    final saved = await service.saveAll(card, kept);
    if (context.mounted) {
      final count = saved.added.length;
      context.showMessage(
        [
          'Saved $count character${count == 1 ? '' : 's'} to your library.',
          if (saved.skipped > 0)
            '${saved.skipped} ${saved.skipped == 1 ? 'was' : 'were'} '
                'already there.',
        ].join(' '),
      );
    }
    return saved;
  } catch (error) {
    if (context.mounted) {
      context.showMessage(
        describeFailure('Could not save the characters', error),
      );
    }
    return null;
  }
}

/// Lists [candidates], each ticked to keep unless the library already holds
/// it, with Edit for each, **Add a character** and **Save**. Pops the kept
/// characters with the player's edits, or null on Cancel.
class CardCharactersReviewDialog extends StatefulWidget {
  const CardCharactersReviewDialog({
    required this.cardName,
    required this.candidates,
    this.portrait,
    this.note,
    super.key,
  });

  /// The name of the card the characters come from.
  final String cardName;

  final List<ExtractedCharacter> candidates;

  /// The card's picture, shown at the head of the review; the characters
  /// share it.
  final Uint8List? portrait;

  /// Shown above the list, such as why the model found none.
  final String? note;

  @override
  State<CardCharactersReviewDialog> createState() =>
      _CardCharactersReviewDialogState();
}

class _CardCharactersReviewDialogState
    extends State<CardCharactersReviewDialog> {
  late final List<ExtractedCharacter> _characters = [...widget.candidates];
  late final List<bool> _keep = [
    for (final character in widget.candidates) !character.alreadySaved,
  ];
  String? _error;

  /// The name keys of the kept characters, but the one at [except].
  Set<String> _keptKeys({int? except}) => {
    for (var i = 0; i < _characters.length; i++)
      if (_keep[i] && i != except) _characters[i].nameKey,
  };

  Future<void> _edit(int index) async {
    final edited = await showDialog<ExtractedCharacter>(
      context: context,
      builder: (_) => CardCharacterFormDialog(
        initial: _characters[index],
        taken: _keptKeys(except: index),
      ),
    );
    if (edited == null || !mounted) return;
    setState(() {
      _characters[index] = edited;
      _error = null;
    });
  }

  Future<void> _add() async {
    final added = await showDialog<ExtractedCharacter>(
      context: context,
      builder: (_) => CardCharacterFormDialog(taken: _keptKeys()),
    );
    if (added == null || !mounted) return;
    setState(() {
      _characters.add(added);
      _keep.add(true);
      _error = null;
    });
  }

  void _save() {
    final keys = <String>{};
    for (var i = 0; i < _characters.length; i++) {
      if (_keep[i] && !keys.add(_characters[i].nameKey)) {
        setState(
          () => _error =
              'Two kept characters are named ${_characters[i].name}. '
              'Rename or untick one.',
        );
        return;
      }
    }
    Navigator.of(context).pop([
      for (var i = 0; i < _characters.length; i++)
        if (_keep[i]) _characters[i],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    final portrait = widget.portrait;
    final note = widget.note;
    final error = _error;
    final add = TextButton.icon(
      key: const Key('card-character-add'),
      onPressed: _add,
      icon: const Icon(Icons.person_add_alt_outlined),
      label: const Text('Add a character'),
    );
    return AlertDialog(
      title: Text('Characters in ${widget.cardName}'),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (portrait != null) ...[
                Center(
                  child: Image.memory(
                    portrait,
                    key: const Key('card-characters-portrait'),
                    height: 120,
                    fit: BoxFit.contain,
                    semanticLabel: 'Portrait of ${widget.cardName}',
                    errorBuilder: (context, error, stack) =>
                        const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: StorybookSpacing.small),
              ],
              const Text(
                'Each character you keep is saved to your library as a '
                'character of its own, linked to this card.',
              ),
              if (note != null) ...[
                const SizedBox(height: StorybookSpacing.small),
                Text(
                  note,
                  key: const Key('card-characters-note'),
                  style: small,
                ),
              ],
              const SizedBox(height: StorybookSpacing.small),
              if (_characters.isEmpty)
                const Text(
                  'No characters yet. Add one by hand.',
                  key: Key('card-characters-empty'),
                ),
              for (var i = 0; i < _characters.length; i++) _row(i, small),
              Align(alignment: AlignmentDirectional.centerStart, child: add),
              if (error != null) ErrorText(error),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('card-character-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('card-character-save'),
          onPressed: _keep.contains(true) ? _save : null,
          child: const Text('Save'),
        ),
      ],
    );
  }

  Widget _row(int index, TextStyle? small) {
    final character = _characters[index];
    final description = character.description.trim();
    return Padding(
      key: Key('card-character-$index'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Checkbox(
            key: Key('card-character-keep-$index'),
            semanticLabel: 'Keep ${character.name}',
            value: _keep[index],
            onChanged: (value) => setState(() {
              _keep[index] = value ?? false;
              _error = null;
            }),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: StorybookSpacing.small),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    character.name,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  if (character.role == CharacterRole.user)
                    Text('Player character', style: small),
                  if (description.isNotEmpty)
                    Text(
                      description.split('\n').first,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: small,
                    ),
                  if (character.alreadySaved)
                    Text(
                      'Already in your library',
                      key: Key('card-character-saved-$index'),
                      style: small,
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            key: Key('card-character-edit-$index'),
            tooltip: 'Edit ${character.name}',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => _edit(index),
          ),
        ],
      ),
    );
  }
}

/// The form for one character of a card: name, description, personality,
/// goals and other names (comma-separated), and role. [initial] is edited,
/// or a new one is added when it is null. A name in [taken] (name keys) is
/// refused. Pops the character, or null on Cancel.
class CardCharacterFormDialog extends StatefulWidget {
  const CardCharacterFormDialog({
    this.initial,
    this.taken = const {},
    super.key,
  });

  final ExtractedCharacter? initial;
  final Set<String> taken;

  @override
  State<CardCharacterFormDialog> createState() =>
      _CardCharacterFormDialogState();
}

class _CardCharacterFormDialogState extends State<CardCharacterFormDialog> {
  late final ExtractedCharacter? _initial = widget.initial;
  late final _name = TextEditingController(text: _initial?.name ?? '');
  late final _description = TextEditingController(
    text: _initial?.description ?? '',
  );
  late final _personality = TextEditingController(
    text: (_initial?.personality ?? const []).join(', '),
  );
  late final _goals = TextEditingController(
    text: (_initial?.goals ?? const []).join(', '),
  );
  late final _aliases = TextEditingController(
    text: (_initial?.aliases ?? const []).join(', '),
  );
  late CharacterRole _role = _initial?.role ?? CharacterRole.npc;
  String? _nameError;
  String? _textError;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _personality.dispose();
    _goals.dispose();
    _aliases.dispose();
    super.dispose();
  }

  static List<String> _items(String text) => [
    for (final item in text.split(','))
      if (item.trim().isNotEmpty) item.trim(),
  ];

  void _save() {
    final name = _name.text.trim();
    final nameError = name.isEmpty
        ? 'Give the character a name.'
        : name.length > maxCardCharacterNameLength
        ? 'Use $maxCardCharacterNameLength characters or fewer.'
        : widget.taken.contains(characterNameKey(name))
        ? 'Another kept character is named $name.'
        : null;
    final tooLong = [
      _description,
      _personality,
      _goals,
      _aliases,
    ].any((field) => field.text.trim().length > maxCardCharacterTextLength);
    setState(() {
      _nameError = nameError;
      _textError = tooLong
          ? 'Use $maxCardCharacterTextLength characters or fewer in each '
                'field.'
          : null;
    });
    if (nameError != null || tooLong) return;
    final base = _initial ?? ExtractedCharacter(name: name);
    Navigator.of(context).pop(
      base.copyWith(
        name: name,
        description: _description.text.trim(),
        personality: _items(_personality.text),
        goals: _items(_goals.text),
        aliases: _items(_aliases.text),
        role: _role,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textError = _textError;
    Widget list(String key, String label, TextEditingController controller) =>
        TextField(
          key: Key(key),
          controller: controller,
          minLines: 1,
          maxLines: 3,
          maxLength: maxCardCharacterTextLength,
          decoration: InputDecoration(
            labelText: label,
            helperText: 'Separate them with commas.',
          ),
        );
    return AlertDialog(
      title: Text(_initial == null ? 'Add a character' : 'Edit character'),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const Key('card-character-name'),
                controller: _name,
                maxLength: maxCardCharacterNameLength,
                decoration: InputDecoration(
                  labelText: 'Name',
                  errorText: _nameError,
                ),
              ),
              TextField(
                key: const Key('card-character-description'),
                controller: _description,
                minLines: 2,
                maxLines: 6,
                maxLength: maxCardCharacterTextLength,
                decoration: const InputDecoration(labelText: 'Description'),
              ),
              list('card-character-personality', 'Personality', _personality),
              list('card-character-goals', 'Goals', _goals),
              list('card-character-aliases', 'Other names', _aliases),
              DropdownButtonFormField<CharacterRole>(
                key: const Key('card-character-role'),
                initialValue: _role,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(
                    value: CharacterRole.npc,
                    child: Text('NPC'),
                  ),
                  DropdownMenuItem(
                    value: CharacterRole.user,
                    child: Text('Player character'),
                  ),
                ],
                onChanged: (role) {
                  if (role != null) setState(() => _role = role);
                },
              ),
              if (textError != null) ...[
                const SizedBox(height: StorybookSpacing.small),
                ErrorText(textError),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('card-character-form-cancel'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('card-character-form-save'),
          onPressed: _save,
          child: const Text('Done'),
        ),
      ],
    );
  }
}
