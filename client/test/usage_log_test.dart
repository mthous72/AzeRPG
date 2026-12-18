// The usage log's store and summary (#967): on by default, off at once, no
// content in a line, bounded, deleted on request, and the common paths found.
import 'dart:convert';
import 'dart:io';

import 'package:azerpg_client/services/portable/campaign_bundle.dart';
import 'package:azerpg_client/services/usage/usage_log.dart';
import 'package:azerpg_client/services/usage/usage_summary.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';
import 'support/memory_usage_log_file.dart';

void main() {
  late MemoryDatabase database;
  late MemoryUsageLogFile file;
  var now = DateTime.utc(2026, 12, 18, 12);

  UsageLogStore store({
    int maxBytes = UsageLogStore.defaultMaxBytes,
    int flushAfter = 25,
  }) => UsageLogStore(
    database,
    file: file,
    now: () => now,
    session: 7,
    maxBytes: maxBytes,
    flushAfter: flushAfter,
  );

  setUp(() {
    database = MemoryDatabase();
    file = MemoryUsageLogFile();
    now = DateTime.utc(2026, 12, 18, 12);
  });

  group('the choice', () {
    test('is on by default, with the notice showing', () async {
      final log = store();
      await log.load();
      expect(log.enabled, isTrue);
      expect(log.noticeShown, isTrue);
    });

    test('an unreadable or odd saved value leaves it on', () async {
      database.settings[UsageLogStore.enabledKey] = 'nope';
      final log = store();
      await log.load();
      expect(log.enabled, isTrue);
    });

    test('a saved off stays off after a restart, with no notice', () async {
      final first = store();
      await first.load();
      await first.setEnabled(false);
      final again = store();
      await again.load();
      expect(again.enabled, isFalse);
      expect(again.noticeShown, isFalse);
    });

    test('Keep on hides the notice for this launch only', () async {
      final log = store();
      await log.load();
      log.dismissNotice();
      expect(log.noticeShown, isFalse);
      expect(log.enabled, isTrue);
      final next = store();
      await next.load();
      expect(next.noticeShown, isTrue);
    });

    test(
      'turning it off stops recording at once and drops what waits',
      () async {
        final log = store();
        await log.load();
        log.record(log.event(UsageEvent.open, 'HomePage'));
        await log.setEnabled(false);
        log.record(log.event(UsageEvent.tap, 'HomePage', control: 'Button'));
        await log.flush();
        expect(file.lines, isEmpty);
        expect(await log.events(), isEmpty);
      },
    );

    test('turning it on again records again', () async {
      final log = store();
      await log.setEnabled(false);
      await log.setEnabled(true);
      log.record(log.event(UsageEvent.open, 'HomePage'));
      expect((await log.events()), hasLength(1));
    });

    test('is not in a backup or an export', () {
      expect(
        CampaignBundle.backupSettings,
        isNot(contains(UsageLogStore.enabledKey)),
      );
      expect(
        CampaignBundle.portableSettings,
        isNot(contains(UsageLogStore.enabledKey)),
      );
    });
  });

  group('what is kept', () {
    test(
      'a line holds a time, the session, the kind and the control',
      () async {
        final log = store();
        log.record(
          log.event(
            UsageEvent.tap,
            'ConversationPage',
            control: 'IconButton',
            key: 'send',
            icon: 0xe5ca,
            within: 'composer',
          ),
        );
        await log.flush();
        final json = jsonDecode(file.lines.single) as Map<String, dynamic>;
        expect(json.keys.toSet(), {'t', 's', 'e', 'p', 'w', 'k', 'i', 'n'});
        expect(json['t'], now.millisecondsSinceEpoch);
        expect(json['s'], 7);
        expect(json['e'], 'tap');
        expect(json['p'], 'ConversationPage');
      },
    );

    test('an event round trips; an unreadable line is skipped', () async {
      final log = store();
      log.record(log.event(UsageEvent.open, 'SettingsPage'));
      await log.flush();
      file.lines
        ..add('not json')
        ..add('{"t":1}')
        ..add('[1]');
      final events = await log.events();
      expect(events, hasLength(1));
      expect(events.single.screen, 'SettingsPage');
      expect(events.single.kind, UsageEvent.open);
    });

    test('writes in batches, not a line at a time', () async {
      final log = store(flushAfter: 3);
      for (var i = 0; i < 7; i++) {
        log.record(log.event(UsageEvent.tap, 'P', control: 'Button'));
      }
      await log.flush();
      expect(file.lines, hasLength(7));
      expect(file.appends, 3);
    });

    test('a failing disk never throws into the app', () async {
      final log = UsageLogStore(database, file: _BrokenFile(), session: 1);
      log.record(log.event(UsageEvent.open, 'P'));
      await log.flush();
      expect(log.enabled, isTrue);
    });
  });

  group('the limits', () {
    test('past the size the oldest half goes', () async {
      final log = store(maxBytes: 2000, flushAfter: 1);
      for (var i = 0; i < 60; i++) {
        now = now.add(const Duration(seconds: 1));
        log.record(log.event(UsageEvent.tap, 'P$i', control: 'Button'));
        await log.flush();
      }
      final events = await log.events();
      expect(await file.length(), lessThanOrEqualTo(2000));
      expect(events, isNotEmpty);
      expect(events.last.screen, 'P59', reason: 'the newest is kept');
      expect(events.first.screen, isNot('P0'), reason: 'the oldest is gone');
    });

    test('events older than the age limit are dropped when it trims', () async {
      final log = UsageLogStore(
        database,
        file: file,
        now: () => now,
        session: 1,
        maxBytes: 600,
        maxAge: const Duration(days: 90),
        flushAfter: 1,
      );
      log.record(log.event(UsageEvent.tap, 'Old', control: 'Button'));
      await log.flush();
      now = now.add(const Duration(days: 100));
      for (var i = 0; i < 10; i++) {
        log.record(log.event(UsageEvent.tap, 'New$i', control: 'Button'));
        await log.flush();
      }
      expect((await log.events()).map((e) => e.screen), isNot(contains('Old')));
    });
  });

  group('delete', () {
    test('removes what was recorded and what waits', () async {
      final log = store();
      log.record(log.event(UsageEvent.open, 'A'));
      await log.flush();
      log.record(log.event(UsageEvent.open, 'B'));
      await log.deleteLog();
      expect(file.deletes, 1);
      expect(await log.events(), isEmpty);
    });

    test('recording goes on afterwards while it is on', () async {
      final log = store();
      await log.deleteLog();
      log.record(log.event(UsageEvent.open, 'C'));
      expect(await log.events(), hasLength(1));
    });
  });

  group('on the device', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('usage_log_'));
    tearDown(() {
      try {
        dir.deleteSync(recursive: true);
      } catch (_) {}
    });

    test('lines append to a file in the given folder and delete', () async {
      final real = DeviceUsageLogFile(root: () async => dir.path);
      final log = UsageLogStore(database, file: real, session: 2);
      log.record(log.event(UsageEvent.open, 'HomePage'));
      log.record(log.event(UsageEvent.tap, 'HomePage', control: 'Button'));
      expect(await log.events(), hasLength(2));
      expect(
        File('${dir.path}/${DeviceUsageLogFile.fileName}').existsSync(),
        isTrue,
      );
      await log.deleteLog();
      expect(
        File('${dir.path}/${DeviceUsageLogFile.fileName}').existsSync(),
        isFalse,
      );
      log.dispose();
    });

    test('with no folder it keeps nothing', () async {
      final real = DeviceUsageLogFile(root: () async => null);
      await real.append(['x']);
      expect(await real.readLines(), isEmpty);
      expect(await real.length(), 0);
    });
  });

  group('the summary', () {
    UsageEvent tap(String screen, String key, {int session = 1}) => UsageEvent(
      time: 0,
      session: session,
      kind: UsageEvent.tap,
      screen: screen,
      control: 'Button',
      key: key,
    );
    UsageEvent open(String screen, {int session = 1}) => UsageEvent(
      time: 0,
      session: session,
      kind: UsageEvent.open,
      screen: screen,
    );

    test('counts screens and controls, most first', () {
      final summary = UsageSummary.of([
        open('HomePage'),
        tap('HomePage', 'continue'),
        open('ResumePage'),
        open('HomePage', session: 2),
        tap('HomePage', 'continue', session: 2),
        tap('HomePage', 'new', session: 2),
      ]);
      expect(summary.events, 6);
      expect(summary.sessions, 2);
      expect(summary.screens.first, ('HomePage', 2));
      expect(summary.controls.first, ('HomePage: Button #continue', 2));
    });

    test('finds a run of three steps that repeats, within a launch', () {
      final steps = [
        for (var s = 1; s <= 3; s++) ...[
          open('HomePage', session: s),
          tap('HomePage', 'continue', session: s),
          open('ResumePage', session: s),
        ],
      ];
      final summary = UsageSummary.of(steps);
      expect(summary.paths.first.$2, 3);
      expect(
        summary.paths.first.$1,
        'open HomePage  →  HomePage: Button #continue  →  open ResumePage',
      );
    });

    test('a path is not joined across two launches', () {
      final summary = UsageSummary.of([
        open('A', session: 1),
        open('B', session: 1),
        open('A', session: 2),
        open('B', session: 2),
      ]);
      expect(summary.paths, isEmpty);
    });

    test('is empty with no events, and prints as text and CSV', () {
      expect(UsageSummary.of(const []).isEmpty, isTrue);
      final events = [open('HomePage'), tap('HomePage', 'a,b')];
      final csv = usageEventsCsv(events);
      expect(csv.split('\n').first, startsWith('time,session,kind'));
      expect(csv, contains('"a,b"'));
      expect(UsageSummary.of(events).toText(), contains('Screens opened most'));
    });
  });
}

class _BrokenFile extends MemoryUsageLogFile {
  @override
  Future<void> append(List<String> more) => throw const FileSystemException();
}
