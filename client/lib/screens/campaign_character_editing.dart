import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show EngineRules;
import '../services/campaigns/campaign_cards.dart';
import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart'
    show PlayCharacterRole;
import '../services/characters/character_card.dart';
import '../services/characters/lorebook_review.dart';
import '../services/user_messages.dart';
import 'character_setup_page.dart';
import 'widgets/messages.dart';

/// The editor's slot and label for a character with [role] in the
/// Characters view (#515): Your character, Main NPC or NPC.
(CharacterRole, String) editorRoleOf(PlayCharacterRole role) => switch (role) {
  PlayCharacterRole.player => (CharacterRole.user, 'Your character'),
  PlayCharacterRole.primaryNpc => (CharacterRole.npc, 'Main NPC'),
  PlayCharacterRole.npc => (CharacterRole.npc, 'NPC'),
};

/// Opens the character editor for [characterId] in [campaignId] (#515)
/// and saves only the campaign's copy: the device's saved character is
/// never written. Returns true when saved. A changed lorebook review copies
/// its places and lore into the campaign.
///
/// [roleLabel] is what the character is, as shown: Your character, Main
/// NPC or NPC. The editor is the same full one with [advancedFeatures] on
/// and off. With [levelUp], the sheet builder opens at the next level
/// (#572). In a rules campaign its Current hit points field starts at the
/// hit points the story has, and a change to it is saved to the story.
/// [engineRules] are the campaign's: they say whether a class can be added
/// without meeting its prerequisites (#873).
Future<bool> editCampaignCharacter(
  BuildContext context, {
  required String campaignId,
  required String characterId,
  required CharacterRole role,
  required String roleLabel,
  required bool narrative,
  required CampaignCastService cast,
  bool advancedFeatures = true,
  bool levelUp = false,
  EngineRules engineRules = EngineRules.standard,
}) async {
  final Map<String, dynamic> initial;
  try {
    initial = await cast.cards.editable(campaignId, characterId);
  } on CastException catch (error) {
    if (context.mounted) context.showMessage(error.message);
    return false;
  }
  if (!context.mounted) return false;
  final name = '${initial['name'] ?? ''}'.trim();
  final before = StoredLorebookReview.of(initial)?.toJson();
  final saved = await Navigator.of(context).push<SavedCharacter>(
    MaterialPageRoute(
      builder: (_) => CharacterSetupPage(
        campaignStore: CampaignCopyStore(
          cast.characters,
          cast.cards,
          campaignId,
          characterId,
        ),
        role: role,
        roleLabel: roleLabel,
        generator: cast.generatorFor(campaignId),
        repairer: cast.repairerFor(campaignId),
        lorebookSuggester: cast.lorebookSuggesterFor(campaignId),
        initial: initial,
        narrative: narrative,
        title: name.isEmpty ? 'Edit character' : 'Edit $name',
        attachLabel: 'Save character',
        advancedFeatures: advancedFeatures,
        levelUp: levelUp,
        engineRules: engineRules,
        currentScene: switch (cast.scenes) {
          final scenes? => (character) => scenes.write(campaignId, character),
          null => null,
        },
      ),
    ),
  );
  if (saved == null) return false;
  final after = StoredLorebookReview.of(saved.json)?.toJson();
  if (after != null && jsonEncode(after) != jsonEncode(before)) {
    try {
      await cast.cards.copyLorebook(campaignId, characterId);
    } catch (error) {
      if (context.mounted) {
        context.showMessage(
          describeFailure('The places could not be added', error),
        );
      }
    }
  }
  return true;
}
