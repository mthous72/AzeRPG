import 'campaigns/campaign_store.dart';
import 'openrouter_client.dart';
import 'turns/turn_provider.dart';

/// The text of [error] when it is written for the player, or null.
///
/// The app's own clients throw exceptions whose messages are safe to show
/// and already match the mode: the campaign server's errors name the
/// server, and the local store's name the device. Anything else (a
/// database, network or programming error) has no message for the player.
String? playerMessage(Object error) => switch (error) {
      CampaignApiException(:final message) ||
      TurnStreamException(:final message) ||
      OpenRouterException(:final message) =>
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
