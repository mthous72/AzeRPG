// The play screen on phones (#424): the app bar keeps every action within
// the window, under More on a narrow one, and the rows above and below the
// story scroll inside a share of the body, so the story keeps its height at
// system text size 200%.
import 'dart:async';

import 'package:azerpg_client/screens/campaign_cast_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/journal_page.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/screens/outline_review_page.dart';
import 'package:azerpg_client/screens/places_page.dart';
import 'package:azerpg_client/screens/widgets/campaign_model_dialog.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_model_settings_service.dart';
import 'package:azerpg_client/services/campaigns/content_limits_service.dart';
import 'package:azerpg_client/services/campaigns/local_campaign_store.dart';
import 'package:azerpg_client/services/campaigns/play_style_service.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/local_repositories.dart';
import 'package:azerpg_client/services/npc_state/npc_state_service.dart';
import 'package:azerpg_client/services/outlines/outline_service.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/services/provider_mode.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/current_scene.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _campaignId = 'c';

/// Every action, in the wide app bar's order.
const _labels = [
  'Campaign outline',
  'NPC state',
  'Campaign NPCs',
  'Play style',
  'Content limits',
  'Model',
  'Recap',
  'Journal',
  'Places',
  'Map',
  'Reload campaign',
];

/// The actions shown as icons on a narrow window; the rest are under More.
const _phoneIcons = ['Recap', 'Journal', 'Map'];

const _phones = [Size(412, 915), Size(320, 568)];

const _long = 'The storm rolls in off the grey water and the harbor bells '
    'ring out across the docks while gulls wheel overhead.';

void main() {
  // This file uses MemoryDatabase only. Call useIsolatedAppStorage() here if
  // a test ever opens LocalDatabase.

  group('app bar', () {
    for (final size in const [Size(1280, 800), Size(800, 600)]) {
      testWidgets('shows every action on ${_name(size)}', (tester) async {
        await _pumpPlay(tester, size: size);

        for (final label in _labels) {
          expect(_within(tester.getRect(find.byTooltip(label)), size), isTrue,
              reason: label);
        }
        expect(find.byKey(const Key('play-more')), findsNothing);
      });
    }

    for (final size in _phones) {
      testWidgets('puts the rest under More on ${_name(size)}', (tester) async {
        await _pumpPlay(tester, size: size);

        for (final label in _phoneIcons) {
          expect(_within(tester.getRect(find.byTooltip(label)), size), isTrue,
              reason: label);
        }
        final more = find.byKey(const Key('play-more'));
        expect(_within(tester.getRect(more), size), isTrue);
        expect(find.byTooltip('More actions'), findsOneWidget);
        for (final label in _menuLabels) {
          expect(find.byTooltip(label), findsNothing, reason: label);
        }

        await tester.tap(more);
        await tester.pumpAndSettle();
        for (final label in _menuLabels) {
          final item = find.widgetWithText(MenuItemButton, label);
          expect(item, findsOneWidget, reason: label);
          expect(_within(tester.getRect(item), size), isTrue, reason: label);
        }
      });
    }

    testWidgets('leaves Model out of the menu without the service',
        (tester) async {
      await _pumpPlay(tester, size: _phones.last, modelSettings: false);

      await _openMore(tester);
      expect(find.widgetWithText(MenuItemButton, 'Places'), findsOneWidget);
      expect(find.widgetWithText(MenuItemButton, 'Model'), findsNothing);
      expect(find.byKey(const Key('campaign-model')), findsNothing);
    });

    testWidgets('disables the menu items but not Recap while a turn plays',
        (tester) async {
      final provider = _Provider(recap: 'Recap: So far.', hang: true);
      await _pumpPlay(tester, size: _phones.first, provider: provider);
      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();

      await _openMore(tester);
      for (final label in _menuLabels) {
        expect(
            tester
                .widget<MenuItemButton>(
                    find.widgetWithText(MenuItemButton, label))
                .onPressed,
            isNull,
            reason: label);
      }
      expect(
          tester
              .widget<IconButton>(find.byKey(const Key('open-recap')))
              .onPressed,
          isNotNull);
      await provider.never.close();
      await tester.pumpAndSettle();
    });
  });

  group('body', () {
    for (final size in _phones) {
      for (final system in const [1.0, 2.0]) {
        final config = '${_name(size)} with system text size $system';

        testWidgets('keeps the story readable on $config', (tester) async {
          await _pumpStalledAndFailed(tester, size: size, system: system);

          expect(tester.takeException(), isNull);
          final body = size.height - tester.getSize(find.byType(AppBar)).height;
          expect(tester.getSize(find.byType(ListView)).height,
              greaterThanOrEqualTo(body * 0.25));
        });

        testWidgets('reaches Retry on $config', (tester) async {
          final provider =
              await _pumpStalledAndFailed(tester, size: size, system: system);
          final retry = find.widgetWithText(TextButton, 'Retry');

          await tester.ensureVisible(retry);
          await tester.pumpAndSettle();
          expect(retry.hitTestable(), findsOneWidget);
          final played = provider.turnIds.length;
          await tester.tap(retry);
          await tester.pumpAndSettle();
          expect(provider.turnIds.length, played + 1);
          expect(tester.takeException(), isNull);
        });

        testWidgets('reaches Dismiss on the suggestion on $config',
            (tester) async {
          await _pumpStalledAndFailed(tester, size: size, system: system);
          final dismiss = find.byKey(const Key('pacing-dismiss'));

          await tester.ensureVisible(dismiss);
          await tester.pumpAndSettle();
          expect(dismiss.hitTestable(), findsOneWidget);
          await tester.tap(dismiss);
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('pacing-prompt')), findsNothing);
          expect(tester.takeException(), isNull);
        });
      }
    }

    testWidgets(
        'fits five typed lines at story text 200% on 320x568 with system '
        'text size 2.0', (tester) async {
      final database = MemoryDatabase()..settings[StoryTextSizeStore.key] = 200;
      await _pumpPlay(tester,
          size: _phones.last,
          system: 2,
          database: database,
          provider: _stalledProvider());
      await tester.enterText(
          find.byType(TextField), 'one\ntwo\nthree\nfour\nfive');
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final body =
          _phones.last.height - tester.getSize(find.byType(AppBar)).height;
      expect(tester.getSize(find.byType(TextField)).height,
          lessThanOrEqualTo(body * 0.25));
    });
  });

  group('every action opens', () {
    for (final size in _phones) {
      for (final system in const [1.0, 2.0]) {
        for (final label in _labels) {
          testWidgets('$label on ${_name(size)} with system text size $system',
              (tester) async {
            final provider = _Provider(recap: 'Recap: So far.');
            await _pumpPlay(tester,
                size: size, system: system, provider: provider);
            final loads = provider.loads;

            if (_phoneIcons.contains(label)) {
              await tester.tap(find.byTooltip(label));
            } else {
              await _openMore(tester);
              await tester.tap(find.widgetWithText(MenuItemButton, label));
            }
            await _pumpFrames(tester);

            expect(_target(label), findsOneWidget, reason: label);
            if (label == 'Reload campaign') {
              expect(provider.loads, greaterThan(loads));
              return;
            }
            await tester.binding.handlePopRoute();
            await _pumpFrames(tester);
            expect(_target(label), findsNothing, reason: label);
            expect(find.byType(ConversationPage), findsOneWidget);
          });
        }
      }
    }
  });
}

/// The actions under More on a narrow window.
final _menuLabels = [
  for (final label in _labels)
    if (!_phoneIcons.contains(label)) label
];

/// What opening [label] shows.
Finder _target(String label) => switch (label) {
      'Campaign outline' => find.byType(OutlineReviewPage),
      'NPC state' => find.byType(NpcStatePage),
      'Campaign NPCs' => find.byType(CampaignCastPage),
      'Play style' => find.byKey(const Key('play-style-save')),
      'Content limits' => find.byKey(const Key('content-limits-save')),
      'Model' => find.byType(CampaignModelDialog),
      'Recap' => find.byKey(const Key('recap')),
      'Journal' => find.byType(JournalPage),
      'Places' => find.byType(PlacesPage),
      'Map' => find.byType(MapPage),
      'Reload campaign' => find.byType(ConversationPage),
      _ => throw ArgumentError(label),
    };

String _name(Size size) => '${size.width.toInt()}x${size.height.toInt()}';

/// Whether [rect] lies within a window of [size].
bool _within(Rect rect, Size size) =>
    rect.left >= 0 &&
    rect.top >= 0 &&
    rect.right <= size.width &&
    rect.bottom <= size.height;

Future<void> _openMore(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('play-more')));
  await _pumpFrames(tester);
}

/// Pumps frames for a second and a half: long enough for a menu to close
/// and a route to push or pop. Not pumpAndSettle, which may not return
/// while a pushed page animates.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Counts loads, and plays each turn as told: an error when [fail], a
/// stream that never ends when [hang], otherwise nothing.
class _Provider extends FakeTurnProvider {
  _Provider({super.turns, super.recap, this.fail = false, this.hang = false});

  final bool fail;
  final bool hang;
  final never = StreamController<TurnEvent>();
  int loads = 0;

  @override
  Future<List<TurnRecord>> loadTurns(String campaignId) {
    loads++;
    return super.loadTurns(campaignId);
  }

  @override
  Stream<TurnEvent> play(String playerInput, String? turnId) {
    if (fail) return Stream.error(const TurnStreamException('Busy.'));
    if (hang) return never.stream;
    return const Stream.empty();
  }
}

/// Three long turns, a stalled scene and two status lines.
_Provider _stalledProvider({bool fail = false}) =>
    _Provider(fail: fail, recap: 'Recap: So far.', turns: [
      for (var i = 0; i < 3; i++)
        TurnRecord(id: 't$i', playerInput: _long, narration: _long),
    ])
      ..scene = const CurrentScene(
          title: 'The Harbour Gate',
          objective:
              'Get past the guard before the storm breaks over the docks.',
          pacing: PacingPrompt(
              beatId: 'beat-1',
              message: 'Talk to the guard, or look for another way in.'))
      ..status = const ['Ari: 12/12 HP', 'Edrin: 8/10 HP, poisoned'];

/// Pumps the play screen with every row shown: a stalled scene, two status
/// lines and the banner of a failed turn.
Future<_Provider> _pumpStalledAndFailed(WidgetTester tester,
    {required Size size, required double system}) async {
  final provider = _stalledProvider(fail: true);
  await _pumpPlay(tester, size: size, system: system, provider: provider);
  await tester.enterText(find.byType(TextField), 'open the door');
  await tester.tap(find.byTooltip('Send'));
  await tester.pumpAndSettle();
  expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
  expect(find.byKey(const Key('pacing-prompt')), findsOneWidget);
  return provider;
}

/// Pumps the play screen in a [size] window at [system] text size, with
/// every service on one [database] and the storybook theme.
Future<void> _pumpPlay(WidgetTester tester,
    {required Size size,
    double system = 1,
    bool modelSettings = true,
    MemoryDatabase? database,
    _Provider? provider}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = system;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final db = database ?? MemoryDatabase();
  await tester.runAsync(() => saveCampaignRows(db, _campaignId));
  provider ??= _Provider(recap: 'Recap: So far.', turns: [
    const TurnRecord(
        id: 't1', playerInput: 'open the door', narration: 'The door opens.'),
  ]);
  await tester.pumpWidget(MaterialApp(
    theme: storybookTheme(),
    home: ConversationPage(
      campaignId: _campaignId,
      cache: SecureStorageCacheStore(MemoryStorage()),
      streamClient: provider.client,
      outlines: OutlineService(database: db, mode: ProviderMode.offline),
      npcState: NpcStateService(db),
      journal: JournalService(db),
      places: PlacesService(db),
      cast: CampaignCastService(db,
          characters: LocalCampaignStore(
              campaigns: LocalCampaignRepository(db),
              characters: LocalCharacterRepository(db))),
      playStyle: PlayStyleService(db),
      contentLimits: ContentLimitsService(db),
      modelSettings: modelSettings ? CampaignModelSettingsService(db) : null,
      textSize: StoryTextSizeStore(db),
    ),
  ));
  await tester.pumpAndSettle();
}
