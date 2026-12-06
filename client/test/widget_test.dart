import 'package:azerpg_client/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('renders the campaign shell', (tester) async {
    await tester.pumpWidget(const AzeRpgApp());

    expect(find.text('AzeRPG'), findsOneWidget);
    expect(find.text('Campaign settings'), findsOneWidget);
  });
}
