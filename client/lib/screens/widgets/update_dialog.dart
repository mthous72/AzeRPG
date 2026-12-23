// Check for updates (#775): the progress dialog, and the dialog for each
// result of the update service (#774). The automatic check (#776) reuses
// [showUpdateAvailable].
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show cutText;
import '../../services/updates/update_checker.dart';
import '../../theme/storybook_theme.dart';
import 'cost_notices.dart';
import 'link_opener.dart';
import 'messages.dart';

/// A release's notes mark a database upgrade with a line that starts with
/// this text, in any case: `Database upgrade: back up before installing.`
/// (docs/operations/release-and-rollback.md). The dialog then warns the
/// player to back up first.
const databaseUpgradeLine = 'Database upgrade:';

final _databaseUpgradeLine = RegExp(
  r'^[ \t>*-]*database upgrade:.*$',
  caseSensitive: false,
  multiLine: true,
);

/// Whether [notes] mark a database upgrade.
bool notesMarkDatabaseUpgrade(String notes) =>
    _databaseUpgradeLine.hasMatch(notes);

/// How much of the release notes the dialog shows.
const _notesLimit = 800;

/// [notes] trimmed to a readable length, cut at the end of a line when it
/// can be, without the database upgrade line (the dialog says it in words).
String trimmedNotes(String notes) {
  final clean = notes
      .replaceAll('\r\n', '\n')
      .replaceAll(_databaseUpgradeLine, '')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  if (clean.length <= _notesLimit) return clean;
  final cut = cutText(clean, _notesLimit);
  final lineEnd = cut.lastIndexOf('\n');
  final kept = lineEnd > _notesLimit ~/ 2 ? cutText(cut, lineEnd) : cut;
  return '${kept.trimRight()}…';
}

/// How to install the downloaded file on [platform].
String installNote(UpdatePlatform platform) => switch (platform) {
  UpdatePlatform.android =>
    'To install it, open the downloaded file. It installs over this '
        'version and keeps your campaigns.',
  UpdatePlatform.windows =>
    'To install it, run the downloaded setup. It installs over this '
        'version and keeps your campaigns.',
  UpdatePlatform.linux =>
    'To install it, unpack the downloaded file and run the app from it.',
  UpdatePlatform.other => 'Download it from the page it opens.',
};

/// Opens [url] with [openLink]; when nothing can open it, says so and keeps
/// the link on the clipboard so the player can paste it in a browser.
Future<void> openOrCopy(
  BuildContext context,
  LinkOpener openLink,
  String url,
) async {
  if (await openLink(Uri.parse(url))) return;
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) {
    context.showMessage(
      'The link could not be opened. It was copied: paste it in your '
      'browser.',
    );
  }
}

/// The link to every release, selectable and opened by a button. In every
/// state of the check.
class ReleasesPageLink extends StatelessWidget {
  const ReleasesPageLink({
    required this.url,
    required this.openLink,
    super.key,
  });

  final String url;
  final LinkOpener openLink;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          key: const Key('releases-page-link'),
          onPressed: () => openOrCopy(context, openLink, url),
          icon: const Icon(Icons.open_in_new),
          label: const Text('All releases on GitHub'),
        ),
      ),
      SelectableText(url, key: const Key('releases-page-url')),
    ],
  );
}

/// Runs a check with a progress dialog the player can dismiss, then shows
/// the result. [Retry] on a failed check runs it again. [onBackUp] is the
/// app's Back up everything, offered when the release upgrades the database.
Future<void> checkForUpdates(
  BuildContext context, {
  required UpdateChecker checker,
  required LinkOpener openLink,
  VoidCallback? onBackUp,
}) async {
  while (true) {
    if (!context.mounted) return;
    var cancelled = false;
    var resultReady = false;
    final progress = showDialog<void>(
      context: context,
      builder: (_) => const _CheckingDialog(),
    );
    unawaited(progress.then((_) => cancelled = !resultReady));
    final result = await checker.check();
    if (cancelled || !context.mounted) return;
    resultReady = true;
    Navigator.of(context, rootNavigator: true).pop();
    // Let the progress dialog finish closing before the next one opens.
    await progress;
    if (!context.mounted) return;
    final retry = await showUpdateResult(
      context,
      result: result,
      platform: checker.platform,
      openLink: openLink,
      onBackUp: onBackUp,
    );
    if (retry != true) return;
  }
}

class _CheckingDialog extends StatelessWidget {
  const _CheckingDialog();

  @override
  Widget build(BuildContext context) => AlertDialog(
    key: const ValueKey('update-checking'),
    title: const Text('Checking for updates'),
    content: const Row(
      children: [
        SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 3),
        ),
        SizedBox(width: StorybookSpacing.page),
        Expanded(child: Text('Asking GitHub for the newest version…')),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
    ],
  );
}

/// Shows the dialog for [result]. True when the player chose Retry.
Future<bool?> showUpdateResult(
  BuildContext context, {
  required UpdateResult result,
  required UpdatePlatform platform,
  required LinkOpener openLink,
  VoidCallback? onBackUp,
}) => switch (result) {
  UpdateAvailable() => showUpdateAvailable(
    context,
    update: result,
    platform: platform,
    openLink: openLink,
    onBackUp: onBackUp,
  ),
  UpToDate() => _showSimple(
    context,
    title: 'You have the latest version',
    message: 'You have the latest version (${result.tag}).',
    releasesPage: result.releasesPage,
    openLink: openLink,
  ),
  UpdateCheckFailed() => _showSimple(
    context,
    title: 'Could not check for updates',
    message: result.message,
    releasesPage: result.releasesPage,
    openLink: openLink,
    retry: true,
  ),
  UpdateCheckOff() => _showSimple(
    context,
    title: 'Updates',
    message: 'This version of the app does not check for updates.',
    releasesPage: result.releasesPage,
    openLink: openLink,
  ),
};

Future<bool?> _showSimple(
  BuildContext context, {
  required String title,
  required String message,
  required String releasesPage,
  required LinkOpener openLink,
  bool retry = false,
}) => showDialog<bool>(
  context: context,
  builder: (context) => AlertDialog(
    key: const ValueKey('update-notice'),
    scrollable: true,
    title: Text(title),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(liveRegion: true, child: Text(message)),
        const SizedBox(height: StorybookSpacing.small),
        ReleasesPageLink(url: releasesPage, openLink: openLink),
      ],
    ),
    actions: [
      if (retry)
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Retry'),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(false),
        child: const Text('Close'),
      ),
    ],
  ),
);

/// Opens the release file's [url] once the player accepts that data rates
/// may apply.
Future<void> downloadUpdate(
  BuildContext context,
  LinkOpener openLink,
  String url,
) async {
  if (!await confirmDownload(context) || !context.mounted) return;
  await openOrCopy(context, openLink, url);
}

/// The dialog for a newer release: what it is, its notes, **Download**, the
/// link to copy, how to install it, and a backup warning when the release
/// upgrades the database. Returns false when closed.
Future<bool?> showUpdateAvailable(
  BuildContext context, {
  required UpdateAvailable update,
  required UpdatePlatform platform,
  required LinkOpener openLink,
  VoidCallback? onBackUp,
}) {
  final textTheme = Theme.of(context).textTheme;
  final notes = trimmedNotes(update.notes);
  final published = update.publishedAt;
  return showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: const ValueKey('update-available'),
      scrollable: true,
      title: const Text('A new version is available'),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(update.name, style: textTheme.titleMedium),
          Text(
            '${update.tag}${published == null ? '' : ', published ${_date(published)}'}',
          ),
          if (update.diverged) ...[
            const SizedBox(height: StorybookSpacing.small),
            const Text(
              'This is the newest version from main. Your build is '
              'a test build from another branch.',
            ),
          ],
          if (notesMarkDatabaseUpgrade(update.notes)) ...[
            const SizedBox(height: StorybookSpacing.small),
            Semantics(
              liveRegion: true,
              child: const Text(
                'This version upgrades the database. Back up your campaigns '
                'before you install it.',
                key: Key('update-database-warning'),
              ),
            ),
            if (onBackUp != null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton(
                  key: const Key('update-back-up'),
                  onPressed: onBackUp,
                  child: const Text('Back up everything'),
                ),
              ),
          ],
          if (notes.isNotEmpty) ...[
            const SizedBox(height: StorybookSpacing.small),
            Text('What changed', style: textTheme.titleSmall),
            Text(notes, key: const Key('update-notes')),
          ],
          const SizedBox(height: StorybookSpacing.small),
          Text(installNote(platform)),
          const SizedBox(height: StorybookSpacing.small),
          if (platform == UpdatePlatform.android) ...[
            Text(
              update.abi == null
                  ? 'The app could not match an APK to this device. Choose it '
                        'on the release page.'
                  : 'This download is for ${apkAbis[update.abi]}.',
              key: const Key('update-abi'),
            ),
            const SizedBox(height: StorybookSpacing.small),
          ],
          Text('Download link', style: textTheme.titleSmall),
          SelectableText(
            update.downloadUrl,
            key: const Key('update-download-url'),
          ),
          const SizedBox(height: StorybookSpacing.small),
          ReleasesPageLink(url: update.releasesPage, openLink: openLink),
        ],
      ),
      actions: [
        FilledButton.icon(
          key: const Key('update-download'),
          onPressed: () =>
              downloadUpdate(context, openLink, update.downloadUrl),
          icon: const Icon(Icons.download),
          label: const Text('Download'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// A date as `2026-12-12`.
String _date(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}
