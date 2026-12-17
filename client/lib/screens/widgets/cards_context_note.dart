import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/context_fit.dart';
import '../../services/model_router.dart' show ModelContext;
import '../../theme/storybook_theme.dart';

/// A short note when the character cards, of about [cardTokens] tokens,
/// take more than half the chosen model's context (#531), naming the
/// model's context and the cards' size; nothing otherwise, or while the
/// context is unknown.
///
/// [model] finds the chosen model's name and context without asking the
/// network. It is asked again whenever [changes] notifies, as when the
/// player picks another provider or model.
class CardsContextNote extends StatefulWidget {
  const CardsContextNote(
      {required this.cardTokens, required this.model, this.changes, super.key});

  final int cardTokens;
  final Future<ModelContext?> Function() model;
  final Listenable? changes;

  @override
  State<CardsContextNote> createState() => _CardsContextNoteState();
}

class _CardsContextNoteState extends State<CardsContextNote> {
  String? _note;

  /// Counts the checks, so an older one that ends late is ignored.
  var _checks = 0;

  @override
  void initState() {
    super.initState();
    widget.changes?.addListener(_check);
    unawaited(_check());
  }

  @override
  void didUpdateWidget(CardsContextNote old) {
    super.didUpdateWidget(old);
    if (old.changes != widget.changes) {
      old.changes?.removeListener(_check);
      widget.changes?.addListener(_check);
    }
    if (old.cardTokens != widget.cardTokens || old.changes != widget.changes) {
      unawaited(_check());
    }
  }

  @override
  void dispose() {
    widget.changes?.removeListener(_check);
    super.dispose();
  }

  Future<void> _check() async {
    final check = ++_checks;
    ModelContext? known;
    try {
      known = await widget.model();
    } catch (_) {
      // Unknown: no note.
    }
    if (!mounted || check != _checks) return;
    final note = known == null
        ? null
        : cardsContextNote(
            cardTokens: widget.cardTokens,
            modelName: known.name,
            contextLength: known.contextLength);
    if (note != _note) setState(() => _note = note);
  }

  @override
  Widget build(BuildContext context) => switch (_note) {
        final note? => Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.small),
            child: Text(note,
                key: const Key('cards-context-note'),
                style: Theme.of(context).textTheme.bodySmall),
          ),
        null => const SizedBox.shrink(),
      };
}
