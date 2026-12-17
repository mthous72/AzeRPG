// A simple-mode campaign's title from its cards' names (#432).
import 'package:azerpg_client/services/campaigns/campaign_title.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('names the player and up to two NPCs, then counts the rest', () {
    expect(defaultCampaignTitle('Aria', []), "Aria's story");
    expect(defaultCampaignTitle('Aria', ['Brann']), 'Aria & Brann');
    expect(
      defaultCampaignTitle('Aria', ['Brann', 'Cora']),
      'Aria, Brann & Cora',
    );
    expect(
      defaultCampaignTitle('Aria', ['Brann', 'Cora', 'Dov']),
      'Aria, Brann & 2 more',
    );
    expect(
      defaultCampaignTitle('Aria', ['Brann', 'Cora', 'Dov', 'Eli', 'Fen']),
      'Aria, Brann & 4 more',
    );
  });

  test('trims the names', () {
    expect(defaultCampaignTitle('  Aria ', []), "Aria's story");
    expect(
      defaultCampaignTitle(' Aria', [' Brann  ', 'Cora ']),
      'Aria, Brann & Cora',
    );
  });

  test('a long name is cut to 200 characters', () {
    final long = 'A' * 300;
    final title = defaultCampaignTitle(long, ['Brann']);
    expect(title, hasLength(200));
    expect(title, 'A' * 200);
  });
}
