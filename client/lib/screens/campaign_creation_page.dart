import 'dart:async';

import '../services/picked_file.dart';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show
        CampaignType,
        EngineRules,
        NewPlaces,
        RelationshipBand,
        maxCampaignNpcs;
import '../services/campaigns/campaign_fill_failure.dart';
import '../services/campaigns/campaign_fill_generator.dart';
import '../services/campaigns/campaign_store.dart';
import '../services/campaigns/campaign_title.dart';
import '../engine/engine.dart'
    show RelationshipKind, characterAge, isMinor, romanceProblem;
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/character_generator.dart';
import '../services/characters/lorebook_suggester.dart';
import '../services/characters/relationship_suggester.dart';
import '../services/characters/card_character_service.dart';
import '../services/characters/card_greetings.dart';
import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_copies.dart';
import '../services/characters/character_import_service.dart';
import '../services/characters/character_library_service.dart';
import '../services/characters/saved_from.dart';
import '../services/context_fit.dart' show cardTokensOf;
import '../services/json_coerce.dart';
import '../services/model_router.dart' show ModelContext;
import '../services/user_messages.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'character_setup_page.dart';
import 'widgets/campaign_expandable_field.dart';
import 'widgets/campaign_fill_review.dart';
import 'widgets/campaign_type_choice.dart';
import 'widgets/new_places_field.dart';
import 'widgets/cards_context_note.dart';
import 'widgets/content_limits_editor.dart';
import 'widgets/discard_changes_dialog.dart';
import 'widgets/draft_character_store.dart';
import 'widgets/engine_rules_editor.dart';
import 'widgets/favorite_star.dart';
import 'widgets/house_rules_field.dart';
import 'widgets/picker_dialog.dart';
import 'widgets/play_style_choice.dart';
import '../services/campaigns/relationship_kind_service.dart';
import '../services/campaigns/relationship_pace_service.dart';
import '../services/starter_characters/starter_character_ids.dart';
import 'widgets/relationship_kind_choice.dart';
import 'widgets/relationship_pace_choice.dart';
import 'widgets/relationship_start_choice.dart';
import 'widgets/messages.dart';
import 'widgets/new_campaign_model.dart';

export '../services/characters/character_card.dart' show CharacterRole;
export 'character_setup_page.dart';

/// Maps the selected opening greeting to the campaign fields. A promoted
/// NPC-only card is the player card, so its greeting uses the user field.
({int? openingGreeting, int? openingUserGreeting}) campaignGreetingArguments({
  required bool hasPlayer,
  OpeningGreetingChoice? choice,
}) => (
  openingGreeting: hasPlayer && choice != null && !choice.fromUser
      ? choice.index
      : null,
  openingUserGreeting: choice != null && (hasPlayer ? choice.fromUser : true)
      ? choice.index
      : null,
);

/// Creates a campaign and opens it.
///
/// With [advancedFeatures] on, the player sets the title, premise, type,
/// play style, content limits, either character and the opening greeting.
/// Off, a campaign is made from cards (#432): the player imports their
/// character and any number of NPCs, up to `maxCampaignNpcs`, and plays.
/// The first NPC is the main NPC and the others join the cast; with none,
/// the campaign has no main NPC. It is played as a story alone, titled
/// from the cards' names (see `defaultCampaignTitle`): an adventure, or
/// with a main NPC a relationship when the player says how the NPC feels
/// about them (#648). An imported main NPC's card may pre-fill that choice
/// with a [relationshipSuggester] (#667).
class CampaignCreationPage extends StatefulWidget {
  const CampaignCreationPage({
    required this.campaignStore,
    required this.onCreated,
    this.characterGenerator,
    this.cardRepairer,
    this.playStyles = false,
    this.importCardOnOpen = false,
    this.contentLimits = false,
    this.explicitMode,
    this.advancedFeatures = true,
    this.pickFile,
    this.lorebookSuggester,
    this.cardCharacters,
    this.relationshipSuggester,
    this.storyModel,
    this.models,
    this.defaultHouseRules,
    this.defaultEngineRules,
    this.defaultNewPlaces,
    this.fillGenerator,
    this.library,
    this.relationshipKind,
    this.relationshipPace,
    super.key,
  });

  /// What kind of relationship it is (#1146); null leaves it out.
  final RelationshipKindService? relationshipKind;

  /// Saves the pace chosen for a relationship (#1050); null offers none.
  final RelationshipPaceService? relationshipPace;

  final CampaignStore campaignStore;
  final ValueChanged<CampaignSummary> onCreated;

  /// Passed to each [CharacterSetupPage]; null hides "Generate with LLM".
  final CharacterGenerator? characterGenerator;

  /// Passed to each [CharacterSetupPage]; null hides "Suggest fixes".
  final CardRepairer? cardRepairer;

  /// Whether the player chooses the campaign's type and play style. The app
  /// always offers them; false makes an adventure played with rules.
  final bool playStyles;

  /// Asks for the player's character card as soon as the page opens
  /// (#1165).
  final bool importCardOnOpen;

  /// Whether the player may set the campaign's content limits. The app
  /// always offers them.
  final bool contentLimits;

  /// The Explicit mode sub-menu's 18+ confirmation (#676), in a build that
  /// offers it; null hides the sub-menu.
  final ExplicitModeStore? explicitMode;

  /// Whether the advanced features are shown (#430, ADR-013). The full app
  /// by default. Simple mode passes false; the simple-mode tickets decide
  /// what it hides. Passed to each [CharacterSetupPage].
  final bool advancedFeatures;

  /// Picks a card file for each import with Advanced features off; the
  /// platform's file picker by default. Passed to each
  /// [CharacterSetupPage], for tests.
  final Future<PickedFile?> Function()? pickFile;

  /// Passed to each [CharacterSetupPage]; null ticks no lorebook places
  /// (#356), as in offline mode.
  final LorebookSuggester? lorebookSuggester;

  /// Passed to each [CharacterSetupPage] that imports a card: saves the
  /// characters the card describes to the library (#785). Null hides it.
  final CardCharacterService? cardCharacters;

  /// With Advanced features off: suggests how the main NPC feels about the
  /// player from their imported card (#667), which pre-fills the
  /// Relationship choice until the player changes it. Null, as in offline
  /// mode, or a failed or unreadable reply: the choice stays Off.
  final RelationshipSuggester? relationshipSuggester;

  /// Finds the story model a new campaign plays with (the default models),
  /// with its name and context, without asking the network (#531). With
  /// it, a note says when the player character's and main NPC's cards take
  /// more than half that context. Null, as in offline mode: no note.
  final Future<ModelContext?> Function()? storyModel;

  /// Offers a story model for this campaign (#1024). Null hides it.
  final NewCampaignModels? models;

  /// Reads the default house rules (#670), which fill the House rules box
  /// when the page opens; the player may edit or clear them. Null, or with
  /// Advanced features off: the box starts empty.
  final Future<String> Function()? defaultHouseRules;

  /// Reads the default engine rules (#683), which a D&D 5e campaign's
  /// Engine rules start from; the player may change them. Null, or with
  /// Advanced features off: the 5e rules.
  final Future<EngineRules> Function()? defaultEngineRules;

  /// Reads the default for the **New places** setting (#806): a [NewPlaces]
  /// word. Null: a new campaign asks. With Advanced features off the
  /// setting is hidden and places are added automatically.
  final Future<String> Function()? defaultNewPlaces;

  /// Expands a field and fills in the rest from the cards (#718), on a tap
  /// only, never on Create. Null, as in offline mode: no Expand and no Fill
  /// in the rest; Clear still shows.
  final CampaignFillGenerator? fillGenerator;

  /// The characters saved on this device (#736). With it, each character
  /// button first offers the saved characters of its role not already in
  /// this campaign, then a new one. Null, or none to offer: the button
  /// imports or sets up a new character, as before.
  final CharacterLibraryService? library;

  @override
  State<CampaignCreationPage> createState() => _CampaignCreationPageState();
}

class _CampaignCreationPageState extends State<CampaignCreationPage> {
  final _title = TextEditingController();
  final _premise = TextEditingController();

  /// The campaign's opening story and tone and world rules (#718), stored in
  /// its prompt settings at Create.
  final _storyTone = TextEditingController();
  final _worldRules = TextEditingController();

  /// The campaign's house rules (#670), with Advanced features on only.
  final _houseRules = TextEditingController();

  /// The default house rules the box was filled with, so they alone do not
  /// count as a change.
  String _defaultHouseRules = '';

  @override
  void initState() {
    super.initState();
    // Load the defaults now, before the section is opened.
    _model;
    if (widget.defaultHouseRules case final load?
        when widget.advancedFeatures) {
      unawaited(_fillHouseRules(load));
    }
    if (widget.defaultEngineRules case final load?
        when widget.advancedFeatures) {
      unawaited(_fillEngineRules(load));
    }
    if (widget.defaultNewPlaces case final load? when _asksAboutPlaces) {
      unawaited(_fillNewPlaces(load));
    }
    if (widget.importCardOnOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_importCharacter());
      });
    }
  }

  Future<void> _fillNewPlaces(Future<String> Function() load) async {
    final String value;
    try {
      value = await load();
    } catch (_) {
      return;
    }
    // Not over a change the player made meanwhile.
    if (!mounted ||
        !NewPlaces.values.contains(value) ||
        _newPlaces != _defaultNewPlaces) {
      return;
    }
    setState(() {
      _defaultNewPlaces = value;
      _newPlaces = value;
    });
  }

  Future<void> _fillEngineRules(Future<EngineRules> Function() load) async {
    final EngineRules rules;
    try {
      rules = await load();
    } catch (_) {
      return;
    }
    // Not over a change the player made meanwhile.
    if (!mounted || rules.isStandard || !_engineRules.isStandard) return;
    setState(() {
      _defaultEngineRules = rules;
      _engineRules = rules;
    });
  }

  /// The engine rules the new campaign stores (#670, #806): the 5e rules
  /// only for that play style, and the New places choice with Advanced
  /// features on. Null when nothing differs from the defaults, so the row
  /// stays as one made before engine rules.
  Map<String, dynamic>? _engineRulesToStore() {
    final rules =
        (_playStyle == PlayStyle.rules ? _engineRules : EngineRules.standard)
            .copyWith(
              newPlaces: _asksAboutPlaces ? _newPlaces : NewPlaces.auto,
            );
    return rules.isStandard ? null : rules.toJson();
  }

  Future<void> _fillHouseRules(Future<String> Function() load) async {
    final String rules;
    try {
      rules = await load();
    } catch (_) {
      return;
    }
    // Not over anything the player typed meanwhile.
    if (!mounted || rules.isEmpty || _houseRules.text.isNotEmpty) return;
    setState(() {
      _defaultHouseRules = rules;
      _houseRules.text = rules;
    });
  }

  final Map<CharacterRole, SavedCharacter> _characters = {};

  /// The type the player chose or accepted from Fill in the rest, or null
  /// for the default.
  String? _pickedType;

  /// A relationship by default (#1067) once both characters are chosen,
  /// which it needs; with fewer, or where no type is offered, an adventure.
  String get _campaignType => widget.playStyles && _characters.length == 2
      ? _pickedType ?? CampaignType.relationship
      : CampaignType.adventure;

  /// Whether the player chose the type or the relationship start themselves
  /// (#718): the defaults count as empty, so Fill in the rest may suggest
  /// them, and a choice is never replaced.
  bool _typeChosen = false;
  bool _startChosen = false;

  /// The play style the player chose, or null for the type's default.
  String? _pickedPlayStyle;

  /// A relationship is usually played as a story alone, so it is Story (no
  /// dice) by default, and an adventure D&D 5e.
  String get _playStyle =>
      _pickedPlayStyle ??
      (_campaignType == CampaignType.relationship
          ? PlayStyle.narrative
          : PlayStyle.rules);

  /// Sets the type. A relationship also goes back to its default play style,
  /// Story (no dice); the player can still change it.
  void _pickType(String type) {
    _pickedType = type;
    if (type == CampaignType.relationship) {
      if (_pickedPlayStyle == PlayStyle.rules) _pickedPlayStyle = null;
    } else {
      _relationshipStart = RelationshipBand.uncertain;
    }
  }

  /// The D&D 5e campaign's engine rules (#670), with Advanced features on;
  /// the default engine rules (#683), or the 5e rules, unless the player
  /// changed them. A Story (no dice)
  /// campaign stores none.
  EngineRules _engineRules = EngineRules.standard;

  /// The default engine rules the section started from (#683), so they
  /// alone do not count as a change.
  EngineRules _defaultEngineRules = EngineRules.standard;

  /// What the campaign does with new places (#806): new campaigns ask, as
  /// the default says, with Advanced features on; Simple mode adds them.
  late String _newPlaces = _asksAboutPlaces ? NewPlaces.ask : NewPlaces.auto;

  /// Whether the New places setting is offered: only where the play style
  /// and the map are (Advanced features). Simple mode adds places itself.
  bool get _asksAboutPlaces => widget.playStyles && widget.advancedFeatures;

  /// The default the setting started from, so it alone is not a change.
  late String _defaultNewPlaces = _newPlaces;

  /// Where a relationship campaign's relationship starts (#648), with
  /// Advanced features on: Strangers unless the player chose otherwise.
  String _relationshipStart = RelationshipBand.uncertain;
  String _pace = RelationshipPace.steady;
  String _kind = RelationshipKind.open;

  /// With Advanced features off: how the main NPC feels about the player
  /// character (#648), or null for Off, an adventure. Strangers by default
  /// (#1067); used only with an NPC.
  String? _feeling = RelationshipBand.uncertain;

  /// Whether the player chose [_feeling] themselves: a suggestion from the
  /// card (#667) never replaces their choice.
  bool _feelingChosen = false;

  /// Whether [_feeling] is the card's suggestion (#667), which the choice
  /// notes.
  bool _feelingSuggested = false;

  /// The limits the player set, or null when they left them alone: then
  /// none are stored and only the adults-only rule applies.
  ContentLimits? _limits;

  /// The greeting the player picked to open the campaign, from the primary
  /// NPC's card or their own (#477), or null for the first one offered.
  /// Cleared when a character changes.
  OpeningGreetingChoice? _greeting;
  bool _saving = false;
  String? _error;

  /// With Advanced features off: the NPCs imported, the main NPC first.
  final List<SavedCharacter> _npcs = [];

  /// With Advanced features on: the NPCs who join the main NPC's cast
  /// (#1021).
  final List<SavedCharacter> _otherNpcs = [];

  /// The story model chosen for this campaign (#1024).
  late final _model = switch (widget.models) {
    final models? => NewCampaignModelChoice(models),
    null => null,
  };

  /// Whether the advanced form can take other NPCs: they join a main NPC,
  /// which is stored only beside the player's own character.
  bool get _takesOtherNpcs => _characters.length == 2;

  /// The IDs of the chosen characters edited on this page (#736). Their
  /// cards become the campaign's own copies at Create or Play; the saved
  /// characters are never written.
  final Set<String> _edited = {};

  /// The text fields, for rebuilding the leave check as they change.
  late final _typed = Listenable.merge([
    _title,
    _premise,
    _storyTone,
    _worldRules,
    _houseRules,
    ?_model?.form.edits,
  ]);

  /// Whether any choice differs from how the page opened (#537).
  bool get _isDirty =>
      _title.text.isNotEmpty ||
      _premise.text.isNotEmpty ||
      _storyTone.text.isNotEmpty ||
      _worldRules.text.isNotEmpty ||
      _houseRules.text != _defaultHouseRules ||
      _characters.isNotEmpty ||
      _npcs.isNotEmpty ||
      _campaignType != CampaignType.adventure ||
      _playStyle != PlayStyle.rules ||
      _engineRules != _defaultEngineRules ||
      _newPlaces != _defaultNewPlaces ||
      _relationshipStart != RelationshipBand.uncertain ||
      _feelingChosen ||
      _pace != RelationshipPace.steady ||
      _kind != RelationshipKind.open ||
      _limits != null ||
      _greeting != null ||
      (_model?.isChanged ?? false);

  /// Asks before leaving a campaign not yet created (#537); Discard leaves.
  Future<void> _confirmLeave() async {
    if (await confirmDiscardChanges(context, 'this new campaign') && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _model?.dispose();
    _title.dispose();
    _premise.dispose();
    _storyTone.dispose();
    _worldRules.dispose();
    _houseRules.dispose();
    for (final controller in _suggestions.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _setup(CharacterRole role) async {
    final character = await _obtain(role);
    if (character != null && mounted) {
      setState(() {
        _forget(_characters[role]);
        _characters[role] = character;
        // A new card brings its own greetings: start from the first one.
        _greeting = null;
      });
    }
  }

  Future<void> _addOtherNpc() async {
    final npc = await _obtain(CharacterRole.npc);
    if (npc == null || !mounted) return;
    setState(() {
      _error = _clash(npc);
      if (_error == null && _otherNpcs.length < maxCampaignNpcs - 1) {
        _otherNpcs.add(npc);
      }
    });
  }

  void _removeOtherNpc(int index) {
    setState(() {
      _forget(_otherNpcs.removeAt(index));
      _error = null;
    });
  }

  /// A character of [role] with Advanced features on: a saved one, or one
  /// from the character step. Null when the player cancelled.
  Future<SavedCharacter?> _obtain(CharacterRole role) async {
    final choice = await _chooseSaved(role, 'Create or import a new one');
    if (choice == null || !mounted) return null;
    return choice is SavedCharacter
        ? choice
        : await Navigator.of(context).push<SavedCharacter>(
            MaterialPageRoute(
              builder: (_) => CharacterSetupPage(
                campaignStore: widget.campaignStore,
                role: role,
                generator: widget.characterGenerator,
                repairer: widget.cardRepairer,
                lorebookSuggester: widget.lorebookSuggester,
                cardCharacters: widget.cardCharacters,
                narrative: _playStyle == PlayStyle.narrative,
                advancedFeatures: widget.advancedFeatures,
              ),
            ),
          );
  }

  /// The main NPC: the one set up, or with Advanced features off the first
  /// imported.
  SavedCharacter? get _mainNpc => widget.advancedFeatures
      ? _characters[CharacterRole.npc]
      : _npcs.firstOrNull;

  /// The note when the chosen cards are large for the story model (#531),
  /// or null when no card is chosen or there is no [storyModel].
  Widget? _cardsNote() {
    final model = widget.storyModel;
    final user = _characters[CharacterRole.user];
    final npc = _mainNpc;
    if (model == null || (user == null && npc == null)) return null;
    final choice = _model;
    final router = choice?.models.router;
    return CardsContextNote(
      cardTokens: cardTokensOf([user?.json, npc?.json]),
      model: choice == null || router == null
          ? model
          : () => choice.isChanged
                ? router.turnsModelContext(choice.settings)
                : model(),
      changes: choice?.form.edits,
    );
  }

  /// The greetings the cards offer to open with (#477).
  List<OpeningGreetingChoice> get _greetingChoices => openingGreetingChoices(
    user: _characters[CharacterRole.user]?.json,
    npc: _mainNpc?.json,
  );

  /// The greeting that opens the campaign when the cards offer a choice:
  /// the player's pick, else the first offered. Null with fewer than two,
  /// so nothing is stored and the campaign opens with the one there is.
  OpeningGreetingChoice? get _chosenGreeting {
    final choices = _greetingChoices;
    if (choices.length < 2) return null;
    return choices.contains(_greeting) ? _greeting : choices.first;
  }

  // ---- Expand and Fill in the rest (#718) ----

  /// The suggestions "Fill in the rest" made, by field, for the review.
  /// Nothing reaches the form until Accept, and nothing is saved before
  /// Create.
  final Map<CampaignField, TextEditingController> _suggestions = {};
  String? _suggestedType;
  String? _suggestedStart;
  bool _filling = false;
  String? _fillMessage;
  VoidCallback? _retry;

  /// Counts the reviews, so a reply that comes after Discard or Accept is
  /// dropped.
  int _fillGeneration = 0;

  /// Counts each suggestion's regenerates (by [CampaignField], or `'type'`),
  /// so a reply that comes after a Clear or a newer request is dropped.
  final Map<Object, int> _regenerateTokens = {};
  final Set<Object> _regenerating = {};

  static const _typeKey = 'type';

  TextEditingController _controllerOf(CampaignField field) => switch (field) {
    CampaignField.title => _title,
    CampaignField.premise => _premise,
    CampaignField.storyTone => _storyTone,
    CampaignField.worldRules => _worldRules,
    _ => throw ArgumentError.value(field, 'field', 'Not a text field'),
  };

  /// The text fields the page shows: story and tone and world rules come
  /// with the other advanced choices.
  bool _showsField(CampaignField field) => switch (field) {
    CampaignField.title || CampaignField.premise => true,
    CampaignField.storyTone || CampaignField.worldRules => widget.playStyles,
    _ => false,
  };

  /// The cards the model reads. A lone NPC card is promoted to the player's
  /// on Create (#717), so it is sent as the player's.
  List<Map<String, dynamic>> _fillCards() {
    final user = _characters[CharacterRole.user];
    final npc = _characters[CharacterRole.npc];
    return [
      if (user != null) {...user.json, 'role': 'user'},
      if (npc != null) {...npc.json, 'role': user == null ? 'user' : 'npc'},
    ];
  }

  /// The form as the model must treat it: any non-empty value is the
  /// player's. The type counts only once chosen; with fewer than two
  /// characters (or no type choice) it is fixed to an adventure, so a
  /// relationship and its start are never requested. The play style is
  /// outside Fill in the rest, so it is always sent as it stands.
  Map<CampaignField, String> _fillFields({
    Map<CampaignField, String> override = const {},
  }) {
    final both = _characters.length == 2;
    return {
      CampaignField.title: _title.text,
      CampaignField.premise: _premise.text,
      CampaignField.storyTone: _storyTone.text,
      CampaignField.worldRules: _worldRules.text,
      if (!widget.playStyles || !both)
        CampaignField.campaignType: CampaignType.adventure
      else if (_typeChosen)
        CampaignField.campaignType: _campaignType,
      if (_startChosen) CampaignField.relationshipStart: _relationshipStart,
      CampaignField.playStyle: _playStyle,
      ...override,
    };
  }

  Future<String> Function(String)? _expander(CampaignField field) {
    final generator = widget.fillGenerator;
    if (generator == null) return null;
    return (text) => generator.suggest(
      field,
      cards: _fillCards(),
      fields: _fillFields(override: {field: text}),
    );
  }

  Widget _expandable(
    CampaignField field,
    String id,
    String label, {
    int minLines = 1,
    int maxLines = 5,
  }) => CampaignExpandableField(
    controller: _controllerOf(field),
    label: label,
    id: id,
    expand: _expander(field),
    enabled: !_saving,
    minLines: minLines,
    maxLines: maxLines,
  );

  /// Shows [error] as the fill message and keeps [retry] for its button (#720).
  /// Nothing the player typed is touched.
  void _fillFailure(Object error, String action, VoidCallback retry) {
    _fillMessage = campaignFillFailureMessage(error, action: action);
    _retry = campaignFillFailureRetryable(error) ? retry : null;
  }

  bool get _canFill =>
      widget.fillGenerator != null &&
      !_saving &&
      !_filling &&
      _characters.isNotEmpty;

  /// Disposes [controller] once the frame that stops using it is done.
  void _disposeLater(TextEditingController controller) {
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  /// Whether Fill in the rest has anything to ask for, as the generator
  /// decides it: a blank field, or a start that is not for an adventure.
  bool _hasFillTargets(Map<CampaignField, String> fields) {
    final adventure =
        fields[CampaignField.campaignType]?.trim() == CampaignType.adventure;
    return CampaignField.newCampaignFields.any(
      (field) =>
          !campaignFieldHasPlayerText(fields[field] ?? '') &&
          !(adventure && field == CampaignField.relationshipStart),
    );
  }

  Future<void> _fill() async {
    final generator = widget.fillGenerator;
    if (generator == null || !_canFill) return;
    final generation = _fillGeneration;
    final fields = _fillFields();
    final cards = _fillCards();
    final hasTargets = _hasFillTargets(fields);
    setState(() {
      _filling = true;
      _fillMessage = null;
      _retry = null;
    });
    try {
      final result = await generator.fillEmpty(cards: cards, fields: fields);
      if (!mounted || generation != _fillGeneration) return;
      setState(() {
        _addSuggestions(result);
        if (_hasReview) return;
        _fillMessage = result.isEmpty && !hasTargets
            ? 'Nothing to fill in. Every field has text.'
            : 'No usable suggestions came back. Try again.';
      });
    } catch (error) {
      if (!mounted || generation != _fillGeneration) return;
      setState(() => _fillFailure(error, 'Could not fill in the rest', _fill));
    } finally {
      if (mounted && generation == _fillGeneration) {
        setState(() => _filling = false);
      }
    }
  }

  bool get _hasReview =>
      _suggestions.isNotEmpty ||
      _suggestedType != null ||
      _suggestedStart != null;

  /// Adds the model's [result] to the review. A suggestion for something the
  /// player filled meanwhile, or already suggested, is skipped.
  void _addSuggestions(Map<CampaignField, String> result) {
    final both = _characters.length == 2;
    for (final MapEntry(key: field, value: value) in result.entries) {
      switch (field) {
        case CampaignField.title ||
            CampaignField.premise ||
            CampaignField.storyTone ||
            CampaignField.worldRules:
          if (_showsField(field) &&
              !_suggestions.containsKey(field) &&
              _controllerOf(field).text.trim().isEmpty) {
            _suggestions[field] = TextEditingController(text: value);
          }
        case CampaignField.campaignType:
          // Never over the player's choice, and a relationship needs both
          // characters.
          if (widget.playStyles &&
              !_typeChosen &&
              _suggestedType == null &&
              (value != CampaignType.relationship || both)) {
            _suggestedType = value;
          }
        case CampaignField.relationshipStart ||
            CampaignField.playStyle ||
            CampaignField.customInstructions:
          break;
      }
    }
    final type = _suggestedType ?? (_typeChosen ? _campaignType : null);
    if (type == CampaignType.relationship &&
        both &&
        !_startChosen &&
        _suggestedStart == null) {
      _suggestedStart = result[CampaignField.relationshipStart];
      if (_suggestedType != null) {
        _suggestedStart ??= RelationshipBand.uncertain;
      }
    }
  }

  /// Starts a regenerate of [key]; returns its token.
  int _beginRegenerate(Object key) {
    final token = (_regenerateTokens[key] ?? 0) + 1;
    _regenerateTokens[key] = token;
    _regenerating.add(key);
    _fillMessage = null;
    _retry = null;
    return token;
  }

  bool _current(Object key, int token, int generation) =>
      mounted &&
      generation == _fillGeneration &&
      _regenerateTokens[key] == token;

  Future<void> _regenerate(CampaignField field) async {
    final generator = widget.fillGenerator;
    final controller = _suggestions[field];
    if (generator == null || controller == null) return;
    final generation = _fillGeneration;
    late final int token;
    setState(() => token = _beginRegenerate(field));
    try {
      final text = await generator.suggest(
        field,
        cards: _fillCards(),
        fields: _fillFields(),
      );
      if (!_current(field, token, generation)) return;
      setState(() => controller.text = text);
    } catch (error) {
      if (!_current(field, token, generation)) return;
      setState(
        () => _fillFailure(
          error,
          'Could not regenerate',
          () => _regenerate(field),
        ),
      );
    } finally {
      if (_current(field, token, generation)) {
        setState(() => _regenerating.remove(field));
      }
    }
  }

  void _clearSuggestion(CampaignField field) {
    final controller = _suggestions.remove(field);
    if (controller == null) return;
    setState(() {
      _regenerateTokens[field] = (_regenerateTokens[field] ?? 0) + 1;
      _regenerating.remove(field);
    });
    _disposeLater(controller);
  }

  /// The type and start in the review: the suggested type, or else the
  /// player's own with only the start suggested.
  FillTypeSuggestion? get _typeSuggestion {
    final type =
        _suggestedType ?? (_suggestedStart == null ? null : _campaignType);
    if (type == null) return null;
    return FillTypeSuggestion(
      type: type,
      start: _suggestedStart ?? RelationshipBand.uncertain,
      typeEditable: _suggestedType != null,
      busy: _regenerating.contains(_typeKey),
    );
  }

  /// Regenerates the type, then for a relationship its start. A start that
  /// fails keeps the previous one.
  Future<void> _regenerateType() async {
    final generator = widget.fillGenerator;
    if (generator == null || _typeSuggestion == null) return;
    final generation = _fillGeneration;
    final typeSuggested = _suggestedType != null;
    late final int token;
    setState(() => token = _beginRegenerate(_typeKey));
    try {
      final type = typeSuggested
          ? await generator.suggest(
              CampaignField.campaignType,
              cards: _fillCards(),
              fields: _fillFields(),
            )
          : _campaignType;
      if (!_current(_typeKey, token, generation)) return;
      if (type == CampaignType.relationship && _characters.length != 2) {
        setState(
          () => _fillMessage =
              'A relationship needs both characters. Keeping what you have.',
        );
        return;
      }
      String? start;
      if (type == CampaignType.relationship) {
        try {
          start = await generator.suggest(
            CampaignField.relationshipStart,
            cards: _fillCards(),
            fields: _fillFields(
              override: {CampaignField.campaignType: CampaignType.relationship},
            ),
          );
        } catch (_) {
          start = null;
        }
        if (!_current(_typeKey, token, generation)) return;
      }
      setState(() {
        if (typeSuggested) _suggestedType = type;
        _suggestedStart = type != CampaignType.relationship
            ? null
            : start ?? _suggestedStart ?? RelationshipBand.uncertain;
      });
    } catch (error) {
      if (!_current(_typeKey, token, generation)) return;
      setState(
        () => _fillFailure(error, 'Could not regenerate', _regenerateType),
      );
    } finally {
      if (_current(_typeKey, token, generation)) {
        setState(() => _regenerating.remove(_typeKey));
      }
    }
  }

  void _clearType() => setState(() {
    _suggestedType = null;
    _suggestedStart = null;
    _regenerateTokens[_typeKey] = (_regenerateTokens[_typeKey] ?? 0) + 1;
    _regenerating.remove(_typeKey);
  });

  /// Ends the review: later replies are dropped.
  void _endReview() {
    _fillGeneration++;
    for (final controller in _suggestions.values) {
      _disposeLater(controller);
    }
    _suggestions.clear();
    _suggestedType = null;
    _suggestedStart = null;
    _regenerating.clear();
    _filling = false;
    _fillMessage = null;
    _retry = null;
  }

  void _discard() => setState(_endReview);

  /// Copies the suggestions into the form, each only where the player still
  /// has nothing: their own text and choices are never replaced. Nothing is
  /// saved until Create. An accepted type fills the form like a chosen one
  /// (a relationship is played as Narrative) but is not marked as the
  /// player's choice.
  void _accept() => setState(() {
    for (final MapEntry(key: field, value: suggestion)
        in _suggestions.entries) {
      final controller = _controllerOf(field);
      final text = suggestion.text.trim();
      if (controller.text.trim().isEmpty && text.isNotEmpty) {
        controller.text = text;
      }
    }
    final both = _characters.length == 2;
    final start = _suggestedStart;
    if (_suggestedType case final type? when !_typeChosen) {
      if (type == CampaignType.relationship && both) {
        _pickType(type);
        if (!_startChosen) {
          _relationshipStart = start ?? RelationshipBand.uncertain;
        }
      } else if (type == CampaignType.adventure) {
        _pickType(type);
      }
    } else if (start != null &&
        !_startChosen &&
        _campaignType == CampaignType.relationship &&
        both) {
      _relationshipStart = start;
    }
    _endReview();
  });

  Widget _fillButton() => Padding(
    padding: const EdgeInsets.only(top: StorybookSpacing.small),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Semantics(
            button: true,
            enabled: _canFill,
            label: 'Fill in the rest',
            onTap: _canFill ? _fill : null,
            child: ExcludeSemantics(
              child: FilledButton.tonal(
                key: const Key('campaign-fill-rest'),
                onPressed: _canFill ? _fill : null,
                child: _filling
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 8),
                          Text('Filling in…'),
                        ],
                      )
                    : const Text('Fill in the rest'),
              ),
            ),
          ),
        ),
        const SizedBox(height: StorybookSpacing.small),
        Text(
          'Writes the empty fields from your cards. Your own text is never replaced.',
          key: const Key('campaign-fill-help'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );

  Widget _fillReview() {
    const labels = {
      CampaignField.title: ('title', 'Campaign title', 1, 2),
      CampaignField.premise: ('premise', 'Premise', 1, 4),
      CampaignField.storyTone: ('story-tone', 'Story and tone', 1, 3),
      CampaignField.worldRules: ('world-rules', 'World rules', 1, 4),
    };
    final byId = {for (final field in labels.keys) labels[field]!.$1: field};
    return CampaignFillReview(
      enabled: !_saving,
      texts: [
        for (final field in labels.keys)
          if (_suggestions[field] case final controller?)
            FillTextSuggestion(
              id: labels[field]!.$1,
              label: labels[field]!.$2,
              controller: controller,
              busy: _regenerating.contains(field),
              minLines: labels[field]!.$3,
              maxLines: labels[field]!.$4,
            ),
      ],
      type: _typeSuggestion,
      onRegenerate: (id) => unawaited(_regenerate(byId[id]!)),
      onClear: (id) => _clearSuggestion(byId[id]!),
      onTypeChanged: (type) => setState(() {
        _suggestedType = type;
        _suggestedStart = type == CampaignType.relationship
            ? _suggestedStart ?? RelationshipBand.uncertain
            : null;
      }),
      onStartChanged: (band) => setState(() => _suggestedStart = band),
      onRegenerateType: () => unawaited(_regenerateType()),
      onClearType: _clearType,
      onAccept: _accept,
      onDiscard: _discard,
    );
  }

  Future<void> _create() async {
    if (_title.text.trim().isEmpty) {
      setState(() => _error = 'Enter a campaign title.');
      return;
    }
    if (_model?.validate() case final problem?) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final greeting = _chosenGreeting;
    final user = _characters[CharacterRole.user];
    final npc = _characters[CharacterRole.npc];
    // The campaign schema has one required character slot. A lone NPC card
    // is promoted to that sole story character; no primary NPC is stored, so
    // the narrator supplies everyone else (#717).
    final sole = user ?? npc;
    final hasBothCharacters = user != null && npc != null;
    final greetingArguments = campaignGreetingArguments(
      hasPlayer: user != null,
      choice: greeting,
    );
    try {
      final campaign = await widget.campaignStore.createCampaign(
        title: _title.text.trim(),
        premise: _premise.text.trim(),
        userCharacterId: sole!.id,
        primaryNpcId: user == null ? null : npc?.id,
        additionalNpcIds: [
          if (hasBothCharacters)
            for (final other in _otherNpcs) other.id,
        ],
        playStyle: _playStyle,
        contentLimits: _limits?.toJson(),
        campaignType: _campaignType,
        openingGreeting: greetingArguments.openingGreeting,
        openingUserGreeting: greetingArguments.openingUserGreeting,
        houseRules: _houseRules.text,
        engineRules: _engineRulesToStore(),
        relationshipStart: _campaignType == CampaignType.relationship
            ? _relationshipStart
            : RelationshipBand.uncertain,
        storyTone: _storyTone.text.trim(),
        worldRules: _worldRules.text.trim(),
        characterCopies: _copies,
      );
      if (!mounted) return;
      // Before the campaign opens, so its opening uses the model.
      await NewCampaignModelChoice.applyOrTell(context, _model, campaign.id);
      if (mounted && _campaignType == CampaignType.relationship) {
        await saveKindOrTell(
          context,
          widget.relationshipKind,
          campaign.id,
          _playableKind,
        );
        if (!mounted) return;
        await savePaceOrTell(
          context,
          widget.relationshipPace,
          campaign.id,
          _pace,
        );
      }
      if (mounted) widget.onCreated(campaign);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = describeFailure('Could not create the campaign', error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static int? _npcGreeting(OpeningGreetingChoice? greeting) =>
      greeting == null || greeting.fromUser ? null : greeting.index;

  static int? _userGreeting(OpeningGreetingChoice? greeting) =>
      greeting != null && greeting.fromUser ? greeting.index : null;

  /// The choice of the greeting that opens the campaign, from the main NPC's
  /// card or the player's (#477), or null when the cards offer fewer than
  /// two greetings.
  Widget? _greetingChoice() {
    final chosen = _chosenGreeting;
    if (chosen == null) return null;
    final user = _characters[CharacterRole.user];
    final npc = _mainNpc;
    final choices = _greetingChoices;
    final userName = user?.name ?? 'your character';
    // Headings only when both cards offer greetings.
    final both =
        choices.any((choice) => choice.fromUser) &&
        choices.any((choice) => !choice.fromUser);
    final cards = {
      false: npc == null ? const <String>[] : cardGreetings(npc.json),
      true: user == null ? const <String>[] : cardGreetings(user.json),
    };
    return Column(
      key: const Key('opening-greeting'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: StorybookSpacing.medium),
          child: Text('Opening greeting'),
        ),
        const Text(
          'Your story opens with this greeting, retold by the '
          'narrator.',
        ),
        for (final (position, choice) in choices.indexed) ...[
          if (both &&
              (position == 0 ||
                  choices[position - 1].fromUser != choice.fromUser))
            Padding(
              padding: const EdgeInsets.only(top: StorybookSpacing.small),
              child: Text(
                choice.fromUser
                    ? 'From your card ($userName)'
                    : "From ${npc?.name}'s card",
                key: Key(
                  choice.fromUser
                      ? 'opening-greeting-user-card'
                      : 'opening-greeting-npc-card',
                ),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
          ListTile(
            key: Key(
              choice.fromUser
                  ? 'opening-greeting-user-${choice.index}'
                  : 'opening-greeting-${choice.index}',
            ),
            leading: Icon(
              chosen == choice
                  ? Icons.radio_button_checked
                  : Icons.radio_button_unchecked,
            ),
            title: Text(
              choice.index == 0 ? 'Greeting' : 'Alternate ${choice.index}',
            ),
            subtitle: Text(
              fillGreetingMacros(
                cards[choice.fromUser]![choice.index],
                fromUser: choice.fromUser,
                userName: userName,
                npcName: npc?.name,
              ),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            selected: chosen == choice,
            onTap: _saving ? null : () => setState(() => _greeting = choice),
          ),
        ],
      ],
    );
  }

  /// Imports a card for [role] with Advanced features off: the import-only
  /// character step (#433), for a story alone. Returns the saved character,
  /// or null when the player cancelled.
  /// With a [CampaignCreationPage.library], a saved character may be
  /// chosen instead (#736).
  Future<SavedCharacter?> _import(CharacterRole role) async {
    final choice = await _chooseSaved(role, 'Import a new card');
    if (choice is SavedCharacter) return choice;
    if (choice == null || !mounted) return null;
    return Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
        builder: (_) => CharacterSetupPage(
          campaignStore: widget.campaignStore,
          role: role,
          narrative: true,
          advancedFeatures: false,
          lorebookSuggester: widget.lorebookSuggester,
          cardCharacters: widget.cardCharacters,
          pickFile: widget.pickFile,
        ),
      ),
    );
  }

  /// Offers the saved characters of [role] (#736) that have a name and are
  /// not already in this campaign, under a first row, [newLabel], for a new
  /// one. Returns the saved character chosen, `true` for a new one, or null
  /// when cancelled. With no library, none to offer, or a library that
  /// cannot be read, returns `true` at once: the new-character step opens
  /// as before.
  Future<Object?> _chooseSaved(CharacterRole role, String newLabel) async {
    final library = widget.library;
    if (library == null) return true;
    final List<LibraryCharacter> saved;
    try {
      saved = await library.list();
    } catch (_) {
      return mounted ? true : null;
    }
    if (!mounted) return null;
    final picked = [..._characters.values, ..._npcs, ..._otherNpcs];
    final chosen = {for (final character in picked) character.id};
    // Each saved character once, and none that is a copy of one chosen
    // (#974).
    final candidates = distinctCharacters(
      [
        for (final entry in saved)
          if (entry.character.json['role'] == role.wire &&
              !isUnnamedCharacter(jsonText(entry.character.json['name'])) &&
              !chosen.contains(entry.id))
            entry.character,
      ],
      (character) => character.json,
      taken: [for (final character in picked) character.json],
    );
    if (candidates.isEmpty) return true;
    final player = role == CharacterRole.user;
    final noun = player ? 'characters' : 'NPCs';
    // The starred characters come first (#787).
    final favorites = library.favorites;
    await favorites?.load();
    if (!mounted) return null;
    bool isFavorite(SavedCharacter c) => favorites?.isFavorite(c.id) ?? false;
    return showDialog<Object>(
      context: context,
      builder: (context) => SearchablePickerDialog<SavedCharacter>(
        title: player ? 'Choose your character' : 'Choose an NPC',
        searchKey: const Key('saved-character-search'),
        searchLabel: 'Search saved $noun',
        noMatchesText: 'No saved $noun match the search.',
        note: Text('Saved $noun not already in this campaign.'),
        search: (query) {
          final needle = query.trim().toLowerCase();
          return favoritesFirst([
            for (final candidate in candidates)
              if (needle.isEmpty ||
                  candidate.name.toLowerCase().contains(needle))
                candidate,
          ], isFavorite);
        },
        rebuildOn: favorites,
        sectionOf: (candidate) =>
            isStarterCharacterId(candidate.id) && !isFavorite(candidate)
            ? starterCharactersHeading
            : favoriteSection(
                candidate,
                candidates,
                isFavorite,
                player ? 'All characters' : 'All NPCs',
              ),
        leadingRow: (context) => ListTile(
          key: const Key('saved-character-new'),
          title: Text(newLabel),
          onTap: () => Navigator.of(context).pop(true),
        ),
        tileBuilder: (context, candidate) => ListTile(
          key: Key('saved-character-${candidate.id}'),
          title: Text(candidate.name),
          // Tells a character saved from a campaign from the original.
          subtitle: switch (SavedFrom.of(candidate.json)) {
            final origin? => Text(origin.line),
            null => null,
          },
          trailing: favorites == null
              ? null
              : FavoriteStar(
                  favorites: favorites,
                  characterId: candidate.id,
                  name: candidate.name,
                ),
          onTap: () => Navigator.of(context).pop(candidate),
        ),
      ),
    );
  }

  /// The sentence that refuses [character] when another of the campaign's
  /// characters, other than [replacing], has its name without regard to
  /// case: the story could not tell them apart. Null when none does.
  String? _clash(SavedCharacter character, {SavedCharacter? replacing}) {
    final name = character.name.trim();
    final others = [..._characters.values, ..._npcs, ..._otherNpcs];
    for (final other in others) {
      if (identical(other, replacing)) continue;
      if (other.name.trim().toLowerCase() == name.toLowerCase()) {
        return CharacterImportService.nameTaken(name);
      }
    }
    return null;
  }

  Future<void> _importCharacter() async {
    final character = await _import(CharacterRole.user);
    if (character == null || !mounted) return;
    setState(() {
      _error = _clash(character, replacing: _characters[CharacterRole.user]);
      if (_error == null) {
        _forget(_characters[CharacterRole.user]);
        _characters[CharacterRole.user] = character;
        _greeting = null;
      }
    });
  }

  Future<void> _addNpc() async {
    final npc = await _import(CharacterRole.npc);
    if (npc == null || !mounted) return;
    setState(() {
      _error = _clash(npc);
      if (_error == null && _npcs.length < maxCampaignNpcs) {
        _npcs.add(npc);
        _greeting = null;
      }
    });
    if (identical(_npcs.firstOrNull, npc)) unawaited(_suggestFeeling(npc));
  }

  /// Drops the edit of [character], which has left the campaign.
  void _forget(SavedCharacter? character) {
    if (character != null) _edited.remove(character.id);
  }

  /// The campaign's own copies of the characters edited here (#736).
  Map<String, Map<String, dynamic>> get _copies => {
    for (final character in [..._characters.values, ..._npcs, ..._otherNpcs])
      if (_edited.contains(character.id)) character.id: character.json,
  };

  /// The chosen characters and the parts they play.
  List<(SavedCharacter, CharacterRole, String)> get _chosen => [
    for (final MapEntry(:key, :value) in _characters.entries)
      (value, key, key.label),
    for (final npc in [..._npcs, ..._otherNpcs])
      (npc, CharacterRole.npc, 'NPC'),
  ];

  /// Those with no age on their card, which keeps Explicit mode off (#1049).
  List<SceneMember> get _missingAges => [
    for (final (character, _, _) in _chosen)
      if (!isMinor(character.json) && characterAge(character.json) == null)
        SceneMember(id: character.id, name: character.name),
  ];

  Future<void> _addAge(SceneMember member) async {
    for (final (character, role, label) in _chosen) {
      if (character.id == member.id) {
        return _edit(character, role, roleLabel: label);
      }
    }
  }

  /// Edits [current], a chosen character, in the full character editor
  /// (#736). Saving changes only this new campaign's card: it is kept on
  /// the page and stored as the campaign's own copy at Create or Play, so
  /// the saved character is never written and no new one is saved.
  Future<void> _edit(
    SavedCharacter current,
    CharacterRole role, {
    required String roleLabel,
  }) async {
    final name = current.name.trim();
    final edited = await Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
        builder: (_) => CharacterSetupPage(
          campaignStore: DraftCharacterStore(
            widget.campaignStore,
            current.id,
            (card) => _clash(SavedCharacter(card), replacing: current),
          ),
          role: role,
          roleLabel: roleLabel,
          generator: widget.characterGenerator,
          repairer: widget.cardRepairer,
          lorebookSuggester: widget.lorebookSuggester,
          initial: current.json,
          narrative:
              !widget.advancedFeatures || _playStyle == PlayStyle.narrative,
          title: name.isEmpty ? 'Edit character' : 'Edit $name',
          attachLabel: 'Save character',
          advancedFeatures: widget.advancedFeatures,
        ),
      ),
    );
    if (edited == null || !mounted) return;
    setState(() {
      for (final MapEntry(:key, :value) in [..._characters.entries]) {
        if (identical(value, current)) _characters[key] = edited;
      }
      for (final npcs in [_npcs, _otherNpcs]) {
        final index = npcs.indexWhere((npc) => identical(npc, current));
        if (index >= 0) npcs[index] = edited;
      }
      _edited.add(edited.id);
      _error = null;
      // The edited card may bring other greetings.
      _greeting = null;
    });
  }

  /// A character row's [text] with an Edit button after it (#736), which
  /// wraps under the text on a narrow page instead of squeezing the row.
  Widget _withEdit(
    String text, {
    required Key key,
    required VoidCallback onEdit,
  }) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: StorybookSpacing.small,
    children: [
      Text(text),
      TextButton.icon(
        key: key,
        style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
        onPressed: _saving ? null : onEdit,
        icon: const Icon(Icons.edit_outlined, size: 18),
        label: const Text('Edit'),
      ),
    ],
  );

  /// Removes the NPC at [index]. When the main NPC goes, a feeling only
  /// suggested from their card goes too, and the next main NPC's card is
  /// read (#667); the player's own choice stays.
  void _removeNpc(int index) {
    setState(() {
      _forget(_npcs.removeAt(index));
      _error = null;
      _greeting = null;
      if (index == 0 && !_feelingChosen) {
        _feeling = RelationshipBand.uncertain;
        _feelingSuggested = false;
      }
    });
    final next = _npcs.firstOrNull;
    if (index == 0 && next != null) unawaited(_suggestFeeling(next));
  }

  /// Pre-fills how [npc], the main NPC, feels about the player from their
  /// imported card (#667), unless the player has chosen already. Asks no
  /// model for a character typed in or generated. A failed call or a reply
  /// that is not one of the fixed values leaves the choice as it is,
  /// silently: creation never waits on it.
  Future<void> _suggestFeeling(SavedCharacter npc) async {
    final suggester = widget.relationshipSuggester;
    if (suggester == null || _feelingChosen || !isImportedCard(npc.json)) {
      return;
    }
    RelationshipSuggestion? suggestion;
    try {
      suggestion = await suggester.suggest(
        npc.json,
        playerName: _characters[CharacterRole.user]?.name,
      );
    } catch (_) {
      return;
    }
    // Only for the NPC still main, while the player has not chosen and Play
    // has not been pressed: Play applies only what the player saw.
    if (!mounted ||
        suggestion == null ||
        _feelingChosen ||
        _saving ||
        !identical(_npcs.firstOrNull, npc)) {
      return;
    }
    final band = suggestion.band;
    setState(() {
      _feeling = band;
      _feelingSuggested = band != null;
    });
  }

  Future<void> _play() async {
    final user = _characters[CharacterRole.user];
    if (user == null) return;
    final greeting = _chosenGreeting;
    // How the main NPC feels about the player makes a relationship (#648);
    // Off, or no main NPC, an adventure as before.
    final feeling = _npcs.isEmpty ? null : _feeling;
    if (_model?.validate() case final problem?) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final campaign = await widget.campaignStore.createCampaign(
        title: defaultCampaignTitle(user.name, [
          for (final npc in _npcs) npc.name,
        ]),
        premise: '',
        userCharacterId: user.id,
        primaryNpcId: _npcs.firstOrNull?.id,
        additionalNpcIds: [for (final npc in _npcs.skip(1)) npc.id],
        playStyle: PlayStyle.narrative,
        campaignType: feeling == null
            ? CampaignType.adventure
            : CampaignType.relationship,
        openingGreeting: _npcGreeting(greeting),
        openingUserGreeting: _userGreeting(greeting),
        relationshipStart: feeling ?? RelationshipBand.uncertain,
        characterCopies: _copies,
      );
      if (!mounted) return;
      // Before the campaign opens, so its opening uses the model.
      await NewCampaignModelChoice.applyOrTell(context, _model, campaign.id);
      if (mounted && feeling != null) {
        await saveKindOrTell(
          context,
          widget.relationshipKind,
          campaign.id,
          _playableKind,
        );
        if (!mounted) return;
        await savePaceOrTell(
          context,
          widget.relationshipPace,
          campaign.id,
          _pace,
        );
      }
      if (mounted) widget.onCreated(campaign);
    } catch (error) {
      if (mounted) {
        setState(
          () =>
              _error = describeFailure('Could not create the campaign', error),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Back and Esc ask first while anything is chosen (#537). Creating
  /// replaces the page, which the PopScope does not stop.
  /// Why the relationship cannot be a romance, or null when it can.
  String? get _romanceProblem => romanceProblem([
    _characters[CharacterRole.user]?.json,
    (_characters[CharacterRole.npc] ?? _npcs.firstOrNull)?.json,
  ], allowed: _limits?.romance ?? true);

  /// The kind chosen; open while a romance is chosen that may not be one.
  String get _playableKind =>
      _kind == RelationshipKind.romance && _romanceProblem != null
      ? RelationshipKind.open
      : _kind;

  /// What kind of relationship it is (#1146), where it can be saved.
  Widget? _kindChoice() => widget.relationshipKind == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(top: StorybookSpacing.medium),
          child: RelationshipKindChoice(
            value: _playableKind,
            romanceProblem: _romanceProblem,
            enabled: !_saving,
            onChanged: (kind) => setState(() {
              // Choosing a kind chooses a relationship too.
              _typeChosen = true;
              _pickedType = CampaignType.relationship;
              _kind = kind;
            }),
          ),
        );

  /// How fast the relationship moves (#1050), where it can be saved.
  Widget? _paceChoice() => widget.relationshipPace == null
      ? null
      : Padding(
          padding: const EdgeInsets.only(top: StorybookSpacing.medium),
          child: RelationshipPaceChoice(
            value: _pace,
            enabled: !_saving,
            onChanged: (pace) => setState(() {
              // Choosing a pace chooses a relationship too.
              _typeChosen = true;
              _pickedType = CampaignType.relationship;
              _pace = pace;
            }),
          ),
        );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _typed,
    builder: (context, child) => PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: child!,
    ),
    child: widget.advancedFeatures ? _advanced() : _simple(),
  );

  /// With Advanced features off (#432): the player's character on the left
  /// page; the NPCs and Play on the right. On one page the NPCs follow.
  Widget _simple() {
    final theme = Theme.of(context);
    final user = _characters[CharacterRole.user];
    final full = _npcs.length >= maxCampaignNpcs;
    return OpenBook.pages(
      title: 'New campaign',
      left: [
        Text(
          'Import your character card, add NPC cards if you like, and play.',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: StorybookSpacing.medium),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Your character'),
          subtitle: user == null
              ? const Text('Import a character card')
              : _withEdit(
                  user.name,
                  key: const Key('simple-character-edit'),
                  onEdit: () => _edit(
                    user,
                    CharacterRole.user,
                    roleLabel: 'Your character',
                  ),
                ),
          trailing: OutlinedButton(
            key: const Key('simple-character'),
            onPressed: _saving ? null : _importCharacter,
            child: Text(user == null ? 'Import' : 'Change'),
          ),
        ),
        // Separates the character from the NPCs when they share one page.
        const SizedBox(height: StorybookSpacing.medium),
      ],
      right: [
        Text('NPCs', style: theme.textTheme.titleMedium),
        if (_npcs.isEmpty)
          const Text(
            'None yet. The story can start without one.',
            key: Key('simple-npcs-empty'),
          ),
        for (final (index, npc) in _npcs.indexed)
          ListTile(
            key: Key('simple-npc-$index'),
            contentPadding: EdgeInsets.zero,
            title: Text(npc.name),
            subtitle: _withEdit(
              index == 0 ? 'Main NPC' : 'Joins the cast',
              key: Key('simple-npc-edit-$index'),
              onEdit: () => _edit(
                npc,
                CharacterRole.npc,
                roleLabel: index == 0 ? 'Main NPC' : 'NPC',
              ),
            ),
            trailing: TextButton(
              key: Key('simple-npc-remove-$index'),
              onPressed: _saving ? null : () => _removeNpc(index),
              child: const Text('Remove'),
            ),
          ),
        const SizedBox(height: StorybookSpacing.medium),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            key: const Key('simple-add-npc'),
            onPressed: _saving || full ? null : _addNpc,
            child: Text(_npcs.isEmpty ? 'Add an NPC' : 'Add another NPC'),
          ),
        ),
        if (full)
          const Text(
            'A new campaign can start with up to $maxCampaignNpcs NPCs.',
          ),
        // How the main NPC feels about the player (#648); with no NPC there
        // is no one to feel anything.
        if (_npcs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: StorybookSpacing.medium),
            child: RelationshipStartChoice(
              title: 'Relationship: how do they feel about you?',
              offLabel: 'Off (adventure)',
              value: _feeling,
              enabled: !_saving,
              note: _feelingSuggested ? 'Suggested from the card' : null,
              onChanged: (band) => setState(() {
                _feeling = band;
                _feelingChosen = true;
                _feelingSuggested = false;
              }),
            ),
          ),
        if (_npcs.isNotEmpty && _feeling != null) ...[
          ?_kindChoice(),
          ?_paceChoice(),
        ],
        ?_greetingChoice(),
        ?_cardsNote(),
        if (_model case final model?)
          NewCampaignModelSection(choice: model, enabled: !_saving),
        const SizedBox(height: StorybookSpacing.medium),
        if (_error case final error?) ErrorText(error),
        FilledButton(
          key: const Key('simple-play'),
          onPressed: _saving || user == null ? null : _play,
          child: Text(_saving ? 'Starting…' : 'Play'),
        ),
      ],
    );
  }

  /// With Advanced features on: every choice, as before #432.
  /// The other NPCs of the advanced form (#1021), and the button that adds
  /// one.
  List<Widget> _otherNpcRows() {
    final full = _otherNpcs.length >= maxCampaignNpcs - 1;
    return [
      for (final (index, npc) in _otherNpcs.indexed)
        ListTile(
          key: Key('setup-other-npc-$index'),
          title: Text(npc.name),
          subtitle: _withEdit(
            'Joins the cast',
            key: Key('setup-other-npc-edit-$index'),
            onEdit: () => _edit(npc, CharacterRole.npc, roleLabel: 'NPC'),
          ),
          trailing: TextButton(
            key: Key('setup-other-npc-remove-$index'),
            onPressed: _saving ? null : () => _removeOtherNpc(index),
            child: const Text('Remove'),
          ),
        ),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton(
          key: const Key('setup-add-npc'),
          onPressed: _saving || full ? null : _addOtherNpc,
          child: const Text('Add another NPC'),
        ),
      ),
      if (full)
        const Text(
          'A new campaign can start with up to $maxCampaignNpcs NPCs.',
        ),
    ];
  }

  Widget _advanced() => OpenBook.pages(
    title: 'New campaign',
    // The campaign's details on the left page; its cast and Create on
    // the right. On one page the cast follows the details.
    left: [
      _expandable(CampaignField.title, 'title', 'Campaign title', maxLines: 1),
      _expandable(CampaignField.premise, 'premise', 'Premise', maxLines: 4),
      if (widget.playStyles)
        _expandable(
          CampaignField.storyTone,
          'story-tone',
          'Story and tone',
          maxLines: 3,
        ),
      if (widget.playStyles)
        _expandable(
          CampaignField.worldRules,
          'world-rules',
          'World rules',
          maxLines: 4,
        ),
      if (widget.playStyles)
        Padding(
          padding: const EdgeInsets.only(top: StorybookSpacing.medium),
          child: CampaignTypeChoice(
            value: _campaignType,
            enabled: !_saving,
            allowRelationship: _characters.length == 2,
            onChanged: (type) => setState(() {
              _typeChosen = true;
              _pickType(type);
            }),
          ),
        ),
      if (widget.playStyles &&
          _campaignType == CampaignType.relationship &&
          _characters.length == 2)
        Padding(
          padding: const EdgeInsets.only(top: StorybookSpacing.medium),
          child: RelationshipStartChoice(
            value: _relationshipStart,
            enabled: !_saving,
            onChanged: (band) => setState(() {
              // Choosing where it starts chooses a relationship too.
              _typeChosen = true;
              _pickedType = CampaignType.relationship;
              _startChosen = true;
              _relationshipStart = band ?? RelationshipBand.uncertain;
            }),
          ),
        ),
      if (widget.playStyles &&
          _campaignType == CampaignType.relationship &&
          _characters.length == 2) ...[
        ?_kindChoice(),
        ?_paceChoice(),
      ],
      if (widget.fillGenerator != null) _fillButton(),
      if (_fillMessage case final message?)
        Padding(
          padding: const EdgeInsets.only(top: StorybookSpacing.small),
          child: ErrorText(message),
        ),
      if (_retry case final retry? when _fillMessage != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            key: const Key('campaign-fill-retry'),
            onPressed: _filling || _regenerating.isNotEmpty ? null : retry,
            child: const Text('Try again'),
          ),
        ),
      if (_hasReview) _fillReview(),
      if (widget.playStyles)
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: StorybookSpacing.medium,
          ),
          child: PlayStyleChoice(
            value: _playStyle,
            enabled: !_saving,
            onChanged: (style) => setState(() => _pickedPlayStyle = style),
          ),
        ),
      if (widget.playStyles)
        HouseRulesField(controller: _houseRules, enabled: !_saving),
      if (_asksAboutPlaces)
        Padding(
          padding: const EdgeInsets.symmetric(
            vertical: StorybookSpacing.medium,
          ),
          child: NewPlacesField(
            key: const Key('campaign-new-places'),
            value: _newPlaces,
            enabled: !_saving,
            onChanged: (value) => setState(() => _newPlaces = value),
          ),
        ),
      // Story (no dice) rolls nothing, so has no engine rules (#670).
      // Closed at first, like Content limits, so the page stays short.
      if (widget.playStyles && _playStyle == PlayStyle.rules)
        ExpansionTile(
          key: const Key('engine-rules-section'),
          tilePadding: EdgeInsets.zero,
          title: const Text('Engine rules'),
          subtitle: Text(
            _engineRules.isStandard
                ? 'The 5e rules as written'
                : _engineRules == _defaultEngineRules
                ? 'Your default'
                : 'Changed',
          ),
          children: [
            EngineRulesEditor(
              rules: _engineRules,
              enabled: !_saving,
              // Changing the 5e rules chooses D&D 5e, so the default type
              // does not drop them when the second character is added.
              onChanged: (rules) => setState(() {
                _pickedPlayStyle = PlayStyle.rules;
                _engineRules = rules;
              }),
            ),
          ],
        ),
      if (_model case final model?)
        NewCampaignModelSection(choice: model, enabled: !_saving),
      if (widget.contentLimits)
        ExpansionTile(
          key: const Key('content-limits-section'),
          tilePadding: EdgeInsets.zero,
          title: const Text('Content limits'),
          subtitle: Text(_limits == null ? 'Not set' : 'Set'),
          children: [
            ContentLimitsEditor(
              value: _limits ?? const ContentLimits(),
              explicitMode: widget.explicitMode,
              enabled: !_saving,
              missingAges: _missingAges,
              onAddAge: _addAge,
              onChanged: (limits) => setState(() => _limits = limits),
            ),
          ],
        ),
    ],
    right: [
      if (_characters[CharacterRole.user] == null &&
          _characters[CharacterRole.npc] != null)
        const Padding(
          padding: EdgeInsets.only(bottom: StorybookSpacing.medium),
          child: Text(
            'With only a main NPC, this card becomes your character; '
            'the narrator writes everyone else.',
          ),
        ),
      for (final role in CharacterRole.values)
        ListTile(
          title: Text(role.label),
          subtitle: switch (_characters[role]) {
            final character? => _withEdit(
              character.name,
              key: Key('setup-edit-${role.wire}'),
              onEdit: () => _edit(character, role, roleLabel: role.label),
            ),
            null => const Text('Create or import a character'),
          },
          trailing: OutlinedButton(
            onPressed: _saving ? null : () => _setup(role),
            child: Text(_characters.containsKey(role) ? 'Change' : 'Set up'),
          ),
        ),
      if (_takesOtherNpcs) ..._otherNpcRows(),
      ?_greetingChoice(),
      ?_cardsNote(),
      if (_error case final error?) ErrorText(error),
      FilledButton(
        onPressed: _saving || _characters.isEmpty ? null : _create,
        child: Text(_saving ? 'Creating…' : 'Create and play'),
      ),
    ],
  );
}
