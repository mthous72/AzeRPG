import '../../engine/engine.dart'
    show
        CastAges,
        ContentLimits,
        ScenePresence,
        sceneEdit,
        sceneEditKey,
        scenePresence;
import 'campaign_cards.dart';
import 'campaign_row_repository.dart';
import '../engine_campaign.dart';
import '../local_database.dart';
import '../settings/explicit_mode_store.dart';

export '../../engine/engine.dart'
    show CastAges, CastRole, ContentLimits, SceneMember, ScenePresence;
export '../settings/explicit_mode_store.dart' show ExplicitModeStore;

/// A campaign's characters under 18 or of unknown age, and which of the
/// children are in the scene (#1049).
typedef CampaignCastState = ({CastAges ages, ScenePresence presence});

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
  /// load as the campaign plays them: always fading to black.
  final bool explicitModeAllowed;

  /// This device's 18+ confirmation for Explicit mode, or null in a build
  /// without it, which hides the sub-menu.
  late final ExplicitModeStore? explicitMode = explicitModeAllowed
      ? ExplicitModeStore(_database)
      : null;

  /// [campaignId]'s content limits, or null when it has none stored: then
  /// only the always-on adults-only rule applies. Never null in a build
  /// without Explicit mode.
  Future<ContentLimits?> load(String campaignId) async => campaignContentLimits(
    await _rows.get(campaignId),
    explicitModeAllowed: explicitModeAllowed,
  );

  /// Who of [campaignId]'s characters the age rules hold something against,
  /// and the children in the scene, which limit what is played whatever is
  /// stored (#1049).
  Future<CampaignCastState> castState(String campaignId) async {
    final row = await _rows.get(campaignId);
    final ages = await CampaignCards(_database).ages(row);
    final turns = await LocalTurnRepository(_database)
        .listForCampaign(campaignId);
    return (
      ages: ages,
      presence: scenePresence(ages.minors, turns, row?[sceneEditKey]),
    );
  }

  /// Records what the player says about who is in [campaignId]'s scene now:
  /// the children there ([childIds]) and whether one with no card is
  /// ([otherChild]). The story's later turns carry on from it.
  Future<void> setScene(
    String campaignId, {
    required Set<String> childIds,
    required bool otherChild,
  }) async {
    final turns = await LocalTurnRepository(_database)
        .listForCampaign(campaignId);
    await _rows.update(
      campaignId,
      (campaign) => {
        ...campaign,
        sceneEditKey: sceneEdit(
          afterTurn: turns.isEmpty ? '' : '${turns.last['id']}',
          childIds: childIds,
          otherChild: otherChild,
        ),
      },
      notFound: () =>
          const ContentLimitsException('This campaign is not on this device.'),
    );
  }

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
