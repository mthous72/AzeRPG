import '../campaign_prompt_settings.dart';
import '../local_database.dart';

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

/// The saved default prompt settings, in the backend's JSON shape, or null
/// when none are saved or they cannot be read. Both stores send them with a
/// new campaign; the settings always live on the device.
Future<Map<String, dynamic>?> readDefaultPromptSettings(
    SettingsRepository? settings) async {
  try {
    return await loadDefaultPromptSettings(settings);
  } catch (_) {
    // Settings are optional; a campaign without them uses engine defaults.
    return null;
  }
}

/// Like [readDefaultPromptSettings], but a read error is thrown. Settings
/// saved before #159 are read from their old key and converted.
Future<Map<String, dynamic>?> loadDefaultPromptSettings(
    SettingsRepository? settings) async {
  if (settings == null) return null;
  final current = await settings
      .read<Map<String, dynamic>>(defaultCampaignPromptSettingsKey);
  if (current != null) return current;
  final legacy = await settings
      .read<Map<String, dynamic>>(legacyCampaignPromptSettingsKey);
  return legacy == null ? null : unsetLegacyModelDefaults(legacy);
}
