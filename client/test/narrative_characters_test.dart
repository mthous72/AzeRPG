// Characters without game statistics (#287): a narrative editor hides and
// keeps a card's mechanics, edits background and speech style instead, and
// the same character still has its mechanics in a rules campaign.
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/characters/card_repair.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/character_import_service.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

const mechanical = {
  'level': 3,
  'hit_points_current': 10,
  'hit_points_maximum': 12,
  'skills': {'survival': 4},
};

const invalidStat = {
  'code': 'invalid_numeric_value',
  'severity': 'error',
  'message': 'Invalid numeric stat: speed',
  'field_path': 'character.mechanical.speed',
};

const missingName = {
  'code': 'missing_required_field',
  'severity': 'error',
  'message': 'Name is missing',
  'field_path': 'character.name',
};

const badSource = {
  'code': 'invalid_json',
  'severity': 'error',
  'message': 'The file is not JSON',
};

Map<String, dynamic> cardJson({
  Object? mechanics = mechanical,
  Map<String, dynamic>? extensions,
  List<Map<String, dynamic>> diagnostics = const [],
}) => {
  'character': {
    'name': 'Mara',
    'role': 'npc',
    'description': 'A cartographer.',
    'aliases': <String>[],
    'goals': ['Chart the reef'],
    'personality': ['curious'],
    'mechanical': ?mechanics,
    'extensions': extensions ?? {'depth_prompt': 'Speaks softly.'},
    'provenance': {'source_format': 'json', 'repair_status': 'original'},
  },
  'diagnostics': diagnostics,
};

CharacterCardEditor editorFor(
  Map<String, dynamic> json, {
  bool narrative = true,
}) => CharacterCardEditor(
  card: CharacterCard.fromJson(json),
  slot: CharacterRole.npc,
  narrative: narrative,
);

void main() {
  group('the fields', () {
    test('a narrative editor shows story fields and no statistics', () {
      final narrative = CardField.editable(narrative: true);
      final rules = CardField.editable(narrative: false);

      expect(narrative, containsAll(CardField.storyExtras));
      expect(narrative.where((field) => field.isMechanical), isEmpty);
      expect(
        rules,
        containsAll([...CardField.mechanics, ...CardField.abilities]),
      );
      expect(rules, containsAll(CardField.storyExtras));
      expect(
        CardField.repairable(narrative: false),
        isNot(contains(CardField.speechStyle)),
      );
      expect(
        CardField.background.path,
        'character.extensions.story.background',
      );
      expect(CardField.speechStyle.isMechanical, isFalse);
    });
  });

  group('a narrative editor', () {
    test('keeps the mechanics exactly as they are', () {
      final editor = editorFor(cardJson());
      // Even a value the rules editor would refuse.
      editor.setText(CardField.level, 'lots');
      editor.setText(CardField.description, 'A cartographer of the reef.');

      expect(editor.errors, isEmpty);
      expect(editor.save(), isTrue);
      expect(editor.card.character['mechanical'], mechanical);
      expect(
        editor.card.character['description'],
        'A cartographer of the reef.',
      );
    });

    test('keeps background and speech style in the card extensions', () {
      final editor = editorFor(cardJson());
      editor.setText(CardField.background, '  Raised on a lighthouse. ');
      editor.setText(CardField.speechStyle, 'Clipped, nautical.');

      expect(editor.save(), isTrue);

      expect(editor.card.character['extensions'], {
        'depth_prompt': 'Speaks softly.',
        'story': {
          'background': 'Raised on a lighthouse.',
          'speech_style': 'Clipped, nautical.',
        },
      });
      final reopened = editorFor({
        'character': editor.card.character,
        'diagnostics': [],
      });
      expect(reopened.text(CardField.background), 'Raised on a lighthouse.');
      expect(reopened.text(CardField.speechStyle), 'Clipped, nautical.');

      reopened.setText(CardField.background, '');
      reopened.setText(CardField.speechStyle, ' ');
      expect(reopened.save(), isTrue);
      expect(reopened.card.character['extensions'], {
        'depth_prompt': 'Speaks softly.',
      });
    });

    test('adds no extensions to a card that had none', () {
      final json = cardJson();
      (json['character'] as Map).remove('extensions');
      final editor = editorFor(json);
      editor.setText(CardField.description, 'Changed.');

      expect(editor.save(), isTrue);

      expect(editor.card.character.containsKey('extensions'), isFalse);
    });

    test('a long story field cannot be saved', () {
      final editor = editorFor(cardJson())
        ..setText(CardField.background, 'x' * (CardField.maxStoryLength + 1));

      expect(editor.errors.keys, [CardField.background]);
      expect(editor.save(), isFalse);
    });

    test('accepts a card with no statistics without a warning', () {
      final editor = editorFor(cardJson(mechanics: null));

      expect(editor.warnings, isEmpty);
      expect(editor.errors, isEmpty);
      expect(editor.save(), isTrue);
      expect(editor.card.character.containsKey('mechanical'), isFalse);
    });

    test('shows no diagnostic about the mechanics', () {
      final json = cardJson(diagnostics: [invalidStat, badSource]);

      expect(editorFor(json).diagnostics.map((d) => d.code), ['invalid_json']);
      expect(editorFor(json, narrative: false).diagnostics, hasLength(2));
    });

    test('the same character keeps its statistics in a rules campaign', () {
      final narrative = editorFor(cardJson())
        ..setText(CardField.background, 'Raised on a lighthouse.');
      expect(narrative.save(), isTrue);

      final rules = editorFor({
        'character': narrative.card.character,
        'diagnostics': [],
      }, narrative: false);

      expect(rules.text(CardField.level), '3');
      expect(rules.text(CardField.hitPointsMaximum), '12');
      rules.setText(CardField.level, '4');
      expect(rules.save(), isTrue);
      expect((rules.card.character['mechanical'] as Map)['level'], 4);
      expect((rules.card.character['extensions'] as Map)['story'], {
        'background': 'Raised on a lighthouse.',
      });
    });
  });

  group('a rules editor', () {
    test('saves speech style and keeps the card\'s other data', () {
      final editor = editorFor(
        cardJson(
          extensions: {
            'depth_prompt': 'Speaks softly.',
            'story': {'background': '  As written. ', 'other': 1},
          },
        ),
        narrative: false,
      );
      editor.setText(CardField.speechStyle, ' Clipped. ');

      expect(editor.save(), isTrue);
      expect(editor.card.character['extensions'], {
        'depth_prompt': 'Speaks softly.',
        'story': {
          'background': '  As written. ',
          'other': 1,
          'speech_style': 'Clipped.',
        },
      });

      // A later save keeps the earlier edit.
      editor.setText(CardField.description, 'A cartographer.');
      expect(editor.save(), isTrue);
      final story =
          (editor.card.character['extensions'] as Map)['story'] as Map;
      expect(story['speech_style'], 'Clipped.');
    });

    test('a long value from the card does not stop a save', () {
      final editor = editorFor(
        cardJson(
          extensions: {
            'story': {'background': 'x' * 3000},
          },
        ),
        narrative: false,
      );

      expect(editor.errors, isNot(contains(CardField.background)));
      editor.setText(CardField.background, 'y' * 3000);
      expect(editor.errors, contains(CardField.background));
    });
  });

  group('attaching', () {
    CharacterCard card(List<Map<String, dynamic>> diagnostics) =>
        CharacterCard.fromJson(cardJson(diagnostics: diagnostics));

    test('an error in the mechanics blocks only a rules campaign', () {
      expect(
        CharacterImportService.checkAttach(
          card: card([invalidStat]),
          role: CharacterRole.npc,
        ),
        isA<AttachBlocked>(),
      );
      expect(
        CharacterImportService.checkAttach(
          card: card([invalidStat]),
          role: CharacterRole.npc,
          narrative: true,
        ),
        isA<AttachReady>(),
      );
    });

    test('any other error still blocks a narrative campaign', () {
      expect(
        CharacterImportService.checkAttach(
          card: card([badSource]),
          role: CharacterRole.npc,
          narrative: true,
        ),
        isA<AttachBlocked>(),
      );
      expect(const CardDiagnostic(missingName).isMechanical, isFalse);
      expect(const CardDiagnostic(badSource).isMechanical, isFalse);
      expect(
        const CardDiagnostic({'field_path': 'character.mechanical'})
            .isMechanical,
        isTrue,
      );
      expect(
        const CardDiagnostic({'field_path': 'character.mechanicalish'})
            .isMechanical,
        isFalse,
      );
    });
  });

  group('card repair', () {
    test('asks for and keeps only story fixes in narrative play', () {
      final instructions = cardRepairInstructionsFor(
        CardField.editable(narrative: true),
      );
      expect(instructions, contains('- background: '));
      expect(instructions, contains('- speech_style: '));
      expect(instructions, isNot(contains('- level: ')));

      final reply = jsonEncode({
        'proposals': [
          {'field': 'level', 'value': 4},
          {'field': 'background', 'value': 'A lighthouse.'},
        ],
      });
      expect(
        parseCardRepair(reply, const {}, narrative: true).map((s) => s.field),
        [CardField.background],
      );
      expect(parseCardRepair(reply, const {}).map((s) => s.field), [
        CardField.level,
      ]);
    });

    test('sends no statistics and no problem with them', () {
      final editor = editorFor(cardJson(diagnostics: [invalidStat, badSource]));

      final message = jsonDecode(
        cardRepairMessage(
          fields: editor.fields,
          diagnostics: editor.card.diagnostics,
          warnings: editor.warnings,
          slot: CharacterRole.npc,
          narrative: true,
        ),
      ) as Map<String, dynamic>;

      expect((message['fields'] as Map).containsKey('level'), isFalse);
      expect((message['fields'] as Map).containsKey('background'), isTrue);
      expect(message['problems'], [
        {'problem': 'The file is not JSON'},
      ]);
    });
  });

  group('the character page', () {
    late FakeCharacterStore store;

    Future<void> open(
      WidgetTester tester, {
      required bool narrative,
      List<Map<String, dynamic>> diagnostics = const [],
    }) async {
      tester.view
        ..physicalSize = const Size(800, 3200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      store = FakeCharacterStore(card: cardJson(diagnostics: diagnostics));
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: store,
            role: CharacterRole.npc,
            narrative: narrative,
            pickFile: () async => PickedFile(
              name: 'mara.json',
              size: 2,
              bytes: Uint8List.fromList(utf8.encode('{}')),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
    }

    testWidgets('a narrative campaign shows no game statistics', (
      tester,
    ) async {
      await open(tester, narrative: true, diagnostics: [invalidStat]);

      expect(find.text('Mechanics'), findsNothing);
      expect(find.text('Ability scores'), findsNothing);
      expect(find.widgetWithText(TextField, 'Strength'), findsNothing);
      expect(find.text('Invalid numeric stat: speed'), findsNothing);
      expect(find.text('No problems found.'), findsOneWidget);
      expect(find.text('mechanical.skills'), findsNothing);

      await tester.enterText(
        find.widgetWithText(TextField, 'Background'),
        'Raised on a lighthouse.',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Speech style'),
        'Clipped.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();

      final saved = store.saved.single;
      expect(saved['mechanical'], mechanical);
      expect((saved['extensions'] as Map)['story'], {
        'background': 'Raised on a lighthouse.',
        'speech_style': 'Clipped.',
      });
    });

    testWidgets('a rules campaign shows the statistics as before', (
      tester,
    ) async {
      await open(tester, narrative: false, diagnostics: [invalidStat]);

      expect(find.text('Mechanics'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Strength'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Background'), findsOneWidget);
      expect(find.text('Invalid numeric stat: speed'), findsOneWidget);
      expect(find.text('mechanical.skills'), findsOneWidget);

      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(store.saved, isEmpty);
    });
  });
}
