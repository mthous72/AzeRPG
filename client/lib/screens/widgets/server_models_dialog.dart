import 'package:material_ui/material_ui.dart';

import '../../theme/storybook_theme.dart';

/// The model IDs in a custom provider's "Model IDs" box: one per line or
/// comma, trimmed, blanks dropped.
List<String> parseModelIds(String text) => [
      for (final line in text.split(RegExp(r'[\n,]')))
        if (line.trim().isNotEmpty) line.trim(),
    ];

/// Picks a custom provider's models from those its server lists (#702).
/// Pops the chosen IDs with the default first, or null when cancelled.
///
/// IDs already in the box start ticked, including ones the server does not
/// list, so applying the dialog never drops them.
class ServerModelsDialog extends StatefulWidget {
  const ServerModelsDialog({
    super.key,
    required this.serverModels,
    required this.current,
  });

  final List<String> serverModels;

  /// The IDs in the box now; the first is the default.
  final List<String> current;

  @override
  State<ServerModelsDialog> createState() => _ServerModelsDialogState();
}

class _ServerModelsDialogState extends State<ServerModelsDialog> {
  final _query = TextEditingController();
  late final List<String> _all = [
    ...widget.serverModels,
    for (final id in widget.current)
      if (!widget.serverModels.contains(id)) id,
  ];
  late final Set<String> _ticked = {...widget.current};
  late String? _default = widget.current.isEmpty ? null : widget.current.first;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _toggle(String id, bool on) {
    setState(() {
      if (on) {
        _ticked.add(id);
        _default ??= id;
      } else {
        _ticked.remove(id);
        if (_default == id) {
          _default = _all.where(_ticked.contains).firstOrNull;
        }
      }
    });
  }

  List<String> get _result => [
        if (_default case final d?) d,
        for (final id in _all)
          if (_ticked.contains(id) && id != _default) id,
      ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final query = _query.text.trim().toLowerCase();
    final matches = [
      for (final id in _all)
        if (query.isEmpty || id.toLowerCase().contains(query)) id,
    ];
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 680),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            StorybookSpacing.page,
            StorybookSpacing.page,
            StorybookSpacing.page,
            StorybookSpacing.small,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The heading and search scroll with the list, so the picker
              // fits a phone at large text (#340).
              Flexible(
                child: CustomScrollView(
                  shrinkWrap: true,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Choose models',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: StorybookSpacing.medium),
                          TextField(
                            key: const Key('server-models-search'),
                            controller: _query,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Search models',
                              prefixIcon: Icon(Icons.search),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.serverModels.length} models on the '
                            'server, ${_ticked.length} chosen. Tap the star '
                            'to make a model the default.',
                            key: const Key('server-models-count'),
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    SliverList.builder(
                      itemCount: matches.length,
                      itemBuilder: (context, index) {
                        final id = matches[index];
                        final ticked = _ticked.contains(id);
                        final isDefault = id == _default;
                        return CheckboxListTile(
                          key: ValueKey('server-model-$id'),
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(id),
                          subtitle: widget.serverModels.contains(id)
                              ? null
                              : const Text('Not on the server'),
                          value: ticked,
                          onChanged: (on) => _toggle(id, on ?? false),
                          secondary: ticked
                              ? IconButton(
                                  key: ValueKey('server-model-default-$id'),
                                  tooltip: isDefault
                                      ? 'Default model'
                                      : 'Make $id the default',
                                  icon: Icon(
                                    isDefault ? Icons.star : Icons.star_border,
                                  ),
                                  onPressed: () =>
                                      setState(() => _default = id),
                                )
                              : null,
                        );
                      },
                    ),
                    if (matches.isEmpty)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(StorybookSpacing.small),
                          child: Text('No models match the search.'),
                        ),
                      ),
                  ],
                ),
              ),
              Wrap(
                alignment: WrapAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    key: const Key('server-models-apply'),
                    onPressed: _ticked.isEmpty
                        ? null
                        : () => Navigator.of(context).pop(_result),
                    child: const Text('Use these models'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
