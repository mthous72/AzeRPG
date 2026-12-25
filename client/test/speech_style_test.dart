// Writing a speech style from a card's example messages (#1033): opt-in,
// offered for the player to use, never over an existing one.
import 'dart:convert';

import 'package:azerpg_client/services/campaign_prompt_settings.dart'
    show previousDefaultModel;
import 'package:azerpg_client/engine/engine.dart' show withAdultsOnlyRule;
import 'package:azerpg_client/screens/character_setup_page.dart';
import 'package:azerpg_client/services/characters/card_repair.dart';
import 'package:azerpg_client/services/characters/character_card.dart';
import 'package:azerpg_client/services/characters/character_card_editor.dart';
import 'package:azerpg_client/services/characters/speech_style_writer.dart';
import 'package:azerpg_client/services/openrouter_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

Map<String, dynamic> character({String? speechStyle, String? age}) => {
  'name': 'Edrin',
  'role': 'npc',
  'description': '',
  'extensions': {
    'mes_example': '<START>\n{{user}}: Any ships?\n{{char}}: "Two."',
    'story': {'speech_style': ?speechStyle, 'age': ?age},
  },
};

class FakeWriter implements CardRepairer, SpeechStyleWriter {
  FakeWriter([this.style = 'Clipped and dry.']);

  final String style;
  final requests = <Map<String, dynamic>>[];

  @override
  Future<String> writeSpeechStyle(Map<String, dynamic> character) async {
    requests.add(character);
    return style;
  }

  @override
  Future<List<CardRepairSuggestion>> suggest({
    required Map<CardField, String> fields,
    required List<CardDiagnostic> diagnostics,
    required Map<CardField, String> warnings,
    required CharacterRole slot,
    bool narrative = false,
  }) async => const [];
}

void main() {
  test('sends the lines as data with the adults-only rule', () async {
    late Map<String, dynamic> sent;
    final writer = OpenRouterCardRepairer(
      OpenRouterClient(
        model: previousDefaultModel,
        keyStore: FakeKeyStore(key: 'sk-test'),
        httpClient: MockClient((request) async {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': '"Short, dry answers."'},
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    expect(await writer.writeSpeechStyle(character()), 'Short, dry answers.');

    final messages = sent['messages'] as List;
    expect(
      (messages.first as Map)['content'],
      withAdultsOnlyRule(speechStyleInstructions),
    );
    final message = jsonDecode((messages.last as Map)['content'] as String);
    expect(message['name'], 'Edrin');
    expect(message['example_lines'], contains('Edrin: "Two."'));
    expect(message['example_lines'], isNot(contains('{{')));
  });

  test('a long reply is cut at a sentence and an empty one refused', () {
    final long = '${'Dry. ' * 200}end';
    expect(parseSpeechStyle(long).length, lessThanOrEqualTo(500));
    expect(parseSpeechStyle(long), endsWith('.'));
    expect(() => parseSpeechStyle('  '), throwsFormatException);
  });

  test('sexual words are allowed only for a known adult', () {
    const text = 'Makes sexual jokes.';
    expect(speechTextAllowed(text, character(age: '30')), isTrue);
    expect(speechTextAllowed(text, character(age: '16')), isFalse);
    expect(speechTextAllowed(text, character()), isFalse);
    expect(speechTextAllowed('Dry.', character(age: '16')), isTrue);
  });

  group('the character page', () {
    Future<void> open(
      WidgetTester tester,
      CardRepairer repairer, {
      String? speechStyle,
      bool narrative = true,
    }) async {
      tester.view
        ..physicalSize = const Size(800, 3200)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: CharacterSetupPage(
            campaignStore: FakeCharacterStore(card: const {}),
            role: CharacterRole.npc,
            initial: character(speechStyle: speechStyle),
            repairer: repairer,
            narrative: narrative,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final offer = find.byKey(const Key('write-speech-style'));

    testWidgets('offers a style to use, and asks only when pressed', (
      tester,
    ) async {
      final writer = FakeWriter();
      await open(tester, writer);
      expect(writer.requests, isEmpty);

      await tester.tap(offer);
      await tester.pumpAndSettle();
      expect(writer.requests, hasLength(1));
      expect(find.text('Speech style: Clipped and dry.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('repair-use-speechStyle')));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(TextField, 'Clipped and dry.'),
        findsOneWidget,
      );
      expect(offer, findsNothing);
    });

    testWidgets('offers it in the rules form too', (tester) async {
      await open(tester, FakeWriter(), narrative: false);
      expect(offer, findsOneWidget);
    });

    testWidgets('never offers to replace a speech style', (tester) async {
      await open(tester, FakeWriter(), speechStyle: 'Formal.');
      expect(offer, findsNothing);
    });

    testWidgets('does not show a refused style', (tester) async {
      await open(tester, FakeWriter('Very sexual talk.'));
      await tester.tap(offer);
      await tester.pumpAndSettle();
      expect(find.text(speechStyleRefused), findsOneWidget);
      expect(find.text('Suggested fixes'), findsNothing);
    });
  });
}
