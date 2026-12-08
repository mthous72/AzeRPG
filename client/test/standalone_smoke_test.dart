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
}
