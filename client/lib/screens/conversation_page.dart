import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart'
    show EngineRules, Location, gameMasterContinueDirection;
import '../engine/engine.dart' show ItemUse;
import '../services/campaigns/campaign_store.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_saver.dart';
import 'character_setup_page.dart';
import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/campaigns/campaign_model_settings_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/default_models_service.dart';
import '../services/campaigns/house_rules_service.dart';
import '../services/campaigns/arc_service.dart';
import '../services/campaigns/level_up_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/campaigns/relationship_kind_service.dart';
import '../services/campaigns/relationship_pace_service.dart';
import '../services/conversation/conversation_cache.dart';
import '../services/conversation/conversation_controller.dart';
import '../services/conversation/play_readiness_controller.dart';
import '../services/journal/journal_service.dart';
import '../services/app_build.dart';
import '../services/ids.dart';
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
import '../services/reports/reply_report.dart';
import '../services/reports/reply_report_service.dart';
import '../services/secure_key_store.dart';
import '../services/settings/director_mode_store.dart';
import '../services/settings/encounters_store.dart';
import '../services/settings/narration_check_store.dart';
import '../services/settings/outline_judge_store.dart';
import '../services/settings/narration_variety_store.dart';
import '../services/settings/read_aloud_settings_store.dart';
import '../services/settings/first_use_store.dart';
import '../services/settings/story_text_size_store.dart';
import '../services/speech/speech_service.dart';
import '../services/speech/story_voices_service.dart';
import '../services/crash/turn_events.dart';
import '../services/turn_stream_client.dart';
import '../theme/open_book.dart';
import '../theme/storybook_theme.dart';
import 'campaign_character_editing.dart';
import 'diagnostics_page.dart';
import 'map_page.dart';
import 'characters_hub_page.dart';
import 'places_page.dart';
import 'widgets/character_portrait.dart';
import 'widgets/characters_view.dart';
import 'widgets/save_character_button.dart';
import 'widgets/messages.dart';
import 'widgets/play/shop.dart';
import 'widgets/play/campaign_settings_sheet.dart';
import 'widgets/play/composer.dart';
import 'widgets/play/death_note.dart';
import 'widgets/play/use_menu.dart';
import 'widgets/play/margin_note.dart';
import 'widgets/play/message_list.dart';
import 'widgets/play/play_actions.dart';
import 'widgets/play/play_banners.dart';
import 'widgets/play/battle_panel.dart';
import 'widgets/play/read_aloud.dart';
import 'story_page.dart';
import 'widgets/recap_flyout.dart';
import 'widgets/report_dialog.dart';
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
    this.characterSaver,
    this.playStyle,
    this.levelUps,
    this.campaignStore,
    this.arcs,
    this.contentLimits,
    this.houseRules,
    this.relationshipKind,
    this.relationshipPace,
    this.modelSettings,
    this.models,
    this.providers,
    this.keyStore,
    this.textSize,
    this.readAloud,
    this.speech,
    this.storyVoices,
    this.directorMode,
    this.turnEvents,
    this.replyReports,
    this.narrationVariety,
    this.outlineJudge,
    this.narrationCheck,
    this.encounters,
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

  /// Saves the player's character from their sheet (#1462); null offers
  /// none.
  final CharacterSaver? characterSaver;

  /// Changes the campaign's play style. Null hides the button.
  final PlayStyleService? playStyle;

  /// Offers the player's character a level when the story finishes an act
  /// (#572). Needs [cast] to open the editor. Null offers none.
  final LevelUpService? levelUps;

  /// Saves a character made to take over after a death (#1330). Null offers
  /// only the saved ones.
  final CampaignStore? campaignStore;

  /// Offers what comes next when a relationship's arc is finished (#1156).
  final ArcService? arcs;

  /// Changes the campaign's content limits. Null hides the button.
  final ContentLimitsService? contentLimits;

  /// Changes the campaign's house rules (#670). Null hides the button;
  /// simple mode never shows it.
  final HouseRulesService? houseRules;

  /// What kind of relationship it is (#1146); null leaves it out.
  final RelationshipKindService? relationshipKind;

  /// The relationship pace setting (#1050); null leaves it out.
  final RelationshipPaceService? relationshipPace;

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

  /// The turn events kept on the device, for the Behind the scenes page
  /// (#956). Null hides Turn events there.
  final TurnEventStore? turnEvents;

  /// Takes the player's reports of replies (#656). Null offers none.
  final ReplyReportService? replyReports;

  /// Each campaign's NPC action draw (#835), offered with Advanced
  /// features. Null hides the action.

  /// Each campaign's narration variety setting.
  final NarrationVarietyStore? narrationVariety;

  /// Each campaign's outline judge setting (#1185).
  final OutlineJudgeStore? outlineJudge;
  final NarrationCheckStore? narrationCheck;

  /// Each campaign's random encounters setting.
  final EncountersStore? encounters;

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

  /// Whether a turn was playing at the controller's last change: a turn
  /// that ends reloads the Characters view (#514).
  bool _wasBusy = false;

  /// The fight under way (#1089), or null when there is none.
  final _battle = ValueNotifier<Battle?>(null);

  /// The cast's portraits above the start of the story (#1365); empty when
  /// no one has one.
  List<CastPortrait> _portraits = const [];

  /// Counts the reads of [_battle], so an older one never replaces a newer.
  int _battleReads = 0;

  /// The level-up the story has earned and the player has not dealt with
  /// yet (#572), or null.
  LevelUpOffer? _levelUp;
  bool _arcOffered = false;
  bool _writingChapter = false;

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
    unawaited(_checkArc());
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
      unawaited(_checkArc());
      unawaited(_checkSuggestions());
      unawaited(_checkBattle());
    }
    _wasBusy = busy;
  }

  /// Reads the fight under way (#1089): after the history loads, a turn, an
  /// Undo or a reload. One that cannot be read is not shown, rather than
  /// shown out of date.
  Future<void> _checkBattle() async {
    final service = widget.characters;
    if (service == null) return;
    unawaited(_loadPortraits(service));
    final read = ++_battleReads;
    Battle? battle;
    try {
      battle = await service.battle(widget.campaignId);
    } catch (_) {
      battle = null;
    }
    if (mounted && read == _battleReads) _battle.value = battle;
  }

  /// Reads the cast's portraits (#1365), at the same times as the fight. Ones
  /// that cannot be read leave those shown.
  Future<void> _loadPortraits(CampaignCharactersService service) async {
    if (!mounted || PortraitScope.maybeOf(context) == null) return;
    final List<CastPortrait> cast;
    try {
      cast = await service.portraits(widget.campaignId);
    } catch (_) {
      return;
    }
    if (mounted && !listEquals(cast, _portraits)) {
      setState(() => _portraits = cast);
    }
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

  /// Reads what a finished arc offers (#1156).
  Future<void> _checkArc() async {
    final service = widget.arcs;
    if (service == null) return;
    var offered = false;
    try {
      offered = await service.offered(widget.campaignId);
    } catch (_) {
      // The note is extra: a campaign that cannot be read gets none.
    }
    if (mounted && offered != _arcOffered) {
      setState(() => _arcOffered = offered);
    }
  }

  /// Makes the player's choice about a finished arc and reads it again.
  Future<void> _chooseArc(Future<void> Function(ArcService) choose) async {
    final service = widget.arcs;
    if (service == null) return;
    try {
      await choose(service);
    } on OutlineException catch (error) {
      if (mounted) context.showMessage(error.message);
    } catch (error) {
      if (mounted) {
        context.showMessage(describeFailure('That did not work', error));
      }
    }
    await _checkArc();
  }

  Future<void> _newChapter() async {
    if (_writingChapter) return;
    setState(() => _writingChapter = true);
    await _chooseArc((arcs) => arcs.newChapter(widget.campaignId));
    if (!mounted) return;
    setState(() => _writingChapter = false);
    if (!_controller.busy) await _controller.reload();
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
    if (await service.settleIfLevelled(offer, widget.campaignId)) {
      // The party levels together (#1136).
      final raised = await service.levelCompanions(widget.campaignId);
      if (mounted && raised.isNotEmpty) {
        context.showMessage(
          '${[for (final one in raised) '${one.name} is now level ${one.level}'].join(', ')}.',
        );
      }
    }
    if (!mounted) return;
    await _checkLevelUp();
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Opens [member]'s card in this campaign, to add an age (#1049).
  Future<void> _addAge(SceneMember member) async {
    final cast = widget.cast;
    if (cast == null) return;
    final (role, label) = editorRoleOf(switch (member.role) {
      CastRole.player => PlayCharacterRole.player,
      CastRole.primaryNpc => PlayCharacterRole.primaryNpc,
      CastRole.npc => PlayCharacterRole.npc,
    });
    final engineRules = await _campaignEngineRules();
    if (!mounted) return;
    await editCampaignCharacter(
      context,
      campaignId: widget.campaignId,
      characterId: member.id,
      role: role,
      roleLabel: label,
      narrative: _characters?.characters?.narrative ?? false,
      cast: cast,
      advancedFeatures: widget.advancedFeatures,
      engineRules: engineRules,
    );
  }

  /// Gives up the level for the finished act (#572).
  Future<void> _skipLevelUp(LevelUpOffer offer) async {
    await widget.levelUps?.settle(offer, widget.campaignId);
    if (mounted) await _checkLevelUp();
  }

  /// Opens the Characters hub (#954) on [tab]: the sheets (#514), the NPC
  /// roster and the main NPC's state in one screen. On return it reloads
  /// what the tabs may have changed: the relationship the player set
  /// (#648), which the status line shows, and the NPCs added or edited,
  /// whose hit points and conditions may be shown.
  Future<void> _openHub(CharactersHubTab tab) async {
    final characters = _characters;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CharactersHubPage(
          campaignId: widget.campaignId,
          characters: characters,
          cast: widget.cast,
          npcState: widget.npcState,
          advancedFeatures: widget.advancedFeatures,
          firstUse: widget.firstUse,
          initial: tab,
          actionFor: _editAction,
          onSheetsShown: () {
            if (characters != null) unawaited(characters.refresh());
          },
        ),
      ),
    );
    if (mounted && (characters?.hasLoaded ?? false)) {
      unawaited(characters!.refresh());
    }
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// The Edit button in a character's header in Characters (#515), or null
  /// when the campaign's characters cannot be edited here.
  Widget? _editAction(PlayCharacter character) {
    final saver = character.role == PlayCharacterRole.player
        ? widget.characterSaver
        : null;
    if (widget.cast == null && saver == null) return null;
    final name = character.name.isEmpty ? 'Unnamed' : character.name;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (saver != null)
            SaveCharacterButton(
              saver: saver,
              campaignId: widget.campaignId,
              characterId: character.id,
              // A turn playing is still changing them.
              enabled: !_controller.busy,
            ),
          if (widget.cast != null)
            IconButton(
              key: Key('edit-character-${character.id}'),
              tooltip: 'Edit $name',
              icon: const Icon(Icons.edit_outlined),
              // It changes what the next turn sends, so not while one plays.
              onPressed: _controller.busy
                  ? null
                  : () => _editCharacter(character),
            ),
        ],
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
    _battle.dispose();
    _input.dispose();
    super.dispose();
  }

  /// Opens the Story page (#955) on [tab]: Recap, Journal and Campaign
  /// outline. Approving an outline changes the scene, so it reloads after.
  Future<void> _openStory([StoryTab tab = StoryTab.recap]) async {
    final advanced = widget.advancedFeatures;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => StoryPage(
          campaignId: widget.campaignId,
          controller: _controller,
          journal: advanced ? widget.journal : null,
          outlines: advanced ? widget.outlines : null,
          firstUse: widget.firstUse,
          initial: tab,
        ),
      ),
    );
    if (mounted && !_controller.busy) await _controller.reload();
  }

  /// Opens the play settings sheet (#953), on [open] when given: Play style,
  /// House rules, Content limits, Model, Narration variety and New places. Each
  /// section saves as its dialog did; the status lines depend on the play
  /// style, so a change reloads, and a new model may need a connection check.
  Future<void> _openSettings({CampaignSetting? open}) {
    final defaults = widget.defaultModels;
    return showCampaignSettingsSheet(
      context,
      CampaignSettingsServices(
        campaignId: widget.campaignId,
        advanced: widget.advancedFeatures,
        playStyle: widget.playStyle,
        contentLimits: widget.contentLimits,
        houseRules: widget.houseRules,
        relationshipKind: widget.relationshipKind,
        relationshipPace: widget.relationshipPace,
        modelSettings: widget.modelSettings,
        narrationVariety: widget.narrationVariety,
        outlineJudge: widget.outlineJudge,
        narrationCheck: widget.narrationCheck,
        encounters: widget.encounters,
        places: widget.places,
        directorMode: widget.directorMode,
        models: widget.models,
        providers: widget.providers,
        firstUse: widget.firstUse,
        onMakeDefaults: defaults == null
            ? null
            : (models) async {
                await defaults.makeDefaults(models);
                // Make these my defaults may have changed the default models.
                unawaited(_readiness.checkDefaults());
              },
        onPlayStyleSaved: () async {
          if (mounted && !_controller.busy) await _controller.reload();
        },
        onRelationshipKindSaved: () async {
          if (mounted && !_controller.busy) await _controller.reload();
        },
        editCharacter: widget.cast == null ? null : _addAge,
        onModelSaved: () async {
          if (!mounted) return;
          unawaited(_readiness.checkDefaults());
          await _recheckConnection();
        },
      ),
      open: open,
    );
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

  /// Opens the Behind the scenes page (#956): the status line, the session
  /// cost bar, Last prompt and Turn events. Advanced mode only.
  Future<void> _openDiagnostics() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => DiagnosticsPage(
        campaignId: widget.campaignId,
        controller: _controller,
        direct: _direct,
        costReported: _readiness.providerName == null,
        directorMode: widget.directorMode,
        turnEvents: widget.turnEvents,
        firstUse: widget.firstUse,
      ),
    ),
  );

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
          key: const ValueKey('stop-turn-and-leave'),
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

  // The player chose to carry on past their character's death (#1126).
  bool _carriedOn = false;

  /// Sends the action that has [revival] cast, keeping anything typed.
  void _revive(ItemUse revival) {
    final menu = _controller.uses;
    if (menu == null || !_controller.canSend) return;
    final draft = _input.value;
    _controller.pick(revival);
    _input.text = '${revival.by} casts ${revival.source} over ${menu.self}.';
    _send();
    _input.value = draft;
  }

  /// Asks who the player carries on as after their character died (#1330).
  Future<void> _playAs() async {
    final menu = _controller.uses;
    if (menu == null) return;
    var chosen = await _choosePlayer(
      title: 'Play as someone else',
      note:
          'They become your character, with ${menu.self}\'s experience. '
          '${menu.self}\'s gear and coin stay with the body. Undo takes you '
          'back to ${menu.self}.',
      characters: menu.successors,
      lastLabel: menu.canBringNew ? 'Bring in a new character' : null,
    );
    if (chosen == '' && mounted) chosen = await _newPlayer(menu.self);
    if (chosen == null || !mounted) return;
    final problem = await _controller.playAs(chosen);
    if (problem != null && mounted) {
      context.showMessage(problem);
    }
  }

  /// The ID of a saved player character, or of one made now, to join the
  /// story in place of [dead]; null when the player backs out.
  Future<String?> _newPlayer(String dead) async {
    final saved = await _controller.newcomers();
    if (!mounted) return null;
    final store = widget.campaignStore;
    final chosen = await _choosePlayer(
      title: 'Bring in a new character',
      note:
          'They join the story as your character, at $dead\'s level and with '
          '$dead\'s experience. They bring the gear on their own card.',
      characters: saved,
      lastLabel: store == null ? null : 'Create a new character',
    );
    if (chosen != '' || store == null || !mounted) return chosen;
    final created = await Navigator.of(context).push<SavedCharacter>(
      MaterialPageRoute(
        builder: (_) => CharacterSetupPage(
          campaignStore: store,
          role: CharacterRole.user,
          advancedFeatures: widget.advancedFeatures,
        ),
      ),
    );
    return created?.id;
  }

  /// One of [characters]' IDs, `''` for the last row [lastLabel], or null.
  Future<String?> _choosePlayer({
    required String title,
    required String note,
    required List<({String id, String name})> characters,
    String? lastLabel,
  }) => showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: StorybookSpacing.large,
          ),
          child: Text(note),
        ),
        for (final one in characters)
          SimpleDialogOption(
            key: Key('play-as-${one.id}'),
            onPressed: () => Navigator.of(context).pop(one.id),
            child: Text(one.name),
          ),
        if (lastLabel != null)
          SimpleDialogOption(
            key: const Key('play-as-new'),
            onPressed: () => Navigator.of(context).pop(''),
            child: Text(lastLabel),
          ),
      ],
    ),
  );

  void _openShop() => unawaited(
    showDialog<void>(
      context: context,
      builder: (_) =>
          ShopDialog(shop: () => _controller.shop, onTrade: _controller.trade),
    ),
  );

  void _send() {
    if (_readiness.connected == false) return;
    if (_controller.send(_input.text)) {
      // An action without a choice keeps playing with no arc (#1156).
      if (_arcOffered) {
        unawaited(_chooseArc((arcs) => arcs.playOn(widget.campaignId)));
      }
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
      dialogKey: const ValueKey('undo-turn'),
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

  /// Reports the narration [message] to the developer (#656), then offers to
  /// take it out of the story when it is the latest.
  Future<void> _report(ConversationMessage message) async {
    final reports = widget.replyReports;
    if (reports == null) return;
    final form = await showReportDialog(
      context,
      hasReply: true,
      sends: reports.canSend,
    );
    if (form == null || !mounted) return;
    final (:provider, :model) = await _writtenBy(message.turnId);
    final outcome = await reports.submit(
      ReplyReport.of(
        id: newUuid(),
        time: DateTime.now(),
        reason: form.reason,
        note: form.note,
        reply: form.includeReply ? message.text : null,
        app: appVersionLabel(),
        platform: defaultTargetPlatform.name,
        provider: provider,
        model: model,
        campaignId: widget.campaignId,
        turnId: message.turnId,
      ),
    );
    if (!mounted) return;
    context.showMessage(reportOutcomeMessage(outcome));
    final latest = _controller.messages.lastWhere(
      (each) => !each.isPlayer && !each.isCheck && !each.isWarning,
      orElse: () => message,
    );
    if (outcome == ReportOutcome.failed ||
        !_controller.canUndo ||
        latest.turnId != message.turnId) {
      return;
    }
    final next = await showDialog<Future<void> Function()>(
      context: context,
      builder: (context) => AlertDialog(
        key: const ValueKey('after-report'),
        scrollable: true,
        title: const Text('Change this reply?'),
        content: const Text('You can have it written again, or undo the turn.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Keep it'),
          ),
          TextButton(
            key: const Key('after-report-undo'),
            onPressed: () => Navigator.of(context).pop(_undo),
            child: const Text('Undo'),
          ),
          TextButton(
            key: const Key('after-report-regenerate'),
            onPressed: _readiness.connected == false
                ? null
                : () => Navigator.of(context).pop(_regenerate),
            child: const Text('Regenerate'),
          ),
        ],
      ),
    );
    if (mounted) await next?.call();
  }

  /// The provider and model that wrote [turnId], from the turn events; empty
  /// when they no longer hold it.
  Future<({String provider, String model})> _writtenBy(String? turnId) async {
    final events = turnId == null
        ? const <Map<String, Object?>>[]
        : await widget.turnEvents?.load() ?? const [];
    for (final event in events) {
      if (event['turn_id'] == turnId) {
        return (
          provider: '${event['provider'] ?? ''}',
          model: '${event['model'] ?? ''}',
        );
      }
    }
    return (provider: '', model: '');
  }

  /// Asks for an encounter on the next turn, or takes the request back when
  /// there is one already.
  Future<void> _triggerEncounter(EncountersStore store) async {
    final id = widget.campaignId;
    String message;
    try {
      if (!await store.isOn(id)) {
        message = 'Turn on Encounters in Play settings first.';
      } else {
        final on = !await store.isRequested(id);
        await store.request(id, on: on);
        message = on
            ? 'A creature will appear on your next turn. Choose this again to cancel.'
            : 'The encounter is cancelled.';
      }
    } catch (_) {
      message = 'The encounter could not be set.';
    }
    if (mounted) context.showMessage(message);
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
  /// [width] wide in all (unbounded in the app bar). In Advanced mode the
  /// strip is Play settings (#953), Recap, Characters (#514) and Map and
  /// places (#950), then More (#956), which holds Reload campaign, Export
  /// story (#548), Read-aloud settings and Behind the scenes, the page for
  /// the status line, the session cost bar, Last prompt (#471) and Turn
  /// events. On a [narrow] window, or when even that does not fit (#424),
  /// the strip is Recap, Characters and More; Map and places goes under
  /// More, and Play settings after it. Without Characters, Map and places
  /// stays an icon. In simple mode (#431), Recap and Characters, with
  /// Campaign NPCs, Reload campaign, Export story and Read-aloud settings
  /// under More, at every width. Hidden services are left out either way,
  /// and every action but Recap, Characters and Behind the scenes is
  /// disabled while a turn plays. In the book from [_dockWidth] ([wide]),
  /// Characters docks on the facing page instead of opening a bottom sheet.
  /// With [ConversationPage.cast], each character in Characters has an Edit
  /// button (#515), disabled while a turn plays.
  List<Widget> _actions(
    ConversationController controller, {
    required double width,
    required bool narrow,
  }) {
    VoidCallback? unlessBusy(VoidCallback action) =>
        controller.busy ? null : action;
    bool fits(int icons) => icons * _iconWidth <= width;
    final cast = widget.cast;
    final places = widget.places;
    // Simple mode keeps this under More; Advanced has the Characters hub's
    // roster tab instead (#954).
    final npcs = cast == null
        ? null
        : PlayAction(
            'Campaign NPCs',
            Icons.groups_outlined,
            unlessBusy(() => _openHub(CharactersHubTab.roster)),
            key: const Key('open-campaign-npcs'),
            firstUse: widget.firstUse,
            newDotId: NewDotIds.hubRoster,
          );
    // One entry for the six per-campaign settings (#953); the sheet leaves
    // out the ones whose service is missing.
    final hasSettings =
        widget.playStyle != null ||
        widget.contentLimits != null ||
        widget.houseRules != null ||
        widget.modelSettings != null ||
        widget.narrationVariety != null ||
        widget.outlineJudge != null ||
        widget.encounters != null;
    final settings = !hasSettings
        ? null
        : PlayAction(
            'Play settings',
            Icons.tune,
            unlessBusy(_openSettings),
            key: const Key('play-settings'),
            firstUse: widget.firstUse,
            newDotId: NewDotIds.playSettings,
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
      // Not the refresh icon: Regenerate under each turn has it (#956).
      'Reload campaign',
      Icons.sync,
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
    // One entry for the status line, the cost bar, Last prompt and Turn
    // events (#956); Advanced mode only, so Simple mode never gets it.
    final diagnostics = !widget.advancedFeatures
        ? null
        : PlayAction(
            'Behind the scenes',
            Icons.build_outlined,
            _openDiagnostics,
            key: const Key('open-diagnostics'),
            firstUse: widget.firstUse,
            newDotId: NewDotIds.diagnostics,
          );
    final encounters = widget.encounters;
    final trigger = encounters == null || !widget.advancedFeatures
        ? null
        : PlayAction(
            'Trigger encounter',
            Icons.pets_outlined,
            unlessBusy(() => unawaited(_triggerEncounter(encounters))),
            key: const Key('trigger-encounter'),
          );
    // Journal and Campaign outline are tabs of the Story page (#955), which
    // Recap opens; Simple mode has the recap only.
    final hasMoreStory =
        widget.advancedFeatures &&
        (widget.journal != null || widget.outlines != null);
    final recap = RecapButton(
      controller: controller,
      onOpen: _openStory,
      alwaysOpens: hasMoreStory,
      firstUse: widget.firstUse,
      newDotId: hasMoreStory ? NewDotIds.storyPage : null,
    );
    // It only reads, so a turn playing is fine (#514).
    final hasHub =
        _characters != null || widget.cast != null || widget.npcState != null;
    final characters = !hasHub
        ? null
        : PlayAction(
            'Characters',
            Icons.assignment_ind_outlined,
            () => _openHub(
              _characters != null
                  ? CharactersHubTab.sheets
                  : widget.cast != null
                  ? CharactersHubTab.roster
                  : CharactersHubTab.mainNpc,
            ),
            key: const Key('open-characters'),
            firstUse: widget.firstUse,
            newDotId: NewDotIds.charactersHub,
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
    // The rest of the actions, under More at every width (#956), so the
    // strip is five buttons: Play settings, Recap, Characters, Map and
    // places and More.
    final rest = [
      trigger,
      reload,
      exportStory,
      readAloud,
      diagnostics,
    ].nonNulls.toList();
    final before = [settings].nonNulls.toList();
    final after = [characters, placesAction].nonNulls.toList();
    if (!narrow && fits(before.length + 1 + after.length + 1)) {
      return [
        for (final action in before) action.asIcon(),
        recap,
        for (final action in after) action.asIcon(),
        MoreActions(groups: [rest]),
      ];
    }
    // Characters takes Map and places' icon on a narrow window, so the
    // strip keeps four buttons (#424); Map and places goes under More.
    // What still does not fit follows it.
    var placesIcon = characters == null ? placesAction : null;
    int icons() =>
        2 + // Recap and More
        (characters == null ? 0 : 1) +
        (placesIcon == null ? 0 : 1);
    if (!fits(icons())) placesIcon = null;
    return [
      recap,
      if (characters != null) characters.asIcon(),
      if (placesIcon != null) placesIcon.asIcon(),
      MoreActions(
        groups: [
          [if (placesIcon == null) placesAction, ...rest].nonNulls.toList(),
          [settings].nonNulls.toList(),
        ],
      ),
    ];
  }

  /// The panels about the story: session cost, the offline notice, place,
  /// scene and objective, character status, the pacing prompt and the
  /// default models notice. On the book's facing page (#747), or above the
  /// story without the book. [compact] puts each notice's buttons under its
  /// text (#424). During a fight a button opens the battle panel (#1089),
  /// unless it is [docked] beside the story, where the status lines leave
  /// out what it shows.
  List<Widget> _panels(
    ConversationController controller, {
    required bool compact,
    Battle? docked,
  }) {
    final advanced = widget.advancedFeatures;
    final shown = docked == null ? const <String>{} : battleStatusLines(docked);
    return [
      if (_battle.value case final battle? when docked == null)
        BattleButton(
          battle: battle,
          onPressed: () => showBattleSheet(context, _battle),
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
          if (!shown.contains(line))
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
          onChange: widget.modelSettings == null || _controller.busy
              ? null
              : () => _openSettings(open: CampaignSetting.model),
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
      // The choices when the player's character has died (#1126).
      if (controller.uses case final menu? when menu.dead && !_carriedOn)
        DeathNote(
          name: menu.self,
          revivals: menu.revivals,
          busy: controller.busy,
          onUndo: controller.canUndo ? _undo : null,
          onRevive: _readiness.connected == false ? null : _revive,
          onCarryOn: () => setState(() => _carriedOn = true),
          onPlayAs: menu.successors.isEmpty && !menu.canBringNew
              ? null
              : () => unawaited(_playAs()),
        ),
      if (widget.advancedFeatures) ...[
        for (final outcome in controller.stateOutcomes)
          MarginNote(
            outcome,
            icon: Icons.auto_stories_outlined,
            speaker: 'Change',
            indent: StorybookSpacing.medium,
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
      if (_arcOffered)
        ArcEndNote(
          busy: controller.busy,
          writing: _writingChapter,
          onNewChapter: _newChapter,
          onPlayOn: () => _chooseArc((arcs) => arcs.playOn(widget.campaignId)),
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
              _? => () => _openSettings(open: CampaignSetting.model),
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
      header: _portraits.isEmpty ? null : CastPortraits(_portraits),
      reports: widget.replyReports,
      onReport: widget.replyReports == null ? null : _report,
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
    useButton: switch (controller.uses) {
      final menu? when menu.options.isNotEmpty => UseButton(
        menu: menu,
        enabled: controller.canSend && _readiness.connected != false,
        onPick: controller.pick,
      ),
      _ => null,
    },
    shopButton: controller.shop == null
        ? null
        : IconButton(
            key: const Key('shop-button'),
            tooltip: 'Buy and sell',
            icon: const Icon(Icons.storefront_outlined),
            onPressed: controller.canSend ? _openShop : null,
          ),
    useTag: switch ((controller.uses, controller.picked)) {
      (final menu?, final use?) => UseTag(
        menu: menu,
        use: use,
        onChanged: controller.pick,
      ),
      _ => null,
    },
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
    listenable: Listenable.merge([_controller, _readiness, _battle]),
    builder: (context, _) => LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= _bookWidth
          ? _buildBook(context, constraints)
          : _buildWindow(context, constraints),
    ),
  );

  /// Play in the open book (#747): the campaign's title as the book's
  /// heading, the actions in its strip, the panels on the facing page and
  /// the story filling the last page, with the composer pinned under it.
  /// During a fight the battle panel (#1089) fills the rest of the facing
  /// page.
  Widget _buildBook(BuildContext context, BoxConstraints constraints) {
    final controller = _controller;
    final size = Size(constraints.maxWidth, constraints.maxHeight);
    final geometry = BookGeometry.of(
      MediaQuery.paddingOf(context).deflateRect(Offset.zero & size),
    );
    final pageHeight = geometry.text.last.height;
    final battle = _battle.value;
    return OpenBook.canvas(
      title: widget.title ?? 'Play',
      actionsBuilder: (context, width) =>
          _actions(controller, width: width, narrow: false),
      left: _panels(controller, compact: true, docked: battle),
      leftCanvas: battle == null ? null : BattlePanel(battle: battle),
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
        actions: _actions(controller, width: double.infinity, narrow: compact),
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
