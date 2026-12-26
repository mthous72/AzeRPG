import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../services/speech/kokoro/kokoro_setup.dart';
import '../../../services/speech/kokoro/kokoro_voice_manifest.dart';
import '../../../services/speech/kokoro/kokoro_voice_store.dart';
import '../../../theme/storybook_theme.dart';
import '../cost_notices.dart';

/// What the player sees under the **Kokoro (on this device)** choice
/// (#898): whether this device can have the voice, the download with its
/// size, progress and Cancel, and Remove voice once it is installed.
class KokoroPanel extends StatefulWidget {
  const KokoroPanel({super.key, required this.setup, this.follow});

  final KokoroSetup setup;

  /// Called when a download starts; what it returns runs once the voice is
  /// installed, even if this panel is gone by then (#1166).
  final VoidCallback Function()? follow;

  @override
  State<KokoroPanel> createState() => _KokoroPanelState();
}

class _KokoroPanelState extends State<KokoroPanel> {
  KokoroVoiceStore get _store => widget.setup.store;
  bool _metered = false;

  static String _mb(int bytes) => '${(bytes / (1024 * 1024)).round()}';

  @override
  void initState() {
    super.initState();
    unawaited(_checkMetered());
  }

  Future<void> _checkMetered() async {
    final metered = await widget.setup.isMetered();
    if (mounted && metered != _metered) setState(() => _metered = metered);
  }

  Future<void> _confirmRemove() async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('remove-kokoro-voice'),
        title: const Text('Remove the Kokoro voice?'),
        content: Text(
          'This deletes ${_mb(KokoroVoiceManifest.totalBytes)} MB from this '
          'device. Read-aloud goes back to your device\'s voices. You can '
          'download it again later.',
        ),
        actions: [
          TextButton(
            key: const Key('kokoro-remove-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            key: const Key('kokoro-remove-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove == true) await _store.remove();
  }

  Future<void> _install() async {
    if (!await confirmDownload(context) || !mounted) return;
    final store = _store;
    final installed = widget.follow?.call();
    await store.install();
    if (store.state is KokoroInstalled) installed?.call();
  }

  Widget _removeProblem(BuildContext context) => Text(
    kokoroRemoveProblem,
    key: const Key('kokoro-remove-failed'),
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _store,
    builder: (context, _) {
      final total = _mb(KokoroVoiceManifest.totalBytes);
      return Column(
        key: const Key('kokoro-panel'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          switch (_store.state) {
            KokoroUnavailable(:final reason) => Text(
              reason,
              key: const Key('kokoro-unavailable'),
            ),
            KokoroNotInstalled() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$total MB download, $total MB on this device. Nothing '
                  'else to install. The story text stays on this device.',
                  key: const Key('kokoro-size'),
                ),
                const SizedBox(height: StorybookSpacing.small),
                const Text(
                  'Kokoro makes the audio on this device before it plays, '
                  'which can take about as long as the passage itself, or '
                  'longer on slower devices.',
                  key: Key('kokoro-speed-note'),
                ),
                if (_metered) ...[
                  const SizedBox(height: StorybookSpacing.small),
                  Text(
                    'You are on mobile data. The download uses $total MB.',
                    key: const Key('kokoro-metered'),
                  ),
                ],
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    key: const Key('kokoro-download'),
                    onPressed: () => unawaited(_install()),
                    child: const Text('Download'),
                  ),
                ),
              ],
            ),
            KokoroDownloading(:final doneBytes, :final totalBytes) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LinearProgressIndicator(
                  key: const Key('kokoro-progress-bar'),
                  value: totalBytes == 0 ? null : doneBytes / totalBytes,
                ),
                const SizedBox(height: StorybookSpacing.small),
                Text(
                  'Downloading ${_mb(doneBytes)} of ${_mb(totalBytes)} MB',
                  key: const Key('kokoro-progress'),
                ),
                TextButton(
                  key: const Key('kokoro-cancel'),
                  onPressed: _store.cancelInstall,
                  child: const Text('Cancel'),
                ),
              ],
            ),
            KokoroInstalled() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Installed, $total MB on this device.',
                        key: const Key('kokoro-installed'),
                      ),
                    ),
                    TextButton(
                      key: const Key('kokoro-remove'),
                      onPressed: () => unawaited(_confirmRemove()),
                      child: const Text('Remove voice'),
                    ),
                  ],
                ),
                if (_store.removeFailed) _removeProblem(context),
              ],
            ),
            KokoroRemoveFailed() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _removeProblem(context),
                TextButton(
                  key: const Key('kokoro-remove-retry'),
                  onPressed: () => unawaited(_store.remove()),
                  child: const Text('Try again'),
                ),
              ],
            ),
            KokoroInstallFailed(:final problem) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  problem.message,
                  key: const Key('kokoro-failed'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                TextButton(
                  key: const Key('kokoro-retry'),
                  onPressed: () => unawaited(_install()),
                  child: Text(
                    problem == KokoroInstallProblem.broken
                        ? 'Install again'
                        : 'Try again',
                  ),
                ),
              ],
            ),
          },
          const SizedBox(height: StorybookSpacing.small),
        ],
      );
    },
  );
}
