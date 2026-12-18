import 'speech_engine.dart' show SpeechVoice;

/// The key of a campaign row that holds its read-aloud voice overrides
/// (#772, child #940). Like `play_style`, the device's own shape: the
/// engine's campaign does not know it. Absent when the player chose no
/// voice, so every earlier campaign reads as it did.
const readAloudVoicesKey = 'read_aloud_voices';

/// The speaker key of the narrator in [CampaignVoices].
const narratorVoiceKey = 'narrator';

/// The voice providers a voice is kept for.
const voiceProviderIds = {'device', 'gemini', 'elevenlabs', 'server', 'kokoro'};

/// The voices the player chose for one story's speakers (#772), kept on the
/// campaign row and so carried by export, import and copies.
///
/// Only overrides are kept, per speaker and per provider: a voice name means
/// nothing to another provider, and the automatic pick is recomputed from
/// the voices the device offers (see `assignVoices`).
///
/// A speaker is [narratorVoiceKey] or a character ID.
class CampaignVoices {
  const CampaignVoices([this.chosen = const {}]);

  /// `{speakerKey: {providerId: voice}}`.
  final Map<String, Map<String, SpeechVoice>> chosen;

  bool get isEmpty => chosen.isEmpty;

  /// The voice chosen for [speaker] with [providerId], or null for
  /// Automatic.
  SpeechVoice? voiceFor(String speaker, String providerId) =>
      chosen[speaker]?[providerId];

  /// Every override of [providerId], by speaker.
  Map<String, SpeechVoice> overridesFor(String providerId) => {
    for (final MapEntry(:key, :value) in chosen.entries)
      if (value[providerId] case final voice?) key: voice,
  };

  /// These voices with [speaker]'s voice for [providerId] set to [voice], or
  /// back to Automatic for null.
  CampaignVoices withVoice(
    String speaker,
    String providerId,
    SpeechVoice? voice,
  ) {
    final next = {
      for (final MapEntry(:key, :value) in chosen.entries)
        key: Map<String, SpeechVoice>.of(value),
    };
    final speakerVoices = next.putIfAbsent(speaker, () => {});
    if (voice == null) {
      speakerVoices.remove(providerId);
    } else {
      speakerVoices[providerId] = voice;
    }
    next.removeWhere((_, value) => value.isEmpty);
    return CampaignVoices(next);
  }

  /// These voices without the speakers [keep] does not accept. Used to drop
  /// characters no longer in the campaign.
  CampaignVoices only(bool Function(String speaker) keep) => CampaignVoices({
    for (final MapEntry(:key, :value) in chosen.entries)
      if (keep(key)) key: value,
  });

  /// These voices with every speaker key renamed through [rename] (an
  /// import gives characters new IDs). The narrator is kept.
  CampaignVoices renamed(String Function(String speaker) rename) =>
      CampaignVoices({
        for (final MapEntry(:key, :value) in chosen.entries)
          (key == narratorVoiceKey ? key : rename(key)): value,
      });

  /// The stored form, `{speaker: {provider: {name, locale}}}`.
  Map<String, dynamic> toJson() => {
    for (final MapEntry(:key, :value) in chosen.entries)
      key: {
        for (final MapEntry(key: provider, value: voice) in value.entries)
          provider: {'name': voice.name, 'locale': voice.locale},
      },
  };

  /// Reads [raw], tolerating anything: an entry of an unknown shape is
  /// dropped, never the campaign (a bad voice setting must not make a
  /// campaign unreadable).
  factory CampaignVoices.fromJson(Object? raw) {
    if (raw is! Map) return const CampaignVoices();
    final chosen = <String, Map<String, SpeechVoice>>{};
    for (final MapEntry(key: speaker, value: providers) in raw.entries) {
      if (speaker is! String || speaker.isEmpty || providers is! Map) continue;
      final voices = <String, SpeechVoice>{};
      for (final MapEntry(key: provider, value: voice) in providers.entries) {
        if (provider is! String ||
            !voiceProviderIds.contains(provider) ||
            voice is! Map) {
          continue;
        }
        final name = voice['name'];
        if (name is! String || name.isEmpty) continue;
        final locale = voice['locale'];
        voices[provider] = (name: name, locale: locale is String ? locale : '');
      }
      if (voices.isNotEmpty) chosen[speaker] = voices;
    }
    return CampaignVoices(chosen);
  }

  /// The voices of a campaign [row], none when it has none.
  factory CampaignVoices.ofRow(Map<String, dynamic>? row) =>
      CampaignVoices.fromJson(row?[readAloudVoicesKey]);
}

/// Whether the stored campaign [row] has chosen voices worth exporting.
bool hasReadAloudVoices(Map<String, dynamic>? row) =>
    row != null && !CampaignVoices.ofRow(row).isEmpty;
