import 'package:azerpg_client/main.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/advanced_features.dart';
import 'support/fakes.dart';

void main() {
  testWidgets('standalone shell launches without a backend', (tester) async {
    await tester.pumpWidget(
      AzeRpgApp(
        keyStore: InMemorySecureKeyStore(),
        localDatabase: withAdvancedFeatures(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AzeRPG'), findsOneWidget);
    expect(find.text('Campaign settings'), findsOneWidget);
    expect(find.text('New campaign'), findsOneWidget);
    expect(find.text('Resume campaign'), findsOneWidget);
  });

  testWidgets('home page offers only working destinations', (tester) async {
    await tester.pumpWidget(
      AzeRpgApp(
        keyStore: InMemorySecureKeyStore(),
        localDatabase: withAdvancedFeatures(),
      ),
    );
    await tester.pump();

    for (final removed in ['Play', 'Characters', 'Journal', 'Review outline']) {
      expect(find.text(removed), findsNothing);
    }
    // Providers lives under Tools, not on the home (#704).
    expect(find.text('Providers'), findsNothing);
    expect(find.text('OpenRouter settings'), findsNothing);
  });
}
