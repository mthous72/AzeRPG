/// The cloud voice providers read-aloud can use (#770, ADR-026).
library;

/// A provider of cloud voices. The player brings the key and pays the
/// provider; nothing is sent until the player has chosen it and confirmed
/// where the text goes.
enum CloudVoiceProvider {
  gemini(
    id: 'gemini',
    displayName: 'Gemini',
    keyProviderId: 'google-ai-studio',
    origin: 'https://generativelanguage.googleapis.com',
    model: 'gemini-3.8-flash-tts',
    keysUrl: 'https://aistudio.google.com/apikey',
    termsUrl: 'https://aistudio.google.com/docs/terms',
    keyHint: 'Google AI Studio',
  ),
  elevenlabs(
    id: 'elevenlabs',
    displayName: 'ElevenLabs',
    keyProviderId: 'elevenlabs',
    origin: 'https://api.elevenlabs.io',
    model: 'eleven_flash_v2_5',
    keysUrl: 'https://elevenlabs.io/app/settings/api-keys',
    termsUrl: 'https://elevenlabs.io/privacy',
    keyHint: 'ElevenLabs',
  );

  const CloudVoiceProvider({
    required this.id,
    required this.displayName,
    required this.keyProviderId,
    required this.origin,
    required this.model,
    required this.keysUrl,
    required this.termsUrl,
    required this.keyHint,
  });

  /// The ID stored in the settings.
  final String id;
  final String displayName;

  /// The ID of the key in secure storage.
  final String keyProviderId;

  /// The only place the key and the text are sent.
  final String origin;
  final String model;
  final String keysUrl;

  /// The provider's terms or privacy policy, linked from the confirmation.
  final String termsUrl;

  /// Where the player gets or enters the key.
  final String keyHint;

  /// The longest piece of text sent in one request.
  static const maxChars = 3500;

  /// What a confirmation is stored against: this provider at this origin.
  String get destination => '$id@$origin';

  /// The provider with [id], or null.
  static CloudVoiceProvider? byId(Object? id) {
    for (final provider in values) {
      if (provider.id == id) return provider;
    }
    return null;
  }

  /// What the player is told before the first request (#770).
  String get privacyText => switch (this) {
    gemini =>
      'The text of each passage you read aloud is sent to Google '
          '($origin) to be turned into speech, with your Google AI Studio '
          'key. Your Google account is billed for it. If your key is on '
          'the free tier, Google may use what is sent to improve its '
          'products, and people may read it.',
    elevenlabs =>
      'The text of each passage you read aloud is sent to ElevenLabs '
          '($origin) to be turned into speech, with your ElevenLabs key. '
          'Your ElevenLabs account is billed for it. ElevenLabs keeps '
          'each generation in your account history.',
  };

  /// The Gemini voices (prebuilt), the default first.
  static const geminiVoices = [
    'Kore',
    'Zephyr',
    'Puck',
    'Charon',
    'Fenrir',
    'Leda',
    'Orus',
    'Aoede',
    'Callirrhoe',
    'Autonoe',
    'Enceladus',
    'Iapetus',
    'Umbriel',
    'Algieba',
    'Despina',
    'Erinome',
    'Algenib',
    'Rasalgethi',
    'Laomedeia',
    'Achernar',
    'Alnilam',
    'Schedar',
    'Gacrux',
    'Pulcherrima',
    'Achird',
    'Zubenelgenubi',
    'Vindemiatrix',
    'Sadachbia',
    'Sadaltager',
    'Sulafat',
  ];
}
