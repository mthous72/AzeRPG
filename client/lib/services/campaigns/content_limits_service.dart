import '../../engine/engine.dart' show CampaignAges, ContentLimits;
import 'campaign_cards.dart';
import 'campaign_row_repository.dart';
import '../engine_campaign.dart';
import '../local_database.dart';
import '../settings/explicit_mode_store.dart';

export '../../engine/engine.dart' show CampaignAges, ContentLimits;
export '../settings/explicit_mode_store.dart' show ExplicitModeStore;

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
  ContentLimitsService(
    this._database, {
    this.explicitModeAllowed = explicitModeBuild,
  });

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);

  /// Whether this build offers Explicit mode (#676). Without it, limits
  /// with Explicit mode on load as the defaults the campaign plays with.
  final bool explicitModeAllowed;

  /// This device's 18+ confirmation for Explicit mode, or null in a build
  /// without it, which hides the sub-menu.
  late final ExplicitModeStore? explicitMode = explicitModeAllowed
      ? ExplicitModeStore(_database)
      : null;

  /// [campaignId]'s content limits, or null when it has none stored: then
  /// only the always-on adults-only rule applies.
  Future<ContentLimits?> load(String campaignId) async => campaignContentLimits(
    await _rows.get(campaignId),
    explicitModeAllowed: explicitModeAllowed,
  );

  /// What is known of the ages of [campaignId]'s characters, which limits
  /// what is played whatever is stored (#1049).
  Future<CampaignAges> ages(String campaignId) async =>
      CampaignCards(_database).ages(await _rows.get(campaignId));

  /// Stores [limits] as [campaignId]'s content limits.
  Future<void> set(String campaignId, ContentLimits limits) async {
    await _rows.update(
      campaignId,
      (campaign) => {
        ...campaign,
        contentLimitsKey: ContentLimits.fromJson(limits.toJson()).toJson(),
      },
      notFound: () =>
          const ContentLimitsException('This campaign is not on this device.'),
    );
  }
}
