import '../../engine/engine.dart'
    show
        CastAges,
        CastRole,
        castAges,
        EngineEnv,
        EngineValueError,
        MechanicalState,
        PlayStyle,
        campaignMechanicalState,
        changedGear,
        characterSheetOf,
        withoutGear;
import '../characters/card_greetings.dart';
import '../characters/character_card.dart';
import '../diagnostic_logger.dart';
import '../engine_campaign.dart'
    show
        additionalNpcIds,
        campaignPlayStyle,
        openingGreetingKey,
        openingUserGreetingKey;
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../places/card_places_copier.dart';
import 'campaign_cast_service.dart' show CastException;
import 'campaign_row_repository.dart';
import 'campaign_store.dart';

/// The campaign row key holding the campaign's own copies of its
/// characters (#515): `{<characterId>: <card JSON>}`.
const characterCopiesKey = 'character_copies';

/// [campaign]'s own copy of [characterId], with `id` set to it, or null
/// when it has none or the entry is not a JSON object. Pure.
Map<String, dynamic>? campaignCardCopy(
  Map<String, dynamic>? campaign,
  String characterId,
) {
  final copies = campaign?[characterCopiesKey];
  if (copies is! Map) return null;
  final copy = copies[characterId];
  if (copy is! Map) return null;
  return {...Map<String, dynamic>.from(copy), 'id': characterId};
}

/// The cards a campaign plays its characters with (#515): its own copy when
/// it has one, else the device's saved character. Every campaign-scoped
/// card read goes through here, the one place a campaign's card is read
/// (ADR-016). The saved character is never written: an edit made in a
/// campaign is saved as that campaign's copy ([save]).
class CampaignCards {
  CampaignCards(
    this._database, {
    DiagnosticLogger logger = const DiagnosticLogger(),
    EngineEnv env = const EngineEnv(),
  }) : _env = env,
       _cardPlaces = CardPlacesCopier(_database, logger: logger, env: env);

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);
  final EngineEnv _env;
  final CardPlacesCopier _cardPlaces;

  /// The card [campaignId] plays [characterId] with, or null when
  /// [characterId] is not a String or neither a copy nor a saved row exists.
  /// A campaign that is not stored plays the saved characters.
  Future<Map<String, dynamic>?> card(
    String campaignId,
    Object? characterId,
  ) async {
    if (characterId is! String) return null;
    return cardIn(await _rows.get(campaignId), characterId);
  }

  /// As [card], with the campaign row already read (null: no copies).
  Future<Map<String, dynamic>?> cardIn(
    Map<String, dynamic>? campaign,
    Object? characterId,
  ) async {
    if (characterId is! String) return null;
    return campaignCardCopy(campaign, characterId) ??
        await _database.get('characters', characterId);
  }

  /// The cards [campaign] plays its characters with; one missing from this
  /// device is left out.
  Future<List<Map<String, dynamic>>> memberCards(
    Map<String, dynamic> campaign,
  ) async => [
    for (final id in _memberIds(campaign)) ?await cardIn(campaign, id),
  ];

  /// [campaign]'s characters under 18 or of unknown age (#1049), from the
  /// cards the campaign plays with.
  Future<CastAges> ages(Map<String, dynamic>? campaign) async => castAges([
    if (campaign != null)
      for (final id in _memberIds(campaign))
        (
          id: id,
          role: id == campaign['user_character_id']
              ? CastRole.player
              : id == campaign['primary_npc_id']
              ? CastRole.primaryNpc
              : CastRole.npc,
          card: await cardIn(campaign, id),
        ),
  ]);

  /// [characterId]'s card in [campaignId] for the editor: the campaign card,
  /// with `mechanical.hit_points_current` set to the campaign state's current
  /// hit points when the story has a row and the campaign is not narrative, so
  /// the editor shows the hit points the story has. Throws a [CastException]
  /// when the campaign is not stored or [characterId] is not one of its
  /// characters.
  Future<Map<String, dynamic>> editable(
    String campaignId,
    String characterId,
  ) async {
    final campaign = await _campaign(
      campaignId,
      (message) => CastException(message),
    );
    if (_slotRole(campaign, characterId) == null) {
      throw const CastException('This character is not in this campaign.');
    }
    final found = await cardIn(campaign, characterId);
    if (found == null) {
      throw const CastException('This character is not on this device.');
    }
    final result = Map<String, dynamic>.from(found);
    final mechanical = result['mechanical'];
    if (mechanical is Map &&
        campaignPlayStyle(campaign) != PlayStyle.narrative) {
      final story = await _story(campaignId, characterId);
      if (story != null) {
        final state = campaignMechanicalState(
          card: _state(mechanical),
          story: story,
          env: _env,
        );
        result['mechanical'] = {
          ...Map<String, dynamic>.from(mechanical),
          'hit_points_current': state.hitPointsCurrent,
        };
      }
    }
    return result;
  }

  /// Saves [character] as [campaignId]'s copy of [characterId] (#515).
  /// The saved character is never written.
  ///
  /// Throws a [CampaignApiException] when the campaign is not stored,
  /// [characterId] is not one of its characters, the role does not match
  /// the slot, the name is missing, or another of the campaign's characters
  /// already has the name. When the campaign is not narrative, the story has
  /// a row for the character and the copy's current hit points differ from
  /// it, that change is written to the story row in the same transaction
  /// (clamped to the maximum), keeping its conditions and audit.
  ///
  /// [greetingMoves] says where each greeting of the card as it was is now
  /// (null: deleted), so the greeting the campaign opens with stays the same
  /// one (#1311).
  Future<SavedCharacter> save(
    String campaignId,
    String characterId,
    Map<String, dynamic> character, {
    required String expectedRole,
    Map<int, int?> greetingMoves = const {},
  }) async {
    late Map<String, dynamic> copy;
    final rows = <LocalRow>[];
    await _rows.update(
      campaignId,
      (campaign) async {
        final slot = _slotRole(campaign, characterId);
        if (slot == null) {
          throw const CampaignApiException(
            'This character is not in this campaign.',
          );
        }
        if (character['role'] != expectedRole || expectedRole != slot) {
          throw const CampaignApiException(
            'Character role does not match the selected slot',
          );
        }
        final name = character['name'];
        if (name is! String || isUnnamedCharacter(name)) {
          throw const CampaignApiException('Character name is required');
        }
        final wanted = name.trim().toLowerCase();
        for (final other in _memberIds(campaign)) {
          if (other == characterId) continue;
          final otherName = jsonText((await cardIn(campaign, other))?['name']);
          if (otherName.trim().toLowerCase() == wanted) {
            final shown = name.trim();
            throw CampaignApiException(
              'Another character in this campaign is already called $shown. '
              'Rename one so the story can tell them apart.',
            );
          }
        }
        copy = <String, dynamic>{...character, 'id': characterId};
        // A current above the maximum would make the copy's sheet unreadable.
        if (copy['mechanical'] case final Map mechanical
            when mechanical['hit_points_current'] is int &&
                mechanical['hit_points_maximum'] is int &&
                (mechanical['hit_points_current'] as int) >
                    (mechanical['hit_points_maximum'] as int)) {
          copy['mechanical'] = {
            ...Map<String, dynamic>.from(mechanical),
            'hit_points_current': mechanical['hit_points_maximum'],
          };
        }
        if (campaignPlayStyle(campaign) != PlayStyle.narrative) {
          var story = await _story(campaignId, characterId);
          // What the player equips or takes off by hand goes over what the
          // story said of it.
          final byHand = changedGear(
            characterSheetOf(await cardIn(campaign, characterId)),
            characterSheetOf(copy),
          );
          if (story != null && story.gearWorn.keys.any(byHand.contains)) {
            story = withoutGear(story, byHand);
            rows.add(
              EngineStateStore.mechanicalStateRow(
                campaignId,
                characterId,
                story,
              ),
            );
          }
          final mechanical = copy['mechanical'];
          final wantedHp = mechanical is Map
              ? mechanical['hit_points_current']
              : null;
          if (story != null &&
              wantedHp is int &&
              wantedHp != story.hitPointsCurrent) {
            // The story's current hit points stand in for the copy's until
            // they are set below, so a value above a lowered maximum does not
            // make the copy's sheet values unreadable.
            final sheet = Map<dynamic, dynamic>.from(mechanical as Map)
              ..remove('hit_points_current');
            final state = campaignMechanicalState(
              card: _state(sheet),
              story: story,
              env: _env,
            );
            final maximum = state.hitPointsMaximum;
            final clamped = wantedHp < 0
                ? 0
                : (maximum != null && wantedHp > maximum ? maximum : wantedHp);
            rows.add(
              EngineStateStore.mechanicalStateRow(
                campaignId,
                characterId,
                state.copyWith({'hit_points_current': clamped}),
              ),
            );
          }
        }
        final opening = await _openingGreeting(
          campaign,
          characterId,
          greetingMoves,
        );
        final copies = campaign[characterCopiesKey];
        return {
          for (final MapEntry(:key, :value) in campaign.entries)
            if (key != opening?.key) key: value,
          if (opening != null && opening.index != null)
            opening.key: opening.index,
          characterCopiesKey: {
            if (copies is Map) ...Map<String, dynamic>.from(copies),
            characterId: copy,
          },
        };
      },
      notFound: () =>
          const CampaignApiException('This campaign is not on this device.'),
      alsoWrite: (_) => rows,
    );
    return SavedCharacter(copy);
  }

  /// The opening greeting setting [campaign] needs after [characterId]'s
  /// greetings moved as [moves] say: its key and new index (null removes it,
  /// for a deleted greeting), or null when nothing changes.
  Future<({String key, int? index})?> _openingGreeting(
    Map<String, dynamic> campaign,
    String characterId,
    Map<int, int?> moves,
  ) async {
    if (moves.isEmpty) return null;
    final userChosen = campaign[openingUserGreetingKey] is int;
    final String key;
    if (characterId == campaign['primary_npc_id'] && !userChosen) {
      key = openingGreetingKey;
    } else if (characterId == campaign['user_character_id']) {
      // The player's card opens the story when it was chosen, or when the
      // main NPC's has no greeting.
      final npc = await cardIn(campaign, campaign['primary_npc_id']);
      if (!userChosen && chooseCardGreeting(cardGreetings(npc)) != null) {
        return null;
      }
      key = openingUserGreetingKey;
    } else {
      return null;
    }
    final Object? stored = campaign[key];
    var chosen = stored is int ? stored : null;
    if (chosen == null) {
      // Nothing stored: the campaign opens with the first one written.
      final greetings = cardGreetings(await cardIn(campaign, characterId));
      final first = greetings.indexWhere((text) => text.trim().isNotEmpty);
      if (first < 0 || moves[first] == first) return null;
      chosen = first;
    }
    if (!moves.containsKey(chosen) || moves[chosen] == stored) return null;
    return (key: key, index: moves[chosen]);
  }

  /// Copies the places (#356) and lore (#474) of the campaign card of
  /// [characterId] into [campaignId], as after a new review of its
  /// lorebook. Places already there gain only new aliases; lore already
  /// there is updated by entry name; none is taken away.
  Future<void> copyLorebook(String campaignId, String characterId) async {
    final campaign = await _campaign(
      campaignId,
      (message) => CastException(message),
    );
    final user = await cardIn(campaign, campaign['user_character_id']);
    final rows = await _cardPlaces.rowsFor(campaignId, [
      characterId,
    ], userName: jsonText(user?['name']));
    if (rows.isEmpty) return;
    await _database.applyChanges(LocalChanges(rows: rows));
  }

  Future<Map<String, dynamic>> _campaign(
    String campaignId,
    Exception Function(String message) error,
  ) async =>
      await _rows.get(campaignId) ??
      (throw error('This campaign is not on this device.'));

  /// The role of [characterId]'s slot in [campaign] (`user` or `npc`), or
  /// null when it is not one of its characters.
  static String? _slotRole(Map<String, dynamic> campaign, String characterId) {
    if (campaign['user_character_id'] == characterId) {
      return CharacterRole.user.wire;
    }
    if (campaign['primary_npc_id'] == characterId ||
        additionalNpcIds(campaign).contains(characterId)) {
      return CharacterRole.npc.wire;
    }
    return null;
  }

  /// The IDs of [campaign]'s characters: player, primary NPC, other NPCs.
  static List<String> _memberIds(Map<String, dynamic> campaign) => [
    if (campaign['user_character_id'] case final String id when id.isNotEmpty)
      id,
    if (campaign['primary_npc_id'] case final String id when id.isNotEmpty) id,
    ...additionalNpcIds(campaign),
  ];

  /// The story's row for [characterId] in [campaignId], or null when there
  /// is none or it cannot be read.
  Future<MechanicalState?> _story(String campaignId, String characterId) async {
    try {
      return await EngineStateStore(_database)
          .mechanicalState(campaignId, characterId);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }

  MechanicalState? _state(Map<dynamic, dynamic> mechanical) {
    try {
      return MechanicalState.validate(mechanical, _env);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
  }
}

/// A [CampaignStore] whose saveCharacter saves [characterId]'s copy in
/// [campaignId] through [cards] (#515); everything else is [inner]'s. Given
/// to CharacterSetupPage when editing a campaign's character, so Import,
/// Randomize and Generate, which replace the draft, still save over the same
/// campaign character, and the saved character is never written.
class CampaignCopyStore implements CampaignStore {
  CampaignCopyStore(this.inner, this.cards, this.campaignId, this.characterId);

  final CampaignStore inner;
  final CampaignCards cards;
  final String campaignId;
  final String characterId;

  /// Where the card's greetings moved in the edit being saved.
  Map<int, int?> greetingMoves = const {};

  /// Nothing here is saved in the library, so nothing is overwritten.
  @override
  Future<List<SameNamedCharacter>> charactersNamed(
    String name,
    String role,
  ) async => const [];

  @override
  Future<List<CampaignSummary>> listCampaigns() => inner.listCampaigns();

  @override
  Future<void> renameCampaign(String campaignId, String title) =>
      inner.renameCampaign(campaignId, title);

  @override
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    String? primaryNpcId,
    List<String> additionalNpcIds = const [],
    String playStyle = 'rules',
    Map<String, dynamic>? contentLimits,
    String campaignType = 'adventure',
    int? openingGreeting,
    int? openingUserGreeting,
    String houseRules = '',
    Map<String, dynamic>? engineRules,
    String relationshipStart = 'uncertain',
    String storyTone = '',
    String worldRules = '',
    Map<String, Map<String, dynamic>> characterCopies = const {},
  }) => inner.createCampaign(
    title: title,
    premise: premise,
    userCharacterId: userCharacterId,
    primaryNpcId: primaryNpcId,
    additionalNpcIds: additionalNpcIds,
    playStyle: playStyle,
    contentLimits: contentLimits,
    campaignType: campaignType,
    openingGreeting: openingGreeting,
    openingUserGreeting: openingUserGreeting,
    houseRules: houseRules,
    engineRules: engineRules,
    relationshipStart: relationshipStart,
    storyTone: storyTone,
    worldRules: worldRules,
    characterCopies: characterCopies,
  );

  @override
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  }) => inner.previewCharacter(
    format: format,
    content: content,
    sourceName: sourceName,
  );

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) => cards.save(
    campaignId,
    characterId,
    character,
    expectedRole: expectedRole,
    greetingMoves: greetingMoves,
  );

  @override
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) =>
      inner.listSnapshots(campaignId);

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) => inner.restoreSnapshot(campaignId: campaignId, snapshotId: snapshotId);
}
