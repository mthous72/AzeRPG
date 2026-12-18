import '../local_database_api.dart';
import '../engine_campaign.dart';
import '../speech/campaign_voices.dart';
import '../speech/speech_engine.dart' show SpeechVoice;
import 'campaign_row_repository.dart';
import 'play_style_service.dart' show PlayStyleException;

/// Reads and saves the read-aloud voices the player chose for a story's
/// narrator and NPCs (#772). They are kept on the campaign row, so they
/// travel with an export, import or copy.
class CampaignVoicesService {
  CampaignVoicesService(this._database);

  final LocalDatabaseApi _database;
  late final _rows = CampaignRowRepository(_database);

  /// [campaignId]'s chosen voices, none for a campaign without any or that
  /// is not stored. Speakers that are no longer in the campaign are left
  /// out.
  Future<CampaignVoices> load(String campaignId) async {
    final row = await _rows.get(campaignId);
    if (row == null) return const CampaignVoices();
    return CampaignVoices.ofRow(row).only(_isInCampaign(row));
  }

  /// Sets [speaker]'s voice for [providerId] to [voice], or back to
  /// Automatic for null. Removed characters are pruned on the way.
  Future<CampaignVoices> setVoice(
    String campaignId,
    String speaker,
    String providerId,
    SpeechVoice? voice,
  ) => _change(
    campaignId,
    (current) => current.withVoice(speaker, providerId, voice),
  );

  /// Puts every speaker back to Automatic.
  Future<void> clear(String campaignId) =>
      _change(campaignId, (_) => const CampaignVoices());

  Future<CampaignVoices> _change(
    String campaignId,
    CampaignVoices Function(CampaignVoices current) change,
  ) async {
    late CampaignVoices result;
    await _rows.update(
      campaignId,
      (row) {
        result = change(CampaignVoices.ofRow(row).only(_isInCampaign(row)))
            .only(_isInCampaign(row));
        final next = {...row}..remove(readAloudVoicesKey);
        if (!result.isEmpty) next[readAloudVoicesKey] = result.toJson();
        return next;
      },
      notFound: () =>
          const PlayStyleException('This campaign is not on this device.'),
    );
    return result;
  }

  /// Whether a speaker is the narrator or a character of [row]'s cast.
  static bool Function(String) _isInCampaign(Map<String, dynamic> row) {
    final cast = {
      if (row['primary_npc_id'] case final String id when id.isNotEmpty) id,
      ...additionalNpcIds(row),
    };
    return (speaker) => speaker == narratorVoiceKey || cast.contains(speaker);
  }
}
