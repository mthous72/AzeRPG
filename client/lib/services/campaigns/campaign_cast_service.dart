import '../portraits/scene_writer.dart';
import '../../engine/engine.dart'
    show
        EngineValueError,
        MechanicalState,
        PlayStyle,
        campaignMechanicalState,
        CampaignType,
        isMinor,
        maxCampaignNpcs,
        maxFollowedNpcs;
import '../character_generator.dart';
import '../characters/card_character_service.dart';
import '../characters/card_repair.dart';
import '../characters/character_card.dart';
import '../characters/character_copies.dart';
import '../characters/hidden_characters.dart';
import '../characters/lorebook_suggester.dart';
import '../settings/favorite_characters_store.dart';
import '../diagnostic_logger.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../places/card_places_copier.dart';
import '../turns/device_turn_engine.dart' show DeviceTurnEngine;
import '../starter_characters/starter_character_ids.dart';
import 'campaign_cards.dart';
import 'campaign_row_repository.dart';
import 'campaign_store.dart';

export '../engine_campaign.dart' show additionalNpcIds, additionalNpcIdsKey;

/// A change to a campaign's NPCs that cannot be made. [message] is shown
/// to the player.
class CastException implements Exception {
  const CastException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// An NPC that cannot join because another of the campaign's characters
/// already has its [name], without regard to case: the story could not
/// tell them apart.
class CastNameClash extends CastException {
  const CastNameClash(this.name, String message) : super(message);

  /// The NPC's name, trimmed.
  final String name;
}

/// One of a campaign's other NPCs, with their hit points and conditions in
/// the campaign when they are worth showing.
class CastNpc {
  const CastNpc(
    this.character, {
    this.status,
    this.currentActivity = '',
    this.pursuit = '',
    this.deleted = false,
  });

  final SavedCharacter character;

  /// Whether the player deleted them from the library: they go for good when
  /// no campaign uses them.
  final bool deleted;

  /// Such as `Bram: 3/8 hit points · prone`, or null when they are
  /// unhurt and have no condition.
  final String? status;

  /// What the story has them doing now and pursuing (#923): '' when unset.
  final String currentActivity;
  final String pursuit;

  String get id => character.json['id'] as String;
  String get name => jsonText(character.json['name']);
}

/// A campaign's NPCs as the cast screen shows them.
class CampaignCast {
  const CampaignCast({
    required this.primaryNpcName,
    this.members = const [],
    this.candidates = const [],
    this.narrative = false,
    this.hasPrimaryNpc = true,
    this.canFollow = false,
    this.followed = const [],
  });

  /// Whether this campaign can follow how other NPCs feel (#1158): a
  /// player's relationship campaign with a main NPC.
  final bool canFollow;

  /// The other NPCs it follows, by character ID.
  final List<String> followed;

  /// Whether the campaign has a primary NPC. A simple-mode campaign may
  /// have none (#432).
  final bool hasPrimaryNpc;

  /// Whether the campaign is played with no game mechanics: its NPCs show
  /// no hit points and are edited without them.
  final bool narrative;

  /// The primary NPC's name, or '' when it cannot be found.
  final String primaryNpcName;

  /// The other NPCs, in the order the campaign lists them.
  final List<CastNpc> members;

  /// The saved NPCs that could join: every NPC on this device that is not
  /// already one of the campaign's, by name.
  final List<SavedCharacter> candidates;

  /// Whether there are as many other NPCs as a campaign can have
  /// (Advanced features on): the primary NPC is not counted.
  bool get isFull => members.length >= maxCampaignNpcs;

  /// Every NPC of the campaign, the primary NPC included.
  int get npcCount => members.length + (hasPrimaryNpc ? 1 : 0);

  /// Whether the campaign has as many NPCs as it can have, counting the
  /// primary NPC, as simple mode counts them (#432, #436).
  bool get isFullCountingMainNpc => npcCount >= maxCampaignNpcs;
}

/// Reads and changes the other NPCs of campaigns kept on this device. An NPC
/// joins from the device's saved characters (or with this campaign's own
/// copy, if it had one before it was removed). Editing one changes only
/// this campaign's copy (#515, see [CampaignCards]): the saved character and
/// every other campaign are left as they were.
class CampaignCastService {
  CampaignCastService(
    this._database, {
    required this.characters,
    this.generator,
    this.repairer,
    this.lorebookSuggester,
    this.cardCharacters,
    this.favorites,
    this._campaignGenerator,
    this._campaignRepairer,
    this._campaignLorebookSuggester,
    this.scenes,
    DiagnosticLogger logger = const DiagnosticLogger(),
  }) : _cardPlaces = CardPlacesCopier(_database, logger: logger),
       cards = CampaignCards(_database, logger: logger);

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);

  /// The characters the player starred (#787), listed first when choosing an
  /// NPC to add. Null lists them by name only.
  final FavoriteCharactersStore? favorites;

  /// Copies the places (#356) and lore (#474) kept with an NPC into the
  /// campaign it joins.
  final CardPlacesCopier _cardPlaces;

  /// The cards the campaigns play their characters with, and where an edit
  /// of one is saved (#515).
  final CampaignCards cards;

  /// Where a new NPC is saved, as the campaign creation screen saves one.
  /// An edit wraps it in a `CampaignCopyStore`, so it saves this campaign's
  /// copy instead.
  final CampaignStore characters;

  /// Writes a new NPC with a language model; null hides it.
  final CharacterGenerator? generator;

  /// Proposes fixes for an NPC's card with a language model; null hides
  /// it.
  final CardRepairer? repairer;

  /// Pre-ticks the places in an NPC card's lorebook (#356); null ticks
  /// none.
  final LorebookSuggester? lorebookSuggester;

  /// Pulls the characters an imported card describes into the library
  /// (#785); null hides **Find characters in this card**.
  final CardCharacterService? cardCharacters;

  final CharacterGenerator? Function(String campaignId)? _campaignGenerator;
  final CardRepairer? Function(String campaignId)? _campaignRepairer;
  final LorebookSuggester? Function(String campaignId)?
  _campaignLorebookSuggester;

  /// Works out what a picture shows from the last turns (#1395); null in
  /// offline mode.
  final SceneWriter? scenes;

  /// [generator] for [campaignId]'s NPCs: with the campaign's choice for
  /// character cards (#446) when one is given.
  CharacterGenerator? generatorFor(String campaignId) =>
      _campaignGenerator?.call(campaignId) ?? generator;

  /// [repairer] for [campaignId]'s NPCs, as [generatorFor].
  CardRepairer? repairerFor(String campaignId) =>
      _campaignRepairer?.call(campaignId) ?? repairer;

  /// [lorebookSuggester] for [campaignId]'s NPCs, as [generatorFor].
  LorebookSuggester? lorebookSuggesterFor(String campaignId) =>
      _campaignLorebookSuggester?.call(campaignId) ?? lorebookSuggester;

  /// The NPCs of [campaignId]. Throws a [CastException] when it is not on
  /// this device.
  Future<CampaignCast> load(String campaignId) async {
    final campaign = await _campaign(campaignId);
    final hidden = await HiddenCharacters(_database).ids();
    final byId = {
      for (final row in await _database.list('characters'))
        if (row['id'] case final String id) id: row,
    };
    final primary = await cards.cardIn(campaign, campaign['primary_npc_id']);
    final narrative = campaignPlayStyle(campaign) == PlayStyle.narrative;
    final members = <CastNpc>[];
    for (final id in additionalNpcIds(campaign)) {
      final row = await cards.cardIn(campaign, id);
      if (row == null || row['role'] != CharacterRole.npc.wire) continue;
      final state = await _state(campaignId, id, row);
      members.add(
        CastNpc(
          SavedCharacter(row),
          deleted: hidden.contains(id),
          status: narrative ? null : _status(row, state),
          currentActivity: state?.currentActivity ?? '',
          pursuit: state?.pursuit ?? '',
        ),
      );
    }
    final taken = {
      campaign['user_character_id'],
      campaign['primary_npc_id'],
      for (final member in members) member.id,
    };
    // Each saved NPC once, and none that is a copy of one in the campaign
    // (#974).
    final candidates =
        distinctCharacters(
          [
            for (final row in byId.values)
              if (!hidden.contains(row['id']) &&
                  row['role'] == CharacterRole.npc.wire &&
                  !taken.contains(row['id']) &&
                  !isUnnamedCharacter(jsonText(row['name'])))
                SavedCharacter(row),
          ],
          (character) => character.json,
          taken: [for (final id in taken) ?byId[id]],
        )..sort((a, b) {
          final byKind = compareStartersLast(a.id, b.id);
          return byKind != 0
              ? byKind
              : jsonText(a.json['name'])
                    .toLowerCase()
                    .compareTo(jsonText(b.json['name']).toLowerCase());
        });
    return CampaignCast(
      primaryNpcName: jsonText(primary?['name']),
      members: members,
      candidates: candidates,
      narrative: narrative,
      canFollow:
          !isGameMasterStory(campaign) &&
          campaignTypeOf(campaign) == CampaignType.relationship,
      followed: followedNpcIds(campaign),
      hasPrimaryNpc:
          campaign['primary_npc_id'] != null &&
          campaign['primary_npc_id'] != '',
    );
  }

  /// Follows how [characterId], one of the campaign's other NPCs, feels
  /// about the player character, or stops (#1158). A child is not followed,
  /// and at most [maxFollowedNpcs] are.
  Future<void> follow(
    String campaignId,
    String characterId, {
    required bool following,
  }) async {
    if (following) {
      final campaign = await _campaign(campaignId);
      final card = await cards.cardIn(campaign, characterId);
      if (card != null && isMinor(card)) {
        throw const CastException('A child cannot be followed.');
      }
    }
    await _rows.update(campaignId, (campaign) {
      final ids = [
        for (final id in followedNpcIds(campaign))
          if (id != characterId) id,
        if (following && additionalNpcIds(campaign).contains(characterId))
          characterId,
      ];
      if (ids.length > maxFollowedNpcs) {
        throw const CastException(
          'A campaign can follow two characters besides the main NPC.',
        );
      }
      final changed = {...campaign}..remove(followedNpcIdsKey);
      if (ids.isNotEmpty) changed[followedNpcIdsKey] = ids;
      return changed;
    }, notFound: _notFound);
  }

  /// Adds the saved NPC [characterId] to [campaignId]'s other NPCs; one
  /// already there stays where it is. Throws a [CastException] when it
  /// cannot join: it is not an NPC, is the primary NPC, the campaign is
  /// full, or (a [CastNameClash]) it has the name of another of the
  /// campaign's characters.
  ///
  /// A campaign is full at [maxCampaignNpcs] other NPCs; with
  /// [countMainNpc], as in simple mode (#436), at [maxCampaignNpcs] NPCs
  /// counting the primary NPC. An NPC added to a campaign with no primary
  /// NPC joins the others: it is never made the primary NPC.
  ///
  /// The places kept with the NPC (#356) are added to the campaign's in the
  /// same write.
  Future<void> add(
    String campaignId,
    String characterId, {
    bool countMainNpc = false,
  }) async {
    var places = <LocalRow>[];
    await _rows.update(
      campaignId,
      (campaign) async {
        final ids = additionalNpcIds(campaign);
        if (ids.contains(characterId)) return null;
        final character = await cards.cardIn(campaign, characterId);
        if (character == null || character['role'] != CharacterRole.npc.wire) {
          throw const CastException('Only a saved NPC can join a campaign.');
        }
        if (characterId == campaign['primary_npc_id']) {
          throw const CastException(
            'This is already the campaign\'s main NPC.',
          );
        }
        if (countMainNpc) {
          final hasPrimary =
              campaign['primary_npc_id'] != null &&
              campaign['primary_npc_id'] != '';
          if (ids.length + (hasPrimary ? 1 : 0) >= maxCampaignNpcs) {
            throw const CastException(
              'A campaign can have at most $maxCampaignNpcs NPCs.',
            );
          }
        } else if (ids.length >= maxCampaignNpcs) {
          throw const CastException(
            'A campaign can have at most $maxCampaignNpcs other NPCs.',
          );
        }
        final name = jsonText(character['name']).trim().toLowerCase();
        for (final id in [
          campaign['user_character_id'],
          campaign['primary_npc_id'],
          ...ids,
        ]) {
          // A simple-mode campaign may have no primary NPC (#432).
          if (id is! String) continue;
          final other = await cards.cardIn(campaign, id);
          if (jsonText(other?['name']).trim().toLowerCase() == name) {
            final shown = jsonText(character['name']).trim();
            throw CastNameClash(
              shown,
              'Another character in this campaign is already called $shown. '
              'Rename one so the story can tell them apart.',
            );
          }
        }
        places = await _cardPlaces.rowsFor(campaignId, [
          characterId,
        ], userName: await _userName(campaign));
        return {
          ...campaign,
          additionalNpcIdsKey: [...ids, characterId],
        };
      },
      notFound: _notFound,
      alsoWrite: (_) => places,
    );
  }

  /// Adds the places (#356) and lore (#474) kept with [characterId] to
  /// [campaignId]'s, as after a new review of its lorebook. Places already
  /// there gain only new aliases; lore already there is updated by entry
  /// name; none is taken away.
  /// This campaign's copy of [characterId] when it has one (see
  /// [CampaignCards.copyLorebook]).
  Future<void> copyCardLorebook(String campaignId, String characterId) =>
      cards.copyLorebook(campaignId, characterId);

  /// The name of [campaign]'s player character, as the campaign plays
  /// them, or ''.
  Future<String> _userName(Map<String, dynamic> campaign) async => jsonText(
    (await cards.cardIn(campaign, campaign['user_character_id']))?['name'],
  );

  /// Removes [characterId] from [campaignId]'s other NPCs. The character
  /// stays on the device, and what the campaign recorded about them, such
  /// as their hit points and memories, is kept in case they join again.
  Future<void> remove(String campaignId, String characterId) async {
    await _rows.update(campaignId, (campaign) {
      final ids = additionalNpcIds(campaign);
      if (!ids.contains(characterId)) return null;
      return {
        ...campaign,
        additionalNpcIdsKey: [
          for (final id in ids)
            if (id != characterId) id,
        ],
      };
    }, notFound: _notFound);
    await HiddenCharacters(_database).purge();
  }

  static Object _notFound() =>
      const CastException('This campaign is not on this device.');

  Future<Map<String, dynamic>> _campaign(String campaignId) async =>
      await _rows.get(campaignId) ?? (throw _notFound());

  /// [characterId]'s state in [campaignId]: the card's numbers with what the
  /// story kept (see `campaignMechanicalState`), or null when there is none
  /// or it cannot be read.
  Future<MechanicalState?> _state(
    String campaignId,
    String characterId,
    Map<String, dynamic> character,
  ) async {
    try {
      final card = character['mechanical'];
      final story = await EngineStateStore(_database)
          .mechanicalState(campaignId, characterId);
      final cardState = card is Map ? MechanicalState.validate(card) : null;
      if (story == null && cardState == null) return null;
      return campaignMechanicalState(card: cardState, story: story);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// A line about [character]'s hit points and conditions when they are
  /// worth showing, or null.
  String? _status(Map<String, dynamic> character, MechanicalState? state) {
    if (state == null) return null;
    final current = state.hitPointsCurrent;
    final maximum = state.hitPointsMaximum;
    final hurt = current != null && (maximum == null || current < maximum);
    if (!hurt && state.conditions.isEmpty) return null;
    return DeviceTurnEngine.statusLine(jsonText(character['name']), state);
  }
}
