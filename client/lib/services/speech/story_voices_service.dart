import '../campaigns/campaign_voices_service.dart';
import '../local_database_api.dart';
import 'campaign_speakers.dart';
import 'campaign_voices.dart';
import 'speech_engine.dart' show SpeechVoice;

/// A story's speakers and the voices its player chose for them (#772).
typedef StoryVoices = ({CampaignSpeakers speakers, CampaignVoices voices});

/// Reads and saves what the play screen needs to read a story in several
/// voices: its speakers (in the order a turn's prompt gives them) and the
/// voices the player chose, kept on the campaign.
class StoryVoicesService {
  StoryVoicesService(LocalDatabaseApi database)
    : _speakers = CampaignSpeakersLoader(database),
      _voices = CampaignVoicesService(database);

  final CampaignSpeakersLoader _speakers;
  final CampaignVoicesService _voices;

  /// [campaignId]'s speakers and chosen voices. Never throws: a story that
  /// cannot be read has no speakers, so it is read in one voice.
  Future<StoryVoices> load(String campaignId) async {
    final speakers = await _speakers.load(campaignId);
    CampaignVoices voices;
    try {
      voices = await _voices.load(campaignId);
    } catch (_) {
      voices = const CampaignVoices();
    }
    return (speakers: speakers, voices: voices);
  }

  /// Sets [speaker]'s voice for [providerId], or Automatic for null.
  Future<CampaignVoices> setVoice(
    String campaignId,
    String speaker,
    String providerId,
    SpeechVoice? voice,
  ) => _voices.setVoice(campaignId, speaker, providerId, voice);

  /// Puts every speaker back to Automatic.
  Future<void> clear(String campaignId) => _voices.clear(campaignId);
}
