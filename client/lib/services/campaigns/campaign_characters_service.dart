import '../../engine/engine.dart'
    show
        CharacterSheet,
        EngineValueError,
        Foe,
        InvalidInputError,
        MechanicalState,
        PlayStyle,
        SheetStats,
        SrdRules,
        campaignMechanicalState,
        characterSheetOf,
        withBardicInspiration,
        deriveSheet,
        initiativeLine,
        savedFight,
        wornSheet;
import '../characters/character_card.dart' show CharacterRole;
import '../engine_campaign.dart'
    show additionalNpcIds, campaignEngineRules, campaignPlayStyle;
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../portraits/portrait_ref.dart' show portraitIdOf;
import '../srd_rules_loader.dart';
import 'campaign_cards.dart';
import 'campaign_cast_service.dart' show CastException;

/// One of a campaign's characters in its row of portraits (#1365).
typedef CastPortrait = ({String id, String name, String? portrait});

/// Where a character stands in the campaign (#514).
enum PlayCharacterRole { player, primaryNpc, npc }

/// One of a campaign's characters as the play screen's Characters view
/// shows it (#514). Read-only.
class PlayCharacter {
  const PlayCharacter({
    required this.id,
    required this.role,
    required this.card,
    this.sheet,
    this.stats,
    this.sheetNote,
    this.story,
    this.cardState,
  });

  final String id;
  final PlayCharacterRole role;

  /// The card's JSON as stored.
  final Map<String, dynamic> card;

  /// The D&D sheet, or null when the card has none (or an unreadable one).
  final CharacterSheet? sheet;

  /// The sheet's numbers, with what the character wears now; null without a
  /// sheet or when they cannot be worked out.
  final SheetStats? stats;

  /// Why [stats] is null although [sheet] is not, shown to the player.
  final String? sheetNote;

  /// The character's campaign state (#515): the card's `mechanical` with
  /// what the campaign's turns left (`mechanical_states`, see
  /// `campaignMechanicalState`), or null when the story has not changed
  /// this character yet.
  final MechanicalState? story;

  /// The card's own `mechanical`, or null when absent or unreadable.
  final MechanicalState? cardState;

  String get name => jsonText(card['name']);
}

/// A campaign's characters for the Characters view (#514).
class CampaignCharacters {
  const CampaignCharacters({
    required this.characters,
    this.narrative = false,
    this.rules,
    this.experience = false,
    this.encumbrance = false,
  });

  /// The campaign's engine rule for encumbrance (#1135).
  final bool encumbrance;

  /// Player character, primary NPC, then the other NPCs in campaign order.
  final List<PlayCharacter> characters;

  /// Story (no dice) play style: no hit points or conditions are tracked.
  final bool narrative;

  /// The SRD rules, or null when they could not be loaded (or no card has a
  /// sheet).
  final SrdRules? rules;

  /// The campaign levels up by experience points (#801), which the
  /// player character's sheet shows.
  final bool experience;
}

/// The fight under way in a campaign, for the battle panel (#1089).
class Battle {
  const Battle({required this.foes, required this.characters, this.order});

  /// Everyone the characters fight, the fallen included, as the latest turn
  /// left them.
  final List<Foe> foes;

  /// The turn order, such as `Initiative: Ari 18, Wolf 12.`, or null before
  /// anyone has rolled (#1116).
  final String? order;

  /// The campaign's characters, as the Characters view shows them.
  final CampaignCharacters characters;

  /// How many foes are still up.
  int get standing => foes.where((foe) => foe.standing).length;
}

/// Reads a campaign's characters for the play screen's Characters view
/// (#514): the cards, their sheets and numbers, and what the story left.
/// Read-only and offline: it reads local rows and the bundled rules, and
/// never writes, so it is safe while a turn plays.
class CampaignCharactersService {
  CampaignCharactersService(
    this._database, {
    Future<SrdRules> Function()? rules,
  }) : _rules = rules ?? SrdRulesLoader.shared.load;

  final LocalDatabaseApi _database;
  final Future<SrdRules> Function() _rules;

  /// Shown when the rules data could not be loaded.
  static const rulesNote =
      'The rules data could not be loaded, so this '
      "sheet's numbers are not shown.";

  /// Shown when the sheet names something the rules do not have.
  static const unknownNote =
      'This sheet names a class, species or '
      "background this app does not know, so its numbers are not shown.";

  /// The characters of [campaignId] in play order. Throws a
  /// [CastException] when the campaign is not on this device.
  Future<CampaignCharacters> load(String campaignId) async {
    final campaign =
        await _database.get('campaigns', campaignId) ??
        (throw const CastException('This campaign is not on this device.'));

    final cards = <(String, PlayCharacterRole, Map<String, dynamic>)>[];
    final seen = <String>{};
    Future<void> add(
      Object? id,
      PlayCharacterRole role, {
      bool npcOnly = false,
    }) async {
      if (id is! String || id.isEmpty || seen.contains(id)) return;
      final card = await cardOf(campaignId, id);
      if (card == null) return;
      if (npcOnly && card['role'] != CharacterRole.npc.wire) return;
      seen.add(id);
      cards.add((id, role, card));
    }

    await add(campaign['user_character_id'], PlayCharacterRole.player);
    await add(campaign['primary_npc_id'], PlayCharacterRole.primaryNpc);
    for (final id in additionalNpcIds(campaign)) {
      await add(id, PlayCharacterRole.npc, npcOnly: true);
    }

    final sheets = [for (final (_, _, card) in cards) characterSheetOf(card)];
    SrdRules? rules;
    if (sheets.any((sheet) => sheet != null)) {
      try {
        rules = await _rules();
      } on Object {
        rules = null;
      }
    }

    final characters = <PlayCharacter>[];
    for (final (index, (id, role, card)) in cards.indexed) {
      final sheet = sheets[index];
      final plain = _cardState(card);
      final cardState = plain == null
          ? null
          : withBardicInspiration(plain, sheet);
      final story = await _story(campaignId, id);
      SheetStats? stats;
      String? note;
      if (sheet != null) {
        if (rules == null) {
          note = rulesNote;
        } else {
          try {
            stats = deriveSheet(wornSheet(sheet, story, rules: rules), rules);
          } on InvalidInputError {
            note = unknownNote;
          }
        }
      }
      characters.add(
        PlayCharacter(
          id: id,
          role: role,
          card: card,
          sheet: sheet,
          stats: stats,
          sheetNote: note,
          story: story == null ? null : _campaignState(cardState, story),
          cardState: cardState,
        ),
      );
    }
    return CampaignCharacters(
      characters: characters,
      narrative: campaignPlayStyle(campaign) == PlayStyle.narrative,
      rules: rules,
      experience: campaignEngineRules(campaign).usesExperience,
      encumbrance: campaignEngineRules(campaign).encumbrance,
    );
  }

  /// The campaign's characters for the row of portraits that opens the story
  /// (#1365), in play order: only their names and cards. Empty when none of
  /// them has a portrait.
  Future<List<CastPortrait>> portraits(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) return const [];
    final cast = <CastPortrait>[];
    for (final id in {
      campaign['user_character_id'],
      campaign['primary_npc_id'],
      ...additionalNpcIds(campaign),
    }) {
      if (id is! String || id.isEmpty) continue;
      final card = await cardOf(campaignId, id);
      if (card == null) continue;
      cast.add((
        id: id,
        name: jsonText(card['name']),
        portrait: portraitIdOf(card),
      ));
    }
    return cast.any((one) => one.portrait != null) ? cast : const [];
  }

  /// The fight under way in [campaignId] (#1089), or null when there is
  /// none, as in a Story (no dice) campaign. It is the latest turn's (see
  /// `savedFight`), so an undone turn takes its fight with it. The
  /// characters are read only when there is one.
  Future<Battle?> battle(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null ||
        campaignPlayStyle(campaign) == PlayStyle.narrative) {
      return null;
    }
    final turns = await _database.listCampaignFields(
      'turns',
      campaignId,
      const ['id'],
    );
    final id = turns.lastOrNull?['id'];
    final latest = id is String ? await _database.get('turns', id) : null;
    final fight = latest == null ? null : savedFight([latest]);
    if (fight == null) return null;
    return Battle(
      foes: fight.foes,
      order: initiativeLine(fight),
      characters: await load(campaignId),
    );
  }

  /// The card [campaignId] plays [characterId] with: the campaign's own
  /// copy when it has one (#515), else the device's saved character (see
  /// [CampaignCards]). Every read in this service goes through here.
  Future<Map<String, dynamic>?> cardOf(String campaignId, String characterId) =>
      CampaignCards(_database).card(campaignId, characterId);

  /// [story] with the sheet values of [card] (see `campaignMechanicalState`);
  /// [story] itself when they cannot be combined.
  static MechanicalState _campaignState(
    MechanicalState? card,
    MechanicalState story,
  ) {
    try {
      return campaignMechanicalState(card: card, story: story);
    } on EngineValueError {
      return story;
    }
  }

  Future<MechanicalState?> _story(String campaignId, String id) async {
    try {
      return await EngineStateStore(_database).mechanicalState(campaignId, id);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  static MechanicalState? _cardState(Map<String, dynamic> card) {
    final mechanical = card['mechanical'];
    if (mechanical is! Map) return null;
    try {
      return MechanicalState.validate(mechanical);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }
}
