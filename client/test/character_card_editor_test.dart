import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/characters/card_repair.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/lorebook_review.dart';
import 'package:azerpg_client/services/picked_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:azerpg_client/services/campaigns/campaign_store.dart';
import 'package:azerpg_client/theme/open_book.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;

import 'support/fakes.dart';

const _ambiguousRole = {
  'code': 'ambiguous_role',
  'severity': 'warning',
  'message': 'Role is missing or ambiguous; confirm the selected role.',
  'field_path': 'character.role',
  'requires_review': true,
};

Map<String, dynamic> _cardJson({
  String role = 'npc',
  List<Map<String, dynamic>> diagnostics = const [],
}) => {
  'character': {
    'id': 'mara-id',
    'name': 'Mara',
    'role': role,
    'description': 'A cartographer.',
    'aliases': ['The Mapmaker'],
    'goals': ['Chart the reef'],
    'personality': ['curious', 'patient'],
    'mechanical': {
      'level': 3,
      'hit_points_current': 10,
      'hit_points_maximum': 12,
      'skills': {'survival': 4},
    },
    'extensions': {
      'unmapped_fields': {'first_mes': 'Mara looks up from her maps.'},
      'depth_prompt': 'Speaks softly.',
    },
    'provenance': {
      'source_format': 'json',
      'source_name': 'mara.json',
      'imported_at': '2026-12-01T10:00:00Z',
      'repair_status': 'needs_review',
      'spec': 'chara_card_v2',
      'spec_version': '2.0',
    },
  },
  'diagnostics': diagnostics,
  'raw_content': '',
};

void main() {
  group('CharacterCardEditor', () {
    CharacterCardEditor editor({
      String role = 'npc',
      CharacterRole slot = CharacterRole.npc,
      List<Map<String, dynamic>> diagnostics = const [],
    }) => CharacterCardEditor(
      card: CharacterCard.fromJson(
        _cardJson(role: role, diagnostics: diagnostics),
      ),
      slot: slot,
    );

    test('loads every field of the card into the draft', () {
      final e = editor();
      expect(e.text(CardField.name), 'Mara');
      expect(e.text(CardField.aliases), 'The Mapmaker');
      expect(e.text(CardField.personality), 'curious\npatient');
      expect(e.text(CardField.level), '3');
      expect(e.text(CardField.strength), '');
      expect(e.role, CharacterRole.npc);
      expect(e.isDirty, isFalse);
      expect(e.isValid, isTrue);
    });

    test('checks mechanics against the backend ranges', () {
      final e = editor()
        ..setText(CardField.level, '25')
        ..setText(CardField.armorClass, 'ten')
        ..setText(CardField.hitPointsCurrent, '20')
        ..setText(CardField.strength, '12');
      expect(e.errors[CardField.level], 'Enter a number from 1 to 20.');
      expect(e.errors[CardField.armorClass], 'Enter a whole number.');
      expect(
        e.errors[CardField.hitPointsCurrent],
        'Current hit points cannot exceed the maximum.',
      );
      expect(e.errors[CardField.dexterity], 'Enter all six ability scores.');
      expect(e.errors.containsKey(CardField.strength), isFalse);
      expect(e.save(), isFalse);
      expect(e.card.mechanical, _cardJson()['character']['mechanical']);
    });

    test('saves corrected mechanics and keeps the ones it does not edit', () {
      final e = editor()
        ..setText(CardField.level, '4')
        ..setText(CardField.hitPointsCurrent, '')
        ..setText(CardField.hitDice, '4d8');
      for (final field in CardField.abilities) {
        e.setText(field, '10');
      }
      expect(e.save(), isTrue);
      expect(e.card.mechanical, {
        'level': 4,
        'hit_points_maximum': 12,
        'skills': {'survival': 4},
        'hit_dice': '4d8',
        'ability_scores': {
          for (final field in CardField.abilities) field.key: 10,
        },
      });
      expect(e.isDirty, isFalse);
      expect(e.hasSavedEdits, isTrue);
    });

    test('checks the name; the slot sets the role (#326)', () {
      final e = editor(slot: CharacterRole.user)..setText(CardField.name, ' ');
      expect(e.errors[CardField.name], 'Enter a character name.');
      expect(e.role, CharacterRole.user);
      expect(e.cardRole, CharacterRole.npc);
      expect(e.roleChanged, isTrue);
      expect(e.card.role, 'user');

      e.setText(CardField.name, 'Mara');
      expect(e.isValid, isTrue);
      expect(e.save(), isTrue);
      expect(e.card.role, 'user');
    });

    test('a card made for its slot is not marked as changed', () {
      final e = editor(slot: CharacterRole.npc);
      expect(e.cardRole, CharacterRole.npc);
      expect(e.roleChanged, isFalse);
      expect(e.isDirty, isFalse);
      expect(e.hasEditsExcept(const {}), isFalse);
    });

    test('an ambiguous role takes the slot\'s, with no diagnostic left', () {
      final e = editor(diagnostics: [_ambiguousRole]);
      expect(e.role, CharacterRole.npc);
      expect(e.cardRole, isNull);
      expect(e.roleChanged, isTrue);
      expect(e.card.hasAmbiguousRole, isFalse);
      expect(e.isDirty, isFalse);
      expect(e.save(), isTrue);
      expect(e.card.role, 'npc');

      e.replace(CharacterCard.fromJson(_cardJson(role: 'npc')));
      expect(e.cardRole, CharacterRole.npc);
      expect(e.roleChanged, isFalse);
    });

    test(
      'warns about a missing description and NPC goals without blocking',
      () {
        final e = editor()
          ..setText(CardField.description, '')
          ..setText(CardField.goals, '');
        expect(e.warnings.keys, [CardField.description, CardField.goals]);
        expect(e.save(), isTrue);
      },
    );

    test('resolves only the diagnostics an edit answers', () {
      final e = editor(
        diagnostics: [
          {
            'code': 'missing_required_field',
            'severity': 'warning',
            'message': 'Character description is missing',
            'field_path': 'character.description',
          },
          {
            'code': 'invalid_numeric_value',
            'severity': 'warning',
            'message': 'Level is not a number',
            'field_path': 'character.mechanical.level',
          },
          {'code': 'invalid_json', 'severity': 'error', 'message': 'Bad JSON'},
        ],
      );
      e.setText(CardField.name, 'Mara Vell');
      expect(e.save(), isTrue);
      expect(e.card.diagnostics.map((d) => d.code), [
        'invalid_numeric_value',
        'invalid_json',
      ]);
      e.setText(CardField.level, '5');
      expect(e.save(), isTrue);
      expect(e.card.diagnostics.map((d) => d.code), ['invalid_json']);
    });

    test('marks an edited card repaired and keeps its source and extras', () {
      final e = editor()..setText(CardField.description, 'A sailor.');
      expect(e.save(), isTrue);
      final json = e.card.toJson();
      expect(json['raw_content'], '');
      expect(json['character']['provenance'], {
        ...(_cardJson()['character']['provenance'] as Map),
        'repair_status': 'repaired',
      });
      expect(
        json['character']['extensions'],
        _cardJson()['character']['extensions'],
      );
    });

    test('undo discards the draft; reload returns to the original', () {
      final e = editor()..setText(CardField.name, 'Ilse');
      final revision = e.revision;
      e.undo();
      expect(e.text(CardField.name), 'Mara');
      expect(e.revision, greaterThan(revision));
      e
        ..setText(CardField.name, 'Ilse')
        ..save()
        ..setText(CardField.name, 'Ilse Vell');
      e.undo();
      expect(e.text(CardField.name), 'Ilse');
      e.reload();
      expect(e.text(CardField.name), 'Mara');
      expect(e.card.toJson(), _cardJson());
      expect(e.original.toJson(), _cardJson());
    });

    test('a blank editor needs only a name for a typed-in character', () {
      final e = CharacterCardEditor.blank(CharacterRole.user);
      expect(e.role, CharacterRole.user);
      expect(e.save(), isFalse);
      e.setText(CardField.name, 'Ari');
      expect(e.save(), isTrue);
      expect(e.card.character, {
        'name': 'Ari',
        'role': 'user',
        'description': '',
        'aliases': <String>[],
        'goals': <String>[],
        'personality': <String>[],
      });
    });
  });

  group('lorebook review (#356)', () {
    CharacterCard card() => CharacterCard.fromJson({
      'character': {
        'id': 'wren-id',
        'name': 'Wren',
        'role': 'npc',
        'description': 'A harbor pilot.',
        'aliases': <String>[],
        'goals': ['Keep the channel open'],
        'personality': <String>[],
        'extensions': {
          'character_book': {
            'entries': [
              {'name': 'Ashford Market', 'content': 'Stalls.'},
            ],
          },
        },
        'provenance': {
          'source_format': 'json',
          'source_name': 'wren.json',
          'imported_at': '2026-12-01T10:00:00Z',
          'repair_status': 'original',
        },
      },
      'diagnostics': const <Object>[],
    });
    const review = StoredLorebookReview(
      reviewedAt: '2026-12-12T10:00:00Z',
      showAll: false,
      places: [
        CardPlace(
          name: 'Ashford Market',
          aliases: ['market'],
          description: 'Stalls.',
        ),
      ],
    );

    test('applying a review makes the editor dirty', () {
      final editor = CharacterCardEditor(card: card(), slot: CharacterRole.npc);
      expect(editor.isDirty, isFalse);
      expect(editor.lorebookReview, isNull);

      editor.applyLorebookReview(review);

      expect(editor.isDirty, isTrue);
      expect(editor.hasEditsExcept(const {}), isTrue);
      expect(editor.lorebookReview, same(review));
    });

    for (final narrative in [false, true]) {
      test('saving writes the review and keeps the lorebook '
          '(${narrative ? 'narrative' : 'rules'})', () {
        final editor = CharacterCardEditor(
          card: card(),
          slot: CharacterRole.npc,
          narrative: narrative,
        );
        editor.applyLorebookReview(review);

        expect(editor.save(), isTrue);

        final extensions = editor.card.character['extensions'] as Map;
        expect(extensions['lorebook_review'], review.toJson());
        expect(extensions['character_book'], isNotNull);
        expect(editor.card.provenance!['repair_status'], 'original');
        expect(editor.isDirty, isFalse);
        expect(editor.lorebookReview!.toJson(), review.toJson());
      });
    }

    test('a changed field still marks the card repaired', () {
      final editor = CharacterCardEditor(card: card(), slot: CharacterRole.npc)
        ..applyLorebookReview(review)
        ..setText(CardField.description, 'A wry harbor pilot.');
      expect(editor.save(), isTrue);
      expect(editor.card.provenance!['repair_status'], 'repaired');
    });

    test('a card with no extensions is not marked repaired by a review', () {
      final editor = CharacterCardEditor(
        card: CharacterCard.fromJson({
          'character': {
            'name': 'Wren',
            'role': 'npc',
            'description': 'A harbor pilot.',
            'aliases': <String>[],
            'goals': <String>[],
            'personality': <String>[],
            'provenance': {'repair_status': 'original'},
          },
        }),
        slot: CharacterRole.npc,
      )..applyLorebookReview(review);
      expect(editor.save(), isTrue);
      expect(editor.card.provenance!['repair_status'], 'original');
    });

    test('undo drops an unsaved review', () {
      final editor = CharacterCardEditor(card: card(), slot: CharacterRole.npc)
        ..applyLorebookReview(review);

      editor.undo();

      expect(editor.lorebookReview, isNull);
      expect(editor.isDirty, isFalse);
      expect(editor.save(), isTrue);
      expect(
        (editor.card.character['extensions'] as Map).containsKey(
          'lorebook_review',
        ),
        isFalse,
      );
    });
  });

  group('character editor page', () {
    late List<Map<String, dynamic>> saved;

    Future<void> pumpPage(
      WidgetTester tester, {
      required CharacterRole slot,
      Map<String, dynamic>? card,
      Future<CharacterCard> Function()? preview,
      Size size = const Size(800, 3200),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = FakeCharacterStore(
        card: card ?? _cardJson(),
        preview: preview,
      );
      saved = api.saved;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CharacterSetupPage(
                        campaignStore: api,
                        role: slot,
                        pickFile: () async => PickedFile(
                          name: 'mara.json',
                          size: 2,
                          bytes: Uint8List.fromList(utf8.encode('{}')),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    Future<void> import(WidgetTester tester) async {
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
    }

    Finder field(String label) => find.widgetWithText(TextField, label);

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    for (final slot in CharacterRole.values) {
      final other = CharacterRole.values.firstWhere((r) => r != slot);

      testWidgets('an ambiguous card attaches as a ${slot.label} (#326)', (
        tester,
      ) async {
        await pumpPage(
          tester,
          slot: slot,
          card: _cardJson(diagnostics: [_ambiguousRole]),
        );
        await import(tester);

        expect(find.byType(SegmentedButton<CharacterRole>), findsNothing);
        expect(find.text('Role: ${slot.label}'), findsOneWidget);
        expect(
          find.textContaining('This card did not say who it is for'),
          findsOneWidget,
        );
        expect(
          find.text('Role is missing or ambiguous; confirm the selected role.'),
          findsNothing,
        );

        await tapText(tester, 'Attach character');
        expect(saved.single['role'], slot.wire);
        expect(find.byType(CharacterSetupPage), findsNothing);
      });

      testWidgets(
        'a card made as a ${other.label} attaches as a ${slot.label}',
        (tester) async {
          await pumpPage(
            tester,
            slot: slot,
            card: _cardJson(role: other.wire),
          );
          await import(tester);

          expect(find.text('Role: ${slot.label}'), findsOneWidget);
          expect(find.byKey(const Key('character-role-note')), findsOneWidget);
          expect(
            tester
                .widget<Text>(find.byKey(const Key('character-role-note')))
                .data,
            slot == CharacterRole.user
                ? 'This card was made as a main NPC; it will be used as '
                      'a player character.'
                : 'This card was made as a player character; it will be '
                      'used as a main NPC.',
          );

          await tapText(tester, 'Attach character');
          expect(saved.single['role'], slot.wire);
        },
      );
    }

    testWidgets('a card made for its slot shows no note', (tester) async {
      await pumpPage(tester, slot: CharacterRole.npc);
      await import(tester);

      expect(find.text('Role: Main NPC'), findsOneWidget);
      expect(find.byKey(const Key('character-role-note')), findsNothing);
    });

    testWidgets('the cast page\'s NPCs are labelled NPC', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: FakeCharacterStore(card: _cardJson(role: 'user')),
            role: CharacterRole.npc,
            roleLabel: 'NPC',
            pickFile: () async => PickedFile(
              name: 'mara.json',
              size: 2,
              bytes: Uint8List.fromList(utf8.encode('{}')),
            ),
          ),
        ),
      );
      await import(tester);

      expect(find.text('Role: NPC'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('character-role-note'))).data,
        'This card was made as a player character; it will be used as an '
        'NPC.',
      );
    });

    testWidgets('invalid mechanics are shown by field until corrected', (
      tester,
    ) async {
      await pumpPage(tester, slot: CharacterRole.npc);
      await import(tester);

      await tester.enterText(field('Level'), '25');
      await tester.enterText(field('Current hit points'), '40');
      await tester.enterText(field('Strength'), '14');
      await tester.pump();
      expect(find.text('Enter a number from 1 to 20.'), findsOneWidget);
      expect(
        find.text('Current hit points cannot exceed the maximum.'),
        findsOneWidget,
      );
      // Untouched ability scores show their error once saving is tried.
      expect(find.text('Enter all six ability scores.'), findsNothing);
      await tapText(tester, 'Attach character');
      expect(find.text('Enter all six ability scores.'), findsNWidgets(5));
      expect(
        find.text('Correct the highlighted fields before attaching.'),
        findsOneWidget,
      );
      expect(saved, isEmpty);

      await tester.enterText(field('Level'), '5');
      await tester.enterText(field('Current hit points'), '8');
      await tester.enterText(field('Strength'), '');
      await tester.pump();
      expect(find.text('Enter a number from 1 to 20.'), findsNothing);
      expect(find.text('Enter all six ability scores.'), findsNothing);
      await tapText(tester, 'Attach character');
      expect(saved.single['mechanical'], {
        'level': 5,
        'hit_points_current': 8,
        'hit_points_maximum': 12,
        'skills': {'survival': 4},
      });
    });

    testWidgets('shows the source and the preserved data', (tester) async {
      await pumpPage(tester, slot: CharacterRole.npc);
      await import(tester);

      for (final text in [
        'Format: json',
        'File: mara.json',
        'Imported: 2026-12-01T10:00:00Z',
        'Repair status: needs_review',
        'Spec: chara_card_v2',
        'Spec version: 2.0',
        'No problems found.',
        'depth_prompt',
        'mechanical.skills',
        '{"survival":4}',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      // The greeting is edited in its own section (#1311), not listed here.
      expect(find.text('unmapped_fields.first_mes'), findsNothing);
      expect(find.text('Greetings (1)'), findsOneWidget);

      await tester.enterText(field('Name'), 'Mara Vell');
      await tester.pump();
      await tapText(tester, 'Save changes');
      expect(find.text('Repair status: repaired'), findsOneWidget);
      await tapText(tester, 'Attach character');
      expect(
        saved.single['extensions'],
        _cardJson()['character']['extensions'],
      );
      expect(saved.single['provenance']['source_name'], 'mara.json');
    });

    testWidgets('save, undo and restore keep the original card', (
      tester,
    ) async {
      await pumpPage(tester, slot: CharacterRole.npc);
      await import(tester);

      await tester.enterText(field('Name'), 'Ilse');
      await tester.pump();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tapText(tester, 'Undo changes');
      expect(find.widgetWithText(TextField, 'Mara'), findsOneWidget);
      expect(find.text('Unsaved changes'), findsNothing);

      await tester.enterText(field('Name'), 'Ilse');
      await tester.enterText(
        field('Goals'),
        'Chart the reef\nFind her brother',
      );
      await tester.pump();
      await tapText(tester, 'Save changes');
      expect(find.text('Changes saved'), findsOneWidget);

      await tapText(tester, 'Restore original');
      expect(find.widgetWithText(TextField, 'Mara'), findsOneWidget);
      expect(find.text('Changes saved'), findsNothing);

      await tester.enterText(field('Name'), 'Ilse');
      await tester.pump();
      await tapText(tester, 'Save changes');
      await tapText(tester, 'Attach character');
      expect(saved.single['name'], 'Ilse');
      expect(saved.single['goals'], ['Chart the reef']);
    });

    testWidgets('cancel asks before discarding unsaved edits', (tester) async {
      await pumpPage(tester, slot: CharacterRole.npc);
      await import(tester);
      await tester.enterText(field('Name'), 'Ilse');
      await tester.pump();

      await tapText(tester, 'Cancel');
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tapText(tester, 'Keep editing');
      expect(find.widgetWithText(TextField, 'Ilse'), findsOneWidget);

      await tapText(tester, 'Cancel');
      await tapText(tester, 'Discard');
      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(saved, isEmpty);
    });

    testWidgets('cancel leaves at once without unsaved edits', (tester) async {
      await pumpPage(tester, slot: CharacterRole.user);
      await tapText(tester, 'Cancel');
      expect(find.byType(CharacterSetupPage), findsNothing);
    });

    testWidgets('randomize keeps the description and generates the name', (
      tester,
    ) async {
      final description = List.filled(
        6,
        'A lighthouse keeper who counts every ship.',
      ).join(' ');
      await pumpPage(tester, slot: CharacterRole.user);
      await tester.enterText(field('Description'), description);
      await tester.pump();

      await tapText(tester, 'Randomize');
      expect(find.text('Replace this character?'), findsNothing);
      final name = tester.widget<TextField>(field('Name')).controller!.text;
      expect(name, matches(RegExp(r'^\w+ the \w+$')));
      expect(find.widgetWithText(TextField, description), findsOneWidget);

      await tapText(tester, 'Attach character');
      expect(saved.single['name'], name);
      expect(saved.single['description'], description);
    });

    testWidgets('randomize asks before replacing edited fields', (
      tester,
    ) async {
      await pumpPage(tester, slot: CharacterRole.npc);
      await tester.enterText(field('Name'), 'Ilse');
      await tester.enterText(field('Description'), 'Keeps the old mill.');
      await tester.pump();

      await tapText(tester, 'Randomize');
      expect(find.text('Replace this character?'), findsOneWidget);
      await tapText(tester, 'Keep editing');
      expect(find.widgetWithText(TextField, 'Ilse'), findsOneWidget);

      await tapText(tester, 'Randomize');
      await tapText(tester, 'Replace');
      expect(find.widgetWithText(TextField, 'Ilse'), findsNothing);
      expect(
        find.widgetWithText(TextField, 'Keeps the old mill.'),
        findsOneWidget,
      );

      // A randomized card has no edits of the player's to lose.
      await tapText(tester, 'Randomize');
      expect(find.text('Replace this character?'), findsNothing);
    });

    testWidgets('shows loading and error states', (tester) async {
      final reply = Completer<CharacterCard>();
      await pumpPage(
        tester,
        slot: CharacterRole.npc,
        preview: () => reply.future,
      );
      await tester.tap(find.text('Import character card'));
      await tester.pump();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Working…'), findsOneWidget);

      reply.completeError(const CampaignApiException('bad'));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.text('Could not import this file: bad'), findsOneWidget);
    });

    testWidgets('a wide window puts the details beside the form', (
      tester,
    ) async {
      await pumpPage(
        tester,
        slot: CharacterRole.npc,
        size: const Size(1280, 2400),
      );
      await import(tester);

      final name = tester.getTopLeft(field('Name'));
      final source = tester.getTopLeft(find.text('Source'));
      expect(source.dx, greaterThan(name.dx + 300));
    });

    testWidgets('a narrow window stacks the details below the form', (
      tester,
    ) async {
      await pumpPage(
        tester,
        slot: CharacterRole.npc,
        size: const Size(400, 4800),
      );
      await import(tester);

      final name = tester.getTopLeft(field('Name'));
      final source = tester.getTopLeft(find.text('Source'));
      expect(source.dy, greaterThan(name.dy));
      expect(tester.takeException(), isNull);
    });
  });
  group('book', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');
    const footer = Key('open-book-footer');

    Finder on(Key key, Finder finder) =>
        find.descendant(of: find.byKey(key), matching: finder);

    Finder field(String label) => find.widgetWithText(TextField, label);

    Future<void> pumpBook(
      WidgetTester tester, {
      required Size size,
      Future<CharacterCard> Function()? preview,
      CardRepairer? repairer,
      ThemeData? theme,
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final api = FakeCharacterStore(card: _cardJson(), preview: preview);
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => CharacterSetupPage(
                        campaignStore: api,
                        role: CharacterRole.npc,
                        repairer: repairer,
                        pickFile: () async => PickedFile(
                          name: 'mara.json',
                          size: 2,
                          bytes: Uint8List.fromList(utf8.encode('{}')),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
    }

    testWidgets('a wide window shows the form left, the details right', (
      tester,
    ) async {
      await pumpBook(tester, size: const Size(1280, 900));

      expect(on(page0, find.text('Import character card')), findsOneWidget);
      expect(on(page0, field('Name')), findsOneWidget);
      expect(on(page1, find.text('Diagnostics')), findsOneWidget);
      expect(on(page1, find.text('Source')), findsOneWidget);
      expect(on(page1, find.text('Preserved data')), findsOneWidget);
      expect(on(footer, find.text('Attach character')), findsOneWidget);
      expect(on(footer, find.text('Cancel')), findsOneWidget);
      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Main NPC'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(OpenBook),
          matching: find.text('Main NPC'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the progress bar and the error show in the footer', (
      tester,
    ) async {
      final reply = Completer<CharacterCard>();
      await pumpBook(
        tester,
        size: const Size(1280, 900),
        preview: () => reply.future,
      );
      await tester.tap(find.text('Import character card'));
      await tester.pump();
      expect(on(footer, find.byType(LinearProgressIndicator)), findsOneWidget);
      expect(on(footer, find.text('Working…')), findsOneWidget);

      reply.completeError(const CampaignApiException('bad'));
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(
        on(footer, find.text('Could not import this file: bad')),
        findsOneWidget,
      );
    });

    testWidgets('the ribbon and Esc ask before discarding unsaved edits', (
      tester,
    ) async {
      await pumpBook(tester, size: const Size(1280, 900));
      await tester.enterText(field('Name'), 'Ilse');
      await tester.pump();

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSetupPage), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Ilse'), findsOneWidget);

      // With the field focused, the first Esc only leaves the field.
      await tester.showKeyboard(field('Name'));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Discard unsaved changes?'), findsOneWidget);
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('without edits the ribbon goes straight back', (tester) async {
      await pumpBook(tester, size: const Size(1280, 900));
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSetupPage), findsNothing);
      expect(find.text('Open'), findsOneWidget);
    });

    testWidgets('a phone at large text shows one page', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpBook(
        tester,
        size: const Size(412, 915),
        theme: storybookTheme(),
        repairer: _BookRepairer(),
      );
      await tester.tap(find.text('Import character card'));
      await tester.pumpAndSettle();
      final scrollable = on(page0, find.byType(Scrollable)).first;
      final suggest = find.byKey(const Key('suggest-fixes'));
      await tester.scrollUntilVisible(
        suggest,
        -100,
        maxScrolls: 200,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      await tester.tap(suggest);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(page1), findsNothing);
      expect(find.text('Suggested fixes'), findsOneWidget);

      // The footer stays in view without scrolling the page.
      final attach = on(footer, find.text('Attach character'));
      expect(attach, findsOneWidget);
      final screen = Offset.zero & tester.view.physicalSize;
      expect(screen.contains(tester.getCenter(attach)), isTrue);
      expect(screen.contains(tester.getBottomRight(attach)), isTrue);

      final preserved = find.text('Preserved data');
      await tester.scrollUntilVisible(
        preserved,
        200,
        maxScrolls: 400,
        scrollable: scrollable,
      );
      await tester.pumpAndSettle();
      expect(preserved, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

/// Suggests a fix for two fields, so the phone test shows the list.
class _BookRepairer implements CardRepairer {
  @override
  Future<List<CardRepairSuggestion>> suggest({
    required Map<CardField, String> fields,
    required List<CardDiagnostic> diagnostics,
    required Map<CardField, String> warnings,
    required CharacterRole slot,
    bool narrative = false,
  }) async => const [
    CardRepairSuggestion(
      CardField.description,
      'A cartographer who charts the reef for the harbour guild.',
      reason: 'The description is short.',
    ),
    CardRepairSuggestion(
      CardField.level,
      '4',
      reason: 'Her skills fit a higher level.',
    ),
  ];
}
