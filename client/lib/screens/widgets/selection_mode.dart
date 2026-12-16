import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The selection of items in a list (#786): one way of picking several rows
/// to delete, shared by the lists that offer it.
///
/// Selecting is off until [enter]. Unselecting the last item leaves it, as
/// does [exit]. Items are told apart by an ID.
class SelectionController extends ChangeNotifier {
  final Set<String> _selected = {};
  bool _active = false;

  /// Whether the list is in selection mode.
  bool get active => _active;

  /// The IDs selected, in no order.
  Set<String> get selected => Set.unmodifiable(_selected);

  int get count => _selected.length;

  bool isSelected(String id) => _selected.contains(id);

  /// Starts selecting, with [id] selected when given.
  void enter([String? id]) {
    _active = true;
    if (id != null) _selected.add(id);
    notifyListeners();
  }

  /// Selects [id], or unselects it. Unselecting the last one leaves
  /// selection mode.
  void toggle(String id) {
    if (!_selected.remove(id)) _selected.add(id);
    if (_selected.isEmpty) _active = false;
    notifyListeners();
  }

  /// Selects exactly [ids], the items that can be selected.
  void selectAll(Iterable<String> ids) {
    _selected
      ..clear()
      ..addAll(ids);
    _active = _selected.isNotEmpty;
    notifyListeners();
  }

  /// Leaves selection mode and forgets the selection.
  void exit() {
    if (!_active && _selected.isEmpty) return;
    _active = false;
    _selected.clear();
    notifyListeners();
  }
}

/// "4 characters", "1 character": [count] and [noun], with an `s` when it
/// is not one.
String countOf(int count, String noun) =>
    '$count $noun${count == 1 ? '' : 's'}';

/// The question that confirms a delete of several items, naming the count
/// and the first few [names]: "Delete 4 characters? Ana, Bram, Cole and 1
/// more."
String deleteSelectionTitle(int count, String noun) =>
    'Delete ${countOf(count, noun)}?';

String namesSummary(List<String> names, {int shown = 3}) {
  if (names.length <= shown) {
    return switch (names.length) {
      0 => '',
      1 => names.single,
      _ => '${names.sublist(0, names.length - 1).join(', ')} and '
          '${names.last}',
    };
  }
  final rest = names.length - shown;
  return '${names.take(shown).join(', ')} and $rest more';
}

/// Makes Back and Esc leave selection mode instead of the page while
/// [controller] is selecting.
class SelectionScope extends StatelessWidget {
  const SelectionScope(
      {required this.controller, required this.child, super.key});

  final SelectionController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => PopScope(
          canPop: !controller.active,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) controller.exit();
          },
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () {
                if (controller.active) controller.exit();
              },
            },
            child: Focus(autofocus: true, child: child),
          ),
        ),
      );
}

/// The strip shown while selecting: "N selected" (announced to a screen
/// reader as it changes), **Select all**, **Delete** and **Cancel**.
class SelectionBar extends StatelessWidget {
  const SelectionBar({
    required this.controller,
    required this.noun,
    required this.selectable,
    required this.onDelete,
    super.key,
  });

  final SelectionController controller;

  /// What one item is called, singular, for the labels.
  final String noun;

  /// The IDs **Select all** selects: the items that can be selected.
  final List<String> selectable;

  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final count = controller.count;
          return Material(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 4,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text('$count selected',
                        key: const Key('selection-count'),
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                  TextButton(
                    key: const Key('selection-all'),
                    onPressed: () => controller.selectAll(selectable),
                    child: const Text('Select all'),
                  ),
                  FilledButton.icon(
                    key: const Key('selection-delete'),
                    onPressed: count == 0 ? null : onDelete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text('Delete ${countOf(count, noun)}'),
                  ),
                  TextButton(
                    key: const Key('selection-cancel'),
                    onPressed: controller.exit,
                    child: const Text('Cancel'),
                  ),
                ],
              ),
            ),
          );
        },
      );
}
