import 'package:azerpg_client/screens/campaign_settings_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('edits and saves campaign prompt settings', (tester) async {
    CampaignPromptSettings? saved;

    await tester.pumpWidget(
      MaterialApp(
        home: CampaignSettingsPage(onSave: (settings) => saved = settings),
      ),
    );

    await tester.enterText(
      find.byType(TextField).at(2),
      'Favor meaningful NPC reactions.',
    );
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pump();

    final saveButton = find.text('Save settings');
    await tester.ensureVisible(saveButton);
    await tester.tap(saveButton);
    await tester.pump();

    expect(saved?.customInstructions, 'Favor meaningful NPC reactions.');
    expect(find.text('Campaign settings saved'), findsOneWidget);
  });
}
