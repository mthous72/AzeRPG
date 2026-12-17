import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/settings/refusal_flag_store.dart';
import '../../theme/storybook_theme.dart';

/// Says a provider's model refused an Explicit mode turn on this device
/// (#700), with a button that clears the flag. Nothing is shown until the
/// saved flags are read, and when the model is not flagged: the flag is a
/// warning, so a missing or unreadable one never gets in the way.
///
/// [message] is the sentence shown; the picker and the campaign's content
/// limits word it for where it appears.
class RefusalFlagNotice extends StatefulWidget {
  const RefusalFlagNotice({
    required this.store,
    required this.provider,
    required this.model,
    this.message = pickerMessage,
    super.key,
  });

  /// Under a model picker.
  static const pickerMessage =
      'This model refused an Explicit mode turn on this device. '
      'That may be wrong. You can still use it.';

  /// In a campaign's content limits, with Explicit mode on.
  static const campaignMessage =
      "This campaign's story model refused an Explicit mode turn before, so "
      'replies may be declined. You can still play, choose another model, or '
      "set a fallback for refusals in the campaign's model settings.";

  final RefusalFlagStore store;
  final String provider;
  final String model;
  final String message;

  @override
  State<RefusalFlagNotice> createState() => _RefusalFlagNoticeState();
}

class _RefusalFlagNoticeState extends State<RefusalFlagNotice> {
  bool _clearing = false;

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_changed);
    unawaited(widget.store.load());
  }

  @override
  void didUpdateWidget(RefusalFlagNotice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.store != widget.store) {
      oldWidget.store.removeListener(_changed);
      widget.store.addListener(_changed);
      unawaited(widget.store.load());
    }
  }

  @override
  void dispose() {
    widget.store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _clear() async {
    setState(() => _clearing = true);
    await widget.store.clear(widget.provider, widget.model);
    if (mounted) setState(() => _clearing = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.store.isFlagged(widget.provider, widget.model)) {
      return const SizedBox.shrink();
    }
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Refused Explicit mode warning',
      child: Padding(
        padding: const EdgeInsets.only(top: StorybookSpacing.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber,
                  size: 18,
                  semanticLabel: 'Warning',
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: StorybookSpacing.small),
                Expanded(
                  child: Text(
                    widget.message,
                    key: const Key('refusal-flag-message'),
                  ),
                ),
              ],
            ),
            TextButton(
              key: const Key('refusal-flag-clear'),
              onPressed: _clearing ? null : _clear,
              child: Text(_clearing ? 'Clearing...' : 'Clear flag'),
            ),
          ],
        ),
      ),
    );
  }
}
