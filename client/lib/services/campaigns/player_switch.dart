/// Carrying on as one of the campaign's other characters after the player's
/// character dies (#1330).
///
/// The chosen character, one of the campaign's NPCs or a saved player
/// character who joins it, becomes the player's character, and the dead one
/// stays in the campaign as one of its other NPCs. Each switch is kept on the campaign
/// row with the turn it was made after, so restoring to an earlier turn takes
/// it back.
library;

import '../../engine/engine.dart';
import '../characters/character_copies.dart';
import '../characters/character_card.dart';
import '../characters/character_sheet_builder.dart';
import '../characters/hidden_characters.dart';
import '../engine_campaign.dart';
import '../engine_state_store.dart';
import '../local_database_api.dart';
import '../places/card_places_copier.dart';
import '../json_coerce.dart';
import '../srd_rules_loader.dart';
import 'campaign_cards.dart';
import 'level_up_service.dart';

/// The campaign row's switches, oldest first.
const playerSwitchesKey = 'player_switches';

/// One switch of the player's character.
class PlayerSwitch {
  const PlayerSwitch({
    required this.after,
    required this.from,
    required this.to,
    required this.wasPrimary,
    required this.wasFollowed,
    required this.experience,
    this.joined = false,
  });

  /// The latest turn when the switch was made.
  final int after;

  /// The character who died, and the one played since.
  final String from;
  final String to;

  /// Whether [to] was the main NPC, and was followed (#1158).
  final bool wasPrimary;
  final bool wasFollowed;

  /// The XP [from] had, which [to] starts with.
  final int experience;

  /// Whether [to] was not in the campaign before (#1330).
  final bool joined;

  static PlayerSwitch? tryParse(Object? json) => switch (json) {
    {
      'after': final int after,
      'from': final String from,
      'to': final String to,
      'was_primary': final bool wasPrimary,
      'was_followed': final bool wasFollowed,
      'experience': final int experience,
    } =>
      PlayerSwitch(
        after: after,
        from: from,
        to: to,
        wasPrimary: wasPrimary,
        wasFollowed: wasFollowed,
        experience: experience,
        joined: (json as Map)['joined'] == true,
      ),
    _ => null,
  };

  Map<String, dynamic> toJson() => {
    'after': after,
    'from': from,
    'to': to,
    'was_primary': wasPrimary,
    'was_followed': wasFollowed,
    'experience': experience,
    if (joined) 'joined': true,
  };
}

/// [campaign]'s switches, oldest first; one that cannot be read is left out.
List<PlayerSwitch> playerSwitches(Map<String, dynamic>? campaign) => [
  if (campaign?[playerSwitchesKey] case final List saved)
    for (final entry in saved) ?PlayerSwitch.tryParse(entry),
];

/// Whether [characterId], whose card in the library has [libraryRole], is one
/// of the NPCs of [campaign]: a player's character who died and was replaced
/// keeps a `user` card, and the campaign's copy says `npc`.
bool isNpcOfCampaign(
  Map<String, dynamic> campaign,
  String characterId,
  Object? libraryRole,
) =>
    libraryRole == 'npc' ||
    campaignCardCopy(campaign, characterId)?['role'] == 'npc';

/// A restore of [campaign] to [sequence], with [mechanicalStates] as the
/// restore point has them: the switches made after it are taken back, and the
/// characters switched to before it keep the XP they started with.
({Map<String, dynamic> campaign, List<Map<String, dynamic>> mechanicalStates})
restoredPlayerSwitches(
  Map<String, dynamic> campaign,
  int sequence,
  List<Map<String, dynamic>> mechanicalStates,
) {
  final switches = playerSwitches(campaign);
  if (switches.isEmpty) {
    return (campaign: campaign, mechanicalStates: mechanicalStates);
  }
  var restored = campaign;
  while (switches.isNotEmpty && switches.last.after > sequence) {
    restored = _takenBack(restored, switches.removeLast());
  }
  restored = {...restored}..remove(playerSwitchesKey);
  if (switches.isNotEmpty) {
    restored[playerSwitchesKey] = [for (final made in switches) made.toJson()];
  }
  var states = mechanicalStates;
  for (final made in switches) {
    states = _withExperience(restored, made.to, made.experience, states);
  }
  return (campaign: restored, mechanicalStates: states);
}

Map<String, dynamic> _takenBack(
  Map<String, dynamic> campaign,
  PlayerSwitch made,
) {
  if (campaign['user_character_id'] != made.to) return campaign;
  final primary = campaign['primary_npc_id'];
  final toPrimary = made.wasPrimary && (primary == null || primary == '');
  final others = [
    for (final id in additionalNpcIds(campaign))
      if (id != made.from) id,
    // One who joined with the switch leaves with it.
    if (!toPrimary && !made.joined) made.to,
  ];
  final followed = [...followedNpcIds(campaign), if (made.wasFollowed) made.to];
  return _withCast(
    campaign,
    player: made.from,
    primary: toPrimary ? made.to : primary,
    others: others,
    followed: followed,
    cards: {
      made.from: ?_withRole(campaignCardCopy(campaign, made.from), 'user'),
      if (!made.joined)
        made.to: ?_withRole(campaignCardCopy(campaign, made.to), 'npc'),
    },
    without: made.joined ? made.to : null,
  );
}

Map<String, dynamic>? _withRole(Map<String, dynamic>? card, String role) =>
    card == null ? null : {...card, 'role': role};

Map<String, dynamic> _withCast(
  Map<String, dynamic> campaign, {
  required String player,
  required Object? primary,
  required List<String> others,
  required List<String> followed,
  required Map<String, Map<String, dynamic>> cards,
  String? without,
}) {
  final copies = {
    if (campaign[characterCopiesKey] case final Map saved) ...saved,
    ...cards,
  }..remove(without);
  final changed = {...campaign, 'user_character_id': player}
    ..remove('primary_npc_id')
    ..remove(additionalNpcIdsKey)
    ..remove(followedNpcIdsKey);
  if (primary != null && primary != '') changed['primary_npc_id'] = primary;
  if (others.isNotEmpty) changed[additionalNpcIdsKey] = others;
  if (followed.isNotEmpty) changed[followedNpcIdsKey] = followed;
  if (copies.isNotEmpty) changed[characterCopiesKey] = copies;
  return changed;
}

/// The state [row] holds for [characterId] of [campaign], merged with its
/// card as a turn reads it.
MechanicalState _stateOf(
  Map<String, dynamic>? card,
  Map<String, dynamic>? row,
) {
  MechanicalState? read(Object? json) {
    if (json is! Map) return null;
    try {
      return MechanicalState.validate(json);
    } on EngineValueError {
      return null;
    }
  }

  return campaignMechanicalState(
    card: read(card?['mechanical']),
    story: read(row?['state']),
  );
}

/// The XP of [state], counted from the level on [card]'s sheet when the story
/// has awarded none.
int _experienceOn(Map<String, dynamic>? card, MechanicalState state) {
  final level = characterSheetOf(card)?.level;
  return experienceOf(level == null ? state : state.copyWith({'level': level}));
}

/// [states] with [characterId] holding at least [experience] XP.
List<Map<String, dynamic>> _withExperience(
  Map<String, dynamic> campaign,
  String characterId,
  int experience,
  List<Map<String, dynamic>> states,
) {
  final campaignId = '${campaign['id']}';
  final card = campaignCardCopy(campaign, characterId);
  final at = states.indexWhere((row) => row['character_id'] == characterId);
  final state = _stateOf(card, at < 0 ? null : states[at]);
  if (_experienceOn(card, state) >= experience) return states;
  final row = EngineStateStore.mechanicalStateRow(
    campaignId,
    characterId,
    state.copyWith({'experience_points': experience}),
  ).payload;
  return [
    for (final (index, kept) in states.indexed)
      if (index != at) kept,
    row,
  ];
}

/// A switch that cannot be made.
class PlayerSwitchException implements Exception {
  const PlayerSwitchException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// [card] raised to [level], with the app's choices for what each level
/// leaves open, as a companion's are (#1136). One with no sheet, or already
/// there, stays as it is.
Map<String, dynamic> _raisedTo(
  Map<String, dynamic> card,
  int level,
  SrdRules? rules,
) {
  var sheet = characterSheetOf(card);
  if (sheet == null || rules == null || sheet.level >= level) return card;
  try {
    while (sheet!.level < level) {
      final builder = CharacterSheetBuilder(rules: rules, initial: sheet)
        ..startLevelUp()
        ..fillNewChoices();
      if (builder.level <= sheet.level) break;
      sheet = builder.sheet;
    }
    final raised = cardWithSheet(card, sheet, rules);
    final mechanical = raised['mechanical'] as Map<String, dynamic>;
    // They arrive unhurt, with what their card carries: a level adds no gear.
    mechanical['hit_points_current'] = mechanical['hit_points_maximum'];
    if (card['mechanical'] case {'inventory': final List carried}) {
      mechanical['inventory'] = carried;
    }
    return raised;
  } catch (_) {
    // A sheet that cannot be raised joins as it is, to edit by hand.
    return card;
  }
}

/// Makes switches in the device's campaigns.
class PlayerSwitches {
  const PlayerSwitches(this._database);

  final LocalDatabaseApi _database;

  /// The saved player characters who could join [campaignId] as the player's
  /// character, by name. None whose name one of its characters has: the
  /// story could not tell them apart.
  Future<List<({String id, String name})>> newcomers(String campaignId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) return const [];
    final members = await _members(campaign);
    final taken = {for (final card in members.values) _nameOf(card)};
    final hidden = await HiddenCharacters(_database).ids();
    final found = distinctCharacters(
      [
        for (final row in await _database.list('characters'))
          if (row['id'] case final String id)
            if (row['role'] == 'user' &&
                !members.containsKey(id) &&
                !hidden.contains(id) &&
                !isUnnamedCharacter(jsonText(row['name'])) &&
                !taken.contains(_nameOf(row)))
              row,
      ],
      (card) => card,
      taken: [...members.values],
    )..sort((a, b) => _nameOf(a).compareTo(_nameOf(b)));
    return [
      for (final row in found)
        (id: row['id'] as String, name: jsonText(row['name']).trim()),
    ];
  }

  static String _nameOf(Map<String, dynamic> card) =>
      jsonText(card['name']).trim().toLowerCase();

  /// The cards of [campaign]'s characters, by ID.
  Future<Map<String, Map<String, dynamic>>> _members(
    Map<String, dynamic> campaign,
  ) async {
    final cards = CampaignCards(_database);
    return {
      for (final id in [
        campaign['user_character_id'],
        campaign['primary_npc_id'],
        ...additionalNpcIds(campaign),
      ])
        if (id is String && id.isNotEmpty)
          id: ?await cards.cardIn(campaign, id),
    };
  }

  /// Has the player of [campaignId], whose character is dead, carry on as
  /// [characterId]: one of its NPCs, or a saved player character who joins
  /// it at the dead one's level. Throws a [PlayerSwitchException] when that
  /// cannot be done.
  Future<void> playAs(String campaignId, String characterId) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const PlayerSwitchException('This campaign is not on this device.');
    }
    final from = campaign['user_character_id'];
    if (from is! String ||
        isGameMasterStory(campaign) ||
        campaignPlayStyle(campaign) == PlayStyle.narrative ||
        campaignTypeOf(campaign) == CampaignType.relationship) {
      throw const PlayerSwitchException(
        'This campaign keeps its player character.',
      );
    }
    if (characterId == from) {
      throw const PlayerSwitchException('That character has died.');
    }
    final wasPrimary = campaign['primary_npc_id'] == characterId;
    final others = additionalNpcIds(campaign);
    final joined = !wasPrimary && !others.contains(characterId);
    final cards = CampaignCards(_database);
    final dead = await cards.cardIn(campaign, from);
    var chosen = joined
        ? await _database.get('characters', characterId)
        : await cards.cardIn(campaign, characterId);
    if (dead == null ||
        chosen == null ||
        chosen['role'] != (joined ? 'user' : 'npc')) {
      throw const PlayerSwitchException('That character cannot be read.');
    }
    Future<Map<String, dynamic>?> stateRow(String id) =>
        _database.get(EngineTables.mechanicalStates, '$campaignId:$id');
    final deadState = _stateOf(dead, await stateRow(from));
    if (!isDead(deadState)) {
      throw const PlayerSwitchException('The player character is alive.');
    }
    final chosenRow = await stateRow(characterId);
    if (isDead(_stateOf(chosen, chosenRow))) {
      throw PlayerSwitchException('${chosen['name']} has died.');
    }
    if (joined) {
      final name = _nameOf(chosen);
      final members = await _members(campaign);
      if (members.values.any((card) => _nameOf(card) == name)) {
        throw PlayerSwitchException(
          'Another character in this campaign is already called '
          '${chosen['name']}.',
        );
      }
      SrdRules? rules;
      try {
        rules = await SrdRulesLoader.shared.load();
      } on Object {
        rules = null;
      }
      chosen = _raisedTo(
        chosen,
        characterSheetOf(dead)?.level ?? deadState.level ?? 1,
        rules,
      );
    }
    var latest = 0;
    for (final turn in await _database.listCampaignFields(
      'turns',
      campaignId,
      const ['sequence'],
    )) {
      if (turn['sequence'] case final int at when at > latest) latest = at;
    }
    final followed = followedNpcIds(campaign);
    final made = PlayerSwitch(
      after: latest,
      from: from,
      to: characterId,
      wasPrimary: wasPrimary,
      wasFollowed: followed.contains(characterId),
      experience: _experienceOn(dead, deadState),
      joined: joined,
    );
    final switched = {
      ..._withCast(
        campaign,
        player: characterId,
        primary: wasPrimary ? null : campaign['primary_npc_id'],
        others: [
          for (final id in others)
            if (id != characterId) id,
          from,
        ],
        followed: [
          for (final id in followed)
            if (id != characterId) id,
        ],
        cards: {
          from: {...dead, 'id': from, 'role': 'npc'},
          characterId: {...chosen, 'id': characterId, 'role': 'user'},
        },
      ),
      playerSwitchesKey: [
        for (final earlier in playerSwitches(campaign)) earlier.toJson(),
        made.toJson(),
      ],
    };
    final states = _withExperience(switched, characterId, made.experience, [
      ?chosenRow,
    ]);
    // The places and lore kept with a newcomer's card come with them.
    final places = joined
        ? await CardPlacesCopier(_database).rowsFor(campaignId, [
            characterId,
          ], userName: jsonText(chosen['name']))
        : const <LocalRow>[];
    await _database.applyChanges(
      LocalChanges(
        rows: [
          (table: 'campaigns', id: campaignId, payload: switched),
          for (final row in states)
            (
              table: EngineTables.mechanicalStates,
              id: row['id'] as String,
              payload: row,
            ),
          ...places,
        ],
      ),
    );
  }
}
