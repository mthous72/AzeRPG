import '../campaigns/campaign_store.dart';
import 'character_card.dart';
import 'character_library_service.dart';

/// A [CampaignStore] whose saveCharacter writes the library without changing
/// any campaign (#1311); everything else is [inner]'s. Given to
/// CharacterSetupPage from the library.
///
/// With [characterId], saving goes over that character, so Import, Randomize
/// and Generate, which replace the draft, still save over it. Without, a new
/// character is added (#1320).
class LibraryEditStore implements CampaignStore {
  LibraryEditStore(this.inner, this.library, [this.characterId]);

  final CampaignStore inner;
  final CharacterLibraryService library;
  final String? characterId;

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
    // A new character saved over a same-named one has that one's ID.
    final id = characterId ?? character['id'];
    if (id is! String) {
      return inner.saveCharacter(
        character: character,
        expectedRole: expectedRole,
      );
    }
    return SavedCharacter(await library.update(id, character));
  }

  /// A rename never offers to overwrite another character: that would leave
  /// this one unchanged. A new character is asked about as anywhere else.
  @override
  Future<List<SameNamedCharacter>> charactersNamed(
    String name,
    String role,
  ) async => characterId == null ? inner.charactersNamed(name, role) : const [];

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
