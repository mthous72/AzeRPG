// The play screen's Characters view (#514): the read-only sheets of a
// campaign's characters, as a bottom sheet or a docked panel, and how the
// play screen opens it.
import 'dart:async';

import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/conversation_page.dart';
import 'package:azerpg_client/screens/widgets/play/message_list.dart';
import 'package:azerpg_client/screens/widgets/characters_view.dart';
import 'package:azerpg_client/services/campaigns/campaign_characters_service.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/journal/journal_service.dart';
import 'package:azerpg_client/services/local_cache.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:azerpg_client/theme/storybook_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'campaign_characters_test.dart'
    show addNpc, giveSheet, listNpcs, wizardSheet;
import 'engine/srd_support.dart';
import 'support/campaign_rows.dart';
import 'support/fakes.dart';
import 'support/memory_database.dart';
import 'support/settle.dart';

const _id = 'c';

/// Rules that wait for [gate] when it is set, counting the loads.
class _Rules {
  int calls = 0;
  Completer<void>? gate;

  Future<SrdRules> call() async {
    calls++;
    if (gate case final gate?) await gate.future;
    return loadSrdRules();
  }
}

Future<void> _pumpView(
  WidgetTester tester,
  CharactersController controller, {
  Size size = const Size(800, 1200),
  double system = 1,
  Widget? Function(PlayCharacter)? actionFor,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.textScaleFactorTestValue = system;
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: storybookTheme(),
      home: Scaffold(
        body: CharactersView(
          controller: controller,
          onClose: () {},
          actionFor: actionFor,
        ),
      ),
    ),
  );
}

void main() {
  group('view (#514)', () {
    late MemoryDatabase db;
    late _Rules rules;
    late CharactersController controller;

    setUp(() {
      db = MemoryDatabase();
      rules = _Rules();
      controller = CharactersController(
        campaignId: _id,
        service: CampaignCharactersService(db, rules: rules.call),
      );
      addTearDown(controller.dispose);
    });

    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
      await saveCampaignRows(db, _id);
      await giveSheet(db, 'user-$_id', wizardSheet());
      await addNpc(db, 'bram', 'Bram');
      await listNpcs(db, ['bram']);
    });

    Future<void> load(WidgetTester tester) async {
      await controller.refresh();
      await tester.pumpAndSettle();
    }

    testWidgets('shows the cards in order with their roles', (tester) async {
      await seed(tester);
      await _pumpView(tester, controller);
      await load(tester);

      final cards = find.byType(CharacterSheetCard);
      expect(cards, findsNWidgets(3));
      final order = [
        for (final card in tester.widgetList<CharacterSheetCard>(cards))
          card.character.name,
      ];
      expect(order, ['Ari', 'Edrin', 'Bram']);
      expect(
        find.text('Your character · Level 3 Elf Wizard (Evoker)'),
        findsOneWidget,
      );
      expect(find.text('Main NPC'), findsOneWidget);
      expect(find.text('NPC'), findsOneWidget);
      expect(find.text('Characters'), findsOneWidget);
      expect(find.byKey(const Key('close-characters')), findsOneWidget);
    });

    testWidgets('a sheet card shows its skills', (tester) async {
      await seed(tester);
      await _pumpView(tester, controller);
      await load(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('sheet-user-c-skills')),
          matching: find.textContaining('Stealth'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a text card shows its description', (tester) async {
      await seed(tester);
      await _pumpView(tester, controller);
      await load(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('sheet-npc-c-about')),
          matching: find.text('The harbor master.'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows a loading bar before the first load', (tester) async {
      await seed(tester);
      rules.gate = Completer<void>();
      await _pumpView(tester, controller);
      final loading = controller.refresh();
      await tester.pump();

      expect(find.byKey(const Key('characters-loading')), findsOneWidget);
      expect(find.byType(CharacterSheetCard), findsNothing);

      rules.gate!.complete();
      await loading;
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('characters-loading')), findsNothing);
      expect(find.byType(CharacterSheetCard), findsNWidgets(3));
    });

    testWidgets('a missing campaign shows the error and Try again', (
      tester,
    ) async {
      await _pumpView(tester, controller);
      await load(tester);

      expect(find.text('The characters could not be read.'), findsOneWidget);
      final retry = find.byKey(const Key('characters-retry'));
      expect(retry, findsOneWidget);

      await seed(tester);
      await tester.tap(retry);
      await tester.pumpAndSettle();

      expect(find.byType(CharacterSheetCard), findsNWidgets(3));
      expect(find.byKey(const Key('characters-error')), findsNothing);
    });

    testWidgets('refresh shows new HP and keeps the list meanwhile', (
      tester,
    ) async {
      await seed(tester);
      await _pumpView(tester, controller);
      await load(tester);
      expect(find.text('Hit points: 3/3'), findsNothing);

      await tester.runAsync(
        () => EngineStateStore(db).saveMechanicalState(
          _id,
          'npc-$_id',
          MechanicalState.validate({
            'hit_points_current': 3,
            'hit_points_maximum': 10,
          }),
        ),
      );
      rules.gate = Completer<void>();
      final reloading = controller.refresh();
      await tester.pump();

      expect(controller.loading, isTrue);
      expect(find.byType(CharacterSheetCard), findsNWidgets(3));
      expect(find.byKey(const Key('characters-loading')), findsNothing);

      rules.gate!.complete();
      await reloading;
      await tester.pumpAndSettle();
      expect(find.text('Hit points: 3/10'), findsOneWidget);
    });

    testWidgets('coalesces refreshes during a load', (tester) async {
      await seed(tester);
      rules.gate = Completer<void>();
      await _pumpView(tester, controller);
      final first = controller.refresh();
      final second = controller.refresh();
      final third = controller.refresh();

      rules.gate!.complete();
      await Future.wait([first, second, third]);
      await tester.pumpAndSettle();

      // One load, then one more for the calls made during it.
      expect(rules.calls, 2);
    });

    testWidgets(
      'is started once a load is asked for, even a failed one (#543)',
      (tester) async {
        expect(controller.started, isFalse);
        await _pumpView(tester, controller);
        await load(tester);

        expect(controller.error, isNotNull);
        expect(controller.hasLoaded, isFalse);
        expect(controller.started, isTrue);
      },
    );

    testWidgets('puts an action in the header (#515)', (tester) async {
      await seed(tester);
      await _pumpView(
        tester,
        controller,
        actionFor: (character) => TextButton(
          key: Key('edit-${character.id}'),
          onPressed: () {},
          child: const Text('Edit'),
        ),
      );
      await load(tester);

      expect(
        find.descendant(
          of: find.byKey(const Key('character-header-bram')),
          matching: find.byKey(const Key('edit-bram')),
        ),
        findsOneWidget,
      );
      expect(find.text('Edit'), findsNWidgets(3));
    });

    testWidgets('takes a title (#515)', (tester) async {
      await seed(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: Scaffold(
            body: CharactersView(
              title: 'Edit characters',
              controller: controller,
              onClose: () {},
            ),
          ),
        ),
      );
      await load(tester);

      expect(find.text('Edit characters'), findsOneWidget);
      expect(find.text('Characters'), findsNothing);
    });

    Widget? edit(PlayCharacter character) => TextButton(
      key: Key('edit-${character.id}'),
      onPressed: () {},
      child: const Text('Edit'),
    );

    testWidgets('showCharacters passes the action on (#515)', (tester) async {
      await seed(tester);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => unawaited(
                  showCharacters(context, controller, actionFor: edit),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await load(tester);

      expect(find.byKey(const Key('edit-bram')), findsOneWidget);
      expect(find.text('Edit'), findsNWidgets(3));
    });

    testWidgets('CharactersPanel passes the action on (#515)', (tester) async {
      await seed(tester);
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: Scaffold(
            body: Row(
              children: [
                CharactersPanel(
                  controller: controller,
                  onClose: () {},
                  actionFor: edit,
                ),
              ],
            ),
          ),
        ),
      );
      await load(tester);

      expect(find.byKey(const Key('edit-user-c')), findsOneWidget);
      expect(find.text('Edit'), findsNWidgets(3));
    });

    testWidgets('fits 320x568 at system text size 2.0', (tester) async {
      await seed(tester);
      await _pumpView(
        tester,
        controller,
        size: const Size(320, 568),
        system: 2,
      );
      await load(tester);

      expect(tester.takeException(), isNull);
      await tester.drag(
        find.byKey(const Key('characters-scroll')),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('play screen (#514)', () {
    late MemoryDatabase db;

    Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
      db = MemoryDatabase();
      await saveCampaignRows(db, _id);
      await giveSheet(db, 'user-$_id', wizardSheet());
    });

    Future<HangingProvider> pumpPlay(
      WidgetTester tester, {
      required Size size,
      bool service = true,
      bool advanced = true,
      CampaignCharactersService Function()? characters,
    }) async {
      await seed(tester);
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final provider = HangingProvider.gated();
      await tester.pumpWidget(
        MaterialApp(
          theme: storybookTheme(),
          home: ConversationPage(
            campaignId: _id,
            cache: SecureStorageCacheStore(MemoryStorage()),
            streamClient: provider.client,
            places: PlacesService(db),
            journal: JournalService(db),
            characters: service
                ? characters?.call() ??
                      CampaignCharactersService(
                        db,
                        rules: () async => loadSrdRules(),
                      )
                : null,
            advancedFeatures: advanced,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return provider;
    }

    final open = find.byKey(const Key('open-characters'));
    final view = find.byKey(const Key('characters-view'));

    String fieldText(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField)).controller!.text;

    bool fieldFocused(WidgetTester tester) => tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode
        .hasFocus;

    testWidgets('a phone keeps the typed text across the bottom sheet', (
      tester,
    ) async {
      await pumpPlay(tester, size: const Size(412, 915));
      await tester.enterText(find.byType(TextField), 'my draft');

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(view, findsOneWidget);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(CharacterSheetCard), findsNWidgets(2));

      await tester.tap(find.byKey(const Key('close-characters')));
      await tester.pumpAndSettle();
      expect(view, findsNothing);
      expect(fieldText(tester), 'my draft');
    });

    testWidgets('a wide window docks the panel, keeping text and focus', (
      tester,
    ) async {
      await pumpPlay(tester, size: const Size(1280, 800));
      await tester.enterText(find.byType(TextField), 'my draft');
      expect(fieldFocused(tester), isTrue);

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(view, findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.byType(CharacterSheetCard), findsNWidgets(2));
      // On the facing page, beside the story (#747).
      expect(
        tester.getRect(view).right,
        lessThanOrEqualTo(tester.getRect(find.byType(PlayMessageList)).left),
      );
      expect(fieldText(tester), 'my draft');
      expect(fieldFocused(tester), isTrue);

      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(view, findsNothing);
      expect(fieldText(tester), 'my draft');
      expect(fieldFocused(tester), isTrue);

      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('close-characters')));
      await tester.pumpAndSettle();
      expect(view, findsNothing);
      expect(fieldText(tester), 'my draft');
    });

    testWidgets('below the dock width it opens a bottom sheet', (tester) async {
      await pumpPlay(tester, size: const Size(1000, 700));

      await tester.tap(open);
      await tester.pumpAndSettle();

      expect(find.byType(BottomSheet), findsOneWidget);
      expect(view, findsOneWidget);
    });

    testWidgets('opens while a turn plays', (tester) async {
      final provider = await pumpPlay(tester, size: const Size(412, 915));
      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();

      expect(tester.widget<IconButton>(open).onPressed, isNotNull);
      await tester.tap(open);
      await _pumpFrames(tester);
      expect(find.byType(CharacterSheetCard), findsNWidgets(2));

      provider.end.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the open panel shows new HP when a turn ends', (tester) async {
      final provider = await pumpPlay(tester, size: const Size(1280, 800));
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSheetCard), findsNWidgets(2));
      expect(find.text('Hit points: 3/10'), findsNothing);

      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
      await tester.runAsync(
        () => EngineStateStore(db).saveMechanicalState(
          _id,
          'npc-$_id',
          MechanicalState.validate({
            'hit_points_current': 3,
            'hit_points_maximum': 10,
          }),
        ),
      );
      expect(find.text('Hit points: 3/10'), findsNothing);

      provider.end.complete();
      await tester.pumpAndSettle();
      // The play screen's reload after the turn saves the history through
      // the cache, which needs real time to finish.
      await waitForFinder(tester, find.text('Hit points: 3/10'));
      await settle(tester);

      expect(find.text('Hit points: 3/10'), findsOneWidget);
      expect(view, findsOneWidget);
    });

    Future<void> playTurn(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField), 'open the door');
      await tester.tap(find.byTooltip('Send'));
      await tester.pump();
    }

    /// Ends the turn and lets the play screen's reload after it finish,
    /// which saves the history through the cache in real time.
    Future<void> endTurn(WidgetTester tester, HangingProvider provider) async {
      provider.end.complete();
      await _pumpFrames(tester);
      await waitFor(tester, pageIdle, reason: 'the page to be idle');
      await _pumpFrames(tester);
    }

    testWidgets(
      'a panel opened during a turn reloads when the turn ends before '
      'its first load does (#543)',
      (tester) async {
        late _GatedService service;
        final provider = await pumpPlay(
          tester,
          size: const Size(1280, 800),
          characters: () => service = _GatedService(db),
        );
        await playTurn(tester);
        await tester.tap(open);
        await _pumpFrames(tester);
        // The first load has read the characters and waits on its gate.
        expect(service.calls, 1);

        await tester.runAsync(
          () => EngineStateStore(db).saveMechanicalState(
            _id,
            'npc-$_id',
            MechanicalState.validate({
              'hit_points_current': 3,
              'hit_points_maximum': 10,
            }),
          ),
        );
        await endTurn(tester, provider);
        service.gates[0].complete();
        await _pumpFrames(tester);

        expect(service.calls, 2);
        service.gates[1].complete();
        await tester.pumpAndSettle();
        expect(find.text('Hit points: 3/10'), findsOneWidget);
        expect(service.calls, 2);
      },
    );

    testWidgets('a turn ending retries a failed first load (#543)', (
      tester,
    ) async {
      late _GatedService service;
      final provider = await pumpPlay(
        tester,
        size: const Size(1280, 800),
        characters: () => service = _GatedService(db)..fail = true,
      );
      await tester.tap(open);
      await tester.pump();
      service.gates[0].complete();
      await tester.pumpAndSettle();
      expect(find.text('The characters could not be read.'), findsOneWidget);

      service.fail = false;
      await playTurn(tester);
      await endTurn(tester, provider);
      expect(service.calls, 2);
      service.gates[1].complete();
      await tester.pumpAndSettle();

      expect(find.byType(CharacterSheetCard), findsNWidgets(2));
      expect(find.byKey(const Key('characters-error')), findsNothing);
    });

    testWidgets('a turn ending does not load a panel never opened (#543)', (
      tester,
    ) async {
      late _GatedService service;
      final provider = await pumpPlay(
        tester,
        size: const Size(1280, 800),
        characters: () => service = _GatedService(db),
      );
      await playTurn(tester);
      await endTurn(tester, provider);
      await tester.pumpAndSettle();

      expect(service.calls, 0);
      expect(view, findsNothing);
    });

    testWidgets('simple mode shows Characters within a 320x568 window', (
      tester,
    ) async {
      const size = Size(320, 568);
      await pumpPlay(tester, size: size, advanced: false);

      final rect = tester.getRect(open);
      expect(rect.left >= 0 && rect.right <= size.width, isTrue);
      expect(rect.top >= 0 && rect.bottom <= size.height, isTrue);
      await tester.tap(open);
      await tester.pumpAndSettle();
      expect(find.byType(CharacterSheetCard), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'without the service there is no Characters, and Map and places stays',
      (tester) async {
        await pumpPlay(tester, size: const Size(412, 915), service: false);

        expect(open, findsNothing);
        expect(find.byTooltip('Map and places'), findsOneWidget);
      },
    );
  });
}

/// Reads the characters, then waits on a gate of its own before returning
/// them (#543), so a test decides when each load ends. While [fail] is set,
/// a load throws once its gate opens instead.
class _GatedService extends CampaignCharactersService {
  _GatedService(super.db) : super(rules: () async => loadSrdRules());

  /// One gate per load, in order.
  final gates = <Completer<void>>[];
  bool fail = false;

  /// How many loads were asked for.
  int get calls => gates.length;

  @override
  Future<CampaignCharacters> load(String campaignId) async {
    final gate = Completer<void>();
    gates.add(gate);
    final failing = fail;
    final loaded = failing ? null : await super.load(campaignId);
    await gate.future;
    return loaded ?? (throw StateError('The load failed.'));
  }
}

/// Pumps frames for a second and a half, as play_screen_layout_test.dart:
/// not pumpAndSettle, which does not return while a turn's bar animates.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 15; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
