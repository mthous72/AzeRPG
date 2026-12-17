// Checks, hit points, conditions, relationship lines and turn outcomes as
// notes in the margin of the story (#750).
import 'dart:async';

import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/margin_note.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

const _check = 'Athletics check: 12, a failure.';
const _outcome = 'Ari takes 4 damage.';
const _status = ['Ari: 7/12 hit points · poisoned', 'Edrin is warming to you'];

/// A turn that stays open after its outcome, so the outcome stays shown.
class _OutcomeProvider extends FakeTurnProvider {
  // ignore: close_sinks - the fake's stream, held open on purpose
  final events = StreamController<TurnEvent>();

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) => events.stream;
}

Future<void> _pump(
  WidgetTester tester,
  FakeTurnProvider provider, {
  bool advanced = true,
  Size size = const Size(412, 915),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: ConversationPage(
        campaignId: 'campaign',
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: provider.client,
        advancedFeatures: advanced,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

FakeTurnProvider _checked() => FakeTurnProvider(
  turns: [
    const TurnRecord(
      id: 't1',
      playerInput: 'climb the wall',
      narration: 'You slip.',
      checks: [_check],
    ),
  ],
)..status = _status;

Finder _note(String text) =>
    find.ancestor(of: find.text(text), matching: find.byType(MarginNote));

void main() {
  group('margin notes (#750)', () {
    testWidgets('a check, hit points, a condition and the relationship line '
        'each show as a note that reads in full', (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, _checked());

      expect(_note(_check), findsOneWidget);
      expect(_note(_status[0]), findsOneWidget);
      expect(_note(_status[1]), findsOneWidget);
      expect(find.bySemanticsLabel('Check: $_check'), findsOneWidget);
      expect(find.bySemanticsLabel('Status: ${_status[0]}'), findsOneWidget);
      expect(find.bySemanticsLabel('Status: ${_status[1]}'), findsOneWidget);
      // The check sits under the action it was rolled for, before the story.
      expect(
        tester.getTopLeft(find.text('climb the wall')).dy,
        lessThan(tester.getTopLeft(find.text(_check)).dy),
      );
      expect(
        tester.getTopLeft(find.text(_check)).dy,
        lessThan(tester.getTopLeft(find.text('You slip.')).dy),
      );
      semantics.dispose();
    });

    testWidgets('a turn\'s outcome shows as a note while it plays', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final provider = _OutcomeProvider();
      await _pump(tester, provider);
      await tester.enterText(find.byType(TextField), 'attack');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      provider.events.add(const TurnEvent.narration('You strike.'));
      provider.events.add(const TurnStateOutcome(_outcome));
      await tester.pump();
      await tester.pump();

      expect(_note(_outcome), findsOneWidget);
      expect(find.bySemanticsLabel('Change: $_outcome'), findsOneWidget);
      semantics.dispose();
      unawaited(provider.events.close());
      await tester.pumpAndSettle();
    });

    testWidgets('a campaign with nothing to note shows no notes', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeTurnProvider(
          turns: [
            const TurnRecord(
              id: 't1',
              playerInput: 'look',
              narration: 'A quiet room.',
            ),
          ],
        ),
      );

      expect(find.byType(MarginNote), findsNothing);
    });

    testWidgets('with Advanced features off, status lines stay hidden', (
      tester,
    ) async {
      await _pump(tester, _checked(), advanced: false);

      for (final line in _status) {
        expect(find.text(line), findsNothing);
      }
      // A check shows as it did, now as a note.
      expect(_note(_check), findsOneWidget);
    });

    for (final scale in [1.0, 2.0]) {
      testWidgets('fit 412x915 at text scale $scale without overflow', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pump(tester, _checked());

        expect(tester.takeException(), isNull);
        for (final text in [_check, ..._status]) {
          final rect = tester.getRect(find.text(text));
          expect(rect.left, greaterThanOrEqualTo(0), reason: text);
          expect(rect.right, lessThanOrEqualTo(412), reason: text);
        }
      });
    }
  });
}
