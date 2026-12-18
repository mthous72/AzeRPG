import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/settings/first_use_store.dart';
import 'campaign_cast_page.dart';
import 'npc_state_page.dart';
import 'widgets/characters_view.dart';
import 'widgets/new_dot.dart';

/// The tabs of the Characters hub (#954).
enum CharactersHubTab {
  /// The characters' sheets, read-only.
  sheets,

  /// The campaign's other NPCs.
  roster,

  /// What the player may know of the main NPC.
  mainNpc,
}

/// One screen for the campaign's characters (#954), with a tab for each
/// view that used to have its own toolbar entry: the characters' sheets
/// (read-only, #514), the campaign NPC roster (#436, #551) and the main
/// NPC's state (goals, memories, relationship; #648). A tab is left out
/// when its service is missing. The tabs are the existing pages without
/// the book around them, so each works as it did.
///
/// A tab's New dot clears when the tab is opened once.
class CharactersHubPage extends StatefulWidget {
  const CharactersHubPage({
    required this.campaignId,
    this.characters,
    this.cast,
    this.npcState,
    this.advancedFeatures = true,
    this.firstUse,
    this.initial = CharactersHubTab.sheets,
    this.actionFor,
    this.onSheetsShown,
    super.key,
  });

  final String campaignId;

  /// The sheets tab's data; null leaves the tab out.
  final CharactersController? characters;

  /// The roster tab's service; null leaves the tab out.
  final CampaignCastService? cast;

  /// The main NPC tab's service; null leaves the tab out.
  final NpcStateService? npcState;
  final bool advancedFeatures;
  final FirstUseStore? firstUse;

  /// The tab shown first; the first present tab when it is left out.
  final CharactersHubTab initial;

  /// Each character's header action on the sheets tab, such as Edit (#515).
  final Widget? Function(PlayCharacter character)? actionFor;

  /// Called when the sheets tab is shown again after another tab, so the
  /// caller can reload what the roster changed.
  final VoidCallback? onSheetsShown;

  @override
  State<CharactersHubPage> createState() => _CharactersHubPageState();
}

class _CharactersHubPageState extends State<CharactersHubPage>
    with SingleTickerProviderStateMixin {
  late final List<CharactersHubTab> _tabs = [
    if (widget.characters != null) CharactersHubTab.sheets,
    if (widget.cast != null) CharactersHubTab.roster,
    if (widget.npcState != null) CharactersHubTab.mainNpc,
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
    final characters = widget.characters;
    if (characters != null && !characters.hasLoaded) {
      unawaited(characters.refresh());
    }
    _markOpened(_controller.index);
  }

  void _changed() {
    if (_controller.indexIsChanging) return;
    _markOpened(_controller.index);
    if (_tabs[_controller.index] == CharactersHubTab.sheets) {
      widget.onSheetsShown?.call();
    }
  }

  String? _dotOf(CharactersHubTab tab) => switch (tab) {
    CharactersHubTab.sheets => null,
    CharactersHubTab.roster => NewDotIds.hubRoster,
    CharactersHubTab.mainNpc => NewDotIds.hubMainNpc,
  };

  void _markOpened(int index) {
    if (_tabs.isEmpty) return;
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

  String _label(CharactersHubTab tab) => switch (tab) {
    CharactersHubTab.sheets => 'Sheets',
    CharactersHubTab.roster => 'NPC roster',
    CharactersHubTab.mainNpc => 'Main NPC',
  };

  Key _key(CharactersHubTab tab) => switch (tab) {
    CharactersHubTab.sheets => const Key('hub-tab-sheets'),
    CharactersHubTab.roster => const Key('hub-tab-roster'),
    CharactersHubTab.mainNpc => const Key('hub-tab-main-npc'),
  };

  Widget _tabLabel(CharactersHubTab tab) {
    final text = Text(_label(tab));
    final id = _dotOf(tab);
    final store = widget.firstUse;
    return id == null || store == null
        ? text
        : NewDot(store: store, id: id, child: text);
  }

  Widget _body(CharactersHubTab tab) => switch (tab) {
    CharactersHubTab.sheets => KeyedSubtree(
      key: const Key('characters-view'),
      child: CharactersView(
        controller: widget.characters!,
        onClose: () => Navigator.of(context).pop(),
        actionFor: widget.actionFor,
        showHeader: false,
      ),
    ),
    CharactersHubTab.roster => CampaignCastPage(
      campaignId: widget.campaignId,
      cast: widget.cast!,
      advancedFeatures: widget.advancedFeatures,
      embedded: true,
    ),
    CharactersHubTab.mainNpc => NpcStatePage(
      campaignId: widget.campaignId,
      npcState: widget.npcState!,
      embedded: true,
    ),
  };

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Characters', key: Key('hub-title')),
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
    body: _tabs.isEmpty
        ? const SizedBox.shrink()
        : TabBarView(
            controller: _controller,
            children: [for (final tab in _tabs) _body(tab)],
          ),
  );
}
