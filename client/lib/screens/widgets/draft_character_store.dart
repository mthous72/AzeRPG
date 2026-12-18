import '../../services/campaigns/campaign_store.dart';

/// A [CampaignStore] whose saveCharacter writes nothing (#736): it returns
/// the edited card as [characterId], for the new campaign page to keep
/// until Create or Play stores it as the campaign's own copy. [check]
/// returns why the card cannot be used, such as a name another chosen
/// character has, or null. Everything else is [inner]'s.
class DraftCharacterStore implements CampaignStore {
  DraftCharacterStore(this.inner, this.characterId, this.check);

  final CampaignStore inner;
  final String characterId;
  final String? Function(Map<String, dynamic> card) check;

  @override
  Future<SavedCharacter> saveCharacter({
    required Map<String, dynamic> character,
    required String expectedRole,
  }) async {
    if (character['role'] != expectedRole) {
      throw const CampaignApiException(
        'Character role does not match the selected slot',
      );
    }
    final card = <String, dynamic>{...character, 'id': characterId};
    if (check(card) case final problem?) throw CampaignApiException(problem);
    return SavedCharacter(card);
  }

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
  }) => throw UnsupportedError('A character editor creates no campaign.');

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
  Future<List<CampaignSnapshot>> listSnapshots(String campaignId) =>
      inner.listSnapshots(campaignId);

  @override
  Future<void> restoreSnapshot({
    required String campaignId,
    required String snapshotId,
  }) => inner.restoreSnapshot(campaignId: campaignId, snapshotId: snapshotId);
}
