import '../characters/character_card.dart';

export '../characters/character_card.dart' show CharacterCard, SavedCharacter;

class CampaignApiException implements Exception {
  const CampaignApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class CampaignSummary {
  const CampaignSummary({required this.id, required this.title});

  final String id;
  final String title;

  factory CampaignSummary.fromJson(Map<String, dynamic> json) {
    return CampaignSummary(
      id: json['id'] as String,
      title: json['title'] as String,
    );
  }

  Map<String, dynamic> toJson() => {'id': id, 'title': title};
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
abstract interface class CampaignStore {
  Future<List<CampaignSummary>> listCampaigns();

  /// Creates a campaign with the saved default campaign settings, if any,
  /// played in [playStyle] (see `PlayStyle`), of [campaignType] (see
  /// `CampaignType`).
  ///
  /// [contentLimits], when given, is stored as the campaign's structured
  /// content limits (see `ContentLimits`).
  ///
  /// [openingGreeting], when given, is the index of the primary NPC card's
  /// greeting that opens the campaign (see `cardGreetings`).
  /// [openingUserGreeting], when given instead, is the index of the player
  /// character card's greeting that opens it (#477).
  ///
  /// [primaryNpcId] may be null: a simple-mode campaign may have no primary
  /// NPC (#432). [additionalNpcIds] are the campaign's other NPCs, saved
  /// with it (see `additionalNpcIdsKey`). They need a primary NPC, and there
  /// are at most `maxCampaignNpcs - 1` of them; otherwise this throws a
  /// [CampaignApiException].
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
  });

  /// Reads a character card. [content] is Base64 for `png` and text for
  /// `json` and Markdown.
  Future<CharacterCard> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  });

  /// Saves [character] in the slot for [expectedRole].
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  });

  /// A campaign's snapshots in sequence order, each with its turn's action
  /// and narration but not its engine state (#550).
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId);

  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  });
}
