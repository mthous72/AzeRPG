import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local IDs keep their time-based format', () {
    final at = DateTime.utc(2026, 1, 2);
    expect(newLocalId(at), at.microsecondsSinceEpoch.toString());
    expect(newRequestId(), isNot(newRequestId()));
  });

  test('campaign model settings start unset', () {
    // Unset means "use the default", the server's in backend mode.
    const settings = CampaignModelSettings();
    expect(settings.model, isNull);
    expect(settings.temperature, isNull);
    expect(settings.maxOutputTokens, isNull);
  });

  test('estimateTokens is about four characters per token, at least 1', () {
    expect(estimateTokens(''), 1);
    expect(estimateTokens('a' * 400), 100);
  });
}
