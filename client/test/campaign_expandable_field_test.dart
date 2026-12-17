import 'dart:async';

import 'package:azerpg_client/screens/widgets/campaign_expandable_field.dart';
import 'package:azerpg_client/services/campaigns/campaign_fill_generator.dart';
import 'package:azerpg_client/services/inference_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('player text includes non-whitespace only', () {
    expect(campaignFieldHasPlayerText(' \n '), isFalse);
    expect(campaignFieldHasPlayerText('  hi '), isTrue);
  });

  testWidgets('expand and clear can be undone without extra calls', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Original');
    addTearDown(controller.dispose);
    final reply = Completer<String>();
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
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
          ),
        ),
      ),
    );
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
    await tester.tap(find.byKey(const Key('campaign-clear-premise')));
    await tester.pump();
    expect(find.byKey(const Key('campaign-undo-premise')), findsOneWidget);
    await tester.tap(find.byKey(const Key('campaign-undo-premise')));
    await tester.pump();
    expect(controller.text, 'Original');
    expect(calls, 1);
  });

  testWidgets(
    'errors preserve text and a late reply cannot overwrite a clear',
    (tester) async {
      final controller = TextEditingController(text: 'Kept');
      addTearDown(controller.dispose);
      var reply = Completer<String>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CampaignExpandableField(
              controller: controller,
              label: 'Title',
              id: 'title',
              expand: (_) => reply.future,
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('campaign-expand-title')));
      reply.completeError(Exception('failed'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not expand Title. Your text is kept. Try again.'),
        findsOneWidget,
      );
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
    },
  );

  testWidgets('empty Clear cancels Expand and keeps controls usable', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final reply = Completer<String>();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampaignExpandableField(
            controller: controller,
            label: 'Premise',
            id: 'premise',
            expand: (_) => reply.future,
          ),
        ),
      ),
    );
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

  testWidgets('undo survives caret movement and clears after typing', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'before');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampaignExpandableField(
            controller: controller,
            label: 'Title',
            id: 'title',
            expand: (_) async => 'after',
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('campaign-expand-title')));
    await tester.pumpAndSettle();
    controller.selection = const TextSelection.collapsed(offset: 2);
    await tester.pump();
    expect(find.byKey(const Key('campaign-undo-title')), findsOneWidget);
    controller.text = 'typed';
    await tester.pump();
    expect(find.byKey(const Key('campaign-undo-title')), findsNothing);
  });

  testWidgets('buttons expose field-specific semantics and actions', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'text');
    addTearDown(controller.dispose);
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampaignExpandableField(
            controller: controller,
            label: 'World rules',
            id: 'world-rules',
            expand: null,
          ),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Clear World rules'), findsOneWidget);
    expect(find.bySemanticsLabel('Expand World rules'), findsOneWidget);
    expect(find.byKey(const Key('campaign-clear-world-rules')), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Clear World rules')),
      matchesSemantics(
        hasTapAction: true,
        isEnabled: true,
        isButton: true,
        hasEnabledState: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('busy and undo semantics expose state and actions', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'text');
    addTearDown(controller.dispose);
    final reply = Completer<String>();
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampaignExpandableField(
            controller: controller,
            label: 'Premise',
            id: 'premise',
            expand: (_) => reply.future,
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('campaign-expand-premise')));
    await tester.pump();
    expect(find.bySemanticsLabel('Expanding Premise'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Expanding Premise')),
      matchesSemantics(
        hasTapAction: false,
        isEnabled: false,
        isButton: true,
        hasEnabledState: true,
      ),
    );
    reply.complete('expanded');
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.bySemanticsLabel('Undo Premise')),
      matchesSemantics(
        hasTapAction: true,
        isEnabled: true,
        isButton: true,
        hasEnabledState: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('swapping controllers detaches the old controller', (
    tester,
  ) async {
    final first = TextEditingController(text: 'first');
    final second = TextEditingController(text: 'second');
    addTearDown(first.dispose);
    addTearDown(second.dispose);
    var current = first;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                CampaignExpandableField(
                  controller: current,
                  label: 'Premise',
                  id: 'premise',
                  expand: (_) async => 'expanded',
                ),
                TextButton(
                  onPressed: () => setState(() => current = second),
                  child: const Text('swap'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('swap'));
    await tester.pump();
    expect(find.byKey(const Key('campaign-field-premise')), findsOneWidget);
    expect(second.text, 'second');
    first.text = 'changed old';
    await tester.pump();
    expect(second.text, 'second');
  });

  testWidgets('disabling while busy cancels the pending expansion', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'original');
    final reply = Completer<String>();
    addTearDown(controller.dispose);
    var enabled = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Column(
              children: [
                CampaignExpandableField(
                  controller: controller,
                  label: 'Premise',
                  id: 'premise',
                  enabled: enabled,
                  expand: (_) => reply.future,
                ),
                TextButton(
                  onPressed: () => setState(() => enabled = false),
                  child: const Text('disable'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('campaign-expand-premise')));
    await tester.pump();
    await tester.tap(find.text('disable'));
    await tester.pump();
    reply.complete('must not apply');
    await tester.pumpAndSettle();
    expect(controller.text, 'original');
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('showExpand false hides Expand but keeps Clear and Undo', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'Original');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampaignExpandableField(
            controller: controller,
            label: 'Boundaries',
            id: 'b',
            expand: null,
            showExpand: false,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('campaign-expand-b')), findsNothing);
    await tester.tap(find.byKey(const Key('campaign-clear-b')));
    await tester.pump();
    expect(controller.text, isEmpty);
    await tester.tap(find.byKey(const Key('campaign-undo-b')));
    await tester.pump();
    expect(controller.text, 'Original');
  });

  testWidgets('hintText is shown', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CampaignExpandableField(
            controller: controller,
            label: 'Premise',
            id: 'premise',
            expand: null,
            hintText: 'A hint here',
          ),
        ),
      ),
    );
    expect(find.text('A hint here'), findsOneWidget);
  });

  group('failures keep the text and can be retried (#720)', () {
    for (final (name, error, shown) in <(String, Object, String)>[
      (
        'no provider',
        const CampaignFillException(
          CampaignFillFailureKind.noProvider,
          'Groq is not set up for this campaign. Add a key under Tools › Providers.',
        ),
        'Tools › Providers',
      ),
      (
        'a refusal',
        const CampaignFillException(
          CampaignFillFailureKind.refused,
          'Groq declined to write this. Try rewording your text, or choose another model.',
        ),
        'declined to write this',
      ),
      (
        'a transient error',
        const InferenceException(
          'Groq request timed out',
          code: 'provider_timeout',
        ),
        'Your text is kept. Tap again to retry.',
      ),
      ('a generic error', Exception('boom'), 'Your text is kept. Try again.'),
    ]) {
      testWidgets(name, (tester) async {
        final controller = TextEditingController(text: 'Typed');
        addTearDown(controller.dispose);
        var fail = true;
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: CampaignExpandableField(
                controller: controller,
                label: 'Premise',
                id: 'premise',
                expand: (_) async => fail ? throw error : 'Expanded',
              ),
            ),
          ),
        );
        await tester.tap(find.byKey(const Key('campaign-expand-premise')));
        await tester.pumpAndSettle();
        expect(controller.text, 'Typed');
        expect(find.textContaining(shown), findsOneWidget);
        final button = tester.widget<TextButton>(
          find.byKey(const Key('campaign-expand-premise')),
        );
        expect(button.onPressed, isNotNull);
        fail = false;
        await tester.tap(find.byKey(const Key('campaign-expand-premise')));
        await tester.pumpAndSettle();
        expect(controller.text, 'Expanded');
        expect(find.textContaining(shown), findsNothing);
      });
    }
  });
}
