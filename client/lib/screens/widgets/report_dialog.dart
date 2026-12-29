import 'package:material_ui/material_ui.dart';

import '../../services/reports/reply_report.dart';
import '../../services/reports/reply_report_service.dart' show ReportOutcome;
import '../../theme/storybook_theme.dart';

/// What the player filled in.
typedef ReportForm = ({ReportReason reason, String note, bool includeReply});

/// Asks why the player reports a reply (#656); null when they cancel.
///
/// [hasReply] offers to include the reply's text, off to begin with: it may
/// be private story text. [sends] is whether this build can send reports.
/// With [picture], it is about a created picture (#1395), and the text
/// offered is its prompt: the picture itself is never sent.
Future<ReportForm?> showReportDialog(
  BuildContext context, {
  required bool hasReply,
  required bool sends,
  bool picture = false,
}) => showDialog<ReportForm>(
  context: context,
  builder: (_) =>
      _ReportDialog(hasReply: hasReply, sends: sends, picture: picture),
);

class _ReportDialog extends StatefulWidget {
  const _ReportDialog({
    required this.hasReply,
    required this.sends,
    required this.picture,
  }) : super(key: const ValueKey('report-dialog'));

  final bool picture;
  final bool hasReply;
  final bool sends;

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  final _note = TextEditingController();
  ReportReason? _reason;
  bool _includeReply = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reason = _reason;
    return AlertDialog(
      scrollable: true,
      title: Text(
        widget.picture
            ? 'Report this picture'
            : widget.hasReply
            ? 'Report this reply'
            : 'Report a problem',
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RadioGroup<ReportReason>(
            groupValue: reason,
            onChanged: (value) => setState(() => _reason = value),
            child: Column(
              children: [
                for (final each in ReportReason.values)
                  RadioListTile<ReportReason>(
                    key: Key('report-reason-${each.code}'),
                    contentPadding: EdgeInsets.zero,
                    value: each,
                    title: Text(each.label),
                  ),
              ],
            ),
          ),
          const SizedBox(height: StorybookSpacing.small),
          TextField(
            key: const Key('report-note'),
            controller: _note,
            maxLength: maxReportNote,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Note (optional)'),
          ),
          if (widget.hasReply)
            CheckboxListTile(
              key: const Key('report-include-reply'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _includeReply,
              onChanged: (value) =>
                  setState(() => _includeReply = value ?? false),
              title: Text(
                widget.picture
                    ? 'Include the prompt'
                    : 'Include the reply text',
              ),
              subtitle: Text(
                widget.picture
                    ? 'It helps to see what went wrong. It describes your '
                          'character. The picture itself is not sent.'
                    : 'It helps to see what went wrong. It may hold private '
                          'story text.',
              ),
            ),
          const SizedBox(height: StorybookSpacing.small),
          Text(
            widget.sends
                ? "This goes to AzeRPG's developer: the reason, your note, "
                      'the app version, your kind of device, and the provider '
                      'and model. Your keys and the rest of your story are '
                      'not sent. Reports are deleted after 90 days.'
                : 'This is kept on your device, under Tools › Reports. This '
                      'build of AzeRPG has nowhere to send it.',
            key: const Key('report-privacy'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('report-send'),
          onPressed: reason == null
              ? null
              : () => Navigator.of(context).pop((
                  reason: reason,
                  note: _note.text,
                  includeReply: _includeReply,
                )),
          child: Text(widget.sends ? 'Send report' : 'Save report'),
        ),
      ],
    );
  }
}

/// What the player is told after a report.
String reportOutcomeMessage(ReportOutcome outcome) => switch (outcome) {
  ReportOutcome.sent => 'Report sent. Thank you.',
  ReportOutcome.waiting =>
    'Report saved. It is sent the next time AzeRPG starts online.',
  ReportOutcome.kept => 'Report saved on this device, under Tools › Reports.',
  ReportOutcome.failed => 'The report could not be saved or sent. Try again.',
};
