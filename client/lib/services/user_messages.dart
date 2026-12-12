import 'campaigns/campaign_store.dart';
import 'inference_client.dart';
import 'turns/turn_provider.dart';

export 'rate_limits.dart' show LimitKind, ProviderLimits, plainWording;

/// The text of [error] when it is written for the player, or null.
///
/// The app's own clients throw exceptions whose messages are safe to show
/// and already match the mode: the campaign server's errors name the
/// server, and the local store's name the device. Anything else (a
/// database, network or programming error) has no message for the player.
String? playerMessage(Object error) => switch (error) {
      CampaignApiException(:final message) ||
      TurnStreamException(:final message) ||
      InferenceException(:final message) =>
        message,
      _ => null,
    };

/// Says that [action] failed, with the reason from [error] when it has one
/// the player can read, and otherwise [hint].
///
/// For example `Could not save this character: Unable to reach the campaign
/// server`, or `Could not save this character. Try again.`
String describeFailure(String action, Object error,
        {String hint = 'Try again.'}) =>
    switch (playerMessage(error)) {
      final message? => '$action: $message',
      null => '$action. $hint',
    };

/// What the player is told when [provider] (a name) reports a free limit
/// (#448): that a free limit was reached, when to try again if the
/// provider said, and the catalog's [limits] in plain words.
///
/// For example `Groq's free limit was reached: too many requests for now.
/// Try again in 30 seconds. Groq's free limits: 30 requests a minute; 1,000
/// requests a day.`
///
/// With [paid], the provider is the player's own paid account (#508): the
/// limit is the account's rate limit or its quota or spending limit, not a
/// free limit.
String rateLimitMessage({
  required String provider,
  required LimitKind kind,
  Duration? retryAfter,
  ProviderLimits limits = ProviderLimits.none,
  bool paid = false,
}) =>
    [
      switch ((kind, paid)) {
        (LimitKind.rate, false) =>
          "$provider's free limit was reached: too many requests for now.",
        (LimitKind.quota, false) =>
          "$provider's free quota is used up for now.",
        (LimitKind.rate, true) =>
          "$provider's rate limit was reached: too many requests for now.",
        (LimitKind.quota, true) =>
          'Your $provider quota or spending limit is used up. Add credit or '
              "raise the limit on $provider's site, or choose another "
              'provider.',
      },
      switch ((retryAfter, kind)) {
        (final wait?, _) => 'Try again in ${waitWording(wait)}.',
        (null, LimitKind.rate) => 'Wait a minute, then try again.',
        // The paid wording already says what to do.
        (null, LimitKind.quota) when paid => null,
        (null, LimitKind.quota) =>
          'Try again after it resets, or choose another provider.',
      },
      if (!limits.isEmpty) "$provider's free limits: ${limits.plain}.",
    ].whereType<String>().join(' ');

/// [wait] as the player reads it: "30 seconds", "2 minutes", "about 3
/// hours". Rounded up, so the player never tries too early.
String waitWording(Duration wait) {
  final seconds =
      wait.inMilliseconds <= 0 ? 0 : (wait.inMilliseconds + 999) ~/ 1000;
  if (seconds <= 1) return 'a second';
  if (seconds < 60) return '$seconds seconds';
  final minutes = (seconds + 59) ~/ 60;
  if (minutes == 1) return 'a minute';
  if (minutes < 120) return '$minutes minutes';
  return 'about ${(minutes + 59) ~/ 60} hours';
}
