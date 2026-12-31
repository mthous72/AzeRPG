import 'package:material_ui/material_ui.dart';

import '../../services/characters/character_saver.dart';
import '../../services/characters/character_snapshot.dart';
import '../../services/user_messages.dart';
import 'messages.dart';

/// **Save this character** on the player's sheet (#1462): their character
/// as they stand in [campaignId], saved to the library.
class SaveCharacterButton extends StatefulWidget {
  const SaveCharacterButton({
    required this.saver,
    required this.campaignId,
    required this.characterId,
    this.enabled = true,
    super.key,
  });

  final CharacterSaver saver;
  final String campaignId;
  final String characterId;

  /// Off while a turn plays.
  final bool enabled;

  @override
  State<SaveCharacterButton> createState() => _SaveCharacterButtonState();
}

class _SaveCharacterButtonState extends State<SaveCharacterButton> {
  bool _saving = false;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final pending = await widget.saver.prepare(widget.campaignId);
      if (!mounted) return;
      final replace = await _ask(pending);
      if (replace == null) return;
      await widget.saver.save(pending, replace: replace);
      if (mounted) {
        context.showMessage('Saved ${pending.name} to your characters.');
      }
    } on CharacterSnapshotException catch (error) {
      if (mounted) context.showMessage(error.message);
    } catch (error) {
      if (mounted) {
        context.showMessage(describeFailure('Could not save', error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Whether to replace the original; null when cancelled.
  Future<bool?> _ask(PendingSave pending) {
    final original = pending.originalName;
    final replacing = original == null
        ? ''
        : '\n\nIf you replace $original, a campaign that uses it keeps the '
              'character as it was.';
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('save-character-dialog'),
        scrollable: true,
        title: Text('Save ${pending.name}'),
        content: Text(
          'Saves them to your characters as they are now, to start another '
          'campaign with: their equipment and money, and their level and '
          'experience. Hit points, spent spell slots and conditions start '
          'fresh. This campaign is not changed.$replacing',
        ),
        actions: [
          TextButton(
            key: const Key('save-character-cancel'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          if (original != null)
            TextButton(
              key: const Key('save-character-replace'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text('Replace $original'),
            ),
          FilledButton(
            key: const Key('save-character-new'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Save as new'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => IconButton(
    key: Key('save-character-${widget.characterId}'),
    tooltip: 'Save this character',
    icon: const Icon(Icons.save_alt),
    onPressed: widget.enabled && !_saving ? _save : null,
  );
}
