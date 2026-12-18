// The play screen on phones (#424): the app bar keeps every action within
// the window, under More on a narrow one, and the rows above and below the
// story scroll inside a share of the body, so the story keeps its height at
// system text size 200%. With Advanced features off (#431) the app bar
// shows Recap, Characters (#514) and More only, and the developer rows are
// hidden.
import 'dart:async';

import 'package:azerpg_client/screens/campaign_cast_page.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/diagnostics_page.dart';
import 'package:azerpg_client/screens/map_page.dart';
import 'package:azerpg_client/screens/npc_state_page.dart';
import 'package:azerpg_client/screens/story_page.dart';
import 'package:azerpg_client/screens/widgets/play/message_list.dart';
import 'package:azerpg_client/screens/widgets/story_text_size.dart';
import 'package:azerpg_client/services/campaigns/campaign_cast_service.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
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
import 'package:azerpg_client/services/secure_key_store.dart';
import 'package:azerpg_client/services/settings/director_mode_store.dart';
import 'package:azerpg_client/services/settings/story_text_size_store.dart';
import 'package:azerpg_client/services/turn_stream_client.dart';
import 'package:azerpg_client/services/turns/current_scene.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/diagnostics.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';

const _campaignId = 'c';

/// Every action, in the wide app bar's order. Journal and Campaign outline
/// are tabs of the Story page that Recap opens (#955).
const _labels = [
  'Play settings',
  'Recap',
  'Characters',
  'Map and places',
  'Reload campaign',
  'Behind the scenes',
];

/// The actions shown as icons on a wide window (#956); the rest are under
/// More, so the strip is four icons and More: five buttons.
const _wideIcons = ['Play settings', 'Recap', 'Characters', 'Map and places'];

/// The actions shown as icons on a narrow window; the rest are under More.
/// Characters takes Map and places' icon (#514).
const _phoneIcons = ['Recap', 'Characters'];

/// The actions shown as icons with Advanced features off (#431), at every
/// width; [_simpleMenu] is under More.
const _simpleIcons = ['Recap', 'Characters'];

/// The actions under More with Advanced features off (#431).
const _simpleMenu = ['Campaign NPCs', 'Reload campaign'];

/// The entries the Characters hub (#954) replaced in Advanced mode.
const _goneActions = ['NPC state', 'Campaign NPCs'];

const _wide = [Size(1280, 800), Size(800, 600)];

const _phones = [Size(412, 915), Size(320, 568)];

const _check = 'Perception check: 14, success.';

const _warning = 'Ari has no rope.';

const _outcome = 'Ari takes 1 damage (11/12 hit points).';

const _long =
    'The storm rolls in off the grey water and the harbor bells '
    'ring out across the docks while gulls wheel overhead.';

void main() {
  // This file uses MemoryDatabase only. Call useIsolatedAppStorage() here if
  // a test ever opens LocalDatabase.

  group('app bar', () {
    for (final size in _wide) {
      testWidgets('shows every action on ${_name(size)}', (tester) async {
        await _pumpPlay(tester, size: size);

        for (final label in _wideIcons) {
          expect(
            _within(tester.getRect(find.byTooltip(label)), size),
            isTrue,
            reason: label,
          );
        }
        // Reload campaign and Behind the scenes (which holds Last prompt,
        // Turn events, the status line and the cost bar) are under More
        // (#956).
        for (final label in _labels) {
          if (_wideIcons.contains(label)) continue;
          expect(find.byTooltip(label), findsNothing, reason: label);
        }
        expect(find.byKey(const Key('play-more')), findsOneWidget);
        await _openMore(tester);
        for (final label in _labels) {
          if (_wideIcons.contains(label)) continue;
          expect(
            find.widgetWithText(MenuItemButton, label),
            findsOneWidget,
            reason: label,
          );
        }
        for (final label in _goneActions) {
          expect(find.byTooltip(label), findsNothing, reason: label);
        }
      });
    }

    testWidgets('says Play without a title (#549)', (tester) async {
      await _pumpPlay(tester, size: _phones.first);

      expect(
        tester.widget<Text>(find.byKey(const Key('play-title'))).data,
        'Play',
      );
    });

    for (final size in _phones) {
      testWidgets(
        'cuts a long title short and keeps the icons on ${_name(size)} '
        '(#549)',
        (tester) async {
          final semantics = tester.ensureSemantics();
          await _pumpPlay(tester, size: size, title: _long);

          final title = find.byKey(const Key('play-title'));
          final text = tester.widget<Text>(title);
          expect(text.data, _long);
          expect(text.maxLines, 1);
          expect(text.overflow, TextOverflow.ellipsis);
          expect(
            tester.renderObject<RenderParagraph>(title).didExceedMaxLines,
            isTrue,
          );
          final titleRect = tester.getRect(title);
          expect(_within(titleRect, size), isTrue);
          for (final label in _phoneIcons) {
            final icon = tester.getRect(find.byTooltip(label));
            expect(_within(icon, size), isTrue, reason: label);
            expect(
              titleRect.right,
              lessThanOrEqualTo(icon.left),
              reason: label,
            );
          }
          final more = tester.getRect(find.byKey(const Key('play-more')));
          expect(_within(more, size), isTrue);
          expect(titleRect.right, lessThanOrEqualTo(more.left));
          // Screen readers hear the whole title, as the heading.
          expect(
            tester.getSemantics(title),
            matchesSemantics(label: _long, isHeader: true, namesRoute: true),
          );
          expect(tester.takeException(), isNull);
          semantics.dispose();
        },
      );

      testWidgets('puts the rest under More on ${_name(size)}', (tester) async {
        await _pumpPlay(tester, size: size);

        for (final label in _phoneIcons) {
          expect(
            _within(tester.getRect(find.byTooltip(label)), size),
            isTrue,
            reason: label,
          );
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

    testWidgets('leaves Model out of the sheet without the service', (
      tester,
    ) async {
      await _pumpPlay(tester, size: _phones.last, modelSettings: false);

      await _openMore(tester);
      expect(
        find.widgetWithText(MenuItemButton, 'Map and places'),
        findsOneWidget,
      );
      expect(find.widgetWithText(MenuItemButton, 'Model'), findsNothing);
      await tester.tap(find.widgetWithText(MenuItemButton, 'Play settings'));
      await _pumpFrames(tester);
      expect(find.byKey(const Key('play-style')), findsOneWidget);
      expect(find.byKey(const Key('campaign-model')), findsNothing);
    });

    testWidgets(
      'disables the menu items but not Recap, Characters or Behind the scenes '
      'while a turn plays',
      (tester) async {
        final provider = _Provider(recap: 'Recap: So far.', hang: true);
        await _pumpPlay(tester, size: _phones.first, provider: provider);
        await tester.enterText(find.byType(TextField), 'open the door');
        await tester.tap(find.byTooltip('Send'));
        await tester.pump();

        await _openMore(tester);
        for (final label in _menuLabels) {
          if (label == 'Behind the scenes' || label == 'Characters') continue;
          expect(
            tester
                .widget<MenuItemButton>(
                  find.widgetWithText(MenuItemButton, label),
                )
                .onPressed,
            isNull,
            reason: label,
          );
        }
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('open-recap')))
              .onPressed,
          isNotNull,
        );
        expect(
          tester
              .widget<IconButton>(find.byKey(const Key('open-characters')))
              .onPressed,
          isNotNull,
          reason: 'it only reads (#514)',
        );
        expect(
          tester
              .widget<MenuItemButton>(
                find.widgetWithText(MenuItemButton, 'Behind the scenes'),
              )
              .onPressed,
          isNotNull,
          reason: 'it only reads what the play screen holds (#471, #956)',
        );
        await provider.never.close();
        await tester.pumpAndSettle();
      },
    );
  });

  group('body', () {
    for (final size in _phones) {
      for (final system in const [1.0, 2.0]) {
        final config = '${_name(size)} with system text size $system';

        testWidgets('keeps the story readable on $config', (tester) async {
          await _pumpStalledAndFailed(tester, size: size, system: system);

          expect(tester.takeException(), isNull);
          final body = size.height - tester.getSize(find.byType(AppBar)).height;
          expect(
            tester.getSize(find.byType(ListView)).height,
            greaterThanOrEqualTo(body * 0.25),
          );
        });

        testWidgets('reaches Retry on $config', (tester) async {
          final provider = await _pumpStalledAndFailed(
            tester,
            size: size,
            system: system,
          );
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

        testWidgets('reaches Dismiss on the suggestion on $config', (
          tester,
        ) async {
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
      'text size 2.0',
      (tester) async {
        final database = MemoryDatabase()
          ..settings[StoryTextSizeStore.key] = 200;
        await _pumpPlay(
          tester,
          size: _phones.last,
          system: 2,
          database: database,
          provider: _stalledProvider(),
        );
        await tester.enterText(
          find.byType(TextField),
          'one\ntwo\nthree\nfour\nfive',
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        final body =
            _phones.last.height - tester.getSize(find.byType(AppBar)).height;
        expect(
          tester.getSize(find.byType(TextField)).height,
          lessThanOrEqualTo(body * 0.25),
        );
      },
    );
  });

  group('every action opens', () {
    for (final size in _phones) {
      for (final system in const [1.0, 2.0]) {
        for (final label in _labels) {
          testWidgets(
            '$label on ${_name(size)} with system text size $system',
            (tester) async {
              final provider = _Provider(recap: 'Recap: So far.');
              await _pumpPlay(
                tester,
                size: size,
                system: system,
                provider: provider,
              );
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
            },
          );
        }
      }
    }
  });

  group('simple mode (#431)', () {
    for (final size in [..._wide, ..._phones]) {
      final name = _name(size);

      testWidgets('shows only Recap, Characters and More on $name', (
        tester,
      ) async {
        await _pumpPlay(tester, size: size, advancedFeatures: false);

        for (final label in _simpleIcons) {
          expect(
            _within(tester.getRect(find.byTooltip(label)), size),
            isTrue,
            reason: label,
          );
        }
        final more = find.byKey(const Key('play-more'));
        expect(_within(tester.getRect(more), size), isTrue);
        for (final label in [..._labels, ..._goneActions]) {
          if (_simpleIcons.contains(label)) continue;
          expect(find.byTooltip(label), findsNothing, reason: label);
        }

        await _openMore(tester);
        for (final label in [..._labels, 'Campaign NPCs']) {
          final item = find.widgetWithText(MenuItemButton, label);
          if (_simpleMenu.contains(label)) {
            expect(item, findsOneWidget, reason: label);
            expect(_within(tester.getRect(item), size), isTrue, reason: label);
          } else {
            expect(item, findsNothing, reason: label);
          }
        }
        expect(find.byType(MenuItemButton), findsNWidgets(_simpleMenu.length));
      });

      testWidgets('hides the developer rows on $name', (tester) async {
        await _pumpPlay(
          tester,
          size: size,
          advancedFeatures: false,
          provider: _fullProvider(),
        );

        for (final key in _developerKeys) {
          expect(find.byKey(Key(key)), findsNothing, reason: key);
        }
        expect(find.textContaining('HP'), findsNothing);
        expect(find.textContaining('Status:'), findsNothing);
        expect(find.text(_warning), findsNothing);

        expect(find.text('climb the wall'), findsOneWidget);
        expect(find.text('You climb the harbour wall.'), findsOneWidget);
        expect(find.text(_check), findsOneWidget);
        expect(find.byKey(const Key('pacing-prompt')), findsOneWidget);
        expect(find.byType(TextField), findsOneWidget);
        expect(find.byTooltip('Send'), findsOneWidget);
        expect(find.byType(StoryTextSizeButton), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('shows the developer rows with Advanced on on $name', (
        tester,
      ) async {
        await _pumpPlay(tester, size: size, provider: _fullProvider());

        for (final key in _developerKeys) {
          expect(find.byKey(Key(key)), findsOneWidget, reason: key);
        }
        expect(find.textContaining('HP'), findsNWidgets(2));
        // The cost bar and the status line moved to Behind the scenes
        // (#956).
        expect(find.byKey(const Key('session-cost')), findsNothing);
        expect(find.textContaining('Status:'), findsNothing);
        await openDiagnostics(tester);
        expect(find.byKey(const Key('session-cost')), findsOneWidget);
        expect(find.textContaining('Status:'), findsOneWidget);
      });

      for (final advanced in const [false, true]) {
        testWidgets(
          '${advanced ? 'shows' : 'hides'} state outcomes with Advanced '
          '${advanced ? 'on' : 'off'} on $name',
          (tester) async {
            await _pumpPlay(
              tester,
              size: size,
              advancedFeatures: advanced,
              provider: _Provider(
                recap: 'Recap: So far.',
                outcomes: [_outcome],
              ),
            );
            await tester.enterText(find.byType(TextField), 'open the door');
            await tester.tap(find.byTooltip('Send'));
            // Checked while the turn streams, as in turn_providers_test.dart:
            // not pumpAndSettle, which does not return while the bar shows.
            await tester.pump();
            await tester.pump();

            expect(
              find.text(_outcome),
              advanced ? findsOneWidget : findsNothing,
            );
            expect(
              find.byKey(const Key('turn-progress')),
              advanced ? findsNothing : findsOneWidget,
            );
          },
        );
      }

      testWidgets('shows a progress bar while a turn plays on $name', (
        tester,
      ) async {
        final provider = _Provider(recap: 'Recap: So far.', hang: true);
        await _pumpPlay(
          tester,
          size: size,
          advancedFeatures: false,
          provider: provider,
        );
        expect(find.byKey(const Key('turn-progress')), findsNothing);

        await tester.enterText(find.byType(TextField), 'open the door');
        await tester.tap(find.byTooltip('Send'));
        // Not pumpAndSettle: the bar animates while the turn plays.
        await tester.pump();

        expect(find.byKey(const Key('turn-progress')), findsOneWidget);
        expect(find.bySemanticsLabel('Playing the turn'), findsOneWidget);
        final cancel = find.byKey(const Key('stop-turn'));
        expect(cancel, findsOneWidget);
        expect(find.textContaining('Status:'), findsNothing);

        await tester.tap(cancel);
        await _pumpFrames(tester);

        expect(find.byKey(const Key('turn-progress')), findsNothing);
        expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
        expect(find.widgetWithText(TextButton, 'Dismiss'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // The cancelled turn no longer listens, so closing never finishes.
        unawaited(provider.never.close());
      });

      for (final label in _simpleMenu) {
        testWidgets('More opens $label on $name', (tester) async {
          final provider = _Provider(recap: 'Recap: So far.');
          await _pumpPlay(
            tester,
            size: size,
            advancedFeatures: false,
            provider: provider,
          );
          final loads = provider.loads;

          await _openMore(tester);
          await tester.tap(find.widgetWithText(MenuItemButton, label));
          await _pumpFrames(tester);

          if (label == 'Reload campaign') {
            expect(provider.loads, greaterThan(loads));
            expect(find.byKey(const Key('turn-progress')), findsNothing);
            return;
          }
          expect(
            tester
                .widget<CampaignCastPage>(find.byType(CampaignCastPage))
                .advancedFeatures,
            isFalse,
          );
          await tester.binding.handlePopRoute();
          await _pumpFrames(tester);
          expect(find.byType(CampaignCastPage), findsNothing);
          expect(find.byType(ConversationPage), findsOneWidget);
        });
      }
    }

    for (final size in _phones) {
      for (final system in const [1.0, 2.0]) {
        final config = '${_name(size)} with system text size $system';

        testWidgets('reaches Retry on $config', (tester) async {
          final provider = await _pumpStalledAndFailed(
            tester,
            size: size,
            system: system,
            advancedFeatures: false,
          );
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

        testWidgets('reaches Dismiss on the suggestion on $config', (
          tester,
        ) async {
          await _pumpStalledAndFailed(
            tester,
            size: size,
            system: system,
            advancedFeatures: false,
          );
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

    for (final size in [_phones.first, _wide.first]) {
      testWidgets('says play needs OpenRouter on ${_name(size)}', (
        tester,
      ) async {
        await _pumpPlay(
          tester,
          size: size,
          advancedFeatures: false,
          keyStore: InMemorySecureKeyStore(),
        );

        expect(find.byKey(const Key('connect-openrouter')), findsOneWidget);
        expect(
          tester.widget<TextField>(find.byType(TextField)).enabled,
          isFalse,
        );
      });
    }

    testWidgets('keeps the offline notice', (tester) async {
      await _pumpPlay(
        tester,
        size: _phones.first,
        advancedFeatures: false,
        provider: _Provider(
          recap: 'Recap: So far.',
          mode: ProviderMode.offline,
        ),
      );

      expect(find.byKey(const Key('offline-notice')), findsOneWidget);
      expect(find.byKey(const Key('session-cost')), findsNothing);
    });
  });
  group('the open book from 1000 px (#747)', () {
    const page0 = Key('open-book-page-0');
    const page1 = Key('open-book-page-1');
    const panels = ['current-place', 'current-scene', 'pacing-prompt'];

    Finder on(Key page, Finder finder) =>
        find.descendant(of: find.byKey(page), matching: finder);

    testWidgets('has no app bar and shows the title once, as the heading', (
      tester,
    ) async {
      await _pumpPlay(tester, size: const Size(1280, 800), title: 'Ash Coast');

      expect(find.byType(AppBar), findsNothing);
      expect(find.text('Ash Coast'), findsOneWidget);
      expect(on(page0, find.text('Ash Coast')), findsOneWidget);
    });

    testWidgets(
      'puts the panels on the left page and the story on the right, at '
      'system text size 2.0',
      (tester) async {
        await _pumpPlay(
          tester,
          size: const Size(1280, 800),
          system: 2,
          provider: _fullProvider(),
        );

        expect(tester.takeException(), isNull);
        for (final key in panels) {
          expect(on(page0, find.byKey(Key(key))), findsOneWidget, reason: key);
        }
        expect(on(page1, find.byType(PlayMessageList)), findsOneWidget);
        expect(
          on(page1, find.byType(TextField)),
          findsNothing,
          reason: 'the composer is the book footer, under the page',
        );
        expect(find.byType(TextField), findsOneWidget);
      },
    );

    for (final size in const [Size(999, 800), Size(412, 915)]) {
      testWidgets('below 1000 px play fills the window under an app bar on '
          '${_name(size)}', (tester) async {
        await _pumpPlay(tester, size: size, title: 'Ash Coast');

        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byKey(page0), findsNothing);
        expect(find.text('Ash Coast'), findsOneWidget);
      });
    }
  });
}

/// The keys of the rows and notices Advanced features off hides (#431).
const _developerKeys = ['current-place', 'current-scene', 'continuity-warning'];

/// The actions under More on a narrow window.
final _menuLabels = [
  for (final label in _labels)
    if (!_phoneIcons.contains(label)) label,
];

/// What opening [label] shows.
Finder _target(String label) => switch (label) {
  'NPC state' => find.byType(NpcStatePage),
  'Campaign NPCs' => find.byType(CampaignCastPage),
  'Play settings' => find.byKey(const Key('campaign-settings-sheet')),
  'Behind the scenes' => find.byType(DiagnosticsPage),
  'Recap' => find.byType(StoryPage),
  'Characters' => find.byKey(const Key('characters-view')),
  'Map and places' => find.byType(MapPage),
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
/// stream that never ends when [hang], otherwise [outcomes] as state
/// outcomes.
class _Provider extends FakeTurnProvider {
  _Provider({
    super.turns,
    super.recap,
    super.mode,
    this.fail = false,
    this.hang = false,
    this.outcomes = const [],
  });

  final bool fail;
  final bool hang;
  final List<String> outcomes;
  // ignore: close_sinks - a turn that never ends, on purpose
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
    return Stream.fromIterable([
      for (final outcome in outcomes) TurnEvent.stateOutcome(outcome),
    ]);
  }
}

/// Three long turns, a stalled scene and two status lines.
_Provider _stalledProvider({bool fail = false}) =>
    _Provider(
        fail: fail,
        recap: 'Recap: So far.',
        turns: [
          for (var i = 0; i < 3; i++)
            TurnRecord(id: 't$i', playerInput: _long, narration: _long),
        ],
      )
      ..scene = const CurrentScene(
        title: 'The Harbour Gate',
        objective: 'Get past the guard before the storm breaks over the docks.',
        pacing: PacingPrompt(
          beatId: 'beat-1',
          message: 'Talk to the guard, or look for another way in.',
        ),
      )
      ..status = const ['Ari: 12/12 HP', 'Edrin: 8/10 HP, poisoned'];

/// A stalled scene and two status lines as in [_stalledProvider], with a
/// place and, last, a turn with a check and a continuity warning: every row
/// and notice the play screen has. The list opens at the newest turn (#533),
/// so that one is in view.
_Provider _fullProvider() {
  final provider = _stalledProvider()..place = 'The Harbour';
  provider.turns = [
    ...provider.turns,
    const TurnRecord(
      id: 'checked',
      playerInput: 'climb the wall',
      narration: 'You climb the harbour wall.',
      checks: [_check],
      warnings: [_warning],
    ),
  ];
  return provider;
}

/// Pumps the play screen with every row shown: a stalled scene, two status
/// lines and the banner of a failed turn.
Future<_Provider> _pumpStalledAndFailed(
  WidgetTester tester, {
  required Size size,
  required double system,
  bool advancedFeatures = true,
}) async {
  final provider = _stalledProvider(fail: true);
  await _pumpPlay(
    tester,
    size: size,
    system: system,
    provider: provider,
    advancedFeatures: advancedFeatures,
  );
  await tester.enterText(find.byType(TextField), 'open the door');
  await tester.tap(find.byTooltip('Send'));
  await tester.pumpAndSettle();
  expect(find.widgetWithText(TextButton, 'Retry'), findsOneWidget);
  expect(find.byKey(const Key('pacing-prompt')), findsOneWidget);
  return provider;
}

/// Pumps the play screen in a [size] window at [system] text size, with
/// every service on one [database] and the storybook theme, with Advanced
/// features as given (#431).
Future<void> _pumpPlay(
  WidgetTester tester, {
  required Size size,
  double system = 1,
  bool modelSettings = true,
  bool advancedFeatures = true,
  String? title,
  MemoryDatabase? database,
  SecureKeyStore? keyStore,
  _Provider? provider,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = system;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final db = database ?? MemoryDatabase();
  await tester.runAsync(() => saveCampaignRows(db, _campaignId));
  provider ??= _Provider(
    recap: 'Recap: So far.',
    turns: [
      const TurnRecord(
        id: 't1',
        playerInput: 'open the door',
        narration: 'The door opens.',
      ),
    ],
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: ConversationPage(
        campaignId: _campaignId,
        title: title,
        cache: SecureStorageCacheStore(MemoryStorage()),
        streamClient: provider.client,
        outlines: OutlineService(database: db, mode: ProviderMode.offline),
        npcState: NpcStateService(db),
        journal: JournalService(db),
        places: PlacesService(db),
        cast: CampaignCastService(
          db,
          characters: LocalCampaignStore(
            campaigns: LocalCampaignRepository(db),
            characters: LocalCharacterRepository(db),
          ),
        ),
        characters: CampaignCharactersService(
          db,
          rules: () async => loadSrdRules(),
        ),
        playStyle: PlayStyleService(db),
        contentLimits: ContentLimitsService(db),
        modelSettings: modelSettings ? CampaignModelSettingsService(db) : null,
        textSize: StoryTextSizeStore(db),
        directorMode: DirectorModeStore(db),
        keyStore: keyStore,
        advancedFeatures: advancedFeatures,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
