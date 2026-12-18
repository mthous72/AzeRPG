// What's new after an update (#937, step 3 of #934): a card on the home
// screen for the release just installed, and a page that keeps the last few.
import 'package:material_ui/material_ui.dart';

import '../../services/settings/first_use_store.dart';
import '../../services/whats_new/whats_new.dart';
import '../../theme/open_book.dart';
import '../../theme/storybook_theme.dart';

/// The home screen's card for the release just installed, with its few
/// lines and **Got it**. Nothing shows on a first install, when no card is
/// waiting, or when the bundled lines cannot be read (the card is a hint,
/// never an error).
class WhatsNewCard extends StatelessWidget {
  const WhatsNewCard({required this.store, required this.releases, super.key});

  final FirstUseStore store;

  /// Loads the bundled releases.
  final Future<List<WhatsNewRelease>> Function() releases;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      final version = store.cardVersion;
      if (version == null) return const SizedBox.shrink();
      return FutureBuilder<List<WhatsNewRelease>>(
        future: releases(),
        builder: (context, snapshot) {
          final release = snapshot.data
              ?.where((r) => r.version == version)
              .firstOrNull;
          if (release == null) return const SizedBox.shrink();
          return _Card(release: release, onDismiss: store.dismissCard);
        },
      );
    },
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.release, required this.onDismiss});

  final WhatsNewRelease release;
  final Future<void> Function() onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: Card(
          key: const Key('whats-new-card'),
          child: Padding(
            padding: const EdgeInsets.all(StorybookSpacing.small),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "What's new in ${release.version}",
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: StorybookSpacing.small),
                _Lines(lines: release.lines),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    key: const Key('whats-new-dismiss'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onDismiss,
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The lines of one release, each with a bullet.
class _Lines extends StatelessWidget {
  const _Lines({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final line in lines)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ExcludeSemantics(child: Text('• ')),
              Expanded(child: Text(line)),
            ],
          ),
        ),
    ],
  );
}

/// Tools › What's new: the last few releases, newest first.
class WhatsNewPage extends StatelessWidget {
  const WhatsNewPage({required this.releases, super.key});

  /// Loads the bundled releases.
  final Future<List<WhatsNewRelease>> Function() releases;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<WhatsNewRelease>>(
    future: releases(),
    builder: (context, snapshot) {
      final theme = Theme.of(context);
      final listed = snapshot.data?.take(whatsNewListed).toList();
      return OpenBook.pages(
        title: "What's new",
        left: [
          if (snapshot.hasError)
            const Text(
              "What's new could not be loaded.",
              key: Key('whats-new-load-error'),
            )
          else if (listed == null)
            const LinearProgressIndicator(semanticsLabel: "Loading what's new")
          else
            for (final release in listed) ...[
              Text(
                'Version ${release.version}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: StorybookSpacing.small),
              _Lines(lines: release.lines),
              const SizedBox(height: StorybookSpacing.small),
            ],
        ],
      );
    },
  );
}
