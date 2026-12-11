import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show CampaignType;
import '../services/campaigns/campaign_store.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/character_generator.dart';
import '../services/characters/card_greetings.dart';
import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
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
      this.advancedFeatures = true,
      super.key});

  final CampaignStore campaignStore;
  final ValueChanged<CampaignSummary> onCreated;

  /// Passed to each [CharacterSetupPage]; null hides "Generate with LLM".
  final CharacterGenerator? characterGenerator;

  /// Passed to each [CharacterSetupPage]; null hides "Suggest fixes".
  final CardRepairer? cardRepairer;

  /// Whether the player chooses the campaign's type and play style. The app
  /// always offers them; false makes an adventure played with rules.
  final bool playStyles;

  /// Whether the player may set the campaign's content limits. The app
  /// always offers them.
  final bool contentLimits;

  /// Whether the advanced features are shown (#430, ADR-013). The full app
  /// by default. Simple mode passes false; the simple-mode tickets decide
  /// what it hides. Passed to each [CharacterSetupPage].
  final bool advancedFeatures;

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

  /// Which of the primary NPC card's greetings opens the campaign (an index
  /// into `cardGreetings`), or null when the card offers no choice.
  int? _greeting;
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
              narrative: _playStyle == PlayStyle.narrative,
              advancedFeatures: widget.advancedFeatures)),
    );
    if (character != null && mounted) {
      setState(() {
        _characters[role] = character;
        // A new NPC brings its own greetings: start from its first one.
        if (role == CharacterRole.npc) {
          final options = _greetingOptions(cardGreetings(character.json));
          _greeting = options.length < 2 ? null : options.first;
        }
      });
    }
  }

  /// The indexes of [greetings] that are not blank.
  static List<int> _greetingOptions(List<String> greetings) => [
        for (var index = 0; index < greetings.length; index++)
          if (greetings[index].trim().isNotEmpty) index,
      ];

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
        openingGreeting: _greeting,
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

  /// The choice of the primary NPC card's opening greeting, or null when the
  /// card has fewer than two greetings.
  Widget? _greetingChoice() {
    final npc = _characters[CharacterRole.npc];
    if (npc == null) return null;
    final greetings = cardGreetings(npc.json);
    final options = _greetingOptions(greetings);
    if (options.length < 2) return null;
    final userName = _characters[CharacterRole.user]?.name ?? 'your character';
    return Column(
      key: const Key('opening-greeting'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: StorybookSpacing.medium),
          child: Text('Opening greeting'),
        ),
        Text("Your story starts with this greeting from ${npc.name}'s card."),
        for (final index in options)
          ListTile(
            key: Key('opening-greeting-$index'),
            leading: Icon(_greeting == index
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked),
            title: Text(index == 0 ? 'Greeting' : 'Alternate $index'),
            subtitle: Text(
                fillCardMacros(greetings[index],
                    npcName: npc.name, userName: userName),
                maxLines: 4,
                overflow: TextOverflow.ellipsis),
            selected: _greeting == index,
            onTap: _saving ? null : () => setState(() => _greeting = index),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => OpenBook.pages(
        title: 'New campaign',
        // The campaign's details on the left page; its cast and Create on
        // the right. On one page the cast follows the details.
        left: [
          TextField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Campaign title')),
          TextField(
              controller: _premise,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Premise')),
          if (widget.playStyles)
            Padding(
              padding: const EdgeInsets.only(top: StorybookSpacing.medium),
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
              padding:
                  const EdgeInsets.symmetric(vertical: StorybookSpacing.medium),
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
        ],
        right: [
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
          if (_greetingChoice() case final choice?) choice,
          if (_error case final error?) ErrorText(error),
          FilledButton(
              onPressed: _saving || _characters.length != 2 ? null : _create,
              child: Text(_saving ? 'Creating…' : 'Create and play')),
        ],
      );
}
