// The offline opening template and the generated opening's instruction (#325).
import 'package:azerpg_client/services/turns/campaign_opening.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the template quotes the premise and hook, then the characters', () {
    expect(
      templateOpening(
        userName: 'Ari',
        npcName: 'Edrin',
        premise: ' A lighthouse answers lost ships. ',
        hook: 'The bells ring at midnight.',
      ),
      'Offline opening: A lighthouse answers lost ships. '
      'The bells ring at midnight. Ari meets Edrin. What do you do?',
    );
  });

  test('the template leaves out a missing premise and hook', () {
    expect(
      templateOpening(userName: 'Ari', npcName: 'Edrin'),
      'Offline opening: Ari meets Edrin. What do you do?',
    );
    expect(
      templateOpening(userName: 'Ari', npcName: 'Edrin', premise: '  '),
      'Offline opening: Ari meets Edrin. What do you do?',
    );
  });

  test('the instruction asks for the opening scene without acting', () {
    final text = openingInstruction(userName: 'Ari', npcName: 'Edrin');
    expect(
        text, startsWith('Open the campaign. The player has not acted yet.'));
    expect(text, contains('where Ari is, who Edrin is and how they meet'));
    expect(text, contains("End by inviting Ari's first action."));
    expect(text, endsWith('Do not act or speak for Ari.'));
    expect(text, isNot(contains('Player action:')));
  });
}
