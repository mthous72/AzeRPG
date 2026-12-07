import 'package:azerpg_client/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders the campaign shell', (tester) async {
    await tester.pumpWidget(const AzeRpgApp());

    expect(find.text('AzeRPG'), findsOneWidget);
    expect(find.text('Campaign settings'), findsOneWidget);
  });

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
