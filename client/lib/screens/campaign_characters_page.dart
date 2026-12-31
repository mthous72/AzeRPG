import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/characters/character_saver.dart';
import 'campaign_character_editing.dart';
import 'widgets/characters_view.dart';
import 'widgets/save_character_button.dart';

/// A campaign's characters with their sheets and an Edit button each,
/// opened from Resume campaign's **Edit characters** (#515) without starting
/// play. Editing one changes only this campaign's copy. Nothing plays here,
/// so Edit is never disabled for a turn.
class CampaignCharactersPage extends StatefulWidget {
  const CampaignCharactersPage({
    required this.campaignId,
    required this.title,
    required this.characters,
    required this.cast,
    this.saver,
    this.advancedFeatures = true,
    super.key,
  });

  final String campaignId;

  /// The campaign's title.
  final String title;

  /// Reads the campaign's characters and their sheets.
  final CampaignCharactersService characters;

  /// Where an edit is saved, with the editor's generators.
  final CampaignCastService cast;

  /// Saves the player's character (#1462); null offers none.
  final CharacterSaver? saver;

  /// Passed to the editor, which is the same full one either way.
  final bool advancedFeatures;

  @override
  State<CampaignCharactersPage> createState() => _CampaignCharactersPageState();
}

class _CampaignCharactersPageState extends State<CampaignCharactersPage> {
  late final CharactersController _controller = CharactersController(
    campaignId: widget.campaignId,
    service: widget.characters,
  );

  @override
  void initState() {
    super.initState();
    unawaited(_controller.refresh());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _editAction(PlayCharacter character) {
    final name = character.name.isEmpty ? 'Unnamed' : character.name;
    final edit = IconButton(
      key: Key('edit-character-${character.id}'),
      tooltip: 'Edit $name',
      icon: const Icon(Icons.edit_outlined),
      onPressed: () => _edit(character),
    );
    final saver = widget.saver;
    if (saver == null || character.role != PlayCharacterRole.player) {
      return edit;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SaveCharacterButton(
          saver: saver,
          campaignId: widget.campaignId,
          characterId: character.id,
        ),
        edit,
      ],
    );
  }

  Future<void> _edit(PlayCharacter character) async {
    final (role, label) = editorRoleOf(character.role);
    await editCampaignCharacter(
      context,
      campaignId: widget.campaignId,
      characterId: character.id,
      role: role,
      roleLabel: label,
      narrative: _controller.characters?.narrative ?? false,
      cast: widget.cast,
      advancedFeatures: widget.advancedFeatures,
    );
    if (mounted) unawaited(_controller.refresh());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('campaign-characters-page'),
    body: SafeArea(
      child: Semantics(
        label: 'Characters of ${widget.title}',
        container: true,
        explicitChildNodes: true,
        child: CharactersView(
          title: 'Edit characters',
          controller: _controller,
          onClose: () => Navigator.of(context).pop(),
          actionFor: _editAction,
        ),
      ),
    ),
  );
}
