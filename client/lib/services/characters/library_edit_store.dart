import '../campaigns/campaign_store.dart';
import 'character_card.dart';
import 'character_library_service.dart';

/// A [CampaignStore] whose saveCharacter saves over the library character
/// [characterId] without changing any campaign (#1311); everything else is
/// [inner]'s. Given to CharacterSetupPage when editing from the library, so
/// Import, Randomize and Generate, which replace the draft, still save over
/// that character.
class LibraryEditStore implements CampaignStore {
  LibraryEditStore(this.inner, this.library, this.characterId);

  final CampaignStore inner;
  final CharacterLibraryService library;
  final String characterId;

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
    final name = character['name'];
    if (name is! String || isUnnamedCharacter(name)) {
      throw const CampaignApiException('Character name is required');
    }
    return SavedCharacter(await library.update(characterId, character));
  }

  /// A rename never offers to overwrite another character: that would leave
  /// this one unchanged.
  @override
  Future<List<SameNamedCharacter>> charactersNamed(
    String name,
    String role,
  ) async => const [];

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
  }) => inner.createCampaign(
    title: title,
    premise: premise,
    userCharacterId: userCharacterId,
    primaryNpcId: primaryNpcId,
    additionalNpcIds: additionalNpcIds,
    playStyle: playStyle,
    contentLimits: contentLimits,
    campaignType: campaignType,
    openingGreeting: openingGreeting,
    openingUserGreeting: openingUserGreeting,
    houseRules: houseRules,
    engineRules: engineRules,
    relationshipStart: relationshipStart,
    storyTone: storyTone,
    worldRules: worldRules,
    characterCopies: characterCopies,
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
