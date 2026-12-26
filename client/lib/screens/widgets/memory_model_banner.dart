// The home-screen banner that says the memory model exists (#1092).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/memory/meaning_search.dart';
import '../../theme/storybook_theme.dart';

/// Shown at the bottom of the home screen while the model can be downloaded
/// and the player has not answered: **Get it** or **No thanks**.
class MemoryModelBanner extends StatelessWidget {
  const MemoryModelBanner({
    required this.search,
    required this.onOpen,
    super.key,
  });

  final MeaningSearch search;

  /// Opens the model's page.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: search,
    builder: (context, _) {
      if (!search.offered) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.all(StorybookSpacing.small),
        child: Semantics(
          container: true,
          child: Card(
            key: const Key('memory-model-banner'),
            child: Padding(
              padding: const EdgeInsets.all(StorybookSpacing.small),
              // One line where there is width, so a sideways phone keeps
              // its height for the books.
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: StorybookSpacing.small,
                children: [
                  Text(
                    'New: Memory enhancement helps your story recall old '
                    'details, even in other words. An optional download.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Wrap(
                    spacing: StorybookSpacing.small,
                    children: [
                      FilledButton(
                        key: const Key('memory-banner-open'),
                        onPressed: onOpen,
                        child: const Text('Get it'),
                      ),
                      TextButton(
                        key: const Key('memory-banner-dismiss'),
                        onPressed: () => unawaited(search.dismissOffer()),
                        child: const Text('No thanks'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
