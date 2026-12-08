import 'package:azerpg_client/screens/outline_review_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

OutlineAct sampleAct() => OutlineAct(
      title: 'Act One',
      purpose: 'Find the missing cartographer.',
      scenes: [
        OutlineScene(
          title: 'The Docks',
          objective: 'Question the harbor master.',
          directorNotes: 'Reveal the false lead only after trust is earned.',
          beats: [
            OutlineBeat(
              title: 'A suspicious ledger',
              objective: 'Inspect the ledger.',
              playerSummary: 'A ledger points toward a hidden route.',
              directorNotes: 'The route is bait.',
            ),
          ],
        ),
      ],
    );

void main() {
  testWidgets(
    'shows outline and hides director details by default',
    (tester) async {
      var approved = false;
      await tester.pumpWidget(
        MaterialApp(
          home: OutlineReviewPage(
            acts: [sampleAct()],
            onApprove: () => approved = true,
          ),
        ),
      );

      expect(find.text('Act One'), findsOneWidget);
      expect(find.text('A suspicious ledger'), findsNothing);
      expect(find.text('The route is bait.'), findsNothing);

      await tester.tap(find.byType(ExpansionTile).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ExpansionTile).at(1));
      await tester.pumpAndSettle();
      expect(find.text('A suspicious ledger'), findsOneWidget);
      expect(find.text('The route is bait.'), findsNothing);

      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(find.text('The route is bait.'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Approve and start first scene'),
        200,
      );
      await tester.tap(find.text('Approve and start first scene'));
      expect(approved, isTrue);
    },
  );

  testWidgets('edits a beat before approval', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: OutlineReviewPage(
          acts: [sampleAct()],
          onApprove: () {},
        ),
      ),
    );
    await tester.tap(find.byType(ExpansionTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ExpansionTile).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Edit beat'));
    await tester.pumpAndSettle();
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'A changed ledger');
    await tester.tap(find.text('Save'));
    expect(find.text('A changed ledger'), findsOneWidget);
  });

  testWidgets('allows starting without reviewing the outline', (tester) async {
    var skipped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: OutlineReviewPage(
          acts: [sampleAct()],
          onApprove: () {},
          onSkipReview: () => skipped = true,
        ),
      ),
    );

    expect(find.text('Continue without review'), findsOneWidget);
    await tester.tap(find.text('Continue without review'));
    expect(skipped, isTrue);
  });
}
