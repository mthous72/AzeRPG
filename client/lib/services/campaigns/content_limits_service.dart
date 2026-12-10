import '../../engine/engine.dart' show ContentLimits;
import '../engine_campaign.dart';
import '../local_database.dart';

export '../../engine/engine.dart' show ContentLimits;

class ContentLimitsException implements Exception {
  const ContentLimitsException(this.message);

  /// Safe to show the player.
  final String message;

  @override
  String toString() => message;
}

/// Reads and changes the structured content limits of the campaigns on
/// this device (see [ContentLimits]). A change applies from the next turn
/// and the next outline.
class ContentLimitsService {
  ContentLimitsService(this._database);

  final LocalDatabaseApi _database;

  /// [campaignId]'s content limits, or null when it has none stored: then
  /// only the always-on adults-only rule applies.
  Future<ContentLimits?> load(String campaignId) async =>
      campaignContentLimits(await _database.get('campaigns', campaignId));

  /// Stores [limits] as [campaignId]'s content limits.
  Future<void> set(String campaignId, ContentLimits limits) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) {
      throw const ContentLimitsException(
        'This campaign is not on this device.',
      );
    }
    await _database.put('campaigns', campaignId, {
      ...campaign,
      contentLimitsKey: ContentLimits.fromJson(limits.toJson()).toJson(),
    });
  }
}
