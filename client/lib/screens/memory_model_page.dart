import 'package:material_ui/material_ui.dart';

import '../services/memory/meaning_search.dart';
import '../theme/storybook_theme.dart';
import 'widgets/meaning_memory_settings.dart';

/// Tools › Memory enhancement (#1092): that section of Settings by itself,
/// also opened by the home screen's banner.
class MemoryModelPage extends StatelessWidget {
  const MemoryModelPage({required this.search, super.key});

  final MeaningSearch search;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Memory enhancement')),
    body: ListView(
      padding: const EdgeInsets.all(StorybookSpacing.medium),
      children: [MeaningMemorySettings(search: search)],
    ),
  );
}
