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

  /// Creates a campaign with the saved default campaign settings, if any.
  Future<CampaignSummary> createCampaign({
    required String title,
    required String premise,
    required String userCharacterId,
    required String primaryNpcId,
  });

  /// Reads a character card. [content] is Base64 for `png` and text for
  /// `json` and Markdown.
  Future<Map<String, dynamic>> previewCharacter({
    required String format,
    required String content,
    required String sourceName,
  });

  /// Applies the player's reviewed name and description to a previewed card.
  Future<Map<String, dynamic>> repairCharacter({
    required Map<String, dynamic> card,
    required String name,
    required String description,
  });

  Future<Map<String, dynamic>> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  });

  Future<List<CampaignSnapshot>> listSnapshots(String campaignId);

  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  });
}
