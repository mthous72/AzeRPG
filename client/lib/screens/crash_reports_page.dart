import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/crash/crash_reports.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'widgets/messages.dart';

/// The crash reports kept on the device, newest first, to read, copy or
/// clear. Nothing on this screen sends them anywhere.
class CrashReportsPage extends StatefulWidget {
  const CrashReportsPage({required this.store, super.key});

  final CrashReportStore store;

  @override
  State<CrashReportsPage> createState() => _CrashReportsPageState();
}

class _CrashReportsPageState extends State<CrashReportsPage> {
  List<CrashReport>? _reports;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final reports = await widget.store.load();
    if (mounted) setState(() => _reports = reports);
  }

  Future<void> _copy(CrashReport report) async {
    await Clipboard.setData(ClipboardData(text: report.text));
    if (!mounted) return;
    context.showMessage('Crash report copied.');
  }

  Future<void> _clear() async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear crash reports?'),
        content: const Text('Every crash report on this device is removed.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep')),
          TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Clear')),
        ],
      ),
    );
    if (clear != true || !mounted) return;
    await widget.store.clear();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final reports = _reports;
    return OpenBook.pages(
      title: 'Crash reports',
      actions: [
        IconButton(
          key: const Key('crash-reports-clear'),
          tooltip: 'Clear crash reports',
          onPressed: reports == null || reports.isEmpty ? null : _clear,
          icon: const Icon(Icons.delete_outline),
        ),
      ],
      left: const [
        Text('AzeRPG keeps a report on this device when something goes '
            'wrong. A report holds the kind of error and where in the '
            'app it happened, never your keys, characters or story. '
            'Nothing is sent: copy a report to share it.'),
        // Separates the intro from the reports when they share one page.
        SizedBox(height: StorybookSpacing.page),
      ],
      right: reports == null
          ? const [Center(child: CircularProgressIndicator())]
          : [
              if (reports.isEmpty)
                const Text('No crash reports.', key: Key('crash-reports-none')),
              for (final (index, report) in reports.indexed)
                Card(
                  child: ExpansionTile(
                    key: Key('crash-report-$index'),
                    title: Text(report.errorType),
                    subtitle: Text('${report.time} · ${report.kind}'),
                    childrenPadding:
                        const EdgeInsets.all(StorybookSpacing.medium),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SelectableText(report.text,
                          style: Theme.of(context).textTheme.code),
                      const SizedBox(height: StorybookSpacing.small),
                      TextButton.icon(
                        key: Key('crash-report-copy-$index'),
                        onPressed: () => _copy(report),
                        icon: const Icon(Icons.copy),
                        label: const Text('Copy report'),
                      ),
                    ],
                  ),
                ),
            ],
    );
  }
}
