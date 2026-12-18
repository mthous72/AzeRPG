// What the usage log says (#967): the most common screens, controls and
// three-step paths, with the log to copy out.
import 'package:material_ui/material_ui.dart';

import '../services/usage/usage_log.dart';
import '../services/usage/usage_summary.dart';
import '../theme/storybook_theme.dart';
import 'widgets/usage_log_notice.dart';

class UsageLogPage extends StatefulWidget {
  const UsageLogPage({required this.log, super.key});

  final UsageLogStore log;

  @override
  State<UsageLogPage> createState() => _UsageLogPageState();
}

class _UsageLogPageState extends State<UsageLogPage> {
  late final Future<List<UsageEvent>> _events = widget.log.events();

  void _copied(String what) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('$what copied')));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Usage log')),
    body: FutureBuilder<List<UsageEvent>>(
      future: _events,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final events = snapshot.data ?? const <UsageEvent>[];
        final summary = UsageSummary.of(events);
        final text = Theme.of(context).textTheme;
        return ListView(
          key: const Key('usage-log-view'),
          padding: const EdgeInsets.all(StorybookSpacing.medium),
          children: [
            if (summary.isEmpty)
              const Text('Nothing recorded yet.')
            else ...[
              Text(
                '${summary.events} inputs in ${summary.sessions} launches',
                style: text.bodySmall,
              ),
              _Section('Screens opened most', summary.screens),
              _Section('Controls used most', summary.controls),
              _Section('Steps that repeat most', summary.paths),
            ],
            const SizedBox(height: StorybookSpacing.medium),
            Wrap(
              spacing: StorybookSpacing.small,
              children: [
                FilledButton(
                  key: const Key('usage-copy-summary'),
                  onPressed: summary.isEmpty
                      ? null
                      : () async {
                          await copyUsageText(summary.toText());
                          if (mounted) _copied('Summary');
                        },
                  child: const Text('Copy summary'),
                ),
                OutlinedButton(
                  key: const Key('usage-copy-csv'),
                  onPressed: summary.isEmpty
                      ? null
                      : () async {
                          await copyUsageText(usageEventsCsv(events));
                          if (mounted) _copied('Log');
                        },
                  child: const Text('Copy the whole log (CSV)'),
                ),
              ],
            ),
          ],
        );
      },
    ),
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.rows);

  final String title;
  final List<(String, int)> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: StorybookSpacing.medium),
      Text(title, style: Theme.of(context).textTheme.titleMedium),
      if (rows.isEmpty) const Text('None yet'),
      for (final (name, count) in rows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text('$count×  $name'),
        ),
    ],
  );
}
