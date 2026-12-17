import '../../engine/engine.dart'
    show
        experienceForLevel,
        experienceOf,
        levelForExperience,
        maxCharacterLevel,
        pendingLevelUpAct,
        rewardedActIds,
        rewardedActsKey,
        skippedExperience,
        skippedExperienceKey;
import '../engine_campaign.dart' show campaignEngineRules;
import '../local_database.dart';
import '../outlines/outline_service.dart';
import 'campaign_characters_service.dart';

/// A level-up the player has earned by finishing an act (#572) or, in a
/// campaign that levels up by experience, by reaching a threshold (#801).
class LevelUpOffer {
  const LevelUpOffer({
    this.actId,
    this.actTitle,
    this.experience,
    required this.characterId,
    required this.characterName,
    required this.level,
  });

  /// The act the story finished, for a milestone level-up.
  final String? actId;
  final String? actTitle;

  /// The character's XP, for an experience level-up.
  final int? experience;

  /// Whether the level comes from experience points.
  bool get byExperience => experience != null;

  /// The player's character, and the level it has now.
  final String characterId;
  final String characterName;
  final int level;

  int get newLevel => level + 1;
}

/// Offers the player's character a level for each act the story finishes,
/// and remembers which acts have been dealt with (#572).
///
/// Milestone levels fit a story told by acts better than counting XP, which
/// the engine does not track. An offer needs a rules campaign, an approved
/// outline with a finished act, and a player character with a sheet below
/// level 20. The acts already taken or skipped are kept on the campaign row.
class LevelUpService {
  LevelUpService(this._database, this._outlines, this._characters);

  final LocalDatabaseApi _database;
  final OutlineService _outlines;
  final CampaignCharactersService _characters;

  /// The level-up [campaignId] is offering, or null. Never throws: a campaign
  /// that cannot be read simply has no offer.
  Future<LevelUpOffer?> offer(String campaignId) async {
    try {
      final campaign = await _database.get('campaigns', campaignId);
      if (campaign == null) return null;
      if (campaignEngineRules(campaign).usesExperience) {
        return await _experienceOffer(campaign, campaignId);
      }
      final outlines = await _outlines.load(campaignId);
      final latest = outlines.latest;
      if (latest == null || latest.version != outlines.approvedVersion) {
        return null;
      }
      final act = pendingLevelUpAct(latest, rewardedActIds(campaign));
      if (act == null) return null;
      final cast = await _characters.load(campaignId);
      if (cast.narrative) return null;
      for (final character in cast.characters) {
        if (character.role != PlayCharacterRole.player) continue;
        final sheet = character.sheet;
        if (sheet == null || sheet.level >= maxCharacterLevel) return null;
        return LevelUpOffer(
          actId: act.id,
          actTitle: act.title,
          characterId: character.id,
          characterName: character.name,
          level: sheet.level,
        );
      }
    } catch (_) {
      // An offer is a convenience; a broken campaign shows none.
    }
    return null;
  }

  /// The level-up the player character's XP has earned (#801), or null: the
  /// next level, when their XP reaches its threshold and the player has not
  /// skipped it. One level at a time, so a big award offers each in turn.
  Future<LevelUpOffer?> _experienceOffer(
    Map<String, dynamic> campaign,
    String campaignId,
  ) async {
    final cast = await _characters.load(campaignId);
    if (cast.narrative) return null;
    for (final character in cast.characters) {
      if (character.role != PlayCharacterRole.player) continue;
      final sheet = character.sheet;
      if (sheet == null || sheet.level >= maxCharacterLevel) return null;
      final story = character.story;
      final xp = story == null
          ? experienceForLevel(sheet.level)
          : experienceOf(story.copyWith({'level': sheet.level}));
      final next = sheet.level + 1;
      if (levelForExperience(xp) < next || skippedExperience(campaign) >= xp) {
        return null;
      }
      return LevelUpOffer(
        experience: xp,
        characterId: character.id,
        characterName: character.name,
        level: sheet.level,
      );
    }
    return null;
  }

  /// Records that [offer] is dealt with: the player chose to skip it (see
  /// [settleIfLevelled] for taking it). A milestone act is not offered
  /// again; a level is not offered again until more XP is earned.
  Future<void> settle(LevelUpOffer offer, String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) return;
    if (offer.byExperience) {
      await _database.put('campaigns', campaignId, {
        ...campaign,
        skippedExperienceKey: offer.experience,
      });
      return;
    }
    final acts = rewardedActIds(campaign)..add(offer.actId!);
    await _database.put('campaigns', campaignId, {
      ...campaign,
      rewardedActsKey: acts.toList(),
    });
  }

  /// After the player edited the character: settles [offer] when the
  /// character reached the new level, and returns whether it did.
  Future<bool> settleIfLevelled(LevelUpOffer offer, String campaignId) async {
    final cast = await _characters.load(campaignId);
    for (final character in cast.characters) {
      if (character.id != offer.characterId) continue;
      if ((character.sheet?.level ?? 0) < offer.newLevel) return false;
      // The level itself ends an experience offer.
      if (!offer.byExperience) await settle(offer, campaignId);
      return true;
    }
    return false;
  }
}
