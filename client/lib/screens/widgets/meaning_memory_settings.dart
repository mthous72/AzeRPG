import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/memory/meaning_search.dart';
import '../../services/memory/memory_model_manifest.dart';
import '../../services/speech/kokoro/kokoro_voice_store.dart';
import '../../theme/storybook_theme.dart';

/// **Memory enhancement** (#1088, #1167), on Settings, on its own page and on
/// Get started: the on-device model that finds memories by meaning. What it
/// does, its download with size, progress and Cancel, its switch, and its
/// removal. Players never read "model" here.
class MeaningMemorySettings extends StatefulWidget {
  const MeaningMemorySettings({super.key, required this.search});

  final MeaningSearch search;

  @override
  State<MeaningMemorySettings> createState() => _MeaningMemorySettingsState();
}

class _MeaningMemorySettingsState extends State<MeaningMemorySettings> {
  MeaningSearch get _search => widget.search;
  bool _metered = false;

  static final _megabytes = (MemoryModelManifest.totalBytes / (1024 * 1024))
      .round();

  @override
  void initState() {
    super.initState();
    unawaited(_search.load());
    unawaited(_checkMetered());
  }

  Future<void> _checkMetered() async {
    final metered = await _search.isMetered();
    if (mounted && metered != _metered) setState(() => _metered = metered);
  }

  Future<void> _confirmRemove() async {
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('remove-memory-model'),
        title: const Text('Remove Memory enhancement?'),
        content: Text(
          'This deletes about $_megabytes MB from this device. Your stories '
          'and memories stay. You can download it again later.',
        ),
        actions: [
          TextButton(
            key: const Key('memory-model-remove-cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep'),
          ),
          TextButton(
            key: const Key('memory-model-remove-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (remove == true) await _search.remove();
  }

  Widget _button(String key, String label, VoidCallback onPressed) => Align(
    alignment: Alignment.centerLeft,
    child: OutlinedButton(
      key: Key(key),
      onPressed: onPressed,
      child: Text(label),
    ),
  );

  /// Whether it is done, in a word and a mark.
  Widget _status(BuildContext context) {
    final (label, done) = switch (_search.store.state) {
      KokoroInstalled() when _search.enabled => ('On', true),
      KokoroInstalled() => ('Off', false),
      KokoroDownloading() => ('Downloading', false),
      _ => ('Not downloaded', false),
    };
    return Row(
      children: [
        ExcludeSemantics(
          child: Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            size: 20,
          ),
        ),
        const SizedBox(width: StorybookSpacing.small),
        Flexible(
          child: Text(label, style: Theme.of(context).textTheme.labelLarge),
        ),
      ],
    );
  }

  Widget _error(BuildContext context, String message) => Text(
    message,
    key: const Key('memory-model-problem'),
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _search,
    builder: (context, _) => Column(
      key: const Key('memory-model'),
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: StorybookSpacing.small,
      children: [
        Semantics(
          header: true,
          child: Text(
            'Memory enhancement',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        Text(
          'Helps your story remember. Bring up something from long ago in '
          'your own words, and it is more likely to be recalled. A free '
          '$_megabytes MB download that stays on this device. Works in '
          'English.',
        ),
        const Text(
          'It matters most in longer stories, so skipping it for now is fine.',
        ),
        if (_search.checked && _search.store.state is! KokoroUnavailable)
          _status(context),
        if (_search.checked)
          ...switch (_search.store.state) {
            KokoroUnavailable(:final reason) => [Text(reason)],
            KokoroNotInstalled() => [
              if (_metered)
                Text(
                  'You are on mobile data. This download is $_megabytes MB.',
                ),
              _button(
                'memory-model-download',
                'Download',
                () => unawaited(_search.install()),
              ),
            ],
            KokoroDownloading(:final doneBytes, :final totalBytes) => [
              LinearProgressIndicator(
                value: totalBytes == 0 ? null : doneBytes / totalBytes,
                semanticsLabel: 'Downloading Memory enhancement',
              ),
              _button(
                'memory-model-cancel',
                'Cancel',
                _search.store.cancelInstall,
              ),
            ],
            KokoroInstalled() => [
              if (_search.closedTheApp)
                _error(
                  context,
                  'Memory enhancement closed the app last time, so it is off.',
                ),
              SwitchListTile(
                key: const Key('memory-model-on'),
                contentPadding: EdgeInsets.zero,
                value: _search.enabled,
                onChanged: (on) => unawaited(_search.setEnabled(on: on)),
                title: const Text('Use Memory enhancement'),
              ),
              _button(
                'memory-model-remove',
                'Remove',
                () => unawaited(_confirmRemove()),
              ),
            ],
            KokoroInstallFailed(:final problem) => [
              _error(context, switch (problem) {
                KokoroInstallProblem.network =>
                  'The download failed. Check your connection and try again.',
                KokoroInstallProblem.badFile => 'A downloaded file did not match what was expected. Try again.',
                KokoroInstallProblem.noRoom =>
                  'There is not enough free space for Memory enhancement.',
                KokoroInstallProblem.broken =>
                  'The downloaded files are damaged. Download them again.',
              }),
              _button(
                'memory-model-retry',
                'Try again',
                () => unawaited(_search.install()),
              ),
            ],
            KokoroRemoveFailed() => [
              _error(context, 'Some files could not be deleted.'),
              _button(
                'memory-model-remove-again',
                'Remove again',
                () => unawaited(_search.remove()),
              ),
            ],
          },
      ],
    ),
  );
}
