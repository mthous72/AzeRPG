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

class CampaignSnapshot {
  const CampaignSnapshot({
    required this.id,
    required this.sequence,
    required this.createdAt,
  });

  final String id;
  final int sequence;
  final DateTime createdAt;

  factory CampaignSnapshot.fromJson(Map<String, dynamic> json) {
    return CampaignSnapshot(
      id: json['id'] as String,
      sequence: json['sequence'] as int,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}

/// Where campaigns, characters and snapshots are kept: the local database or
/// the AzeRPG backend. Failures are [CampaignApiException]s the screens can
/// show.
abstract interface class CampaignStore {
  Future<List<CampaignSummary>> listCampaigns();

  /// Creates a campaign with the saved default campaign settings, if any,
  /// played in [playStyle] (see `PlayStyle`), of [campaignType] (see
  /// `CampaignType`). The backend has neither: its campaigns are always
  /// adventures played with rules.
  ///
  /// [contentLimits], when given, is stored as the campaign's structured
  /// content limits (see `ContentLimits`). The backend has none, so it is
  /// ignored there.
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    required String primaryNpcId,
    String playStyle = 'rules',
    Map<String, dynamic>? contentLimits,
    String campaignType = 'adventure',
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

  Future<List<CampaignSnapshot>> listSnapshots(String campaignId);

  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  });
}
