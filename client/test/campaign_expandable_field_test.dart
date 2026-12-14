import 'dart:async';

import 'package:azerpg_client/screens/widgets/campaign_expandable_field.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('player text includes non-whitespace only', () {
    expect(campaignFieldHasPlayerText(' \n '), isFalse);
    expect(campaignFieldHasPlayerText('  hi '), isTrue);
  });

  testWidgets('expand and clear can be undone without extra calls',
      (tester) async {
    final controller = TextEditingController(text: 'Original');
    addTearDown(controller.dispose);
    final reply = Completer<String>();
    var calls = 0;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CampaignExpandableField(
      controller: controller,
      label: 'Premise',
      id: 'premise',
      expand: (text) {
        calls++;
        expect(text, 'Original');
        return reply.future;
      },
    ))));
    await tester.tap(find.byKey(const Key('campaign-expand-premise')));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    reply.complete('Expanded');
    await tester.pumpAndSettle();
    expect(controller.text, 'Expanded');
    await tester.tap(find.byKey(const Key('campaign-undo-premise')));
    await tester.pump();
    expect(controller.text, 'Original');
    await tester.tap(find.byKey(const Key('campaign-clear-premise')));
    await tester.pump();
    expect(controller.text, '');
    await tester.tap(find.byKey(const Key('campaign-undo-premise')));
    await tester.pump();
    expect(controller.text, 'Original');
    expect(calls, 1);
  });

  testWidgets('errors preserve text and a late reply cannot overwrite a clear',
      (tester) async {
    final controller = TextEditingController(text: 'Kept');
    addTearDown(controller.dispose);
    var reply = Completer<String>();
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: CampaignExpandableField(
      controller: controller,
      label: 'Title',
      id: 'title',
      expand: (_) => reply.future,
    ))));
    await tester.tap(find.byKey(const Key('campaign-expand-title')));
    reply.completeError(Exception('failed'));
    await tester.pumpAndSettle();
    expect(
        find.text('Could not expand this field. Try again.'), findsOneWidget);
    expect(controller.text, 'Kept');
    reply = Completer<String>();
    await tester.tap(find.byKey(const Key('campaign-expand-title')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('campaign-clear-title')));
    reply.complete('Too late');
    await tester.pumpAndSettle();
    expect(controller.text, '');
    await tester.tap(find.byKey(const Key('campaign-undo-title')));
    await tester.pump();
    expect(controller.text, 'Kept');
  });

  testWidgets('empty Clear cancels Expand and keeps controls usable',
      (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final reply = Completer<String>();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CampaignExpandableField(
          controller: controller,
          label: 'Premise',
          id: 'premise',
          expand: (_) => reply.future,
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('campaign-expand-premise')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('campaign-clear-premise')));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const Key('campaign-expand-premise')), findsOneWidget);
    reply.complete('late');
    await tester.pumpAndSettle();
    expect(controller.text, '');
  });

  testWidgets('undo survives caret movement and clears after typing',
      (tester) async {
    final controller = TextEditingController(text: 'before');
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CampaignExpandableField(
          controller: controller,
          label: 'Title',
          id: 'title',
          expand: (_) async => 'after',
        ),
      ),
    ));
    await tester.tap(find.byKey(const Key('campaign-expand-title')));
    await tester.pumpAndSettle();
    controller.selection = const TextSelection.collapsed(offset: 2);
    await tester.pump();
    expect(find.byKey(const Key('campaign-undo-title')), findsOneWidget);
    controller.text = 'typed';
    await tester.pump();
    expect(find.byKey(const Key('campaign-undo-title')), findsNothing);
  });

  testWidgets('buttons expose field-specific semantics and actions',
      (tester) async {
    final controller = TextEditingController(text: 'text');
    addTearDown(controller.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: CampaignExpandableField(
          controller: controller,
          label: 'World rules',
          id: 'world-rules',
          expand: null,
        ),
      ),
    ));
    expect(find.bySemanticsLabel('Clear World rules'), findsOneWidget);
    expect(find.bySemanticsLabel('Expand World rules'), findsOneWidget);
    expect(find.byKey(const Key('campaign-clear-world-rules')), findsOneWidget);
    expect(
        tester.getSemantics(find.bySemanticsLabel('Clear World rules')),
        matchesSemantics(
            hasTapAction: true,
            isEnabled: true,
            isButton: true,
            hasEnabledState: true));
    semantics.dispose();
  });
}
