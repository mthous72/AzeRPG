import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/conversation/conversation_controller.dart';
import '../services/journal/journal_service.dart';
import '../services/outlines/outline_service.dart';
import '../services/settings/first_use_store.dart';
import '../theme/storybook_theme.dart';
import 'journal_page.dart';
import 'outline_review_page.dart';
import 'widgets/new_dot.dart';

/// The tabs of the Story page (#955).
enum StoryTab {
  /// The story so far, and any recap notice.
  recap,

  /// The campaign's timeline.
  journal,

  /// The campaign outline.
  outline,
}

/// One page for the story of a campaign (#955), with a tab for each view
/// that used to have its own toolbar entry: the recap (#419), the journal
/// (#240) and the campaign outline. Journal and Outline are left out when
/// their service is missing, and in Simple mode. The tabs are the existing
/// pages without the book around them, so each works as it did.
///
/// A tab's New dot clears when the tab is opened once.
class StoryPage extends StatefulWidget {
  const StoryPage({
    required this.campaignId,
    required this.controller,
    this.journal,
    this.outlines,
    this.firstUse,
    this.initial = StoryTab.recap,
    super.key,
  });

  final String campaignId;

  /// Holds the recap and its notice, and changes while a turn plays.
  final ConversationController controller;

  /// The journal tab's service; null leaves the tab out.
  final JournalService? journal;

  /// The outline tab's service; null leaves the tab out.
  final OutlineService? outlines;
  final FirstUseStore? firstUse;

  /// The tab shown first; Recap when it is left out.
  final StoryTab initial;

  @override
  State<StoryPage> createState() => _StoryPageState();
}

class _StoryPageState extends State<StoryPage>
    with SingleTickerProviderStateMixin {
  late final List<StoryTab> _tabs = [
    StoryTab.recap,
    if (widget.journal != null) StoryTab.journal,
    if (widget.outlines != null) StoryTab.outline,
  ];
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    final start = _tabs.indexOf(widget.initial);
    _controller = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: start < 0 ? 0 : start,
    )..addListener(_changed);
    _markOpened(_controller.index);
  }

  void _changed() {
    if (_controller.indexIsChanging) return;
    _markOpened(_controller.index);
  }

  String? _dotOf(StoryTab tab) => switch (tab) {
    StoryTab.recap => null,
    StoryTab.journal => NewDotIds.storyJournal,
    StoryTab.outline => NewDotIds.storyOutline,
  };

  void _markOpened(int index) {
    final id = _dotOf(_tabs[index]);
    if (id != null) unawaited(widget.firstUse?.markOpened(id));
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  String _label(StoryTab tab) => switch (tab) {
    StoryTab.recap => 'Recap',
    StoryTab.journal => 'Journal',
    StoryTab.outline => 'Outline',
  };

  Key _key(StoryTab tab) => switch (tab) {
    StoryTab.recap => const Key('story-tab-recap'),
    StoryTab.journal => const Key('story-tab-journal'),
    StoryTab.outline => const Key('story-tab-outline'),
  };

  Widget _tabLabel(StoryTab tab) {
    final text = Text(_label(tab));
    final id = _dotOf(tab);
    final store = widget.firstUse;
    return id == null || store == null
        ? text
        : NewDot(store: store, id: id, child: text);
  }

  Widget _body(StoryTab tab) => switch (tab) {
    StoryTab.recap => _RecapTab(controller: widget.controller),
    StoryTab.journal => JournalPage(
      campaignId: widget.campaignId,
      journal: widget.journal!,
      embedded: true,
    ),
    StoryTab.outline => OutlineReviewPage(
      campaignId: widget.campaignId,
      outlines: widget.outlines!,
      embedded: true,
    ),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      leading: IconButton(
        key: const Key('close-recap'),
        tooltip: 'Close',
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: const Text('The story so far', key: Key('story-title')),
      bottom: _tabs.length < 2
          ? null
          : TabBar(
              controller: _controller,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                for (final tab in _tabs)
                  Tab(key: _key(tab), child: _tabLabel(tab)),
              ],
            ),
    ),
    body: TabBarView(
      controller: _controller,
      children: [for (final tab in _tabs) _body(tab)],
    ),
  );
}

/// The recap and its notice. The body scrolls and follows the controller.
class _RecapTab extends StatelessWidget {
  const _RecapTab({required this.controller});

  final ConversationController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final textTheme = Theme.of(context).textTheme;
      final notice = controller.recapNotice;
      final recap = controller.recap;
      return SingleChildScrollView(
        key: const Key('recap-scroll'),
        padding: const EdgeInsets.all(StorybookSpacing.page),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (notice != null) ...[
              Row(
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: StorybookSpacing.small),
                  Expanded(
                    child: Text(
                      notice,
                      key: const Key('recap-notice'),
                      style: textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: StorybookSpacing.medium),
            ],
            if (recap.isNotEmpty)
              // The recap starts with its own label, such as "Offline
              // recap" (#387).
              Text(recap, key: const Key('recap'))
            else if (notice == null)
              // Journal and Outline keep the button enabled with no recap.
              const Text('No recap yet.', key: Key('recap-empty')),
          ],
        ),
      );
    },
  );
}
