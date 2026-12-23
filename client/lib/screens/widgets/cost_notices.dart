// The notices about what may cost the player money (#1059): provider costs
// on the Providers page, and data rates before a download. Each has a
// "Don't show this again" box that saves the choice and closes it.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/settings/notice_store.dart';

/// Gives the screens below it the [NoticeStore]. With no scope above, as in
/// widget tests that open a screen directly, no notice is shown.
class NoticeScope extends InheritedWidget {
  const NoticeScope({required this.store, required super.child, super.key});

  final NoticeStore store;

  static NoticeStore? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<NoticeScope>()?.store;

  @override
  bool updateShouldNotify(NoticeScope oldWidget) => store != oldWidget.store;
}

/// Says that provider costs are the player's, and that using a provider
/// takes data, unless they hid the notice.
Future<void> showProviderCostNotice(BuildContext context) async {
  final store = NoticeScope.maybeOf(context);
  if (store == null || await store.isHidden(Notice.providerCosts)) return;
  if (!context.mounted) return;
  await showDialog<void>(
    context: context,
    builder: (context) => _NoticeDialog(
      key: const Key('provider-cost-notice'),
      title: 'Provider and data costs are yours',
      message:
          'AI providers can charge for what you use. You are responsible '
          'for your own costs and for monitoring your usage. AzeRPG takes '
          'no responsibility for them.\n\n'
          'Every prompt sent to a provider uses data. Carrier data rates '
          'may apply.',
      store: store,
      notice: Notice.providerCosts,
      actions: [
        TextButton(
          key: const Key('notice-close'),
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

/// Whether to start a download: true at once when the player hid the data
/// rate notice, else what they answer it. Ticking the box is a yes.
Future<bool> confirmDownload(BuildContext context) async {
  final store = NoticeScope.maybeOf(context);
  if (store == null || await store.isHidden(Notice.dataRates)) return true;
  if (!context.mounted) return false;
  final proceed = await showDialog<bool>(
    context: context,
    builder: (context) => _NoticeDialog(
      key: const Key('data-rate-notice'),
      title: 'Data rates may apply',
      message:
          'This downloads over your internet connection. Carrier data rates '
          'may apply.',
      store: store,
      notice: Notice.dataRates,
      dismissedWith: true,
      actions: [
        TextButton(
          key: const Key('notice-cancel'),
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('notice-continue'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  return proceed ?? false;
}

class _NoticeDialog extends StatelessWidget {
  const _NoticeDialog({
    required this.title,
    required this.message,
    required this.store,
    required this.notice,
    required this.actions,
    this.dismissedWith,
    super.key,
  });

  final String title;
  final String message;
  final NoticeStore store;
  final Notice notice;
  final List<Widget> actions;

  /// What the dialog returns when the box closes it.
  final bool? dismissedWith;

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(title),
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        CheckboxListTile(
          key: const Key('notice-hide'),
          value: false,
          onChanged: (_) {
            unawaited(store.hide(notice));
            Navigator.of(context).pop(dismissedWith);
          },
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text("Don't show this again"),
        ),
      ],
    ),
    actions: actions,
  );
}
