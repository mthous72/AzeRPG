// LLM-assisted card repair (#245): a language model proposes fixes for a
// character card, the app keeps the ones the editor can use, and the
// player uses, edits or dismisses each before saving.
import 'dart:convert';

import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/engine/engine.dart' show withAdultsOnlyRule;
import 'package:azerpg_client/screens/campaign_creation_page.dart';
import 'package:azerpg_client/services/characters/card_repair.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';
import 'support/settle.dart';

CharacterCard card({List<Map<String, dynamic>> diagnostics = const []}) =>
    CharacterCard.fromJson({
      'character': {
        'name': 'Mara',
        'role': 'npc',
        'description': '',
        'goals': <String>[],
        'mechanical': {'hit_points_current': 14, 'hit_points_maximum': 12},
        'provenance': {'source_format': 'json', 'repair_status': 'original'},
      },
      'diagnostics': diagnostics,
    });

const conflicting = {
  'code': 'conflicting_field',
  'severity': 'warning',
  'message': 'Current hit points exceed the maximum.',
  'field_path': 'character.mechanical.hit_points_current',
};

String reply(List<Object?> proposals) => jsonEncode({'proposals': proposals});

Map<String, Object?> fix(String field, Object? value, [Object? reason]) => {
  'field': field,
  'value': value,
  'reason': reason,
};

class FakeRepairer implements CardRepairer {
  FakeRepairer(this.result);

  List<CardRepairSuggestion> result;
  Object? error;
  final requests = <Map<CardField, String>>[];
  final narratives = <bool>[];

  @override
  Future<List<CardRepairSuggestion>> suggest({
    required Map<CardField, String> fields,
    required List<CardDiagnostic> diagnostics,
    required Map<CardField, String> warnings,
    required CharacterRole slot,
    bool narrative = false,
  }) async {
    requests.add(fields);
    narratives.add(narrative);
    if (error case final error?) throw error;
    return result;
  }
}

void main() {
  group('reading a reply', () {
    final current = CharacterCardEditor(
      card: card(),
      slot: CharacterRole.npc,
    ).fields;

    test('keeps each fix the editor can use, as the form holds it', () {
      final suggestions = parseCardRepair(
        reply([
          fix('hit_points_current', 12, 'It cannot exceed the maximum.'),
          fix('description', '  A cartographer of the reef. '),
          fix('goals', ['Chart the reef', '  ', 'Find her brother']),
          fix('aliases', ['The Mapmaker', 'Mara of Vell']),
          fix('strength', '11'),
          fix('level', 3.0),
        ]),
        current,
      );

      expect(suggestions, [
        const CardRepairSuggestion(
          CardField.hitPointsCurrent,
          '12',
          reason: 'It cannot exceed the maximum.',
        ),
        const CardRepairSuggestion(
          CardField.description,
          'A cartographer of the reef.',
          reason: defaultRepairReason,
        ),
        const CardRepairSuggestion(
          CardField.goals,
          'Chart the reef\nFind her brother',
          reason: defaultRepairReason,
        ),
        const CardRepairSuggestion(
          CardField.aliases,
          'The Mapmaker, Mara of Vell',
          reason: defaultRepairReason,
        ),
        const CardRepairSuggestion(
          CardField.strength,
          '11',
          reason: defaultRepairReason,
        ),
        const CardRepairSuggestion(
          CardField.level,
          '3',
          reason: defaultRepairReason,
        ),
      ]);
    });

    test('leaves out a fix the editor cannot use', () {
      final suggestions = parseCardRepair(
        reply([
          fix('wings', 'two'),
          fix('level', 21),
          fix('level', 2.5),
          fix('strength', 'strong'),
          fix('armor_class', -1),
          fix('name', 'x' * 201),
          fix('name', 'Unnamed character'),
          fix('hit_dice', 'd' * 51),
          fix('description', '   '),
          fix('goals', <String>[]),
          fix('goals', 7),
          // The field already holds it.
          fix('name', 'Mara'),
          fix('hit_points_maximum', 12),
          'not an object',
          fix('description', 'First.'),
          fix('description', 'Second.'),
        ]),
        current,
      );

      expect(suggestions, [
        const CardRepairSuggestion(
          CardField.description,
          'First.',
          reason: defaultRepairReason,
        ),
      ]);
    });

    test('keeps a few fixes, with short reasons', () {
      final suggestions = parseCardRepair(
        '```json\n${reply([for (final field in CardField.values) fix(field.key, field.kind == CardFieldKind.number ? field.min : 'x', 'r' * 400)])}\n```',
        {},
      );

      // Background and speech style are edited only in narrative play.
      expect(
        suggestions,
        hasLength(CardField.repairable(narrative: false).length),
      );
      expect(suggestions.length, lessThanOrEqualTo(maxRepairSuggestions));
      expect(suggestions.first.reason.length, maxRepairReasonLength + 1);
    });

    test('a reply that is not the JSON asked for cannot be read', () {
      expect(
        () => parseCardRepair('Fix the hit points.', current),
        throwsFormatException,
      );
      expect(
        () => parseCardRepair('{"fixes": []}', current),
        throwsFormatException,
      );
      expect(parseCardRepair('{"proposals": []}', current), isEmpty);
    });

    test('the instructions name every field the editor has', () {
      for (final field in CardField.repairable(narrative: false)) {
        expect(cardRepairInstructions, contains('- ${field.key}: '));
      }
      expect(cardRepairInstructions, contains('from 1 to 30'));
      expect(cardRepairInstructions, isNot(contains('- background: ')));
    });

    test('the message gives the fields and every problem', () {
      final message = jsonDecode(
        cardRepairMessage(
          fields: current,
          diagnostics: [const CardDiagnostic(conflicting)],
          warnings: {CardField.goals: 'Add a goal.'},
          slot: CharacterRole.npc,
        ),
      ) as Map<String, dynamic>;

      expect((message['fields'] as Map)['hit_points_current'], '14');
      expect(message['problems'], [
        {
          'field': 'character.mechanical.hit_points_current',
          'problem': 'Current hit points exceed the maximum.',
        },
        {'field': 'goals', 'problem': 'Add a goal.'},
      ]);
      expect(message['role'], 'a non-player character');
    });
  });

  group('asking OpenRouter', () {
    test('sends the card and reads the fixes', () async {
      late Map<String, dynamic> sent;
      final repairer = OpenRouterCardRepairer(
        OpenRouterClient(
          model: previousDefaultModel,
          keyStore: FakeKeyStore(key: 'sk-test'),
          httpClient: MockClient((request) async {
            sent = jsonDecode(request.body) as Map<String, dynamic>;
            return http.Response(
              jsonEncode({
                'choices': [
                  {
                    'message': {
                      'content': reply([fix('hit_points_current', 12)]),
                    },
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      final editor = CharacterCardEditor(card: card(), slot: CharacterRole.npc);

      final suggestions = await repairer.suggest(
        fields: editor.fields,
        diagnostics: editor.card.diagnostics,
        warnings: editor.warnings,
        slot: CharacterRole.npc,
      );

      expect(suggestions.single.field, CardField.hitPointsCurrent);
      final messages = sent['messages'] as List;
      expect(
        (messages.first as Map)['content'],
        withAdultsOnlyRule(cardRepairInstructions),
      );
      expect((messages.last as Map)['content'], contains('"name":"Mara"'));
    });
  });

  group('the editor', () {
    late CharacterCardEditor editor;
    const hp = CardRepairSuggestion(
      CardField.hitPointsCurrent,
      '12',
      reason: 'Max.',
    );
    const goals = CardRepairSuggestion(
      CardField.goals,
      'Chart the reef',
      reason: 'Goal.',
    );

    setUp(
      () => editor = CharacterCardEditor(
        card: card(diagnostics: [conflicting]),
        slot: CharacterRole.npc,
      ),
    );

    test('a fix used fills its field and is saved only with the card', () {
      editor.suggest([hp, goals]);
      final revision = editor.revision;

      editor.useSuggestion(hp);

      expect(editor.text(CardField.hitPointsCurrent), '12');
      expect(editor.suggestions, [goals]);
      expect(editor.revision, greaterThan(revision));
      expect(editor.isDirty, isTrue);
      expect(
        editor.card.character['mechanical'],
        containsPair('hit_points_current', 14),
      );

      editor.setText(CardField.hitPointsCurrent, '11');
      expect(editor.save(), isTrue);
      expect(
        editor.card.character['mechanical'],
        containsPair('hit_points_current', 11),
      );
      expect(editor.card.provenance!['repair_status'], 'repaired');
      expect(editor.card.diagnostics, isEmpty);
    });

    test('a fix dismissed leaves its field as it was', () {
      editor.suggest([hp, goals]);

      editor.dismissSuggestion(hp);

      expect(editor.suggestions, [goals]);
      expect(editor.text(CardField.hitPointsCurrent), '14');
      expect(editor.isDirty, isFalse);
    });

    test('every fix can be used at once', () {
      editor.suggest([hp, goals]);

      editor.useAllSuggestions();

      expect(editor.suggestions, isEmpty);
      expect(editor.text(CardField.hitPointsCurrent), '12');
      expect(editor.text(CardField.goals), 'Chart the reef');
    });

    test('a new card clears the fixes shown for the old one', () {
      editor.suggest([hp]);

      editor.replace(card());

      expect(editor.suggestions, isEmpty);
    });
  });

  group('the character page', () {
    late FakeCharacterStore store;

    Future<void> open(WidgetTester tester, CardRepairer? repairer) async {
      tester.view
        ..physicalSize = const Size(800, 3200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      store = FakeCharacterStore(
        card: card(diagnostics: [conflicting]).toJson(),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: store,
            role: CharacterRole.npc,
            repairer: repairer,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows each fix to use, edit or dismiss', (tester) async {
      final repairer = FakeRepairer(const [
        CardRepairSuggestion(
          CardField.name,
          'Mara',
          reason: 'The card names her.',
        ),
        CardRepairSuggestion(
          CardField.description,
          'A cartographer.',
          reason: 'The narrator needs one.',
        ),
      ]);
      await open(tester, repairer);

      await tester.tap(find.byKey(const Key('suggest-fixes')));
      await tester.pumpAndSettle();

      expect(repairer.requests, hasLength(1));
      expect(find.text('Suggested fixes'), findsOneWidget);
      expect(find.text('Name: Mara'), findsOneWidget);
      expect(find.text('The card names her. (Now empty.)'), findsOneWidget);

      await tester.tap(find.byKey(const Key('repair-use-name')));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextField, 'Mara'), findsOneWidget);

      await tester.tap(find.byKey(const Key('repair-dismiss-description')));
      await tester.pumpAndSettle();
      expect(find.text('Suggested fixes'), findsNothing);

      // The player can still edit the field before attaching.
      await tester.enterText(
        find.widgetWithText(TextField, 'Mara'),
        'Mara Vell',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Attach character'));
      await tester.pumpAndSettle();
      expect(store.saved.single['name'], 'Mara Vell');
    });

    testWidgets('says when there is nothing to fix', (tester) async {
      await open(tester, FakeRepairer(const []));

      await tester.tap(find.byKey(const Key('suggest-fixes')));
      await tester.pumpAndSettle();

      expect(find.text('No fixes to suggest.'), findsOneWidget);
      expect(find.text('Suggested fixes'), findsNothing);
    });

    testWidgets('says when the fixes could not be asked for', (tester) async {
      await open(
        tester,
        FakeRepairer(const [])
          ..error = const OpenRouterException('No OpenRouter key'),
      );

      await tester.tap(find.byKey(const Key('suggest-fixes')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Could not suggest fixes'), findsOneWidget);
    });

    testWidgets('a failure with another card provider does not name OpenRouter '
        '(#541)', (tester) async {
      // Groq writes the cards; its reply cannot be read as fixes, so the
      // page gives its own hint.
      await open(
        tester,
        OpenRouterCardRepairer(
          InferenceClient(
            provider: const InferenceProvider(
              id: 'groq',
              name: 'Groq',
              baseUrl: 'https://api.groq.com/openai/v1',
            ),
            readKey: () async => 'gsk-test',
            httpClient: MockClient(
              (_) async => http.Response(
                jsonEncode({
                  'choices': [
                    {
                      'message': {'content': 'Sorry, no.'},
                    },
                  ],
                }),
                200,
                headers: {'content-type': 'application/json'},
              ),
            ),
          ),
        ),
      );

      await tester.runAsync(() async {
        await tester.tap(find.byKey(const Key('suggest-fixes')));
      });
      await waitForFinder(
        tester,
        find.textContaining('Could not suggest fixes'),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Could not suggest fixes. Check your provider and its '
          'key, then try again.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('OpenRouter'), findsNothing);
    });

    testWidgets('has no Suggest fixes without a repairer', (tester) async {
      await open(tester, null);

      expect(find.byKey(const Key('suggest-fixes')), findsNothing);
    });
  });
}
