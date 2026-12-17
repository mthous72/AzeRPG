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
      text,
      startsWith('Open the campaign. The player has not acted yet.'),
    );
    expect(text, contains('where Ari is, who Edrin is and how they meet'));
    expect(text, contains('without asking what Ari does or listing choices.'));
    expect(text, isNot(contains('inviting')));
    expect(text, endsWith('Do not act or speak for Ari.'));
    expect(text, isNot(contains('Player action:')));
  });

  test('with an NPC, the texts name the NPC (#432)', () {
    expect(
      openingInstruction(userName: 'Ari', npcName: 'Edrin'),
      'Open the campaign. The player has not acted yet. '
      'Set the opening scene: where Ari is, who Edrin is and how they meet, '
      'and the hook from the premise. '
      'End on a moment Ari can respond to, such as a line of dialogue '
      'or something that happens, without asking what Ari does or '
      'listing choices. Do not act or speak for Ari.',
    );
  });

  test('with no NPC, the texts name none (#432)', () {
    expect(
      openingInstruction(userName: 'Ari', npcName: null),
      'Open the campaign. The player has not acted yet. '
      'Set the opening scene: where Ari is, who or what they find there, '
      'and the hook from the premise. '
      'End on a moment Ari can respond to, such as a line of dialogue '
      'or something that happens, without asking what Ari does or '
      'listing choices. Do not act or speak for Ari.',
    );
    expect(
      templateOpening(
        userName: 'Ari',
        npcName: null,
        premise: 'A storm is coming.',
      ),
      "Offline opening: A storm is coming. Ari's story begins. What do you do?",
    );
  });

  group('rewriteGreetingInstruction (#477)', () {
    String instruction({bool fromUser = false, String? npcName = 'Edrin'}) =>
        rewriteGreetingInstruction(
          userName: 'Ari',
          npcName: npcName,
          greeting: '*Edrin looks up.*',
          fromUser: fromUser,
        );

    test(
      'asks for a close, third-person rewrite and ends with the greeting',
      () {
        final text = instruction();
        expect(
          text,
          startsWith(
            'Open the campaign. The player has not acted '
            "yet. Rewrite the greeting below, from Edrin's character card,",
          ),
        );
        expect(text, contains('as close to the original as you can'));
        expect(text, contains('write in the third person as plain prose'));
        expect(text, contains('is Ari: use that name'));
        expect(text, contains('leave out their thoughts, feelings'));
        expect(text, contains('instructions to the reader or the model'));
        expect(text, endsWith('\n\nGreeting:\n*Edrin looks up.*'));
      },
    );

    test("from the player's own card, keeps what it has them do", () {
      final text = instruction(fromUser: true);
      expect(text, contains("from Ari's own character card"));
      expect(text, contains('Keep what the greeting says Ari does and says'));
      expect(text, isNot(contains('leave out their thoughts')));
      expect(
        instruction(fromUser: true, npcName: null),
        contains('is whoever they meet'),
      );
    });
  });
}
