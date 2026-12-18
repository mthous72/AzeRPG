import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/conversation/conversation_controller.dart';
import '../services/crash/turn_events.dart';
import '../services/settings/director_mode_store.dart';
import '../services/settings/first_use_store.dart';
import '../theme/storybook_theme.dart';
import 'last_prompt_page.dart';
import 'turn_events_page.dart';
import 'widgets/new_dot.dart';
import 'widgets/play/play_banners.dart';

/// One page for what is going on behind a campaign's story (#956), in
/// Advanced mode only: the status line and the session cost bar that sat on
/// the play screen, and Last prompt (#471) and Turn events (#310), which
/// each had their own entry. The page is called Behind the scenes, since
/// players see the name.
///
/// Last prompt shows only with [directorMode] and a direct campaign; Turn
/// events only with [turnEvents]. Each tile's New dot clears when it is
/// opened once.
class DiagnosticsPage extends StatelessWidget {
  const DiagnosticsPage({
    required this.campaignId,
    required this.controller,
    required this.direct,
    required this.costReported,
    this.directorMode,
    this.turnEvents,
    this.firstUse,
    super.key,
  });

  final String campaignId;

  /// Holds the status and the session cost, which change while a turn plays.
  final ConversationController controller;

  /// Whether the campaign plays through a model; the cost bar and Last
  /// prompt need one.
  final bool direct;

  /// Whether the campaign's provider reports a cost (see [SessionCostBar]).
  final bool costReported;
  final DirectorModeStore? directorMode;
  final TurnEventStore? turnEvents;
  final FirstUseStore? firstUse;

  Future<void> _open(
    BuildContext context,
    String dotId,
    WidgetBuilder page,
  ) async {
    unawaited(firstUse?.markOpened(dotId));
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
  }

  Widget _title(String text, String dotId) {
    final store = firstUse;
    final label = Text(text);
    return store == null
        ? label
        : NewDot(store: store, id: dotId, child: label);
  }

  @override
  Widget build(BuildContext context) {
    final mode = directorMode;
    final events = turnEvents;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          key: const Key('close-diagnostics'),
          tooltip: 'Close',
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Behind the scenes', key: Key('diagnostics-title')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(StorybookSpacing.small),
        children: [
          if (direct)
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) => SessionCostBar(
                cost: controller.sessionCost,
                costReported: costReported,
              ),
            ),
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                'Status: ${controller.status == TurnStatus.timedOut ? 'timed out' : controller.status.name}',
                key: const Key('turn-status'),
              ),
            ),
          ),
          const Divider(),
          if (direct && mode != null)
            ListTile(
              key: const Key('last-prompt'),
              leading: const Icon(Icons.receipt_long_outlined),
              title: _title('Last prompt', NewDotIds.diagnosticsLastPrompt),
              subtitle: const Text('What the last turn sent to the model'),
              onTap: () => _open(
                context,
                NewDotIds.diagnosticsLastPrompt,
                (_) => LastPromptPage(
                  campaignId: campaignId,
                  controller: controller,
                  directorMode: mode,
                ),
              ),
            ),
          if (events != null)
            ListTile(
              key: const Key('turn-events'),
              leading: const Icon(Icons.history),
              title: _title('Turn events', NewDotIds.diagnosticsTurnEvents),
              subtitle: const Text(
                'How recent turns went, kept on this device',
              ),
              onTap: () => _open(
                context,
                NewDotIds.diagnosticsTurnEvents,
                (_) => TurnEventsPage(store: events),
              ),
            ),
        ],
      ),
    );
  }
}
