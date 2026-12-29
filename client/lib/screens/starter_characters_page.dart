// The starter characters picker: the ready-made cards that ship with the app,
// added to the character library as an NPC or as the player's own character.
// Opened from the Characters page.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/characters/character_card.dart' show CharacterRole;
import '../services/starter_characters/starter_characters.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

class StarterCharactersPage extends StatefulWidget {
  const StarterCharactersPage({required this.starters, super.key});

  final StarterCharacterLibrary starters;

  @override
  State<StarterCharactersPage> createState() => _StarterCharactersPageState();
}

class _StarterCharactersPageState extends State<StarterCharactersPage> {
  List<StarterCharacter>? _characters;
  Set<String> _added = const {};
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final characters = await widget.starters.load();
      final added = await widget.starters.added();
      if (!mounted) return;
      setState(() {
        _characters = characters;
        _added = added;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = describeFailure(
          'The starter characters could not be loaded',
          error,
        ),
      );
    }
  }

  Future<void> _add(StarterCharacter character, CharacterRole role) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.starters.add(character, role);
      if (!mounted) return;
      setState(() => _added = {..._added, character.idFor(role)});
      context.showMessage('${character.name} added to your characters.');
    } catch (error) {
      if (mounted) {
        context.showMessage(
          describeFailure('Could not add ${character.name}', error),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final characters = _characters;
    return OpenBook.pages(
      title: 'Starter characters',
      left: [
        const Text(
          'Ready-made characters. Add one as an NPC to meet it in a story, or '
          'as your character to play it. Then pick it when you make a '
          'campaign.',
        ),
        const SizedBox(height: StorybookSpacing.medium),
        if (_error case final error?) ...[
          ErrorText(error, key: const Key('starter-characters-error')),
          TextButton(
            key: const Key('starter-characters-reload'),
            onPressed: _load,
            child: const Text('Try again'),
          ),
        ] else if (characters == null)
          const LinearProgressIndicator(
            semanticsLabel: 'Loading the starter characters',
          )
        else
          ..._section('For D&D adventures', [
            for (final c in characters)
              if (c.isAdventure) c,
          ]),
      ],
      right: [
        if (_error == null && characters != null)
          ..._section('For relationship stories', [
            for (final c in characters)
              if (!c.isAdventure) c,
          ]),
      ],
    );
  }

  List<Widget> _section(String title, List<StarterCharacter> characters) => [
    Text(title, style: Theme.of(context).textTheme.titleMedium),
    for (final character in characters) _tile(character),
    const SizedBox(height: StorybookSpacing.medium),
  ];

  Widget _tile(StarterCharacter character) {
    bool has(CharacterRole role) => _added.contains(character.idFor(role));
    final all = CharacterRole.values.every(has);
    return ListTile(
      key: Key('starter-character-${character.slug}'),
      contentPadding: EdgeInsets.zero,
      title: Text(character.name),
      subtitle: Text(
        [
          character.summary,
          if (has(CharacterRole.npc)) 'Added as an NPC.',
          if (has(CharacterRole.user)) 'Added as your character.',
        ].join(' '),
      ),
      trailing: PopupMenuButton<CharacterRole>(
        key: Key('starter-character-add-${character.slug}'),
        tooltip: all ? '${character.name} is added' : 'Add ${character.name}',
        enabled: !_busy && !all,
        icon: Icon(all ? Icons.check : Icons.person_add_alt),
        onSelected: (role) => _add(character, role),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: CharacterRole.npc,
            enabled: !has(CharacterRole.npc),
            child: const Text('Add as an NPC'),
          ),
          PopupMenuItem(
            value: CharacterRole.user,
            enabled: !has(CharacterRole.user),
            child: const Text('Add as your character'),
          ),
        ],
      ),
    );
  }
}
