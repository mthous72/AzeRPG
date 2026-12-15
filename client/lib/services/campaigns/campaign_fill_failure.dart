import '../inference_client.dart';
import '../user_messages.dart' show describeFailure;
import 'campaign_fill_generator.dart';

/// One message for any failure of a campaign fill (#720): what happened,
/// what to do, and that the player's text is kept. [action] starts it, such
/// as 'Could not expand Premise'.
String campaignFillFailureMessage(Object error, {required String action}) {
  if (error is CampaignFillException) return error.message;
  if (error is InferenceException) {
    if (error.isTransient) {
      final message = error.message.replaceFirst(RegExp(r'\.+$'), '');
      return '$action: $message. Your text is kept. Tap again to retry.';
    }
    final described = describeFailure(action, error);
    final status = error.httpStatus;
    return status == 401 || status == 403
        ? '$described Check the key under Tools › Providers.'
        : described;
  }
  return '$action. Your text is kept. Try again.';
}

/// Whether sending the same fill again may well succeed: a timeout, a
/// network failure or a server error, a reply that could not be read, or
/// one cut off at the output limit before any text (#735).
bool campaignFillFailureRetryable(Object error) => switch (error) {
      InferenceException(:final isTransient) => isTransient,
      CampaignFillException(:final kind) =>
        kind == CampaignFillFailureKind.unreadable ||
            kind == CampaignFillFailureKind.cutOff,
      _ => false,
    };
