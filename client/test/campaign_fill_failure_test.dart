import 'package:azerpg_client/services/campaigns/campaign_fill_failure.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const action = 'Could not fill in the rest';
  const refused = CampaignFillException(CampaignFillFailureKind.refused, 'R');
  const noProvider = CampaignFillException(
    CampaignFillFailureKind.noProvider,
    'N',
  );
  const unreadable = CampaignFillException(
    CampaignFillFailureKind.unreadable,
    'U',
  );
  const timeout = InferenceException(
    'Groq request timed out.',
    code: 'provider_timeout',
  );

  group('campaignFillFailureMessage', () {
    test('a CampaignFillException is its own message', () {
      for (final error in [refused, noProvider, unreadable]) {
        expect(
          campaignFillFailureMessage(error, action: action),
          error.message,
        );
      }
    });

    test('a transient error says the text is kept and to tap again', () {
      expect(
        campaignFillFailureMessage(timeout, action: action),
        'Could not fill in the rest: Groq request timed out. '
        'Your text is kept. Tap again to retry.',
      );
    });

    test('another provider error is described plainly', () {
      expect(
        campaignFillFailureMessage(
          const InferenceException('Groq returned no generated content'),
          action: action,
        ),
        'Could not fill in the rest: Groq returned no generated content',
      );
    });

    test('a 401 or 403 points to the Providers screen', () {
      for (final status in [401, 403]) {
        final message = campaignFillFailureMessage(
          InferenceException('Groq rejected the key', httpStatus: status),
          action: action,
        );
        expect(message, endsWith(' Check the key under Tools › Providers.'));
      }
      expect(
        campaignFillFailureMessage(
          const InferenceException('Bad', httpStatus: 400),
          action: action,
        ),
        isNot(contains('Providers')),
      );
    });

    test('anything else keeps the text and says to try again', () {
      expect(
        campaignFillFailureMessage(Exception('x'), action: action),
        'Could not fill in the rest. Your text is kept. Try again.',
      );
    });
  });

  group('campaignFillFailureRetryable', () {
    test('transient errors and unreadable replies are retryable', () {
      expect(campaignFillFailureRetryable(timeout), isTrue);
      expect(campaignFillFailureRetryable(unreadable), isTrue);
      expect(
        campaignFillFailureRetryable(
          const CampaignFillException(
            CampaignFillFailureKind.cutOff,
            'Used up the limit.',
          ),
        ),
        isTrue,
      );
    });

    test('refusals, no provider and other errors are not', () {
      expect(campaignFillFailureRetryable(refused), isFalse);
      expect(campaignFillFailureRetryable(noProvider), isFalse);
      expect(
        campaignFillFailureRetryable(
          const InferenceException('x', httpStatus: 401),
        ),
        isFalse,
      );
      expect(campaignFillFailureRetryable(Exception('x')), isFalse);
    });
  });
}
