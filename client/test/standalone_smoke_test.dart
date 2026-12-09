import 'package:azerpg_client/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('standalone shell launches without a backend', (tester) async {
    await tester.pumpWidget(const AzeRpgApp());
    await tester.pumpAndSettle();

    expect(find.text('AzeRPG'), findsOneWidget);
    expect(find.text('Campaign settings'), findsOneWidget);
    expect(find.text('New campaign'), findsOneWidget);
    expect(find.text('Resume campaign'), findsOneWidget);
  });

  // The placeholder routes are removed in #157; this test goes with them.
  testWidgets('navigates to offline shell placeholders', (tester) async {
    await tester.pumpWidget(const AzeRpgApp());

    await tester.tap(find.text('Characters'));
    await tester.pumpAndSettle();
    expect(
      find.text('Characters is ready for the next implementation sprint.'),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Journal'));
    await tester.pumpAndSettle();
    expect(
      find.text('Journal is ready for the next implementation sprint.'),
      findsOneWidget,
    );
  });
}
