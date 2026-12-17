// The review of the characters one card describes (#785): keep or untick
// each, edit, add by hand, and save.
import 'package:azerpg_client/screens/widgets/card_characters_review_dialog.dart';
import 'package:azerpg_client/services/characters/card_characters.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/family_card.dart';

void main() {
  late List<ExtractedCharacter>? result;
  late bool closed;

  Future<void> open(
    WidgetTester tester, {
    List<ExtractedCharacter> candidates = familyCharacters,
    String? note,
    Size size = const Size(1000, 2000),
  }) async {
    closed = false;
    result = null;
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showDialog<List<ExtractedCharacter>>(
                  context: context,
                  builder: (_) => CardCharactersReviewDialog(
                    cardName: 'The Ashford Family',
                    candidates: candidates,
                    note: note,
                  ),
                );
                closed = true;
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  bool kept(WidgetTester tester, int index) =>
      tester
          .widget<Checkbox>(find.byKey(Key('card-character-keep-$index')))
          .value ??
      false;

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.ensureVisible(find.byKey(Key(key)));
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pump();
  }

  testWidgets('untick, edit and add; Save pops the kept three', (tester) async {
    await open(tester);
    expect(find.text('Characters in The Ashford Family'), findsOneWidget);
    expect(kept(tester, 0) && kept(tester, 1) && kept(tester, 2), isTrue);

    // Untick Tobin.
    await tap(tester, 'card-character-keep-1');
    expect(kept(tester, 1), isFalse);

    // Edit Hester's name and description, and make her the player.
    await tap(tester, 'card-character-edit-2');
    expect(find.text('Edit character'), findsOneWidget);
    await type(tester, 'card-character-name', 'Hester Ashford');
    await type(tester, 'card-character-description', 'The grandmother.');
    await type(tester, 'card-character-goals', 'Remember, Warn the town');
    await tap(tester, 'card-character-role');
    await tester.tap(find.text('Player character').last);
    await tester.pumpAndSettle();
    await tap(tester, 'card-character-form-save');
    expect(find.text('Hester Ashford'), findsOneWidget);

    // Add one by hand.
    await tap(tester, 'card-character-add');
    expect(find.text('Add a character'), findsWidgets);
    await type(tester, 'card-character-name', 'Wren');
    await type(tester, 'card-character-personality', 'wry, patient');
    await tap(tester, 'card-character-form-save');
    expect(kept(tester, 3), isTrue);

    await tap(tester, 'card-character-save');
    expect(closed, isTrue);
    expect(
      [for (final c in result!) c.name],
      ['Mara Ashford', 'Hester Ashford', 'Wren'],
    );
    final hester = result![1];
    expect(hester.description, 'The grandmother.');
    expect(hester.goals, ['Remember', 'Warn the town']);
    expect(hester.role, CharacterRole.user);
    expect(result![2].personality, ['wry', 'patient']);
    expect(result![2].role, CharacterRole.npc);
    expect(result![0].aliases, ['Mara']);
  });

  testWidgets('the form shows the empty and duplicate name errors', (
    tester,
  ) async {
    await open(tester);

    await tap(tester, 'card-character-add');
    await tap(tester, 'card-character-form-save');
    expect(find.text('Give the character a name.'), findsOneWidget);

    await type(tester, 'card-character-name', '  mara  ASHFORD ');
    await tap(tester, 'card-character-form-save');
    expect(
      find.text('Another kept character is named mara  ASHFORD.'),
      findsOneWidget,
    );

    await tap(tester, 'card-character-form-cancel');
    expect(find.byKey(const Key('card-character-3')), findsNothing);
  });

  testWidgets('Save is disabled with nothing ticked; Cancel pops null', (
    tester,
  ) async {
    await open(tester);
    FilledButton save() => tester.widget<FilledButton>(
      find.byKey(const Key('card-character-save')),
    );
    expect(save().onPressed, isNotNull);

    for (final index in [0, 1, 2]) {
      await tap(tester, 'card-character-keep-$index');
    }
    expect(save().onPressed, isNull);

    await tap(tester, 'card-character-cancel');
    expect(closed, isTrue);
    expect(result, isNull);
  });

  testWidgets('a character already saved starts unticked and says so', (
    tester,
  ) async {
    await open(
      tester,
      candidates: [
        familyCharacters[0].copyWith(alreadySaved: true),
        familyCharacters[1],
      ],
    );
    expect(kept(tester, 0), isFalse);
    expect(kept(tester, 1), isTrue);
    expect(find.text('Already in your library'), findsOneWidget);
    expect(
      tester
          .widget<Checkbox>(find.byKey(const Key('card-character-keep-0')))
          .semanticLabel,
      'Keep Mara Ashford',
    );
  });

  testWidgets('with none, it says to add one by hand', (tester) async {
    await open(
      tester,
      candidates: const [],
      note: 'Add the characters this card describes.',
    );
    expect(find.text('No characters yet. Add one by hand.'), findsOneWidget);
    expect(
      find.text('Add the characters this card describes.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('card-character-add')), findsOneWidget);
  });

  testWidgets('fits a 360 dp screen without overflow', (tester) async {
    await open(
      tester,
      size: const Size(360, 640),
      candidates: [
        ...familyCharacters,
        ExtractedCharacter(
          name: 'A very long name ' * 6,
          description: 'A long description. ' * 20,
          alreadySaved: true,
        ),
      ],
      note: 'Some suggestions could not be read and were left out.',
    );
    expect(tester.takeException(), isNull);
    await tap(tester, 'card-character-edit-0');
    expect(tester.takeException(), isNull);
    expect(find.text('Edit character'), findsOneWidget);
  });
}
