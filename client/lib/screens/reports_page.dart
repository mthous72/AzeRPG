import 'dart:async';

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/app_build.dart';
import '../services/ids.dart';
import '../services/reports/reply_report.dart';
import '../services/reports/reply_report_service.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/messages.dart';
import 'widgets/report_dialog.dart';

/// The player's reports of AI replies (#656), newest first, to read, copy,
/// send again or delete. A problem with anything else a model wrote, such as
/// an outline or a character, is reported from here.
class ReportsPage extends StatefulWidget {
  const ReportsPage({required this.reports, super.key});

  final ReplyReportService reports;

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  /// The report being sent again.
  String? _sending;

  @override
  void initState() {
    super.initState();
    unawaited(widget.reports.load());
  }

  Future<void> _report() async {
    final form = await showReportDialog(
      context,
      hasReply: false,
      sends: widget.reports.canSend,
    );
    if (form == null || !mounted) return;
    final outcome = await widget.reports.submit(
      ReplyReport.of(
        id: newUuid(),
        time: DateTime.now(),
        reason: form.reason,
        note: form.note,
        app: appVersionLabel(),
        platform: defaultTargetPlatform.name,
      ),
    );
    if (mounted) context.showMessage(reportOutcomeMessage(outcome));
  }

  Future<void> _copy(ReplyReport report) async {
    await Clipboard.setData(ClipboardData(text: report.text));
    if (mounted) context.showMessage('Report copied.');
  }

  Future<void> _send(ReplyReport report) async {
    setState(() => _sending = report.id);
    final sent = await widget.reports.resend(report.id);
    if (!mounted) return;
    setState(() => _sending = null);
    context.showMessage(
      sent
          ? reportOutcomeMessage(ReportOutcome.sent)
          : 'The report could not be sent. Check your connection and try '
                'again.',
    );
  }

  Future<void> _delete(ReplyReport report) async {
    final delete = await confirm(
      context,
      dialogKey: const ValueKey('delete-report'),
      title: 'Delete this report?',
      message: report.sent
          ? 'It is removed from this device. The copy the developer has is '
                'deleted after 90 days.'
          : 'It is removed from this device and not sent.',
      confirmLabel: 'Delete',
      confirmKey: const Key('confirm-delete-report'),
      cancelLabel: 'Keep',
    );
    if (delete) await widget.reports.remove(report.id);
  }

  String _status(ReplyReport report) => report.sent
      ? 'Sent'
      : widget.reports.canSend && !report.refused
      ? 'Waiting to be sent'
      : 'On this device only';

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.reports,
    builder: (context, _) {
      final reports = widget.reports.reports;
      return OpenBook.pages(
        title: 'Reports',
        left: [
          Text(
            'Tell the developer about something the AI wrote that was '
            'offensive, not allowed or broken. In a story, use the flag under '
            'a reply. For anything else, such as an outline or a character, '
            'report it here.'
            '${widget.reports.canSend ? '' : ' This build of AzeRPG has '
                      'nowhere to send reports: copy one to share it.'}',
          ),
          const SizedBox(height: StorybookSpacing.medium),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: FilledButton.tonalIcon(
              key: const Key('report-something'),
              onPressed: _report,
              icon: const Icon(Icons.outlined_flag),
              label: const Text('Report a problem'),
            ),
          ),
          // Separates the intro from the list when they share one page.
          const SizedBox(height: StorybookSpacing.page),
        ],
        right: [
          if (reports.isEmpty)
            const Text('No reports yet.', key: Key('reports-none')),
          for (final (index, report) in reports.indexed)
            Card(
              key: ValueKey(report.id),
              child: ExpansionTile(
                key: Key('report-$index'),
                title: Text(report.reason.label),
                subtitle: Text('${report.time} · ${_status(report)}'),
                childrenPadding: const EdgeInsets.all(StorybookSpacing.medium),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(report.text),
                  const SizedBox(height: StorybookSpacing.small),
                  Wrap(
                    spacing: StorybookSpacing.small,
                    children: [
                      if (!report.sent && widget.reports.canSend)
                        TextButton.icon(
                          key: Key('report-resend-$index'),
                          onPressed: _sending == null
                              ? () => _send(report)
                              : null,
                          icon: const Icon(Icons.send),
                          label: const Text('Send now'),
                        ),
                      TextButton.icon(
                        key: Key('report-copy-$index'),
                        onPressed: () => _copy(report),
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy'),
                      ),
                      TextButton.icon(
                        key: Key('report-delete-$index'),
                        onPressed: () => _delete(report),
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      );
    },
  );
}
