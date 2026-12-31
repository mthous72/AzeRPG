import '../../engine/engine.dart'
    show
        CharacterSheet,
        SrdRules,
        characterSheetKey,
        deriveSheet,
        foughtBeside,
        isDead,
        sheetMechanical,
        experienceForLevel,
        experienceOf,
        levelForExperience,
        maxCharacterLevel,
        pendingLevelUpAct,
        rewardedActIds,
        rewardedActsKey,
        skippedExperience,
        skippedExperienceKey;
import '../characters/character_sheet_builder.dart';
import '../engine_campaign.dart' show campaignEngineRules;
import '../json_coerce.dart';
import '../local_database.dart';
import '../outlines/outline_service.dart';
import 'campaign_cards.dart';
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

/// [card] with [sheet] on it and the numbers it gives. Its current hit
/// points stay, up to the new maximum.
Map<String, dynamic> cardWithSheet(
  Map<String, dynamic> card,
  CharacterSheet sheet,
  SrdRules rules,
) {
  final before = jsonMap(card['mechanical']);
  final mechanical = sheetMechanical(deriveSheet(sheet, rules), Map.of(before));
  final maximum = mechanical['hit_points_maximum'] as int;
  final current = before['hit_points_current'];
  mechanical['hit_points_current'] = current is int && current <= maximum
      ? current
      : maximum;
  return {
    ...card,
    'mechanical': mechanical,
    'extensions': {
      ...jsonMap(card['extensions']),
      characterSheetKey: sheet.toJson(),
    },
  };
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
      // With no story yet, the card may carry XP from an earlier campaign.
      final state = character.story ?? character.cardState;
      final xp = state == null
          ? experienceForLevel(sheet.level)
          : experienceOf(state.copyWith({'level': sheet.level}));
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

  /// Gives each companion with a sheet one level, after the player's
  /// character took one (#1136), and returns their names and new levels.
  /// Companions are the main NPC and whoever has fought beside the player
  /// (#1130), the dead left out. Their choices so far are kept.
  Future<List<({String name, int level})>> levelCompanions(
    String campaignId,
  ) async {
    final cast = await _characters.load(campaignId);
    final rules = cast.rules;
    if (cast.narrative || rules == null) return const [];
    final turns = await _database.listCampaignFields(
      'turns',
      campaignId,
      const ['outcomes'],
    );
    final fought = foughtBeside(turns);
    final cards = CampaignCards(_database);
    final raised = <({String name, int level})>[];
    for (final character in cast.characters) {
      final sheet = character.sheet;
      final story = character.story;
      final dead = story != null && isDead(story);
      if (character.role == PlayCharacterRole.player ||
          sheet == null ||
          sheet.level >= maxCharacterLevel ||
          dead ||
          (character.role != PlayCharacterRole.primaryNpc &&
              !fought.contains(character.name))) {
        continue;
      }
      try {
        final builder = CharacterSheetBuilder(rules: rules, initial: sheet)
          ..startLevelUp()
          ..fillNewChoices();
        final card = await cards.editable(campaignId, character.id);
        await cards.save(
          campaignId,
          character.id,
          cardWithSheet(card, builder.sheet, rules),
          expectedRole: '${card['role']}',
        );
        raised.add((name: character.name, level: builder.level));
      } catch (_) {
        // One who cannot be saved stays as they are, to edit by hand.
      }
    }
    return raised;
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
