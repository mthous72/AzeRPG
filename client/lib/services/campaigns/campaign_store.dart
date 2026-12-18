import '../characters/character_card.dart';

export '../characters/character_card.dart' show CharacterCard, SavedCharacter;

/// A saved character with the name of a new one (#974).
class SameNamedCharacter {
  const SameNamedCharacter(this.character, {this.readBy = const []});

  final SavedCharacter character;

  /// Titles of the campaigns that read the character from the library, as
  /// they keep no copy of their own: overwriting it changes them too.
  final List<String> readBy;
}

class CampaignApiException implements Exception {
  const CampaignApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CampaignSummary {
  const CampaignSummary({
    required this.id,
    required this.title,
    this.lastPlayed,
    this.turnCount,
    this.cast = const [],
    this.playStyle,
    this.storyKind,
  });

  final String id;
  final String title;

  /// When the campaign was last played (#547): its latest turn's save time,
  /// or the campaign's own when it has no turns. Null when unknown.
  final DateTime? lastPlayed;

  /// How many turns the campaign has (#547). Null when unknown.
  final int? turnCount;

  /// The names of the campaign's characters (#547): the player character
  /// first, then the NPCs. Empty when unknown.
  final List<String> cast;

  /// The campaign's play style (see `PlayStyle`), shown on its row (#668).
  /// Null when unknown. Not cached: a cached list shows no style.
  final String? playStyle;

  /// `game_master` for a story the player directs (#781); null for any other.
  final String? storyKind;

  /// Whether the campaign is a game master story (#781).
  bool get isGameMaster => storyKind == 'game_master';

  /// Reads a summary. The fields added for #547 are optional, so a list
  /// cached by an earlier version still reads.
  factory CampaignSummary.fromJson(Map<String, dynamic> json) {
    final lastPlayed = json['last_played'];
    final turnCount = json['turn_count'];
    final cast = json['cast'];
    return CampaignSummary(
      id: json['id'] as String,
      title: json['title'] as String,
      lastPlayed: lastPlayed is String ? DateTime.tryParse(lastPlayed) : null,
      turnCount: turnCount is int ? turnCount : null,
      cast: cast is List
          ? [
              for (final name in cast)
                if (name is String) name,
            ]
          : const [],
      storyKind: json['story_kind'] == 'game_master' ? 'game_master' : null,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    if (lastPlayed case final lastPlayed?)
      'last_played': lastPlayed.toUtc().toIso8601String(),
    'turn_count': ?turnCount,
    if (cast.isNotEmpty) 'cast': cast,
    'story_kind': ?storyKind,
  };
}

/// A restore point as the restore list shows it: no engine state.
class CampaignSnapshot {
  const CampaignSnapshot({
    required this.id,
    required this.sequence,
    required this.createdAt,
    this.playerInput,
    this.narration,
  });

  final String id;
  final int sequence;
  final DateTime createdAt;

  /// The action of the snapshot's turn, as the player typed it: empty for
  /// the opening scene, null when the snapshot has no turn (#550).
  final String? playerInput;

  /// The narration of the snapshot's turn, as the player read it; null when
  /// the snapshot has no turn (#550).
  final String? narration;

  /// Whether the snapshot was taken after a turn; the one taken before the
  /// first turn has none (#550).
  bool get hasTurn => playerInput != null || narration != null;

  /// Reads `{id, sequence, created_at}`, and `player_input` and `narration`
  /// when present.
  factory CampaignSnapshot.fromJson(Map<String, dynamic> json) {
    return CampaignSnapshot(
      id: json['id'] as String,
      sequence: json['sequence'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
      playerInput: json['player_input'] as String?,
      narration: json['narration'] as String?,
    );
  }
}

/// Where campaigns, characters and snapshots are kept: the local database.
/// Failures are [CampaignApiException]s the screens can show.
/// A store that can create a game master story (#781): a campaign of NPCs
/// only, which the player directs.
abstract interface class GameMasterStoryStore {
  /// Creates the story with [primaryNpcId] and [additionalNpcIds] as its
  /// cast. A [premise] opens it; with none, [openingGreeting] picks a
  /// greeting of the primary NPC's card, and with neither the model opens
  /// it.
  ///
  /// With a [relationshipPartnerId], one of [additionalNpcIds], the story is
  /// a relationship between the primary NPC and that NPC (#783). It plays
  /// [playStyle], Story (no dice) or D&D 5e (#784). Throws a
  /// [CampaignApiException] when the story cannot be made.
  Future<CampaignSummary> createGameMasterStory({
    required String title,
    required String premise,
    required String primaryNpcId,
    List<String> additionalNpcIds,
    int? openingGreeting,
    String? relationshipPartnerId,
    String playStyle,
    Map<String, Map<String, dynamic>> characterCopies,
  });
}

abstract interface class CampaignStore {
  /// The campaigns, the one played last first (#547).
  Future<List<CampaignSummary>> listCampaigns();

  /// Gives campaign [campaignId] the title [title], trimmed (#547). A blank
  /// title throws a [CampaignApiException]; so does a campaign that is not
  /// stored. Duplicate titles are allowed.
  Future<void> renameCampaign(String campaignId, String title);

  /// Creates a campaign with the saved default campaign settings, if any,
  /// played in [playStyle] (see `PlayStyle`), of [campaignType] (see
  /// `CampaignType`).
  ///
  /// [contentLimits], when given, is stored as the campaign's structured
  /// content limits (see `ContentLimits`).
  ///
  /// [houseRules], when not empty, are stored as the campaign's house rules
  /// (#670, see `houseRulesKey`). [engineRules], the JSON of the
  /// campaign's D&D 5e engine rules (see `EngineRules`), are stored when
  /// they differ from the standard ones.
  ///
  /// [openingGreeting], when given, is the index of the primary NPC card's
  /// greeting that opens the campaign (see `cardGreetings`).
  /// [openingUserGreeting], when given instead, is the index of the player
  /// character card's greeting that opens it (#477).
  ///
  /// [relationshipStart] is where a relationship campaign's relationship
  /// starts (#648), one of `RelationshipBand`'s values: any but
  /// `uncertain` (Strangers, the default) is stored with the campaign and
  /// seeds its primary NPC's relationship score for the player (see
  /// `seedRelationshipStart`). It is ignored for an adventure or a
  /// campaign with no primary NPC.
  ///
  /// [storyTone] and [worldRules], when not blank, are the campaign's
  /// opening story and tone and world rules (#718), stored in its prompt
  /// settings over the default settings; a blank one keeps the default's.
  ///
  /// [primaryNpcId] may be null: a simple-mode campaign may have no primary
  /// NPC (#432). [additionalNpcIds] are the campaign's other NPCs, saved
  /// with it (see `additionalNpcIdsKey`). They need a primary NPC, and there
  /// are at most `maxCampaignNpcs - 1` of them; otherwise this throws a
  /// [CampaignApiException].
  ///
  /// [characterCopies] are the campaign's own copies of its characters
  /// (#736, ADR-016), by character ID: the cards edited on the new campaign
  /// page, stored on the campaign row with it. The saved characters are not
  /// written. A copy of a character not in the campaign is ignored.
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
  });

  /// Reads a character card. [content] is Base64 for `png` and text for
  /// `json` and Markdown.
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  });

  /// Saves [character] in the slot for [expectedRole]. A character with an
  /// ID is saved over the saved one with that ID.
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  });

  /// The saved characters of [role] named [name], ignoring case and spaces
  /// at either end, oldest first (#974): what a new character of that name
  /// would overwrite. Empty for a store that saves no library characters.
  Future<List<SameNamedCharacter>> charactersNamed(String name, String role);

  /// A campaign's snapshots in sequence order, each with its turn's action
  /// and narration but not its engine state (#550).
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId);

  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  });
}
