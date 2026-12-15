import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/campaigns/campaign_model_settings_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/default_models_service.dart';
import '../services/campaigns/house_rules_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/conversation/conversation_cache.dart';
import '../services/conversation/conversation_controller.dart';
import '../services/conversation/roleplay_markup.dart';
import '../services/journal/journal_service.dart';
import '../services/local_cache.dart';
import '../services/model_router.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/outlines/outline_service.dart';
import '../services/places/places_service.dart';
import '../services/portable/story_exporter.dart';
import '../services/provider_mode.dart';
import '../services/secure_key_store.dart';
import '../services/settings/director_mode_store.dart';
import '../services/settings/story_text_size_store.dart';
import '../services/turn_stream_client.dart';
import '../theme/storybook_theme.dart';
import 'campaign_cast_page.dart';
import 'campaign_character_editing.dart';
import 'journal_page.dart';
import 'last_prompt_page.dart';
import 'map_page.dart';
import 'npc_state_page.dart';
import 'outline_review_page.dart';
import 'places_page.dart';
import 'widgets/campaign_model_dialog.dart';
import 'widgets/characters_view.dart';
import 'widgets/content_limits_editor.dart';
import 'widgets/house_rules_field.dart';
import 'widgets/messages.dart';
import 'widgets/play_style_choice.dart';
import 'widgets/recap_flyout.dart';
import 'widgets/save_file.dart';
import 'widgets/story_text_size.dart';
import 'widgets/confirm_dialog.dart';

export '../services/conversation/conversation_cache.dart'
    show ConversationMessage;
export '../services/conversation/conversation_controller.dart' show TurnStatus;

/// Plays one campaign: its history, recap and the turn being played. The
/// state lives in a [ConversationController].
class ConversationPage extends StatefulWidget {
  const ConversationPage(
      {required this.campaignId,
      required this.streamClient,
      this.title,
      required this.cache,
      this.outlines,
      this.npcState,
      this.journal,
      this.places,
      this.cast,
      this.characters,
      this.playStyle,
      this.contentLimits,
      this.houseRules,
      this.modelSettings,
      this.models,
      this.providers,
      this.keyStore,
      this.textSize,
      this.directorMode,
      this.defaultModels,
      this.story,
      this.saveStory,
      this.playOpening = false,
      this.advancedFeatures = true,
      super.key});
  final String campaignId;
  final TurnStreamClient streamClient;

  /// The campaign's name in the app bar (#549), on one line and cut short
  /// on a narrow window so the icons keep their room. Screen readers hear
  /// it in full as the screen's heading. Null shows "Play".
  final String? title;

  /// Opens the campaign's other NPCs. Null when campaigns are not kept on
  /// this device, which hides it. With [characters], it also gives each
  /// character in Characters an Edit button (#515).
  final CampaignCastService? cast;

  /// Opens the campaign's characters' sheets, read-only (#514). Null hides
  /// Characters.
  final CampaignCharactersService? characters;

  /// Changes the campaign's play style. Null hides the button.
  final PlayStyleService? playStyle;

  /// Changes the campaign's content limits. Null hides the button.
  final ContentLimitsService? contentLimits;

  /// Changes the campaign's house rules (#670). Null hides the button;
  /// simple mode never shows it.
  final HouseRulesService? houseRules;

  /// Changes the campaign's model. Null hides the button.
  final CampaignModelSettingsService? modelSettings;

  /// OpenRouter's model list for the model button. Null shows a typed field.
  final OpenRouterModelCatalog? models;

  /// The campaign's provider and model choices (#446): the model button
  /// offers every provider with a key, and the key check before play is
  /// for the campaign's provider. Null: OpenRouter only, as before.
  final ModelRouter? providers;

  /// Opens the campaign's outline. Null hides it.
  final OutlineService? outlines;

  /// Opens what the player may know of the primary NPC. Null when NPC
  /// state is not kept on this device, which hides it.
  final NpcStateService? npcState;

  /// Opens the campaign's journal. Null when the journal is not kept on
  /// this device, which hides it.
  final JournalService? journal;

  /// Opens the campaign's places. Null hides it.
  final PlacesService? places;

  /// Where history and a pending turn are cached.
  final LocalCacheStore cache;

  /// Where the keys are saved. In direct mode the screen checks the
  /// campaign's provider has one before play (#323, #446). Null skips the
  /// check.
  final SecureKeyStore? keyStore;

  /// Where the story text size is saved (#418). Null hides the Text size
  /// button and the shortcuts, and the story text stays at the system size.
  final StoryTextSizeStore? textSize;

  /// Each campaign's director mode. The Last prompt view (#471) shows the
  /// prompt only with it on. Null hides Last prompt.
  final DirectorModeStore? directorMode;

  /// The default models (#510): in direct mode the screen says when the
  /// campaign's models differ from them, and the Model dialog can make the
  /// campaign's the defaults. Null shows no notice.
  final DefaultModelsService? defaultModels;

  /// Exports the campaign's story as Markdown, from More in both modes
  /// (#548). Null hides Export story.
  final StoryExporter? story;

  /// Saves an exported story; the platform save dialog by default (#548).
  final SaveBundle? saveStory;

  /// Whether the screen plays the campaign's opening turn when the campaign
  /// has no turns yet (#325).
  final bool playOpening;

  /// Whether the advanced features are shown (#430, ADR-013). The full
  /// app by default. Off, the screen is simple (#431): the story, the input
  /// row, Recap, Characters (#514) with Edit on each character (#515),
  /// Cancel, the pacing prompt, check notices and the banners, with
  /// Campaign NPCs and Reload campaign under More at every width.
  /// Everything hidden is still computed and saved. Passed to
  /// [CampaignCastPage].
  final bool advancedFeatures;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage> {
  /// The width below which the app bar shows Recap, Journal and Map, with
  /// the other actions under More, and the body uses the tighter caps
  /// (#424). The same as `OpenBook.spreadWidth`.
  static const double _compactWidth = 720;

  /// The width from which Characters docks a panel beside the story
  /// instead of opening a bottom sheet (#514). The 360 px panel leaves the
  /// story at least 760 px, above [_compactWidth].
  static const double _dockWidth = 1120;

  /// The share of the body height the rows above the story may take before
  /// they scroll, on a wide window. The same as `OpenBook.maxLeftShare`.
  static const double _aboveShare = 0.4;

  /// The share of the body height the rows above the story may take before
  /// they scroll, on a narrow window (#424).
  static const double _aboveShareCompact = 0.3;

  /// The share of the body height the rows below the story (outcomes,
  /// status, Cancel and banners) may take before they scroll, on a wide
  /// window. The same as the open book's footer.
  static const double _belowShare = 1 / 3;

  /// The share of the body height the rows below the story may take before
  /// they scroll, on a narrow window (#424).
  static const double _belowShareCompact = 0.2;

  /// The share of the body height the action field may take before it
  /// scrolls inside (#424).
  static const double _inputShare = 0.25;

  final _input = TextEditingController();

  /// The story list, so sending an action can show the newest text (#533).
  final _messageList = GlobalKey<_MessageListState>();
  late final ConversationController _controller = ConversationController(
    campaignId: widget.campaignId,
    streamClient: widget.streamClient,
    cache: ConversationCache(widget.cache, widget.campaignId),
  );

  /// Whether an OpenRouter key is saved, in direct mode: null while it is
  /// checked or when there is nothing to check.
  bool? _connected;

  /// The campaign's provider when it is not OpenRouter, for the banner
  /// that says its key is missing and the tokens-only usage line (#446);
  /// null for OpenRouter.
  String? _providerName;

  /// Whether the campaign's provider is not on this device, such as a
  /// custom provider that was removed (#447).
  bool _providerUnknown = false;
  bool _hadError = false;

  /// How the campaign's models differ from the default models (#510), or
  /// null for no notice.
  DefaultModelsCheck? _defaultsCheck;

  /// Whether the player chose Keep or Don't ask: no notice until the
  /// screen opens again.
  bool _defaultsKept = false;

  bool get _direct => widget.streamClient.mode == ProviderMode.direct;

  /// The Characters view's data (#514), or null without the service.
  CharactersController? _characters;

  /// Whether the Characters panel is docked, on a wide window (#514). Kept
  /// while the window is narrower, so it comes back on widening.
  bool _charactersDocked = false;

  /// Whether a turn was playing at the controller's last change: a turn
  /// that ends reloads the Characters view (#514).
  bool _wasBusy = false;

  /// The story text size, in percent of the system size (#418).
  int _textPercent = StoryTextSize.standard;

  /// Whether the player changed the size: a change made before the saved
  /// size loads wins over it.
  bool _textSizeChanged = false;

  @override
  void initState() {
    super.initState();
    if (widget.characters case final service?) {
      _characters =
          CharactersController(campaignId: widget.campaignId, service: service);
    }
    _controller.addListener(_recheckAfterFailure);
    _controller.addListener(_refreshAfterTurn);
    _start();
    if (widget.textSize case final store?) {
      HardwareKeyboard.instance.addHandler(_handleKey);
      store.load().then((percent) {
        if (mounted && !_textSizeChanged) {
          setState(() => _textPercent = percent);
        }
        // Unreadable: keep the system size.
      }, onError: (Object _) {});
    }
  }

  /// Shows the story text at [percent], saves it and says it. A failed
  /// save keeps the size for this session and shows nothing: it is a
  /// display preference.
  void _setTextSize(int percent) {
    _textSizeChanged = true;
    if (percent != _textPercent) {
      setState(() => _textPercent = percent);
      unawaited(
          widget.textSize!.save(percent).then((_) {}, onError: (Object _) {}));
    }
    _announceTextSize();
  }

  /// Says the size, also at a limit, so a key press is never silent. On
  /// Android the panel's readout is a live region instead: Android has
  /// deprecated announcement events.
  void _announceTextSize() {
    if (defaultTargetPlatform == TargetPlatform.android) return;
    unawaited(SemanticsService.sendAnnouncement(View.of(context),
        'Text size $_textPercent%', Directionality.of(context)));
  }

  /// Ctrl + / Ctrl = larger, Ctrl - smaller, Ctrl 0 reset (#418), while this
  /// page is the current route. A handler on the keyboard, not a Shortcuts
  /// widget, as in OpenBook: it also sees keys when the input line has focus
  /// or when nothing on the page has focus. A dialog or page on top makes the
  /// route not current, so the keys do nothing under it. Key repeats are
  /// ignored, so holding the keys changes one step.
  bool _handleKey(KeyEvent event) {
    if (event is! KeyDownEvent || !mounted) return false;
    final keyboard = HardwareKeyboard.instance;
    if (!keyboard.isControlPressed ||
        keyboard.isAltPressed ||
        keyboard.isMetaPressed) {
      return false;
    }
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return false;
    final key = event.logicalKey;
    final int? percent;
    if (key == LogicalKeyboardKey.equal ||
        key == LogicalKeyboardKey.add ||
        key == LogicalKeyboardKey.numpadAdd) {
      percent = StoryTextSize.larger(_textPercent);
    } else if (key == LogicalKeyboardKey.minus ||
        key == LogicalKeyboardKey.numpadSubtract) {
      percent = StoryTextSize.smaller(_textPercent);
    } else if (key == LogicalKeyboardKey.digit0 ||
        key == LogicalKeyboardKey.numpad0) {
      percent = StoryTextSize.standard;
    } else {
      percent = null;
    }
    if (percent == null) return false;
    _setTextSize(percent);
    return true;
  }

  /// Loads the history and checks for a key, then plays the opening when
  /// the campaign has none yet.
  Future<void> _start() async {
    // Not awaited: the notice never delays the opening (#510).
    unawaited(_checkDefaults());
    await Future.wait([_checkConnection(), _controller.reload()]);
    _maybePlayOpening();
  }

  /// Checks whether the campaign's models differ from the default models
  /// (#510), in direct mode, unless the player chose Keep.
  Future<void> _checkDefaults() async {
    final service = widget.defaultModels;
    if (!_direct || service == null || _defaultsKept) return;
    final check = await service.check(widget.campaignId,
        advanced: widget.advancedFeatures);
    if (mounted && !_defaultsKept) setState(() => _defaultsCheck = check);
  }

  /// Use my defaults: the campaign plays with the default models from its
  /// next turn (#510).
  Future<void> _useDefaults(DefaultModelsService service) async {
    try {
      await service.useDefaults(widget.campaignId);
    } on CampaignModelSettingsException catch (error) {
      _showSnack(error.message);
      return;
    } catch (_) {
      _showSnack('The default models could not be used.');
      return;
    }
    if (!mounted) return;
    setState(() => _defaultsCheck = null);
    _showSnack('This campaign now uses your default models from its next '
        'turn.');
    // The provider may have changed, and may have a key where the last
    // had none.
    final wasConnected = _connected;
    await _checkConnection();
    if (wasConnected == false) _maybePlayOpening();
  }

  /// Keep: hides the notice until the screen opens again (#510).
  void _keepModels() => setState(() {
        _defaultsKept = true;
        _defaultsCheck = null;
      });

  /// Don't ask for this campaign: hides the notice until the default
  /// models change (#510). A failed write hides it for this visit only.
  Future<void> _dontAskDefaults(
      DefaultModelsService service, DefaultModelsCheck check) async {
    _keepModels();
    try {
      await service.dontAsk(widget.campaignId, check);
    } catch (_) {
      // Hidden for this visit; it may ask again next time.
    }
  }

  void _showSnack(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Starts the opening once play is possible: not while the key is missing
  /// (#323); the controller checks the rest.
  void _maybePlayOpening() {
    if (widget.playOpening && mounted && _connected != false) {
      _controller.startOpening();
    }
  }

  /// Reads whether a key is saved. A key that cannot be read counts as
  /// missing: no turn could be played with it.
  Future<void> _checkConnection() async {
    final keyStore = widget.keyStore;
    if (!_direct || keyStore == null) return;
    final provider = await _campaignProvider();
    final router = widget.providers;
    bool connected;
    String? name;
    var unknown = false;
    if (provider == openRouterProviderId || router == null) {
      try {
        final key = await keyStore.readOpenRouterKey();
        connected = key != null && key.trim().isNotEmpty;
      } catch (_) {
        connected = false;
      }
    } else {
      // A custom provider that needs no key is ready without one (#447).
      final readiness = await router.readiness(provider);
      connected = readiness == ProviderReadiness.ready;
      unknown = readiness == ProviderReadiness.unknown;
      name = await router.providerName(provider);
    }
    if (mounted &&
        (connected != _connected ||
            name != _providerName ||
            unknown != _providerUnknown)) {
      setState(() {
        _connected = connected;
        _providerName = name;
        _providerUnknown = unknown;
      });
    }
  }

  /// The provider the campaign's turns use: OpenRouter unless the campaign
  /// names another (#446), or when it cannot be read.
  Future<String> _campaignProvider() async {
    final settings = widget.modelSettings;
    if (widget.providers == null || settings == null) {
      return openRouterProviderId;
    }
    try {
      return (await settings.load(widget.campaignId)).provider;
    } catch (_) {
      return openRouterProviderId;
    }
  }

  /// Opens the Providers page, then checks for a key again (#446).
  Future<void> _openProviders() async {
    await Navigator.of(context).pushNamed('/providers');
    unawaited(_checkDefaults());
    await _checkConnection();
    _maybePlayOpening();
  }

  /// A failed turn may mean the key was deleted since the screen opened.
  void _recheckAfterFailure() {
    final hasError = _controller.errorMessage != null;
    if (hasError && !_hadError) _checkConnection();
    _hadError = hasError;
  }

  /// A turn that ends may have changed hit points or conditions: reloads
  /// the Characters view once a load was asked for (#514), even one still
  /// running or one that failed (#543). Not awaited, so it never delays play.
  void _refreshAfterTurn() {
    final busy = _controller.busy;
    if (_wasBusy && !busy && (_characters?.started ?? false)) {
      unawaited(_characters!.refresh());
    }
    _wasBusy = busy;
  }

  /// Opens Characters (#514): on a wide window it docks or undocks the
  /// panel beside the story, otherwise it opens a bottom sheet.
  void _openCharacters({required bool dock}) {
    final characters = _characters;
    if (characters == null) return;
    if (!dock) {
      unawaited(showCharacters(context, characters, actionFor: _editAction));
      return;
    }
    setState(() => _charactersDocked = !_charactersDocked);
    if (_charactersDocked && !characters.hasLoaded) {
      unawaited(characters.refresh());
    }
  }

  /// The Edit button in a character's header in Characters (#515), or null
  /// when the campaign's characters cannot be edited here.
  Widget? _editAction(PlayCharacter character) {
    if (widget.cast == null) return null;
    final name = character.name.isEmpty ? 'Unnamed' : character.name;
    return ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => IconButton(
            key: Key('edit-character-${character.id}'),
            tooltip: 'Edit $name',
            icon: const Icon(Icons.edit_outlined),
            // It changes what the next turn sends, so not while one plays.
            onPressed:
                _controller.busy ? null : () => _editCharacter(character)));
  }

  /// Opens the editor for [character] over the Characters view, which stays
  /// open (#515). Only this campaign's copy changes. On return the view
  /// reloads, and after a save the conversation too (the status lines). The
  /// typed text is kept: it is this page's.
  Future<void> _editCharacter(PlayCharacter character) async {
    final cast = widget.cast;
    if (cast == null) return;
    final (role, label) = editorRoleOf(character.role);
    final saved = await editCampaignCharacter(context,
        campaignId: widget.campaignId,
        characterId: character.id,
        role: role,
        roleLabel: label,
        narrative: _characters?.characters?.narrative ?? false,
        cast: cast,
        advancedFeatures: widget.advancedFeatures);
    if (!mounted) return;
    if (_characters case final characters?) unawaited(characters.refresh());
    if (saved && !_controller.busy) await _controller.reload();
  }

  @override
  void dispose() {
    if (widget.textSize != null) {
      HardwareKeyboard.instance.removeHandler(_handleKey);
    }
    _controller.removeListener(_recheckAfterFailure);
    _controller.removeListener(_refreshAfterTurn);
    _controller.dispose();
    _characters?.dispose();
    _input.dispose();
    super.dispose();
  }

  /// Opens the outline, then reloads: approving one changes the scene.
  Future<void> _openOutline(OutlineService outlines) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => OutlineReviewPage(
            campaignId: widget.campaignId, outlines: outlines)));
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Opens the NPC state, then reloads: the player may have set the
  /// relationship there (#648), which the status line shows.
  Future<void> _openNpcState(NpcStateService npcState) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            NpcStatePage(campaignId: widget.campaignId, npcState: npcState)));
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Opens the campaign's other NPCs, then reloads: their hit points and
  /// conditions may be shown, and the Characters view (#514) may have NPCs
  /// added or edited.
  Future<void> _openCast(CampaignCastService cast) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => CampaignCastPage(
            campaignId: widget.campaignId,
            cast: cast,
            advancedFeatures: widget.advancedFeatures)));
    if (mounted && (_characters?.hasLoaded ?? false)) {
      unawaited(_characters!.refresh());
    }
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Lets the player change the campaign's play style, then reloads: the
  /// status lines and checks shown depend on it.
  Future<void> _changePlayStyle(PlayStyleService service) async {
    final String current;
    try {
      current = await service.load(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<String>(
        context: context,
        builder: (context) => _PlayStyleDialog(current: current));
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await service.set(widget.campaignId, chosen);
    } on PlayStyleException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Lets the player change the campaign's content limits. They apply from
  /// the next turn, so nothing is reloaded.
  Future<void> _changeContentLimits(ContentLimitsService service) async {
    final ContentLimits? current;
    try {
      current = await service.load(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<ContentLimits>(
        context: context,
        builder: (context) => _ContentLimitsDialog(
            current: current ?? const ContentLimits(),
            explicitMode: service.explicitMode));
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await service.set(widget.campaignId, chosen);
    } on ContentLimitsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    }
  }

  /// Lets the player change the campaign's house rules (#670), and a D&D
  /// 5e campaign's engine rules. They apply from the next turn, so nothing
  /// is reloaded.
  Future<void> _changeHouseRules(HouseRulesService service) async {
    final CampaignHouseRules current;
    try {
      current = await service.loadAll(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<HouseRulesChoice>(
        context: context,
        builder: (context) => HouseRulesDialog(
            current: current.text, engineRules: current.engineRules));
    if (chosen == null || !mounted) return;
    try {
      if (chosen.text != current.text) {
        await service.set(widget.campaignId, chosen.text);
      }
      if (chosen.engineRules case final rules?
          when rules != current.engineRules) {
        await service.setEngineRules(widget.campaignId, rules);
      }
    } on HouseRulesException catch (error) {
      if (mounted) context.showMessage(error.message);
    }
  }

  /// Lets the player change the campaign's model. It applies from the next
  /// turn, so nothing is reloaded.
  Future<void> _changeModel(CampaignModelSettingsService service) async {
    final CampaignModelSettings current;
    int? cardTokens;
    try {
      current = await service.load(widget.campaignId);
    } catch (_) {
      return;
    }
    try {
      // For the note when the cards are large for the model (#531).
      cardTokens = await service.cardTokens(widget.campaignId);
    } catch (_) {
      // No note.
    }
    if (!mounted) return;
    final defaults = widget.defaultModels;
    final chosen = await showDialog<CampaignModelSettings>(
        context: context,
        builder: (context) => CampaignModelDialog(
            current: current,
            catalog: widget.models,
            router: widget.providers,
            advanced: widget.advancedFeatures,
            cardTokens: cardTokens,
            onMakeDefaults: defaults == null
                ? null
                : (models) async {
                    await defaults.makeDefaults(models);
                  }));
    // Make these my defaults may have changed the default models.
    if (chosen == null) unawaited(_checkDefaults());
    if (chosen == null || !mounted) return;
    try {
      if (await service.set(widget.campaignId, chosen) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Model saved. Applies from the next turn.')));
      }
    } on CampaignModelSettingsException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
      return;
    }
    // The provider may have changed, and may have a key where the last
    // had none (#446).
    if (!mounted) return;
    unawaited(_checkDefaults());
    final wasConnected = _connected;
    await _checkConnection();
    if (wasConnected == false) _maybePlayOpening();
  }

  /// Exports the story as Markdown (#548). A cancelled save shows no
  /// message.
  Future<void> _exportStory(StoryExporter story) async {
    final message =
        await exportStory(story, widget.campaignId, save: widget.saveStory);
    if (message != null && mounted) context.showMessage(message);
  }

  void _openJournal(JournalService journal) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            JournalPage(campaignId: widget.campaignId, journal: journal)));
  }

  void _openPlaces(PlacesService places) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            PlacesPage(campaignId: widget.campaignId, places: places)));
  }

  void _openMap(PlacesService places) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) =>
            MapPage(campaignId: widget.campaignId, places: places)));
  }

  void _openLastPrompt(
      ConversationController controller, DirectorModeStore directorMode) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => LastPromptPage(
            campaignId: widget.campaignId,
            controller: controller,
            directorMode: directorMode)));
  }

  /// Whether the leave dialog is showing, so a second Back does not open
  /// another (#536).
  bool _confirmingLeave = false;

  /// Asks before leaving while a turn is playing (#536): leaving disposes
  /// the controller, which stops the turn. Keep playing, Esc and tapping
  /// outside stay; Stop and leave cancels the turn, then leaves. A turn
  /// that ended while the pop was blocked leaves straight away.
  ///
  /// The cancel is recorded at once, but stopping the stream can wait for
  /// its next event, which a stalled connection may never send; leaving
  /// does not wait for it.
  Future<void> _confirmLeave() async {
    if (_confirmingLeave) return;
    if (_controller.canCancel) {
      final opening = _controller.playingOpening;
      _confirmingLeave = true;
      final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(opening
              ? 'Stop the opening scene and leave?'
              : 'Stop this turn and leave?'),
          content: const Text('The story is still being written. Stopping '
              'it now may lose this turn.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Stop and leave')),
            FilledButton(
                autofocus: true,
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Keep playing')),
          ],
        ),
      );
      _confirmingLeave = false;
      if (!(leave ?? false) || !mounted) return;
      if (_controller.canCancel) unawaited(_controller.cancel());
    }
    if (mounted) Navigator.of(context).pop();
  }

  void _send() {
    if (_connected == false) return;
    if (_controller.send(_input.text)) {
      _input.clear();
      // Even from higher up, the player sees their action and the reply.
      _messageList.currentState?.followLatest();
    }
  }

  /// Undoes the latest turn after the player confirms (#546). Its action
  /// comes back in the field, unless the player has started typing
  /// something else, as after a dismissed failure (#509).
  Future<void> _undo() async {
    // The opening scene is the only turn with no action of the player's.
    final opening = !_controller.messages.any((message) => message.isPlayer);
    final confirmed = await confirm(
      context,
      title: opening ? 'Undo the opening scene?' : 'Undo this turn?',
      message: opening
          ? 'The opening scene is removed. Changes made since the story '
              'began, such as hit points edited in Characters, are undone '
              'too. Places, lore and the facts you pinned are kept.'
          : 'The reply is removed and your action goes back in the box. '
              'Changes made since the turn before it, such as hit points '
              'edited in Characters, are undone too. Places, lore and the '
              'facts you pinned are kept.',
      confirmLabel: 'Undo',
      confirmKey: const Key('confirm-undo'),
      filledConfirm: true,
    );
    if (confirmed != true || !mounted) return;
    final action = await _controller.undo();
    if (!mounted ||
        action == null ||
        action.isEmpty ||
        _input.text.trim().isNotEmpty) {
      return;
    }
    _input.value = TextEditingValue(
        text: action,
        selection: TextSelection.collapsed(offset: action.length));
  }

  /// Plays the latest turn again, with no confirmation (#546).
  Future<void> _regenerate() async {
    if (_connected == false) return;
    if (await _controller.regenerate() && mounted) {
      _messageList.currentState?.followLatest();
    }
  }

  /// Dismisses the turn error; a dropped turn's action comes back in the
  /// field, unless the player has started typing something else (#509).
  Future<void> _dismissError() async {
    final action = await _controller.dismissError();
    if (!mounted || action == null || _input.text.trim().isNotEmpty) return;
    _input.value = TextEditingValue(
        text: action,
        selection: TextSelection.collapsed(offset: action.length));
  }

  /// The app bar's actions. On a wide window, every action as an icon. On
  /// a narrow one, Recap, Characters (#514) and Journal as icons and the
  /// rest under More, Map beside Places (#424); without Characters, Map
  /// stays an icon. In simple mode (#431), Recap and Characters, with
  /// Campaign NPCs and Reload campaign under More, at every width. Hidden
  /// services are left out either way, and every action but Recap,
  /// Characters and Last prompt is disabled while a turn plays. Export
  /// story (#548) goes beside Reload campaign in every layout. Last prompt
  /// (#471) is shown in direct mode only. From [_dockWidth] ([wide]),
  /// Characters docks a panel instead of opening a bottom sheet. With
  /// [ConversationPage.cast], each character in Characters has an Edit
  /// button (#515), disabled while a turn plays.
  List<Widget> _appBarActions(ConversationController controller,
      {required bool compact, required bool wide}) {
    VoidCallback? unlessBusy(VoidCallback action) =>
        controller.busy ? null : action;
    final outlines = widget.outlines;
    final npcState = widget.npcState;
    final cast = widget.cast;
    final playStyle = widget.playStyle;
    final contentLimits = widget.contentLimits;
    final houseRules = widget.houseRules;
    final modelSettings = widget.modelSettings;
    final journal = widget.journal;
    final places = widget.places;
    final outline = outlines == null
        ? null
        : _PlayAction('Campaign outline', Icons.account_tree_outlined,
            unlessBusy(() => _openOutline(outlines)));
    final npc = npcState == null
        ? null
        : _PlayAction('NPC state', Icons.psychology_outlined,
            unlessBusy(() => _openNpcState(npcState)));
    final npcs = cast == null
        ? null
        : _PlayAction('Campaign NPCs', Icons.groups_outlined,
            unlessBusy(() => _openCast(cast)));
    final style = playStyle == null
        ? null
        : _PlayAction('Play style', Icons.tune,
            unlessBusy(() => _changePlayStyle(playStyle)),
            key: const Key('play-style'));
    final limits = contentLimits == null
        ? null
        : _PlayAction('Content limits', Icons.shield_outlined,
            unlessBusy(() => _changeContentLimits(contentLimits)),
            key: const Key('content-limits'));
    final rules = houseRules == null
        ? null
        : _PlayAction('House rules', Icons.gavel_outlined,
            unlessBusy(() => _changeHouseRules(houseRules)),
            key: const Key('open-house-rules'));
    final model = modelSettings == null
        ? null
        : _PlayAction('Model', Icons.smart_toy_outlined,
            unlessBusy(() => _changeModel(modelSettings)),
            key: const Key('campaign-model'));
    final journalAction = journal == null
        ? null
        : _PlayAction('Journal', Icons.menu_book_outlined,
            unlessBusy(() => _openJournal(journal)));
    final placesAction = places == null
        ? null
        : _PlayAction('Places', Icons.place_outlined,
            unlessBusy(() => _openPlaces(places)));
    final map = places == null
        ? null
        : _PlayAction(
            'Map', Icons.map_outlined, unlessBusy(() => _openMap(places)));
    final reload = _PlayAction(
        'Reload campaign', Icons.refresh, unlessBusy(controller.reload));
    final story = widget.story;
    final exportStory = story == null
        ? null
        : _PlayAction('Export story', Icons.article_outlined,
            unlessBusy(() => _exportStory(story)),
            key: const Key('export-story'));
    final directorMode = widget.directorMode;
    // It only reads what the controller holds, so a turn playing is fine.
    final lastPrompt = !_direct || directorMode == null
        ? null
        : _PlayAction('Last prompt', Icons.receipt_long_outlined,
            () => _openLastPrompt(controller, directorMode),
            key: const Key('last-prompt'));
    final recap = RecapButton(controller: controller);
    // It only reads, so a turn playing is fine (#514).
    final characters = _characters == null
        ? null
        : _PlayAction('Characters', Icons.assignment_ind_outlined,
            () => _openCharacters(dock: wide),
            key: const Key('open-characters'));
    if (!widget.advancedFeatures) {
      // Simple mode (#431): Recap and Characters, and the rest under More
      // at every width.
      return [
        recap,
        if (characters != null) characters.asIcon(),
        _MoreActions(groups: [
          [npcs, reload, exportStory].nonNulls.toList(),
        ]),
      ];
    }
    if (!compact) {
      return [
        for (final action in [
          outline,
          npc,
          npcs,
          style,
          rules,
          limits,
          model,
          lastPrompt
        ].nonNulls)
          action.asIcon(),
        recap,
        for (final action in [
          characters,
          journalAction,
          placesAction,
          map,
          reload,
          exportStory
        ].nonNulls)
          action.asIcon(),
      ];
    }
    // Characters takes Map's place, so the bar keeps four buttons (#424);
    // Map goes under More beside Places.
    final mapIcon = characters == null ? map : null;
    return [
      recap,
      if (characters != null) characters.asIcon(),
      if (journalAction != null) journalAction.asIcon(),
      if (mapIcon != null) mapIcon.asIcon(),
      _MoreActions(groups: [
        [placesAction, if (mapIcon == null) map, reload, exportStory]
            .nonNulls
            .toList(),
        [outline, npc, npcs].nonNulls.toList(),
        [style, rules, limits, model, lastPrompt].nonNulls.toList(),
      ]),
    ];
  }

  /// The play screen, asking before it is left while a turn is playing
  /// (#536). Rebuilt on each notify, so canPop follows the turn.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, child) => PopScope(
            canPop: !_controller.canCancel,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) _confirmLeave();
            },
            child: child!),
        child: _buildPlay(context),
      );

  Widget _buildPlay(BuildContext context) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final controller = _controller;
          return LayoutBuilder(builder: (context, constraints) {
            final compact = constraints.maxWidth < _compactWidth;
            final wide = constraints.maxWidth >= _dockWidth;
            final advanced = widget.advancedFeatures;
            return Scaffold(
              appBar: AppBar(
                  title: Text(widget.title ?? 'Play',
                      key: const Key('play-title'),
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.ellipsis),
                  actions:
                      _appBarActions(controller, compact: compact, wide: wide)),
              // Always a Row whose first child is the story's Column, so
              // docking Characters (#514) keeps the composer, its focus and
              // the list's scroll position.
              body: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                        child: LayoutBuilder(
                            builder: (context, box) => Column(children: [
                                  _CappedRows(
                                      maxHeight: box.maxHeight *
                                          (compact
                                              ? _aboveShareCompact
                                              : _aboveShare),
                                      children: [
                                        if (_direct && advanced)
                                          _SessionCostBar(
                                              cost: controller.sessionCost,
                                              costReported:
                                                  _providerName == null),
                                        if (!_direct) const _OfflineNotice(),
                                        if (controller.place case final place?
                                            when advanced)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            child: Text('Place: $place',
                                                key:
                                                    const Key('current-place')),
                                          ),
                                        if (controller.scene case final scene?
                                            when advanced)
                                          Padding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12),
                                            child: Text(
                                              scene.objective.isEmpty
                                                  ? 'Scene: ${scene.title}'
                                                  : 'Scene: ${scene.title}\n'
                                                      'Objective: ${scene.objective}',
                                              key: const Key('current-scene'),
                                            ),
                                          ),
                                        if (advanced)
                                          for (final line
                                              in controller.characterStatus)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12),
                                              child: Row(children: [
                                                const Icon(
                                                    Icons.favorite_border,
                                                    size: 16),
                                                const SizedBox(width: 6),
                                                Expanded(child: Text(line)),
                                              ]),
                                            ),
                                        if (controller.pacingPrompt
                                            case final prompt?)
                                          _PacingPrompt(
                                              message: prompt.message,
                                              compact: compact,
                                              onDismiss: controller
                                                  .dismissPacingPrompt),
                                        if ((
                                          _defaultsCheck,
                                          widget.defaultModels
                                        )
                                            case (final check?, final service?)
                                            when _direct)
                                          _DefaultModelsNotice(
                                              check: check,
                                              compact: compact,
                                              onUse: () =>
                                                  _useDefaults(service),
                                              onKeep: _keepModels,
                                              onDontAsk: () => _dontAskDefaults(
                                                  service, check)),
                                      ]),
                                  // Always wrapped, also at 100%, so the tree keeps its
                                  // shape and the list its scroll position (#418).
                                  Expanded(
                                      child: StoryTextScale(
                                          percent: _textPercent,
                                          child: _MessageList(
                                              key: _messageList,
                                              controller: controller,
                                              showWarnings: advanced,
                                              onUndo: _undo,
                                              onRegenerate: _connected == false
                                                  ? null
                                                  : _regenerate))),
                                  _CappedRows(
                                      maxHeight: box.maxHeight *
                                          (compact
                                              ? _belowShareCompact
                                              : _belowShare),
                                      children: [
                                        if (advanced) ...[
                                          for (final outcome
                                              in controller.stateOutcomes)
                                            Text(outcome),
                                          Text(
                                              'Status: ${controller.status == TurnStatus.timedOut ? 'timed out' : controller.status.name}'),
                                        ] else if (controller.busy)
                                          _TurnProgress(
                                              loading:
                                                  controller.loadingHistory),
                                        if (controller.canCancel)
                                          TextButton(
                                              onPressed: controller.cancel,
                                              child: const Text('Cancel')),
                                        if (_connected == false)
                                          if (_providerName case final name?)
                                            _ProviderKeyBanner(
                                              provider: name,
                                              unknown: _providerUnknown,
                                              onOpenProviders: _openProviders,
                                              onChooseModel: switch (
                                                  widget.modelSettings) {
                                                final service? => () =>
                                                    _changeModel(service),
                                                null => null,
                                              },
                                            )
                                          else
                                            _ConnectBanner(
                                                onOpenProviders: _openProviders)
                                        else if (controller.errorMessage !=
                                            null)
                                          _TurnErrorBanner(
                                              controller: controller,
                                              onDismiss: _dismissError),
                                      ]),
                                  _Composer(
                                      input: _input,
                                      enabled: controller.canSend &&
                                          _connected != false,
                                      onSend: _send,
                                      textPercent: _textPercent,
                                      maxInputHeight:
                                          box.maxHeight * _inputShare,
                                      textSizeButton: widget.textSize == null
                                          ? null
                                          : StoryTextSizeButton(
                                              percent: _textPercent,
                                              onChanged: _setTextSize)),
                                ]))),
                    if ((_characters, _charactersDocked && wide)
                        case (final characters?, true))
                      CharactersPanel(
                          controller: characters,
                          onClose: () =>
                              setState(() => _charactersDocked = false),
                          actionFor: _editAction),
                  ]),
            );
          });
        },
      );
}

/// A play-screen action, shown as an icon or as an item in the More menu
/// (#424). The label is the icon's tooltip and the item's text, so it
/// reads the same either way.
class _PlayAction {
  const _PlayAction(this.label, this.icon, this.onPressed, {this.key});

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Key? key;

  Widget asIcon() => IconButton(
      key: key, onPressed: onPressed, tooltip: label, icon: Icon(icon));

  Widget asMenuItem() => MenuItemButton(
      key: key,
      onPressed: onPressed,
      leadingIcon: Icon(icon),
      child: Text(label));
}

/// The play actions that do not fit a narrow app bar, behind one "More
/// actions" button (#424). [groups] are separated by dividers; empty ones
/// are left out. The button stays enabled while a turn plays, so the
/// player can see what exists; the items follow their own busy rule.
class _MoreActions extends StatelessWidget {
  const _MoreActions({required this.groups});

  final List<List<_PlayAction>> groups;

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final group in groups)
        if (group.isNotEmpty) group
    ];
    return MenuAnchor(
      menuChildren: [
        for (final (index, group) in shown.indexed) ...[
          if (index > 0) const Divider(),
          for (final action in group) action.asMenuItem(),
        ],
      ],
      builder: (context, controller, _) => IconButton(
        key: const Key('play-more'),
        tooltip: 'More actions',
        icon: const Icon(Icons.more_vert),
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
      ),
    );
  }
}

/// Rows above or below the story, at most [maxHeight] tall, scrolling on
/// their own when they are taller (#424): phone sizes and large text. As
/// the open book's footer.
class _CappedRows extends StatelessWidget {
  const _CappedRows({required this.maxHeight, required this.children});

  final double maxHeight;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
          primary: false,
          child: Column(mainAxisSize: MainAxisSize.min, children: children)),
    );
  }
}

/// The conversation so far, with the narration of the turn being played.
///
/// It follows the newest text while the player is at the bottom (#533):
/// it opens there, and stays there as narration streams in, messages are
/// added or the keyboard opens. Scrolling up stops following, so the
/// player's place stays put; scrolling back to the bottom, Jump to latest
/// or sending an action ([followLatest]) resumes it.
class _MessageList extends StatefulWidget {
  const _MessageList(
      {required this.controller,
      this.showWarnings = true,
      this.onUndo,
      this.onRegenerate,
      super.key});

  final ConversationController controller;

  /// Continuity warnings are shown only with Advanced features on (#431).
  final bool showWarnings;

  /// Undo and Regenerate, shown under the latest narration when the
  /// controller can undo it (#546). Regenerate is disabled when null, such
  /// as while no key is saved.
  final VoidCallback? onUndo;
  final VoidCallback? onRegenerate;

  @override
  State<_MessageList> createState() => _MessageListState();
}

class _MessageListState extends State<_MessageList> {
  /// How close to the bottom, in pixels, still counts as at the bottom.
  static const double _bottomSlack = 24;

  /// Jumps one follow may take before it gives up. Each jump lays out more
  /// of the list, so the end is reached in a few.
  static const int _maxJumps = 50;

  final _scroll = ScrollController();

  /// Whether the list keeps the newest text in view.
  bool _following = true;

  /// Whether a follow is waiting for the end of the frame.
  bool _followScheduled = false;

  /// Whether the player is more than about a screen above the newest text,
  /// which shows Jump to latest.
  bool _showJump = false;

  /// The controller's status when this list last heard from it (#538).
  TurnStatus? _status;

  /// How many narrations there were when the turn began streaming. The
  /// finished turn is announced only when it added one (#538).
  int? _narrationsBefore;

  /// What the hidden live region says on Android: the latest finished
  /// narration or failure (#538).
  String _announcement = '';

  /// Counts the announcements, so the same text twice is still a change.
  int _announcements = 0;

  @override
  void initState() {
    super.initState();
    _status = widget.controller.status;
    widget.controller.addListener(_onController);
  }

  @override
  void didUpdateWidget(_MessageList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onController);
      _status = widget.controller.status;
      _narrationsBefore = null;
      widget.controller.addListener(_onController);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onController);
    _scroll.dispose();
    super.dispose();
  }

  /// The narrator's messages: not the player's, a check or a warning.
  static List<ConversationMessage> _narrations(
          ConversationController controller) =>
      [
        for (final message in controller.messages)
          if (!message.isPlayer && !message.isCheck && !message.isWarning)
            message
      ];

  /// Tells a screen reader that a turn ended, once (#538): its narration
  /// when it finished, its error when it failed, timed out or was
  /// cancelled. Streaming chunks are never announced.
  void _onController() {
    final controller = widget.controller;
    final status = controller.status;
    final was = _status;
    _status = status;
    if (status == was) return;
    switch (status) {
      case TurnStatus.streaming:
        _narrationsBefore = _narrations(controller).length;
      case TurnStatus.completed:
        final before = _narrationsBefore;
        _narrationsBefore = null;
        final narrations = _narrations(controller);
        if (before != null && narrations.length > before) {
          _announce(roleplayPlainText(narrations.last.text));
        }
      case TurnStatus.failed:
      case TurnStatus.timedOut:
      case TurnStatus.cancelled:
        _narrationsBefore = null;
        final error = controller.errorMessage;
        if (error != null && error.isNotEmpty) _announce(error);
      case TurnStatus.ready:
      case TurnStatus.connecting:
      case TurnStatus.offline:
        break;
    }
  }

  /// Says [text]. On Android it goes in a hidden live region instead:
  /// Android 16 deprecated announcement events (#538).
  void _announce(String text) {
    if (!mounted) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      setState(() {
        _announcement = text;
        _announcements++;
      });
      return;
    }
    unawaited(SemanticsService.sendAnnouncement(
        View.of(context), text, Directionality.of(context)));
  }

  /// [child] with the hidden live region of [_announce] on Android. It is
  /// one pixel at the bottom right, so it comes after the story when read
  /// in order, and is a new node for each announcement (#538). The Stack is
  /// always there, so the first announcement keeps the list's place.
  Widget _withAnnouncement(Widget child) => Stack(children: [
        Positioned.fill(child: child),
        if (_announcement.isNotEmpty)
          Positioned(
            right: 0,
            bottom: 0,
            width: 1,
            height: 1,
            child: KeyedSubtree(
              key: ValueKey(_announcements),
              child: Semantics(
                  key: const Key('turn-announcement'),
                  container: true,
                  liveRegion: true,
                  label: _announcement,
                  child: const SizedBox.expand()),
            ),
          ),
      ]);

  /// Scrolls to the newest text and follows it again: on Jump to latest, and
  /// when the player sends an action, even from higher up (#533).
  void followLatest() {
    _following = true;
    _scheduleFollow();
  }

  /// After the frame, jumps to the end of the list, and again after each
  /// frame until the end stops moving. One jump is not enough: the list
  /// builds its items lazily and only estimates how long it is until the
  /// last ones are laid out.
  void _scheduleFollow([int jumps = 0]) {
    if (_followScheduled || jumps >= _maxJumps) return;
    _followScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _followScheduled = false;
      if (!mounted || !_following || !_scroll.hasClients) return;
      final position = _scroll.position;
      if (position.pixels == position.maxScrollExtent) return;
      position.jumpTo(position.maxScrollExtent);
      _scheduleFollow(jumps + 1);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Whether [metrics] is at the bottom of the list.
  static bool _atBottom(ScrollMetrics metrics) =>
      metrics.maxScrollExtent - metrics.pixels <= _bottomSlack;

  /// Shows Jump to latest when the player is more than about one screen
  /// above the newest text.
  void _updateJump(ScrollMetrics metrics) {
    final show =
        metrics.maxScrollExtent - metrics.pixels > metrics.viewportDimension;
    if (show == _showJump) return;
    // A scroll can end during layout; the button waits for the frame's end.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && show != _showJump) setState(() => _showJump = show);
      });
    } else {
      setState(() => _showJump = show);
    }
  }

  /// A scroll by the player, or a jump, decides whether to follow: at the
  /// bottom it follows, above it the list stays put.
  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    if (notification is ScrollUpdateNotification ||
        notification is ScrollEndNotification) {
      _following = _atBottom(notification.metrics);
      _updateJump(notification.metrics);
    }
    return false;
  }

  /// The list's size changed: it grew, or the keyboard opened. A follow
  /// keeps the newest text in view.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth != 0) return false;
    if (_following) {
      _scheduleFollow();
    } else {
      _updateJump(notification.metrics);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final messages = widget.showWarnings
        ? controller.messages
        : [
            for (final message in controller.messages)
              if (!message.isWarning) message
          ];
    // The streaming card: the narration so far, or "Thinking…" while the
    // model works before its first words (#520).
    final streaming = controller.partial.isNotEmpty && controller.busy;
    final thinking = controller.thinking;
    final card = streaming || thinking;
    final opening = controller.playingOpening;
    if (messages.isEmpty && !card) {
      // Nothing to keep a place in: the first text is followed.
      _following = true;
      _showJump = false;
      return _withAnnouncement(Center(
          child: opening
              ? const _OpeningWelcome()
              : const Text('What do you do?')));
    }
    // New text, a new message or the streaming card: keep it in view.
    if (_following) _scheduleFollow();
    final welcome = opening && card ? 1 : 0;
    // Undo and Regenerate go under the latest narration only (#546).
    final undoAt = controller.canUndo && widget.onUndo != null
        ? messages.lastIndexWhere((message) =>
            !message.isPlayer && !message.isCheck && !message.isWarning)
        : -1;
    // The player can select and copy the conversation: drag on desktop,
    // long-press on mobile (#461).
    final list = SelectionArea(
        child: ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      itemCount: messages.length + welcome + (card ? 1 : 0),
      itemBuilder: (context, index) {
        if (welcome == 1 && index == messages.length) {
          return const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Center(child: _OpeningWelcome()));
        }
        if (index == messages.length + welcome) {
          // Not a live region: chunks are not read out one by one; the
          // finished turn is announced once (#538).
          return Card(
              child: Padding(
            padding: const EdgeInsets.all(12),
            child: streaming
                ? _Spoken('Narrator', roleplayPlainText(controller.partial),
                    child: _StoryText(controller.partial))
                : const _Thinking(),
          ));
        }
        final message = messages[index];
        if (message.isCheck) {
          return _Notice(message.text,
              icon: Icons.casino_outlined, speaker: 'Check');
        }
        if (message.isWarning) {
          return _Notice(message.text,
              icon: Icons.warning_amber_outlined,
              speaker: 'Warning',
              key: const Key('continuity-warning'));
        }
        // The player's notes to the narrator are hidden; an action that
        // was only notes shows nothing (#745). The stored text keeps them.
        final shown =
            message.isPlayer ? withoutDirectives(message.text) : message.text;
        if (shown.isEmpty) return const SizedBox.shrink();
        final bubble = Align(
          alignment:
              message.isPlayer ? Alignment.centerRight : Alignment.centerLeft,
          child: _Spoken(
              message.isPlayer ? 'You' : 'Narrator', roleplayPlainText(shown),
              child: Card(
                  child: Padding(
                padding: const EdgeInsets.all(12),
                child: _StoryText(shown),
              ))),
        );
        if (index != undoAt) return bubble;
        // Outside the narration's Semantics, which hides its children.
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          bubble,
          _TurnActions(
              onUndo: widget.onUndo!, onRegenerate: widget.onRegenerate),
        ]);
      },
    ));
    return _withAnnouncement(NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: Stack(children: [
          Positioned.fill(child: list),
          if (_showJump)
            Positioned(
              right: 16,
              bottom: 16,
              child: IconButton.filled(
                key: const Key('jump-to-latest'),
                tooltip: 'Jump to latest',
                onPressed: followLatest,
                // The label is the button's name for screen readers.
                icon: const Icon(Icons.arrow_downward,
                    semanticLabel: 'Jump to latest'),
              ),
            ),
        ]),
      ),
    ));
  }
}

/// Regenerate and Undo, under the latest narration (#546). Not part of the
/// selectable story text.
class _TurnActions extends StatelessWidget {
  const _TurnActions({required this.onUndo, required this.onRegenerate});

  final VoidCallback onUndo;

  /// Null disables Regenerate, as while no key is saved.
  final VoidCallback? onRegenerate;

  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(
        child: Padding(
          padding: const EdgeInsets.only(left: StorybookSpacing.small),
          child: Wrap(spacing: StorybookSpacing.small, children: [
            TextButton.icon(
                key: const Key('regenerate-turn'),
                onPressed: onRegenerate,
                icon: const Icon(Icons.refresh),
                label: const Text('Regenerate')),
            TextButton.icon(
                key: const Key('undo-turn'),
                onPressed: onUndo,
                icon: const Icon(Icons.undo),
                label: const Text('Undo')),
          ]),
        ),
      );
}

/// [child], read by a screen reader as "[speaker]: [text]" (#538).
class _Spoken extends StatelessWidget {
  const _Spoken(this.speaker, this.text, {required this.child});

  final String speaker;
  final String text;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
      container: true,
      label: '$speaker: $text',
      excludeSemantics: true,
      child: child);
}

/// Story text with its roleplay markup shown (#745): text between
/// asterisks in italics, double asterisks in bold, without the asterisks.
class _StoryText extends StatelessWidget {
  const _StoryText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(children: [
        for (final span in roleplaySpans(text))
          TextSpan(
              text: span.text,
              style: span.italic
                  ? const TextStyle(fontStyle: FontStyle.italic)
                  : span.bold
                      ? const TextStyle(fontWeight: FontWeight.bold)
                      : null),
      ]));
}

/// Shown in the streaming card while the model works before its first
/// words (#520). A live region, so a screen reader says the same text.
class _Thinking extends StatelessWidget {
  const _Thinking();

  static const text = 'Thinking…';

  @override
  Widget build(BuildContext context) => Semantics(
      key: const Key('turn-thinking'),
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontStyle: FontStyle.italic)));
}

/// Shown while the campaign's opening turn plays (#325).
class _OpeningWelcome extends StatelessWidget {
  const _OpeningWelcome();

  static const text = 'Your story begins…';

  @override
  Widget build(BuildContext context) => _Spoken('Welcome', text,
      child: Text(text,
          key: const Key('opening-welcome'),
          textAlign: TextAlign.center,
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontStyle: FontStyle.italic)));
}

/// A line that is not story text: the result of a narrative check, between
/// the action it was rolled for and the narration that follows from it, or
/// a continuity warning after the narration. Neither blocks play.
class _Notice extends StatelessWidget {
  const _Notice(this.text,
      {required this.icon, required this.speaker, super.key});

  final String text;
  final IconData icon;

  /// What a screen reader calls it, "Check" or "Warning" (#538). The icon
  /// is left out: the label already says what it is.
  final String speaker;

  @override
  Widget build(BuildContext context) => _Spoken(speaker, text,
      child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            ExcludeSemantics(child: Icon(icon, size: 18)),
            const SizedBox(width: 8),
            Flexible(
                child:
                    Text(text, style: Theme.of(context).textTheme.bodySmall)),
          ])));
}

/// Chooses the campaign's play style. Pops the style chosen, or null.
class _PlayStyleDialog extends StatefulWidget {
  const _PlayStyleDialog({required this.current});

  final String current;

  @override
  State<_PlayStyleDialog> createState() => _PlayStyleDialogState();
}

class _PlayStyleDialogState extends State<_PlayStyleDialog> {
  late String _style = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Play style'),
        // Scrolls on a phone or at large text (#424), as Content limits does.
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlayStyleChoice(
                    value: _style,
                    onChanged: (style) => setState(() => _style = style)),
                const SizedBox(height: 12),
                const Text('Applies from the next turn. Hit points, conditions '
                    'and checks already recorded are kept, and hidden while '
                    'the campaign is Story (no dice).'),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('play-style-save'),
              onPressed: () => Navigator.of(context).pop(_style),
              child: const Text('Save')),
        ],
      );
}

/// Changes the campaign's content limits. Pops the limits chosen, or null.
class _ContentLimitsDialog extends StatefulWidget {
  const _ContentLimitsDialog({required this.current, this.explicitMode});

  final ContentLimits current;

  /// The Explicit mode sub-menu's 18+ confirmation (#676); null hides it.
  final ExplicitModeStore? explicitMode;

  @override
  State<_ContentLimitsDialog> createState() => _ContentLimitsDialogState();
}

class _ContentLimitsDialogState extends State<_ContentLimitsDialog> {
  late ContentLimits _limits = widget.current;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Content limits'),
        content: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ContentLimitsEditor(
                    value: _limits,
                    explicitMode: widget.explicitMode,
                    onChanged: (limits) => setState(() => _limits = limits)),
                const SizedBox(height: 12),
                const Text('Applies from the next turn.'),
              ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel')),
          TextButton(
              key: const Key('content-limits-save'),
              onPressed: () => Navigator.of(context).pop(_limits),
              child: const Text('Save')),
        ],
      );
}

/// Says an OpenRouter campaign has no key saved, in direct mode (#323),
/// and opens the Providers page, where every key is kept (#449).
class _ConnectBanner extends StatelessWidget {
  const _ConnectBanner({required this.onOpenProviders});

  final VoidCallback onOpenProviders;

  @override
  Widget build(BuildContext context) => MaterialBanner(
        key: const Key('connect-openrouter'),
        leading: const Icon(Icons.link_off),
        content: const Text(
            'This campaign plays through OpenRouter, and no OpenRouter key '
            'is saved. Nothing can happen in the story until you save one '
            'on the Providers page.'),
        actions: [
          TextButton(
              key: const Key('connect-openrouter-providers'),
              onPressed: onOpenProviders,
              child: const Text('Open Providers')),
        ],
      );
}

/// Says the campaign's provider has no key saved, before any turn is
/// played, and offers to save one or to choose another provider (#446).
class _ProviderKeyBanner extends StatelessWidget {
  const _ProviderKeyBanner({
    required this.provider,
    required this.onOpenProviders,
    required this.onChooseModel,
    this.unknown = false,
  });

  final String provider;

  /// The provider is not on this device: a custom provider that was
  /// removed, or one an imported campaign names (#447).
  final bool unknown;
  final VoidCallback onOpenProviders;

  /// Opens the campaign's model choice; null hides it.
  final VoidCallback? onChooseModel;

  @override
  Widget build(BuildContext context) => MaterialBanner(
        key: const Key('connect-provider'),
        leading: const Icon(Icons.link_off),
        content: Text(unknown
            ? 'This campaign plays through a provider that is not on this '
                'device ($provider). Nothing can happen in the story until '
                'you add it on the Providers page, or choose another '
                'provider for this campaign.'
            : 'This campaign plays through $provider, and no '
                '$provider key is saved. Nothing can happen in the story '
                'until you save one on the Providers page, or choose another '
                'provider for this campaign.'),
        actions: [
          TextButton(
              key: const Key('connect-provider-page'),
              onPressed: onOpenProviders,
              child: const Text('Open Providers')),
          if (onChooseModel case final choose?)
            TextButton(
                key: const Key('connect-provider-choose'),
                onPressed: choose,
                child: const Text("Change this campaign's provider")),
        ],
      );
}

/// What this session's model requests have cost so far, as OpenRouter
/// reported it for the model each one used. An estimate: OpenRouter's own
/// activity page has the billed amounts. When the provider reports no cost,
/// only the requests and tokens (#442).
class _SessionCostBar extends StatelessWidget {
  const _SessionCostBar({required this.cost, this.costReported = true});

  final SessionCost cost;

  /// Whether the campaign's provider reports a cost: OpenRouter does;
  /// others show tokens only, from the start (#442, #446).
  final bool costReported;

  @override
  Widget build(BuildContext context) {
    final model = cost.model;
    final style = Theme.of(context).textTheme.bodySmall;
    final summary = !costReported && cost.requests == 0
        ? 'Session usage: no requests yet'
        : cost.summary;
    return Tooltip(
      message: cost.hasCost && costReported
          ? 'An estimate from what OpenRouter reported for each request '
              'since this screen opened. Your OpenRouter activity page has '
              'the amounts billed.'
          : 'The tokens the provider reported for each request since this '
              'screen opened. It reported no cost.',
      child: Padding(
        key: const Key('session-cost'),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Row(children: [
          const Icon(Icons.payments_outlined, size: 16),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              model == null ? summary : '$summary · $model',
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ]),
      ),
    );
  }
}

/// Says an offline build's narration is a placeholder (#323).
class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.fromLTRB(12, 12, 12, 0),
        child: Row(key: Key('offline-notice'), children: [
          Icon(Icons.cloud_off, size: 16),
          SizedBox(width: 6),
          Expanded(
              child: Text('Offline test build: turns are placeholder text, '
                  'not a story. Release builds play through the provider you '
                  'choose.')),
        ]),
      );
}

/// A thin bar under the story while the campaign loads or a turn plays, in
/// simple mode in place of the `Status:` line (#431). It takes the storybook
/// colours from the theme and says what is happening to screen readers.
class _TurnProgress extends StatelessWidget {
  const _TurnProgress({required this.loading});

  /// Whether the campaign is loading rather than a turn playing.
  final bool loading;

  @override
  Widget build(BuildContext context) => Padding(
        key: const Key('turn-progress'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: LinearProgressIndicator(
            semanticsLabel:
                loading ? 'Loading the campaign' : 'Playing the turn'),
      );
}

/// The last error, with Retry (or reload when offline) and Dismiss.
class _TurnErrorBanner extends StatelessWidget {
  const _TurnErrorBanner({required this.controller, required this.onDismiss});

  final ConversationController controller;

  /// Hides the error, and gives the action box back when the failed turn
  /// was not saved (#509).
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) =>
      MaterialBanner(content: Text(controller.errorMessage ?? ''), actions: [
        TextButton(
            onPressed: controller.status == TurnStatus.offline
                ? controller.reload
                : controller.canRetry
                    ? controller.retry
                    : null,
            child: const Text('Retry')),
        TextButton(onPressed: onDismiss, child: const Text('Dismiss')),
      ]);
}

/// The action field and Send button, with the Text size button first when
/// there is one. Only the field is at the story text size (#418): the
/// buttons, and the panel the Text size button opens, are not. The field
/// is at most [maxInputHeight] tall and scrolls inside past it, and its
/// hint is one line, so the composer stays short on a phone (#424).
class _Composer extends StatelessWidget {
  const _Composer(
      {required this.input,
      required this.enabled,
      required this.onSend,
      required this.textPercent,
      this.maxInputHeight = double.infinity,
      this.textSizeButton});

  final TextEditingController input;
  final bool enabled;
  final VoidCallback onSend;
  final int textPercent;
  final double maxInputHeight;
  final Widget? textSizeButton;

  /// Enter and numpad Enter send; Shift+Enter falls through, so the
  /// platform adds a new line (#534). Enter on blank text, or while the
  /// field is disabled, does nothing, and adds no new line either. While an
  /// input method is composing, Enter falls through and confirms the text.
  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key != LogicalKeyboardKey.enter &&
        key != LogicalKeyboardKey.numpadEnter) {
      return KeyEventResult.ignored;
    }
    if (event is KeyUpEvent ||
        HardwareKeyboard.instance.isShiftPressed ||
        input.value.composing.isValid) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent && enabled && input.text.trim().isNotEmpty) {
      onSend();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => SafeArea(
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            if (textSizeButton case final button?) ...[
              button,
              const SizedBox(width: 8),
            ],
            Expanded(
                child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: maxInputHeight),
              child: StoryTextScale(
                percent: textPercent,
                child: Focus(
                  canRequestFocus: false,
                  skipTraversal: true,
                  onKeyEvent: _onKey,
                  // The keyboard shows Send in place of a new line (#534).
                  child: TextField(
                      controller: input,
                      enabled: enabled,
                      minLines: 1,
                      maxLines: 4,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => onSend(),
                      decoration: const InputDecoration(
                          hintText: 'Describe an action or dialogue',
                          hintMaxLines: 1,
                          border: OutlineInputBorder())),
                ),
              ),
            )),
            const SizedBox(width: 8),
            IconButton.filled(
                onPressed: enabled ? onSend : null,
                tooltip: 'Send',
                icon: const Icon(Icons.send)),
          ])));
}

/// A suggestion for a stalled scene. It is advice only: the player may
/// follow it, ignore it or dismiss it, and it sends nothing by itself.
/// When [compact], Dismiss goes under the text, so the text keeps the
/// width on a phone (#424).
class _PacingPrompt extends StatelessWidget {
  const _PacingPrompt(
      {required this.message, required this.onDismiss, this.compact = false});

  final String message;
  final VoidCallback onDismiss;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final dismiss = TextButton(
        key: const Key('pacing-dismiss'),
        onPressed: onDismiss,
        child: const Text('Dismiss'));
    final text = Text('Suggestion: $message');
    return Padding(
        key: const Key('pacing-prompt'),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: compact
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.lightbulb_outline),
                const SizedBox(width: 8),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      text,
                      Align(alignment: Alignment.centerRight, child: dismiss),
                    ])),
              ])
            : Row(children: [
                const Icon(Icons.lightbulb_outline),
                const SizedBox(width: 8),
                Expanded(child: text),
                dismiss,
              ]));
  }
}

/// Says the campaign's models differ from the default models (#510), with
/// Use my defaults, Keep and Don't ask for this campaign. The buttons wrap
/// under the text, so the text keeps the width on a phone.
class _DefaultModelsNotice extends StatelessWidget {
  const _DefaultModelsNotice({
    required this.check,
    required this.onUse,
    required this.onKeep,
    required this.onDontAsk,
    this.compact = false,
  });

  final DefaultModelsCheck check;
  final VoidCallback onUse;
  final VoidCallback onKeep;
  final VoidCallback onDontAsk;
  final bool compact;

  /// One line per differing task.
  static String _line(ModelDifference difference) => switch (difference.task) {
        ModelTask.turns => 'This campaign uses ${difference.campaign}. '
            'Your default is ${difference.defaults}.',
        ModelTask.outline => 'Outline: ${difference.campaign}; your default '
            'is ${difference.defaults}.',
        ModelTask.characters => 'Character cards: ${difference.campaign}; '
            'your default is ${difference.defaults}.',
      };

  @override
  Widget build(BuildContext context) => Padding(
      key: const Key('model-defaults-notice'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.tune),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text([for (final d in check.differences) _line(d)].join('\n'),
              key: const Key('model-defaults-text')),
          Align(
            alignment: compact ? Alignment.centerRight : Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              alignment: WrapAlignment.end,
              children: [
                TextButton(
                    key: const Key('model-defaults-use'),
                    onPressed: onUse,
                    child: const Text('Use my defaults')),
                TextButton(
                    key: const Key('model-defaults-keep'),
                    onPressed: onKeep,
                    child: const Text('Keep')),
                TextButton(
                    key: const Key('model-defaults-dont-ask'),
                    onPressed: onDontAsk,
                    child: const Text("Don't ask for this campaign")),
              ],
            ),
          ),
        ])),
      ]));
}
