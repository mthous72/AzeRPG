// The one hook that records inputs (#967): screens and dialogs from the
// navigator observer, taps from the pointer listener. Controls are named by
// type, key and icon, never by their text, and what is typed never appears.
import 'package:azerpg_client/services/usage/usage_log.dart';
import 'package:azerpg_client/services/usage/usage_recorder.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_database.dart';
import 'support/memory_usage_log_file.dart';

const _secret = 'sk-secret-typed-text';

class DemoPage extends StatelessWidget {
  const DemoPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ListView(
      children: [
        FilledButton(
          key: const Key('open-other'),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute<void>(builder: (_) => const OtherPage())),
          child: const Text('Maria the Brave'),
        ),
        IconButton(
          key: const Key('check'),
          onPressed: () {},
          icon: const Icon(Icons.check),
        ),
        const TextField(key: Key('name')),
        SwitchListTile(
          key: const Key('flag'),
          value: false,
          onChanged: (_) {},
          title: const Text('A switch'),
        ),
        InkWell(
          key: const Key('area'),
          onTap: () {},
          child: const SizedBox(width: 60, height: 40),
        ),
        TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => const AlertDialog(content: Text('hello')),
          ),
          child: const Text('Open dialog'),
        ),
        TextButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              key: const ValueKey('named-dialog'),
              title: const Text('Delete "Secret Campaign"?'),
              actions: [
                TextButton(
                  key: const Key('named-ok'),
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
          child: const Text('Open named dialog'),
        ),
        const SizedBox(height: 40, child: Text('plain text, not tappable')),
      ],
    ),
  );
}

class OtherPage extends StatelessWidget {
  const OtherPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Other'),
          Container(
            key: const Key('panel'),
            child: ElevatedButton(
              key: const Key('go-back'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back'),
            ),
          ),
        ],
      ),
    ),
  );
}

void main() {
  late MemoryUsageLogFile file;
  late UsageLogStore log;
  late UsageRecorder recorder;

  Future<void> pumpApp(WidgetTester tester) async {
    file = MemoryUsageLogFile();
    log = UsageLogStore(MemoryDatabase(), file: file, session: 3);
    recorder = UsageRecorder(log)..start();
    addTearDown(recorder.stop);
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [recorder.observer],
        home: const DemoPage(),
      ),
    );
    await tester.pump();
  }

  Future<List<UsageEvent>> events() => log.events();

  testWidgets('the first screen is recorded as opened, by type name', (
    tester,
  ) async {
    await pumpApp(tester);
    final all = await tester.runAsync(events) ?? [];
    expect(all.map((e) => (e.kind, e.screen)), [(UsageEvent.open, 'DemoPage')]);
  });

  testWidgets('a button tap records its type and key, not its text', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('open-other')));
    await tester.pumpAndSettle();
    final all = await tester.runAsync(events) ?? [];
    final tap = all.firstWhere((e) => e.kind == UsageEvent.tap);
    expect(tap.control, 'Button');
    expect(tap.key, 'open-other');
    expect(tap.screen, 'DemoPage');
    expect(all.map((e) => e.toLine()).join(), isNot(contains('Maria')));
  });

  testWidgets('opening and leaving a screen are both recorded', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('open-other')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('go-back')));
    await tester.pumpAndSettle();
    final all = await tester.runAsync(events) ?? [];
    expect(all.map((e) => '${e.kind} ${e.screen} ${e.key ?? ''}'.trim()), [
      'open DemoPage',
      'tap DemoPage open-other',
      'open OtherPage',
      'tap OtherPage go-back',
      'back OtherPage',
    ]);
    final back = all.firstWhere((e) => e.key == 'go-back');
    expect(back.within, 'panel');
  });

  testWidgets('an icon button records its icon; a switch tile its key', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('check')));
    await tester.tap(find.byKey(const Key('flag')));
    await tester.pump();
    final taps = (await tester.runAsync(events) ?? [])
        .where((e) => e.kind == UsageEvent.tap)
        .toList();
    expect(taps[0].control, 'IconButton');
    expect(taps[0].icon, Icons.check.codePoint);
    expect(taps[1].key, 'flag');
  });

  testWidgets('typing is never recorded, only that the field was used', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('name')));
    await tester.enterText(find.byKey(const Key('name')), _secret);
    await tester.pump();
    final all = await tester.runAsync(events) ?? [];
    final text = all.map((e) => e.toLine()).join('\n');
    expect(text, isNot(contains(_secret)));
    expect(all.where((e) => e.kind == UsageEvent.tap).map((e) => e.control), [
      'TextField',
    ]);
  });

  testWidgets('a plain tap area is a Tap; text that cannot be tapped is not', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const Key('area')));
    await tester.tap(
      find.text('plain text, not tappable'),
      warnIfMissed: false,
    );
    await tester.pump();
    final taps = (await tester.runAsync(events) ?? [])
        .where((e) => e.kind == UsageEvent.tap)
        .toList();
    expect(taps.map((e) => e.control), ['Tap']);
  });

  testWidgets('a drag is not a tap', (tester) async {
    await pumpApp(tester);
    await tester.drag(find.byKey(const Key('check')), const Offset(0, -80));
    await tester.pump();
    final all = await tester.runAsync(events) ?? [];
    expect(all.where((e) => e.kind == UsageEvent.tap), isEmpty);
  });

  testWidgets('a dialog is a screen of its own', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Open dialog'));
    await tester.pumpAndSettle();
    final all = await tester.runAsync(events) ?? [];
    expect(all.where((e) => e.kind == UsageEvent.open).map((e) => e.screen), [
      'DemoPage',
      'AlertDialog',
    ]);
  });

  testWidgets('a dialog with a key is named by it, never by its title', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Open named dialog'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('named-ok')));
    await tester.pumpAndSettle();
    final all = await tester.runAsync(events) ?? [];
    expect(all.where((e) => e.kind == UsageEvent.open).map((e) => e.screen), [
      'DemoPage',
      'AlertDialog #named-dialog',
    ]);
    expect(
      all.where((e) => e.kind == UsageEvent.tap).map((e) => e.screen),
      contains('AlertDialog #named-dialog'),
    );
    expect(all.map((e) => e.screen).join(), isNot(contains('Secret')));
  });

  testWidgets('nothing is recorded while the log is off', (tester) async {
    await pumpApp(tester);
    await tester.runAsync(() => log.setEnabled(false));
    await tester.tap(find.byKey(const Key('open-other')));
    await tester.pumpAndSettle();
    final all = await tester.runAsync(events) ?? [];
    expect(all, isEmpty);
  });

  testWidgets('stop() ends the recording of taps', (tester) async {
    await pumpApp(tester);
    recorder.stop();
    await tester.tap(find.byKey(const Key('check')));
    await tester.pump();
    final all = await tester.runAsync(events) ?? [];
    expect(all.where((e) => e.kind == UsageEvent.tap), isEmpty);
  });
}
