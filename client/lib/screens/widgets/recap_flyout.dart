import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/conversation/conversation_controller.dart';
import '../../services/settings/first_use_store.dart';

/// Opens the Story page (#955, the recap fly-out of #419) on the recap.
/// Disabled while there is no recap or recap notice, unless [alwaysOpens]
/// (the page also has a journal or an outline). A dot marks a notice; a New
/// dot marks the entry until it is opened once. Self-contained, so the play
/// screen can put it in any action row (#339).
class RecapButton extends StatelessWidget {
  const RecapButton({
    required this.controller,
    required this.onOpen,
    this.alwaysOpens = false,
    this.firstUse,
    this.newDotId,
    super.key,
  });

  final ConversationController controller;

  /// Opens the Story page.
  final VoidCallback onOpen;
  final bool alwaysOpens;
  final FirstUseStore? firstUse;
  final String? newDotId;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final notice = controller.recapNotice != null;
      final available = alwaysOpens || controller.recap.isNotEmpty || notice;
      final store = firstUse;
      final id = newDotId;
      Widget glyph = const Icon(Icons.summarize_outlined);
      if (store != null && id != null) {
        final plain = glyph;
        glyph = ListenableBuilder(
          listenable: store,
          builder: (context, _) => store.isNew(id)
              ? Semantics(
                  label: 'New',
                  child: Badge(
                    key: Key('new-dot-$id'),
                    smallSize: 8,
                    child: plain,
                  ),
                )
              : plain,
        );
      }
      // Reading the recap changes nothing, so it stays enabled while a
      // turn is played.
      return IconButton(
        key: const Key('open-recap'),
        tooltip: 'Recap',
        onPressed: !available
            ? null
            : () {
                if (store != null && id != null) {
                  unawaited(store.markOpened(id));
                }
                onOpen();
              },
        icon: Badge(
          key: const Key('recap-notice-dot'),
          isLabelVisible: notice,
          child: glyph,
        ),
      );
    },
  );
}
