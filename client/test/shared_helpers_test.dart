import 'package:azerpg_client/engine/engine.dart' show estimateTokens;
import 'package:azerpg_client/services/campaign_prompt_settings.dart';
import 'package:azerpg_client/services/ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local IDs keep their time-based format', () {
    final at = DateTime.utc(2026, 1, 2);
    expect(newLocalId(at), at.microsecondsSinceEpoch.toString());
    expect(newRequestId(), isNot(newRequestId()));
  });

  test('local IDs made one after another never repeat', () {
    // A clock that steps in whole milliseconds (Windows') gives the same
    // time to calls made close together; the IDs must still differ.
    final ids = [for (var i = 0; i < 1000; i++) newLocalId()];
    expect(ids.toSet(), hasLength(ids.length));
    final numbers = ids.map(int.parse).toList();
    expect(numbers, orderedEquals([...numbers]..sort()));
  });

  test('campaign model settings start unset', () {
    // Unset means "use the default".
    const settings = CampaignModelSettings();
    expect(settings.model, isNull);
    expect(settings.temperature, isNull);
    expect(settings.maxOutputTokens, isNull);
  });

  test('estimateTokens is about four characters per token, at least 1', () {
    expect(estimateTokens(''), 1);
    expect(estimateTokens('a' * 400), 100);
  });

  test('estimateTokens counts code points, not UTF-16 units (#589)', () {
    // Each dragon is one code point but two UTF-16 units.
    expect(estimateTokens('\u{1F409}' * 400), 100);
  });
}
