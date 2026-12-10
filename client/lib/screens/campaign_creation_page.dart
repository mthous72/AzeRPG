import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show CampaignType;
import '../services/campaigns/campaign_store.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/character_generator.dart';
import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/user_messages.dart';
import 'character_setup_page.dart';
import 'widgets/campaign_type_choice.dart';
import 'widgets/content_limits_editor.dart';
import 'widgets/play_style_choice.dart';
import 'widgets/messages.dart';

export '../services/characters/character_card.dart' show CharacterRole;
export 'character_setup_page.dart';

class CampaignCreationPage extends StatefulWidget {
  const CampaignCreationPage(
      {required this.campaignStore,
      required this.onCreated,
      this.characterGenerator,
      this.cardRepairer,
      this.playStyles = false,
      this.contentLimits = false,
      super.key});

  final CampaignStore campaignStore;
  final ValueChanged<CampaignSummary> onCreated;

  /// Passed to each [CharacterSetupPage]; null hides "Generate with LLM".
  final CharacterGenerator? characterGenerator;

  /// Passed to each [CharacterSetupPage]; null hides "Suggest fixes".
  final CardRepairer? cardRepairer;

  /// Whether the player chooses the campaign's type and play style. The
  /// backend has neither, so the web build hides the choices and plays
  /// adventures with rules.
  final bool playStyles;

  /// Whether the player may set the campaign's content limits. The backend
  /// has none, so the web build hides them.
  final bool contentLimits;

  @override
  State<CampaignCreationPage> createState() => _CampaignCreationPageState();
}

class _CampaignCreationPageState extends State<CampaignCreationPage> {
  final _title = TextEditingController();
  final _premise = TextEditingController();
  final Map<CharacterRole, SavedCharacter> _characters = {};
  String _campaignType = CampaignType.adventure;
  String _playStyle = PlayStyle.rules;

  /// The limits the player set, or null when they left them alone: then
  /// none are stored and only the adults-only rule applies.
  ContentLimits? _limits;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _premise.dispose();
    super.dispose();
  }

  Future<void> _setup(CharacterRole role) async {
    final character = await Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
          builder: (_) => CharacterSetupPage(
              campaignStore: widget.campaignStore,
              role: role,
              generator: widget.characterGenerator,
              repairer: widget.cardRepairer,
              narrative: _playStyle == PlayStyle.narrative)),
    );
    if (character != null && mounted) {
      setState(() => _characters[role] = character);
    }
  }

  Future<void> _create() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Enter a campaign title.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final campaign = await widget.campaignStore.createCampaign(
        title: _title.text.trim(),
        premise: _premise.text.trim(),
        userCharacterId: _characters[CharacterRole.user]!.id,
        primaryNpcId: _characters[CharacterRole.npc]!.id,
        playStyle: _playStyle,
        contentLimits: _limits?.toJson(),
        campaignType: _campaignType,
      );
      if (mounted) widget.onCreated(campaign);
    } catch (error) {
      if (mounted) {
        setState(() =>
            _error = describeFailure('Could not create the campaign', error));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('New campaign')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Campaign title')),
          TextField(
              controller: _premise,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Premise')),
          if (widget.playStyles)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: CampaignTypeChoice(
                  value: _campaignType,
                  enabled: !_saving,
                  // A relationship is usually played as a story alone, so
                  // choosing one also picks Narrative; the player can
                  // still change the play style.
                  onChanged: (type) => setState(() {
                        _campaignType = type;
                        if (type == CampaignType.relationship) {
                          _playStyle = PlayStyle.narrative;
                        }
                      })),
            ),
          if (widget.playStyles)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: PlayStyleChoice(
                  value: _playStyle,
                  enabled: !_saving,
                  onChanged: (style) => setState(() => _playStyle = style)),
            ),
          if (widget.contentLimits)
            ExpansionTile(
              key: const Key('content-limits-section'),
              tilePadding: EdgeInsets.zero,
              title: const Text('Content limits'),
              subtitle: Text(_limits == null ? 'Not set' : 'Set'),
              children: [
                ContentLimitsEditor(
                    value: _limits ?? const ContentLimits(),
                    enabled: !_saving,
                    onChanged: (limits) => setState(() => _limits = limits)),
              ],
            ),
          for (final role in CharacterRole.values)
            ListTile(
              title: Text(role.label),
              subtitle: Text(
                  _characters[role]?.name ?? 'Create or import a character'),
              trailing: OutlinedButton(
                  onPressed: _saving ? null : () => _setup(role),
                  child: Text(
                      _characters.containsKey(role) ? 'Change' : 'Set up')),
            ),
          if (_error case final error?) ErrorText(error),
          FilledButton(
              onPressed: _saving || _characters.length != 2 ? null : _create,
              child: Text(_saving ? 'Creating…' : 'Create and play')),
        ]),
      );
}
