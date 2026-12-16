// The home-screen banner for a newer version (#776). It is quiet: a few
// words and four buttons, never on the play screen.
import 'package:material_ui/material_ui.dart';

import '../../services/updates/automatic_update_check.dart';
import '../../services/updates/update_checker.dart';
import '../../theme/storybook_theme.dart';
import 'link_opener.dart';
import 'update_dialog.dart';

/// Shows [check]'s update, when it has one: **Download**, **See what's new**
/// (the dialog of Check for updates), **Skip this version** and **Later**.
class UpdateBanner extends StatelessWidget {
  const UpdateBanner({
    required this.check,
    required this.platform,
    this.openLink = openLinkExternally,
    this.onBackUp,
    super.key,
  });

  final AutomaticUpdateCheck check;
  final UpdatePlatform platform;
  final LinkOpener openLink;

  /// Back up everything, offered in the dialog when the release upgrades
  /// the database.
  final VoidCallback? onBackUp;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: check,
        builder: (context, _) {
          final update = check.offered;
          if (update == null) return const SizedBox.shrink();
          return Padding(
            padding: const EdgeInsets.only(bottom: StorybookSpacing.small),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: Card(
                key: const Key('update-banner'),
                child: Padding(
                  padding: const EdgeInsets.all(StorybookSpacing.small),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('A new version is available'),
                      Text(
                        update.name,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: StorybookSpacing.small),
                      Wrap(
                        spacing: StorybookSpacing.small,
                        children: [
                          FilledButton(
                            key: const Key('banner-download'),
                            onPressed: () => openOrCopy(
                                context, openLink, update.downloadUrl),
                            child: const Text('Download'),
                          ),
                          OutlinedButton(
                            key: const Key('banner-whats-new'),
                            onPressed: () => showUpdateAvailable(
                              context,
                              update: update,
                              platform: platform,
                              openLink: openLink,
                              onBackUp: onBackUp,
                            ),
                            child: const Text("See what's new"),
                          ),
                          TextButton(
                            key: const Key('banner-skip'),
                            onPressed: check.skip,
                            child: const Text('Skip this version'),
                          ),
                          TextButton(
                            key: const Key('banner-later'),
                            onPressed: check.later,
                            child: const Text('Later'),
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
