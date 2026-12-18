import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show EngineRules, Location, gameMasterContinueDirection;
import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/campaigns/campaign_model_settings_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/default_models_service.dart';
import '../services/campaigns/house_rules_service.dart';
import '../services/campaigns/level_up_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/conversation/conversation_cache.dart';
import '../services/conversation/conversation_controller.dart';
import '../services/conversation/play_readiness_controller.dart';
import '../services/journal/journal_service.dart';
import '../services/local_cache.dart';
import '../services/model_router.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/outlines/outline_service.dart';
import '../services/places/place_editor.dart' show PlaceEditException;
import '../services/user_messages.dart' show describeFailure;
import '../services/places/places_service.dart';
import '../services/places/suggested_places.dart' show PlaceSuggestion;
import '../services/portable/story_exporter.dart';
import '../services/provider_mode.dart';
import '../services/secure_key_store.dart';
import '../services/settings/director_mode_store.dart';
import '../services/settings/npc_intent_store.dart';
import '../services/settings/read_aloud_settings_store.dart';
import '../services/settings/first_use_store.dart';
import '../services/settings/story_text_size_store.dart';
import '../services/speech/speech_service.dart';
import '../services/speech/story_voices_service.dart';
import '../services/turn_stream_client.dart';
import '../theme/open_book.dart';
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
import 'widgets/house_rules_field.dart';
import 'widgets/npc_intent_dialog.dart';
import 'widgets/messages.dart';
import 'widgets/play/composer.dart';
import 'widgets/play/margin_note.dart';
import 'widgets/play/message_list.dart';
import 'widgets/play/play_actions.dart';
import 'widgets/play/play_banners.dart';
import 'widgets/play/play_dialogs.dart';
import 'widgets/play/read_aloud.dart';
import 'widgets/recap_flyout.dart';
import 'widgets/save_file.dart';
import 'widgets/new_dot.dart' show NewDotIds;
import 'widgets/places_view_switch.dart' show PlacesViewKind;
import 'widgets/play/coach_marks.dart';
import 'widgets/story_text_size.dart';
import 'widgets/confirm_dialog.dart';

export '../services/conversation/conversation_cache.dart'
    show ConversationMessage;
export '../services/conversation/conversation_controller.dart' show TurnStatus;

/// Plays one campaign: its history, recap and the turn being played. The
/// state lives in a [ConversationController].
class ConversationPage extends StatefulWidget {
  const ConversationPage({
    required this.campaignId,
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
    this.levelUps,
    this.contentLimits,
    this.houseRules,
    this.modelSettings,
    this.models,
    this.providers,
    this.keyStore,
    this.textSize,
    this.readAloud,
    this.speech,
    this.storyVoices,
    this.directorMode,
    this.npcIntent,
    this.defaultModels,
    this.story,
    this.saveStory,
    this.firstUse,
    this.playOpening = false,
    this.advancedFeatures = true,
    this.gameMaster = false,
    super.key,
  });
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

  /// Offers the player's character a level when the story finishes an act
  /// (#572). Needs [cast] to open the editor. Null offers none.
  final LevelUpService? levelUps;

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

  /// How narration is read aloud (#769): voice, speed and Read new replies
  /// aloud. Null hides read-aloud, as does a null [speech].
  final ReadAloudSettingsStore? readAloud;

  /// Reads narration aloud (#769). Null, or unavailable on the device,
  /// hides the play buttons and the Read aloud action.
  final SpeechService? speech;

  /// The story's speakers and the voices chosen for them (#772). Null reads
  /// every passage in one voice.
  final StoryVoicesService? storyVoices;

  /// Each campaign's director mode. The Last prompt view (#471) shows the
  /// prompt only with it on. Null hides Last prompt.
  final DirectorModeStore? directorMode;

  /// Each campaign's NPC action draw (#835), offered with Advanced
  /// features. Null hides the action.
  final NpcIntentStore? npcIntent;

  /// The default models (#510): in direct mode the screen says when the
  /// campaign's models differ from them, and the Model dialog can make the
  /// campaign's the defaults. Null shows no notice.
  final DefaultModelsService? defaultModels;

  /// Exports the campaign's story as Markdown, from More in both modes
  /// (#548). Null hides Export story.
  final StoryExporter? story;

  /// Saves an exported story; the platform save dialog by default (#548).
  final SaveBundle? saveStory;

  /// Whether the first-use coach marks are still to be shown (#937). They
  /// open once over this screen and are then recorded as done. Null shows
  /// none.
  final FirstUseStore? firstUse;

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

  /// Whether the campaign is a game master story the player directs (#782):
  /// the composer is Continue, directions are notes, and an empty turn
  /// continues the story.
  final bool gameMaster;
  @override
  State<ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<ConversationPage>
    with WidgetsBindingObserver {
  /// The window width from which play is an open book (#747): a two-page
  /// spread with the panels on the facing page, each page about a phone's
  /// width. Below it play fills the window under an app bar, as on a phone,
  /// where the book's frame would cost the story too much room.
  static const double _bookWidth = 1000;

  /// The width below which the app bar shows Recap, Characters and Journal,
  /// with the other actions under More, and the body uses the tighter caps
  /// (#424). The same as `OpenBook.spreadWidth`.
  static const double _compactWidth = 720;

  /// The window width from which Characters docks on the facing page
  /// instead of opening a bottom sheet (#514, #747): each page of the book
  /// has room for the Characters view.
  static const double _dockWidth = 1120;

  /// The share of the body height the panels above the story may take
  /// before they scroll, without the book. The same as
  /// `OpenBook.maxLeftShare`.
  static const double _aboveShare = 0.4;

  /// The same on a narrow window (#424).
  static const double _aboveShareCompact = 0.3;

  /// The share of the book page's height the rows below the story
  /// (outcomes, status, Cancel and banners) may take before they scroll.
  static const double _belowShareBook = 0.4;

  /// The same without the book, on a wide window. The same as the open
  /// book's footer.
  static const double _belowShare = 1 / 3;

  /// The same on a narrow window (#424).
  static const double _belowShareCompact = 0.2;

  /// The share of the body height the action field may take before it
  /// scrolls inside (#424).
  static const double _inputShare = 0.25;

  /// The width an action icon takes in the book's actions strip.
  static const double _iconWidth = 48;

  final _input = TextEditingController();

  /// The story list, so sending an action can show the newest text (#533).
  final _messageList = GlobalKey<PlayMessageListState>();
  late final ConversationController _controller = ConversationController(
    campaignId: widget.campaignId,
    streamClient: widget.streamClient,
    cache: ConversationCache(widget.cache, widget.campaignId),
  )..gameMaster = widget.gameMaster;

  /// Whether the campaign can play on this device: its key, its provider
  /// and the default models notice (#574).
  late final PlayReadinessController _readiness = PlayReadinessController(
    campaignId: widget.campaignId,
    direct: _direct,
    advancedFeatures: widget.advancedFeatures,
    keyStore: widget.keyStore,
    providers: widget.providers,
    modelSettings: widget.modelSettings,
    defaultModels: widget.defaultModels,
  );

  bool get _direct => widget.streamClient.mode == ProviderMode.direct;

  /// The Characters view's data (#514), or null without the service.
  CharactersController? _characters;

  /// Whether the Characters panel is docked, on a wide window (#514). Kept
  /// while the window is narrower, so it comes back on widening.
  bool _charactersDocked = false;

  /// Whether a turn was playing at the controller's last change: a turn
  /// that ends reloads the Characters view (#514).
  bool _wasBusy = false;

  /// The level-up the story has earned and the player has not dealt with
  /// yet (#572), or null.
  LevelUpOffer? _levelUp;

  /// The places the latest turn suggested that are still undecided (#805).
  List<PlaceSuggestion> _suggestions = const [];

  /// How many places are suggested and undecided, for the Places action
  /// (#806).
  int _suggestedCount = 0;

  /// The story text size, in percent of the system size (#418).
  int _textPercent = StoryTextSize.standard;

  /// Whether the player changed the size: a change made before the saved
  /// size loads wins over it.
  bool _textSizeChanged = false;

  /// Whether the first-use coach marks are up (#937).
  bool _coaching = false;

  /// Shows the coach marks once, when the store says they are waiting.
  void _startCoachMarks() {
    if (!mounted || widget.firstUse?.coachMarksPending != true) return;
    setState(() => _coaching = true);
  }

  void _endCoachMarks() {
    if (!_coaching) return;
    setState(() => _coaching = false);
    unawaited(widget.firstUse?.finishCoachMarks());
  }

  @override
  void initState() {
    super.initState();
    if (widget.firstUse != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startCoachMarks());
    }
    if (widget.characters case final service?) {
      _characters = CharactersController(
        campaignId: widget.campaignId,
        service: service,
      );
    }
    _controller.addListener(_recheckAfterFailure);
    _controller.addListener(_refreshAfterTurn);
    unawaited(_start());
    if (_speech case final speech?) {
      unawaited(widget.readAloud!.load());
      unawaited(_loadStoryVoices());
      speech.addListener(_speechChanged);
      WidgetsBinding.instance.addObserver(this);
      unawaited(
        speech.ensureReady().then((_) {
          if (mounted) setState(() {});
        }, onError: (Object _) {}),
      );
    }
    if (widget.textSize case final store?) {
      HardwareKeyboard.instance.addHandler(_handleKey);
      unawaited(
        store.load().then((percent) {
          if (mounted && !_textSizeChanged) {
            setState(() => _textPercent = percent);
          }
          // Unreadable: keep the system size.
        }, onError: (Object _) {}),
      );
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
        widget.textSize!.save(percent).then((_) {}, onError: (Object _) {}),
      );
    }
    _announceTextSize();
  }

  /// Says the size, also at a limit, so a key press is never silent. On
  /// Android the panel's readout is a live region instead: Android has
  /// deprecated announcement events.
  void _announceTextSize() {
    if (defaultTargetPlatform == TargetPlatform.android) return;
    unawaited(
      SemanticsService.sendAnnouncement(
        View.of(context),
        'Text size $_textPercent%',
        Directionality.of(context),
      ),
    );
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
    unawaited(_readiness.checkDefaults());
    await Future.wait([_readiness.checkConnection(), _controller.reload()]);
    unawaited(_checkLevelUp());
    unawaited(_checkSuggestions());
    _maybePlayOpening();
  }

  /// Use my defaults: the campaign plays with the default models from its
  /// next turn (#510).
  Future<void> _useDefaults() async {
    final error = await _readiness.useDefaults();
    if (error != null) {
      _showSnack(error);
      return;
    }
    if (!mounted) return;
    _showSnack(
      'This campaign now uses your default models from its next '
      'turn.',
    );
    // The provider may have changed, and may have a key where the last
    // had none.
    await _recheckConnection();
  }

  void _showSnack(String message) {
    if (mounted) {
      context.showMessage(message);
    }
  }

  /// Starts the opening once play is possible: not while the key is missing
  /// (#323); the controller checks the rest.
  void _maybePlayOpening() {
    if (widget.playOpening && mounted && _readiness.canPlay) {
      _controller.startOpening();
    }
  }

  /// Checks the key again, and plays the opening held back while it was
  /// missing.
  Future<void> _recheckConnection() async {
    if (await _readiness.recheckConnection()) _maybePlayOpening();
  }

  /// Opens the Providers page, then checks for a key again (#446).
  Future<void> _openProviders() async {
    await Navigator.of(context).pushNamed('/providers');
    unawaited(_readiness.checkDefaults());
    await _readiness.checkConnection();
    _maybePlayOpening();
  }

  /// A failed turn may mean the key was deleted since the screen opened.
  void _recheckAfterFailure() =>
      _readiness.turnErrorChanged(hasError: _controller.errorMessage != null);

  /// A turn that ends may have changed hit points or conditions: reloads
  /// the Characters view once a load was asked for (#514), even one still
  /// running or one that failed (#543). Not awaited, so it never delays play.
  void _refreshAfterTurn() {
    final busy = _controller.busy;
    if (_wasBusy && !busy && (_characters?.started ?? false)) {
      unawaited(_characters!.refresh());
    }
    if (_wasBusy && !busy) {
      unawaited(_checkLevelUp());
      unawaited(_checkSuggestions());
    }
    _wasBusy = busy;
  }

  /// Reads the places the latest turn suggested and nobody has decided on
  /// (#805). Only with Advanced features on, which show the map.
  Future<void> _checkSuggestions() async {
    final places = widget.places;
    if (places == null || !widget.advancedFeatures) return;
    List<PlaceSuggestion> found;
    try {
      found = await places.suggestions.ofLatestTurn(widget.campaignId);
    } catch (_) {
      // The note is extra: places that cannot be read give none.
      found = const [];
    }
    if (!mounted) return;
    final same =
        found.length == _suggestions.length &&
        [for (final s in found) s.place.id].join() ==
            [for (final s in _suggestions) s.place.id].join();
    var count = 0;
    try {
      count = (await places.suggestions.suggested(widget.campaignId)).length;
    } catch (_) {}
    if (!mounted) return;
    if (!same || count != _suggestedCount) {
      setState(() {
        _suggestions = found;
        _suggestedCount = count;
      });
    }
  }

  /// Puts a suggested place on the map, or skips it, and says so (#805).
  Future<void> _decideSuggestion(
    PlaceSuggestion suggestion, {
    required bool add,
  }) async {
    final places = widget.places;
    if (places == null) return;
    final name = suggestion.place.name;
    try {
      if (add) {
        await places.suggestions.add(widget.campaignId, suggestion.place.id);
      } else {
        await places.suggestions.skip(widget.campaignId, suggestion.place.id);
      }
      if (mounted) {
        context.showMessage(
          add
              ? 'Added $name to the map${suggestion.alsoAdds.isEmpty ? '' : ', with ${suggestion.alsoAdds.map((p) => p.name).join(', ')}'}.'
              : 'Skipped $name.',
        );
      }
    } on PlaceEditException catch (error) {
      if (mounted) context.showMessage(error.message);
    } catch (error) {
      if (mounted) {
        context.showMessage(describeFailure('That did not work', error));
      }
    }
    await _checkSuggestions();
  }

  /// Asks whether the story has earned the player a level (#572).
  Future<void> _checkLevelUp() async {
    final service = widget.levelUps;
    if (service == null || widget.cast == null) return;
    final offer = await service.offer(widget.campaignId);
    if (!mounted) return;
    if (offer?.actId != _levelUp?.actId ||
        offer?.newLevel != _levelUp?.newLevel ||
        offer?.experience != _levelUp?.experience) {
      setState(() => _levelUp = offer);
    }
  }

  /// The campaign's engine rules, for the sheet builder's multiclass
  /// prerequisites (#873); the standard ones when they cannot be read.
  Future<EngineRules> _campaignEngineRules() async {
    try {
      return await widget.houseRules?.loadEngineRules(widget.campaignId) ??
          EngineRules.standard;
    } catch (_) {
      return EngineRules.standard;
    }
  }

  /// Opens the editor at the next level; the level counts as taken only when
  /// the character is saved at it (#572).
  Future<void> _takeLevelUp(LevelUpOffer offer) async {
    final cast = widget.cast;
    final service = widget.levelUps;
    if (cast == null || service == null) return;
    final engineRules = await _campaignEngineRules();
    if (!mounted) return;
    final saved = await editCampaignCharacter(
      context,
      campaignId: widget.campaignId,
      characterId: offer.characterId,
      role: editorRoleOf(PlayCharacterRole.player).$1,
      roleLabel: 'Your character',
      narrative: false,
      cast: cast,
      advancedFeatures: widget.advancedFeatures,
      levelUp: true,
      engineRules: engineRules,
    );
    if (!mounted) return;
    if (_characters case final characters?) unawaited(characters.refresh());
    if (!saved) return;
    await service.settleIfLevelled(offer, widget.campaignId);
    if (!mounted) return;
    await _checkLevelUp();
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Gives up the level for the finished act (#572).
  Future<void> _skipLevelUp(LevelUpOffer offer) async {
    await widget.levelUps?.settle(offer, widget.campaignId);
    if (mounted) await _checkLevelUp();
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
        onPressed: _controller.busy ? null : () => _editCharacter(character),
      ),
    );
  }

  /// Opens the editor for [character] over the Characters view, which stays
  /// open (#515). Only this campaign's copy changes. On return the view
  /// reloads, and after a save the conversation too (the status lines). The
  /// typed text is kept: it is this page's.
  Future<void> _editCharacter(PlayCharacter character) async {
    final cast = widget.cast;
    if (cast == null) return;
    final (role, label) = editorRoleOf(character.role);
    final engineRules = await _campaignEngineRules();
    if (!mounted) return;
    final saved = await editCampaignCharacter(
      context,
      campaignId: widget.campaignId,
      characterId: character.id,
      role: role,
      roleLabel: label,
      narrative: _characters?.characters?.narrative ?? false,
      cast: cast,
      advancedFeatures: widget.advancedFeatures,
      engineRules: engineRules,
    );
    if (!mounted) return;
    if (_characters case final characters?) unawaited(characters.refresh());
    if (saved && !_controller.busy) await _controller.reload();
  }

  /// The speech service when read-aloud can be offered: both it and its
  /// settings are given (#769).
  SpeechService? get _speech => widget.readAloud == null ? null : widget.speech;

  /// [_speech] once something can read: a device voice, or the speech
  /// server (#815).
  SpeechService? get _availableSpeech =>
      (_speech?.canRead ?? false) ? _speech : null;

  /// The cloud voice failure already shown (#770).
  int _shownProblem = 0;

  /// The story's speakers and chosen voices, once read (#772).
  StoryVoices? _storyVoices;

  /// Reads the story's speakers and chosen voices, so the next passage is
  /// read in several voices.
  Future<void> _loadStoryVoices() async {
    final service = widget.storyVoices;
    if (service == null) return;
    final loaded = await service.load(widget.campaignId);
    if (mounted) setState(() => _storyVoices = loaded);
  }

  /// What a passage needs to be read in several voices, or null when the
  /// story has no NPC or the voices are not read yet (one voice reads).
  SpeechVoices? _speechVoices() {
    final story = _storyVoices;
    if (story == null || story.speakers.cast.isEmpty) return null;
    return SpeechVoices(
      cast: story.speakers.cast,
      overrides: story.voices,
      language: Localizations.localeOf(context).languageCode,
    );
  }

  /// The on-device voice pauses its stall watchdog while the app is in the
  /// background (#898).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) =>
      _speech?.appLifecycleChanged(state);

  /// Shows a cloud voice failure once, with **Use device voice**.
  void _speechChanged() {
    final speech = _speech;
    if (speech != null && mounted) {
      final notice = speech.notice;
      if (notice != null) {
        speech.clearNotice();
        context.showMessage(notice);
      }
    }
    final problem = speech?.problem;
    if (speech == null || problem == null || problem.id == _shownProblem) {
      return;
    }
    // The settings dialog shows the failure of **Try it** itself.
    if (problem.passageKey == 'preview' || !mounted) return;
    _shownProblem = problem.id;
    // Retry, Use device voice for what is left, or dismiss to stop (#816).
    context.showMessage(
      problem.message,
      trailing: TextButton(
        key: const Key('read-aloud-retry'),
        onPressed: () {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          unawaited(speech.retry(problem));
        },
        child: const Text('Retry'),
      ),
      action: SnackBarAction(
        key: const Key('read-aloud-use-device'),
        label: 'Use device voice',
        onPressed: () => unawaited(speech.useDeviceVoice(problem)),
      ),
    );
    speech.clearProblem();
  }

  @override
  void dispose() {
    _speech?.removeListener(_speechChanged);
    WidgetsBinding.instance.removeObserver(this);
    // Leaving play stops reading (#769) and frees the on-device voice's
    // model (#898).
    unawaited(_speech?.stop());
    unawaited(_speech?.releaseKokoro());
    if (widget.textSize != null) {
      HardwareKeyboard.instance.removeHandler(_handleKey);
    }
    _controller.removeListener(_recheckAfterFailure);
    _controller.removeListener(_refreshAfterTurn);
    _controller.dispose();
    _readiness.dispose();
    _characters?.dispose();
    _input.dispose();
    super.dispose();
  }

  /// Opens the outline, then reloads: approving one changes the scene.
  Future<void> _openOutline(OutlineService outlines) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OutlineReviewPage(
          campaignId: widget.campaignId,
          outlines: outlines,
        ),
      ),
    );
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Opens the NPC state, then reloads: the player may have set the
  /// relationship there (#648), which the status line shows.
  Future<void> _openNpcState(NpcStateService npcState) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            NpcStatePage(campaignId: widget.campaignId, npcState: npcState),
      ),
    );
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Opens the campaign's other NPCs, then reloads: their hit points and
  /// conditions may be shown, and the Characters view (#514) may have NPCs
  /// added or edited.
  Future<void> _openCast(CampaignCastService cast) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CampaignCastPage(
          campaignId: widget.campaignId,
          cast: cast,
          advancedFeatures: widget.advancedFeatures,
        ),
      ),
    );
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
      builder: (context) => PlayStyleDialog(current: current),
    );
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await service.set(widget.campaignId, chosen);
    } on PlayStyleException catch (error) {
      if (mounted) {
        context.showMessage(error.message);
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
    // The story model, for the warning when it refused Explicit mode
    // before (#700). No warning when it cannot be read.
    final router = widget.providers;
    final storyModel = await router?.storyModelOf(widget.campaignId);
    if (!mounted) return;
    final chosen = await showDialog<ContentLimits>(
      context: context,
      builder: (context) => ContentLimitsDialog(
        current: current ?? const ContentLimits(),
        explicitMode: service.explicitMode,
        refusals: router?.refusalFlags,
        storyModel: storyModel,
      ),
    );
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await service.set(widget.campaignId, chosen);
    } on ContentLimitsException catch (error) {
      if (mounted) {
        context.showMessage(error.message);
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
        current: current.text,
        engineRules: current.engineRules,
      ),
    );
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

  /// Lets the player turn the NPC action draw on or off (#835). It applies
  /// from the next turn.
  Future<void> _changeNpcIntent(NpcIntentStore store) async {
    final bool current;
    try {
      current = await store.isOn(widget.campaignId);
    } catch (_) {
      return;
    }
    if (!mounted) return;
    final chosen = await showDialog<bool>(
      context: context,
      builder: (context) => NpcIntentDialog(current: current),
    );
    if (chosen == null || chosen == current || !mounted) return;
    try {
      await store.set(widget.campaignId, on: chosen);
    } catch (_) {
      if (mounted) context.showMessage('The setting could not be saved.');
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
              },
      ),
    );
    // Make these my defaults may have changed the default models.
    if (chosen == null) unawaited(_readiness.checkDefaults());
    if (chosen == null || !mounted) return;
    try {
      if (await service.set(widget.campaignId, chosen) && mounted) {
        context.showMessage('Model saved. Applies from the next turn.');
      }
    } on CampaignModelSettingsException catch (error) {
      if (mounted) {
        context.showMessage(error.message);
      }
      return;
    }
    // The provider may have changed, and may have a key where the last
    // had none (#446).
    if (!mounted) return;
    unawaited(_readiness.checkDefaults());
    await _recheckConnection();
  }

  /// Exports the story as Markdown (#548). A cancelled save shows no
  /// message.
  Future<void> _exportStory(StoryExporter story) async {
    final message = await exportStory(
      story,
      widget.campaignId,
      save: widget.saveStory,
    );
    if (message != null && mounted) context.showMessage(message);
  }

  void _openJournal(JournalService journal) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            JournalPage(campaignId: widget.campaignId, journal: journal),
      ),
    );
  }

  /// Opens Map and places on the view last used (#950); the page's own
  /// switch moves between the two. The map is the first view.
  Future<void> _openPlaces(PlacesService places) async {
    final last = await places.lastView();
    if (!mounted) return;
    final route = MaterialPageRoute<void>(
      builder: (_) => last == PlacesViewKind.places.name
          ? PlacesPage(
              campaignId: widget.campaignId,
              places: places,
              newPlacesSetting: widget.advancedFeatures,
              onTravel: _travelTo,
            )
          : MapPage(
              campaignId: widget.campaignId,
              places: places,
              onTravel: _travelTo,
            ),
    );
    await Navigator.of(context).push(route);
    // A place may have been decided there (#805).
    if (mounted) await _checkSuggestions();
  }

  /// Go here on a place (#354): back to play, with the journey there in
  /// the action field for the player to edit or send. Nothing is sent; the
  /// narrator decides what the journey involves.
  void _travelTo(Location place) {
    if (!mounted) return;
    final play = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == play);
    _prefillAction('I travel to ${place.name}.');
  }

  /// Puts [action] in the action field, in place of what was there, with
  /// the cursor at its end.
  void _prefillAction(String action) {
    _input.value = TextEditingValue(
      text: action,
      selection: TextSelection.collapsed(offset: action.length),
    );
  }

  void _openLastPrompt(
    ConversationController controller,
    DirectorModeStore directorMode,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LastPromptPage(
          campaignId: widget.campaignId,
          controller: controller,
          directorMode: directorMode,
        ),
      ),
    );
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
          title: Text(
            opening
                ? 'Stop the opening scene and leave?'
                : 'Stop this turn and leave?',
          ),
          content: const Text(
            'The story is still being written. Stopping '
            'it now may lose this turn.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Stop and leave'),
            ),
            FilledButton(
              autofocus: true,
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep playing'),
            ),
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
    if (_readiness.connected == false) return;
    if (_controller.send(_input.text)) {
      unawaited(_speech?.stop());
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
    final directed = widget.gameMaster;
    final confirmed = await confirm(
      context,
      title: opening ? 'Undo the opening scene?' : 'Undo this turn?',
      message: opening
          ? 'The opening scene is removed. Changes made since the story '
                'began, such as hit points edited in Characters, are undone '
                'too. Places, lore and the facts you pinned are kept.'
          : 'The reply is removed and ${directed ? 'your direction' : 'your action'} goes back in the box. '
                'Changes made since the turn before it, such as hit points '
                'edited in Characters, are undone too. Places, lore and the '
                'facts you pinned are kept.',
      confirmLabel: 'Undo',
      confirmKey: const Key('confirm-undo'),
      filledConfirm: true,
    );
    if (confirmed != true || !mounted) return;
    unawaited(_speech?.stop());
    final action = await _controller.undo();
    // The undone turn's suggestions went with it (#805).
    await _checkSuggestions();
    if (!mounted ||
        action == null ||
        action.isEmpty ||
        (directed && action == gameMasterContinueDirection) ||
        _input.text.trim().isNotEmpty) {
      return;
    }
    _input.value = TextEditingValue(
      text: action,
      selection: TextSelection.collapsed(offset: action.length),
    );
  }

  /// Plays the latest turn again, with no confirmation (#546).
  Future<void> _regenerate() async {
    if (_readiness.connected == false) return;
    unawaited(_speech?.stop());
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
      selection: TextSelection.collapsed(offset: action.length),
    );
  }

  /// The actions, in the app bar or in the book's strip (#747), for icons
  /// [width] wide in all (unbounded in the app bar). Every action as an
  /// icon when they all fit, except on a [narrow] window (#424). Otherwise
  /// Recap,
  /// Characters (#514) and Journal as icons and the rest under More, with
  /// Map and places (#424, #950); without Characters, Map and places stays
  /// an icon. When even those do not fit, it and then Journal go under More
  /// too. In simple
  /// mode (#431), Recap and Characters, with Campaign NPCs and Reload
  /// campaign under More, at every width. Hidden services are left out
  /// either way, and every action but Recap, Characters and Last prompt is
  /// disabled while a turn plays. Export story (#548) goes beside Reload
  /// campaign in every layout. Last prompt (#471) is shown in direct mode
  /// only. In the book from [_dockWidth] ([wide]), Characters docks on the
  /// facing page instead of opening a bottom sheet. With [ConversationPage.cast], each
  /// character in Characters has an Edit button (#515), disabled while a
  /// turn plays.
  List<Widget> _actions(
    ConversationController controller, {
    required double width,
    required bool narrow,
    required bool wide,
  }) {
    VoidCallback? unlessBusy(VoidCallback action) =>
        controller.busy ? null : action;
    bool fits(int icons) => icons * _iconWidth <= width;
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
        : PlayAction(
            'Campaign outline',
            Icons.account_tree_outlined,
            unlessBusy(() => _openOutline(outlines)),
          );
    final npc = npcState == null
        ? null
        : PlayAction(
            'NPC state',
            Icons.psychology_outlined,
            unlessBusy(() => _openNpcState(npcState)),
          );
    final npcs = cast == null
        ? null
        : PlayAction(
            'Campaign NPCs',
            Icons.groups_outlined,
            unlessBusy(() => _openCast(cast)),
          );
    final style = playStyle == null
        ? null
        : PlayAction(
            'Play style',
            Icons.tune,
            unlessBusy(() => _changePlayStyle(playStyle)),
            key: const Key('play-style'),
          );
    final limits = contentLimits == null
        ? null
        : PlayAction(
            'Content limits',
            Icons.shield_outlined,
            unlessBusy(() => _changeContentLimits(contentLimits)),
            key: const Key('content-limits'),
          );
    final rules = houseRules == null
        ? null
        : PlayAction(
            'House rules',
            Icons.gavel_outlined,
            unlessBusy(() => _changeHouseRules(houseRules)),
            key: const Key('open-house-rules'),
          );
    final model = modelSettings == null
        ? null
        : PlayAction(
            'Model',
            Icons.smart_toy_outlined,
            unlessBusy(() => _changeModel(modelSettings)),
            key: const Key('campaign-model'),
          );
    final journalAction = journal == null
        ? null
        : PlayAction(
            'Journal',
            Icons.menu_book_outlined,
            unlessBusy(() => _openJournal(journal)),
          );
    final placesAction = places == null
        ? null
        : PlayAction(
            'Map and places',
            Icons.explore_outlined,
            unlessBusy(() => _openPlaces(places)),
            key: const Key('open-places'),
            waiting: widget.advancedFeatures ? _suggestedCount : 0,
            firstUse: widget.firstUse,
            newDotId: NewDotIds.mapAndPlaces,
          );
    final reload = PlayAction(
      'Reload campaign',
      Icons.refresh,
      unlessBusy(controller.reload),
    );
    // The settings show with no device voice, so a speech server can be set
    // up (#815).
    final speech = _speech;
    // Only settings, so a turn playing is fine (#769).
    final readAloud = speech == null
        ? null
        : PlayAction(
            'Read-aloud settings',
            Icons.record_voice_over_outlined,
            () => showReadAloudDialog(
              context,
              speech: speech,
              settings: widget.readAloud!,
              onOpenProviders: _openProviders,
              storyVoices: widget.storyVoices,
              campaignId: widget.campaignId,
              onVoicesChanged: () => unawaited(_loadStoryVoices()),
            ),
            key: const Key('read-aloud-settings'),
          );
    final story = widget.story;
    final exportStory = story == null
        ? null
        : PlayAction(
            'Export story',
            Icons.article_outlined,
            unlessBusy(() => _exportStory(story)),
            key: const Key('export-story'),
          );
    final directorMode = widget.directorMode;
    // It only reads what the controller holds, so a turn playing is fine.
    final lastPrompt = !_direct || directorMode == null
        ? null
        : PlayAction(
            'Last prompt',
            Icons.receipt_long_outlined,
            () => _openLastPrompt(controller, directorMode),
            key: const Key('last-prompt'),
          );
    final npcIntent = widget.npcIntent;
    final npcActions = npcIntent == null || !widget.advancedFeatures
        ? null
        : PlayAction(
            'NPC actions',
            Icons.casino_outlined,
            unlessBusy(() => _changeNpcIntent(npcIntent)),
            key: const Key('npc-actions'),
          );
    final recap = RecapButton(controller: controller);
    // It only reads, so a turn playing is fine (#514).
    final characters = _characters == null
        ? null
        : PlayAction(
            'Characters',
            Icons.assignment_ind_outlined,
            () => _openCharacters(dock: wide),
            key: const Key('open-characters'),
          );
    if (!widget.advancedFeatures) {
      // Simple mode (#431): Recap and Characters, and the rest under More
      // at every width.
      return [
        recap,
        if (characters != null) characters.asIcon(),
        MoreActions(
          groups: [
            [npcs, reload, exportStory, readAloud].nonNulls.toList(),
          ],
        ),
      ];
    }
    final before = [
      outline,
      npc,
      npcs,
      style,
      rules,
      limits,
      model,
      npcActions,
      lastPrompt,
    ].nonNulls.toList();
    final after = [
      characters,
      journalAction,
      placesAction,
      reload,
      exportStory,
      readAloud,
    ].nonNulls.toList();
    if (!narrow && fits(before.length + 1 + after.length)) {
      return [
        for (final action in before) action.asIcon(),
        recap,
        for (final action in after) action.asIcon(),
      ];
    }
    // Characters takes Map and places' icon on a narrow window, so the
    // strip keeps four buttons (#424); Map and places goes under More.
    // What still does not fit follows it.
    var placesIcon = characters == null ? placesAction : null;
    var journalIcon = journalAction;
    int icons() =>
        2 + // Recap and More
        (characters == null ? 0 : 1) +
        (journalIcon == null ? 0 : 1) +
        (placesIcon == null ? 0 : 1);
    if (!fits(icons())) placesIcon = null;
    if (!fits(icons())) journalIcon = null;
    return [
      recap,
      if (characters != null) characters.asIcon(),
      if (journalIcon != null) journalIcon.asIcon(),
      if (placesIcon != null) placesIcon.asIcon(),
      MoreActions(
        groups: [
          [
            if (journalIcon == null) journalAction,
            if (placesIcon == null) placesAction,
            reload,
            exportStory,
            readAloud,
          ].nonNulls.toList(),
          [outline, npc, npcs].nonNulls.toList(),
          [
            style,
            rules,
            limits,
            model,
            npcActions,
            lastPrompt,
          ].nonNulls.toList(),
        ],
      ),
    ];
  }

  /// The panels about the story: session cost, the offline notice, place,
  /// scene and objective, character status, the pacing prompt and the
  /// default models notice. On the book's facing page (#747), or above the
  /// story without the book. [compact] puts each notice's buttons under its
  /// text (#424).
  List<Widget> _panels(
    ConversationController controller, {
    required bool compact,
  }) {
    final advanced = widget.advancedFeatures;
    return [
      if (_direct && advanced)
        SessionCostBar(
          cost: controller.sessionCost,
          costReported: _readiness.providerName == null,
        ),
      if (!_direct) const OfflineNotice(),
      if (controller.place case final place? when advanced)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('Place: $place', key: const Key('current-place')),
        ),
      if (controller.scene case final scene? when advanced)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            scene.objective.isEmpty
                ? 'Scene: ${scene.title}'
                : 'Scene: ${scene.title}\n'
                      'Objective: ${scene.objective}',
            key: const Key('current-scene'),
          ),
        ),
      if (advanced)
        // Hit points, conditions and how a relationship stands, as notes
        // in the margin (#750).
        for (final line in controller.characterStatus)
          MarginNote(
            line,
            icon: Icons.favorite_border,
            speaker: 'Status',
            indent: StorybookSpacing.medium,
          ),
      if (controller.pacingPrompt case final prompt?)
        PacingPromptCard(
          message: prompt.message,
          compact: compact,
          onDismiss: controller.dismissPacingPrompt,
        ),
      if ((_readiness.defaultsCheck, widget.defaultModels)
          case (final check?, _?) when _direct)
        DefaultModelsNotice(
          check: check,
          compact: compact,
          onUse: _useDefaults,
          onKeep: _readiness.keepModels,
          onDontAsk: () => _readiness.dontAskDefaults(check),
        ),
    ];
  }

  /// The rows under the story: outcomes and status with Advanced features
  /// on, a progress bar without (#431), Stop, and the key or error
  /// banner. At most [maxHeight] tall; they scroll past it (#424).
  Widget _belowRows(
    ConversationController controller, {
    required double maxHeight,
  }) => CappedRows(
    maxHeight: maxHeight,
    children: [
      if (widget.advancedFeatures) ...[
        for (final outcome in controller.stateOutcomes)
          MarginNote(
            outcome,
            icon: Icons.auto_stories_outlined,
            speaker: 'Change',
            indent: StorybookSpacing.medium,
          ),
        Text(
          'Status: ${controller.status == TurnStatus.timedOut ? 'timed out' : controller.status.name}',
        ),
      ] else if (controller.busy)
        TurnProgress(loading: controller.loadingHistory),
      // Stop, as the leave dialog says (#749).
      if (controller.canCancel)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const Key('stop-turn'),
            onPressed: controller.cancel,
            icon: const Icon(Icons.stop_circle_outlined),
            label: const Text('Stop'),
          ),
        ),
      for (final suggestion in _suggestions)
        NewPlaceNote(
          key: Key('new-place-${suggestion.place.id}'),
          name: suggestion.place.name,
          alsoAdds: [for (final p in suggestion.alsoAdds) p.name],
          busy: controller.busy,
          onAdd: () => _decideSuggestion(suggestion, add: true),
          onSkip: () => _decideSuggestion(suggestion, add: false),
        ),
      if (_levelUp case final offer?)
        LevelUpNote(
          offer: offer,
          busy: controller.busy,
          onLevelUp: () => _takeLevelUp(offer),
          onSkip: () => _skipLevelUp(offer),
        ),
      if (_readiness.connected == false)
        if (_readiness.providerName case final name?)
          ProviderKeyBanner(
            provider: name,
            unknown: _readiness.providerUnknown,
            onOpenProviders: _openProviders,
            onChooseModel: switch (widget.modelSettings) {
              final service? => () => _changeModel(service),
              null => null,
            },
          )
        else
          ConnectBanner(onOpenProviders: _openProviders)
      else if (controller.errorMessage != null)
        TurnErrorBanner(controller: controller, onDismiss: _dismissError),
    ],
  );

  /// The story, at the story text size. Always wrapped, also at 100%, so
  /// the tree keeps its shape and the list its scroll position (#418).
  Widget _story(ConversationController controller) => StoryTextScale(
    percent: _textPercent,
    child: PlayMessageList(
      key: _messageList,
      controller: controller,
      showWarnings: widget.advancedFeatures,
      speech: _availableSpeech,
      readAloud: widget.readAloud,
      campaignId: widget.campaignId,
      voices: _speechVoices,
      onUndo: _undo,
      onRegenerate: _readiness.connected == false ? null : _regenerate,
    ),
  );

  /// The action field, Send and the Text size button, the field at most
  /// [maxInputHeight] tall (#424).
  Widget _composer(
    ConversationController controller, {
    required double maxInputHeight,
  }) => Composer(
    input: _input,
    enabled: controller.canSend && _readiness.connected != false,
    gameMaster: widget.gameMaster,
    onSend: _send,
    textPercent: _textPercent,
    maxInputHeight: maxInputHeight,
    textSizeButton: widget.textSize == null
        ? null
        : StoryTextSizeButton(percent: _textPercent, onChanged: _setTextSize),
  );

  /// The play screen, asking before it is left while a turn is playing
  /// (#536). Rebuilt on each notify, so canPop follows the turn.
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, child) => PopScope(
      canPop: !_controller.canCancel,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_confirmLeave());
      },
      child: child!,
    ),
    child: Stack(
      children: [
        Positioned.fill(child: _buildPlay(context)),
        if (_coaching)
          Positioned.fill(
            child: CoachMarks(page: context, onDone: _endCoachMarks),
          ),
      ],
    ),
  );

  /// An open book from [_bookWidth] (#747), the window under an app bar
  /// below it.
  Widget _buildPlay(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_controller, _readiness]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= _bookWidth
          ? _buildBook(context, constraints)
          : _buildWindow(context, constraints),
    ),
  );

  /// Play in the open book (#747): the campaign's title as the book's
  /// heading, the actions in its strip, the panels on the facing page and
  /// the story filling the last page, with the composer pinned under it.
  /// From [_dockWidth], Characters docks on the facing page.
  Widget _buildBook(BuildContext context, BoxConstraints constraints) {
    final controller = _controller;
    final size = Size(constraints.maxWidth, constraints.maxHeight);
    final geometry = BookGeometry.of(
      MediaQuery.paddingOf(context).deflateRect(Offset.zero & size),
    );
    final pageHeight = geometry.text.last.height;
    final wide = constraints.maxWidth >= _dockWidth;
    final characters = _characters;
    return OpenBook.canvas(
      title: widget.title ?? 'Play',
      actionsBuilder: (context, width) =>
          _actions(controller, width: width, narrow: false, wide: wide),
      left: _panels(controller, compact: true),
      leftCanvas: characters != null && _charactersDocked && wide
          ? KeyedSubtree(
              key: const Key('characters-view'),
              child: CharactersView(
                controller: characters,
                onClose: () => setState(() => _charactersDocked = false),
                actionFor: _editAction,
              ),
            )
          : null,
      canvas: Column(
        children: [
          Expanded(child: _story(controller)),
          _belowRows(controller, maxHeight: pageHeight * _belowShareBook),
        ],
      ),
      footer: _composer(controller, maxInputHeight: pageHeight * _inputShare),
    );
  }

  /// Play under an app bar, filling the window, below [_bookWidth]: the
  /// panels above the story, the rows under it and the composer at the
  /// bottom, each capped to a share of the body so the story keeps its
  /// height on a phone (#424).
  Widget _buildWindow(BuildContext context, BoxConstraints constraints) {
    final controller = _controller;
    final compact = constraints.maxWidth < _compactWidth;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title ?? 'Play',
          key: const Key('play-title'),
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.ellipsis,
        ),
        actions: _actions(
          controller,
          width: double.infinity,
          narrow: compact,
          wide: false,
        ),
      ),
      body: LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            CappedRows(
              maxHeight:
                  box.maxHeight * (compact ? _aboveShareCompact : _aboveShare),
              children: _panels(controller, compact: compact),
            ),
            Expanded(child: _story(controller)),
            _belowRows(
              controller,
              maxHeight:
                  box.maxHeight * (compact ? _belowShareCompact : _belowShare),
            ),
            _composer(controller, maxInputHeight: box.maxHeight * _inputShare),
          ],
        ),
      ),
    );
  }
}
