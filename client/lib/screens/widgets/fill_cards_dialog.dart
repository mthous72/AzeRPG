import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/characters/character_copies.dart';
import '../../services/characters/character_library_service.dart';
import '../../services/user_messages.dart';

/// Picks the cards Regenerate from cards writes from (#719): a player and an
/// optional NPC from the characters saved on this device. Pops the cards the
/// generator reads (roles `user` and `npc`; a lone NPC is sent as `user`,
/// as on the new campaign page), or null when cancelled. Nothing is
/// generated here.
class FillCardsDialog extends StatefulWidget {
  const FillCardsDialog({required this.library, super.key});

  final CharacterLibraryService library;

  @override
  State<FillCardsDialog> createState() => _FillCardsDialogState();
}

class _FillCardsDialogState extends State<FillCardsDialog> {
  List<LibraryCharacter>? _characters;
  String? _error;
  String? _player;
  String? _npc;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      // Each saved character once (#974).
      final characters = distinctCharacters(
        await widget.library.list(),
        (entry) => entry.character.json,
      );
      if (!mounted) return;
      setState(() {
        _characters = characters;
        _player = characters.firstOrNull?.id;
      });
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = describeFailure(
          'Could not load the saved characters',
          error,
        ),
      );
    }
  }

  bool get _canConfirm =>
      (_player != null || _npc != null) && (_player != _npc);

  void _confirm() {
    final characters = _characters ?? const <LibraryCharacter>[];
    Map<String, dynamic>? card(String? id) => id == null
        ? null
        : characters.where((c) => c.id == id).firstOrNull?.character.json;
    final player = card(_player);
    final npc = card(_npc);
    Navigator.of(context).pop(<Map<String, dynamic>>[
      if (player != null) {...player, 'role': 'user'},
      if (npc != null) {...npc, 'role': player == null ? 'user' : 'npc'},
    ]);
  }

  Widget _picker(
    String key,
    String label,
    String? value,
    ValueChanged<String?> onChanged,
    String noneLabel,
  ) => DropdownButtonFormField<String?>(
    key: Key(key),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      DropdownMenuItem<String?>(value: null, child: Text(noneLabel)),
      for (final character in _characters!)
        DropdownMenuItem<String?>(
          value: character.id,
          child: Text(character.name),
        ),
    ],
    onChanged: onChanged,
  );

  @override
  Widget build(BuildContext context) {
    final characters = _characters;
    return AlertDialog(
      title: const Text('Regenerate from cards'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_error case final error?)
              Text(error, key: const Key('fill-cards-error'))
            else if (characters == null)
              const Center(child: CircularProgressIndicator())
            else if (characters.isEmpty)
              const Text(
                'No saved characters. Create one first.',
                key: Key('fill-cards-empty'),
              )
            else ...[
              const Text(
                'The suggestions are written from these cards. '
                'Your current text is not used, and nothing changes until '
                'you accept.',
              ),
              const SizedBox(height: 12),
              _picker(
                'fill-cards-player',
                'Player character',
                _player,
                (id) => setState(() => _player = id),
                'None',
              ),
              const SizedBox(height: 12),
              _picker(
                'fill-cards-npc',
                'NPC (optional)',
                _npc,
                (id) => setState(() => _npc = id),
                'None',
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('fill-cards-confirm'),
          onPressed: characters != null && characters.isNotEmpty && _canConfirm
              ? _confirm
              : null,
          child: const Text('Regenerate'),
        ),
      ],
    );
  }
}
