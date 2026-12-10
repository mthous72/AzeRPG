// A card's greetings, the one a campaign opens with, and its macros (#325).
import 'package:azerpg_client/services/characters/card_greetings.dart';
import 'package:azerpg_client/services/engine_campaign.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('cardGreetings', () {
    test('reads a directly imported card', () {
      final row = {
        'name': 'Edrin',
        'extensions': {
          'first_mes': '  Hello.  ',
          'alternate_greetings': ['Hi.', 'Well met.'],
        },
      };
      expect(cardGreetings(row), ['Hello.', 'Hi.', 'Well met.']);
    });

    test('reads unmapped_fields', () {
      final row = {
        'extensions': {
          'unmapped_fields': {
            'first_mes': 'Mara looks up.',
            'alternate_greetings': ['Mara waves.'],
          },
        },
      };
      expect(cardGreetings(row), ['Mara looks up.', 'Mara waves.']);
    });

    test('direct fields take precedence over unmapped_fields, per field', () {
      final row = {
        'extensions': {
          'first_mes': 'Direct.',
          'unmapped_fields': {
            'first_mes': 'Unmapped.',
            'alternate_greetings': ['Unmapped alternate.'],
          },
        },
      };
      expect(cardGreetings(row), ['Direct.', 'Unmapped alternate.']);
    });

    test('a row with no extensions has one blank greeting', () {
      final greetings = cardGreetings({'name': 'Edrin'});
      expect(greetings, ['']);
      expect(chooseCardGreeting(greetings), isNull);
      expect(cardGreetings(null), ['']);
    });

    test('non-string alternates read as blank', () {
      final row = {
        'extensions': {
          'first_mes': 'Hello.',
          'alternate_greetings': [3, null, 'Hi.'],
        },
      };
      expect(cardGreetings(row), ['Hello.', '', '', 'Hi.']);
    });
  });

  group('chooseCardGreeting', () {
    const greetings = ['First.', 'Second.', '', 'Fourth.'];

    test('uses the chosen greeting', () {
      expect(chooseCardGreeting(greetings, chosen: 1), 'Second.');
      expect(chooseCardGreeting(greetings, chosen: 3), 'Fourth.');
    });

    test('an out-of-range choice falls back to first_mes', () {
      expect(chooseCardGreeting(greetings, chosen: 9), 'First.');
      expect(chooseCardGreeting(greetings, chosen: -1), 'First.');
      expect(chooseCardGreeting(greetings), 'First.');
    });

    test('a blank choice falls back', () {
      expect(chooseCardGreeting(greetings, chosen: 2), 'First.');
    });

    test('a blank first_mes falls back to the first non-blank alternate', () {
      expect(chooseCardGreeting(['', '  ', 'Third.']), 'Third.');
    });

    test('all blank gives null', () {
      expect(chooseCardGreeting(['', ' ', '\n']), isNull);
      expect(chooseCardGreeting(const []), isNull);
    });
  });

  group('fillCardMacros', () {
    test('fills the four macros, ignoring case', () {
      expect(
        fillCardMacros(
          ' {{Char}} greets {{USER}}. <bot> and <User> and {{char}}. ',
          npcName: 'Edrin',
          userName: 'Ari',
        ),
        'Edrin greets Ari. Edrin and Ari and Edrin.',
      );
    });

    test('leaves other macros as they are', () {
      expect(
        fillCardMacros(
          '{{random:a,b}} at {{time}}, {{char}}.',
          npcName: 'Edrin',
          userName: 'Ari',
        ),
        '{{random:a,b}} at {{time}}, Edrin.',
      );
    });
  });

  group('campaignOpeningGreeting', () {
    test('reads a non-negative whole number', () {
      expect(campaignOpeningGreeting({'opening_greeting': 2}), 2);
      expect(campaignOpeningGreeting({'opening_greeting': 1.0}), 1);
    });

    test('ignores anything else', () {
      expect(campaignOpeningGreeting(null), isNull);
      expect(campaignOpeningGreeting({}), isNull);
      expect(campaignOpeningGreeting({'opening_greeting': -1}), isNull);
      expect(campaignOpeningGreeting({'opening_greeting': 1.5}), isNull);
      expect(campaignOpeningGreeting({'opening_greeting': '1'}), isNull);
    });
  });
}
