import 'package:material_ui/material_ui.dart';

import '../services/campaigns/campaign_store.dart';
import '../services/campaigns/arc_service.dart';
import '../services/campaigns/campaign_cast_service.dart';
import '../services/campaigns/campaign_characters_service.dart';
import '../services/characters/character_saver.dart';
import '../services/campaigns/campaign_model_settings_service.dart';
import '../services/campaigns/content_limits_service.dart';
import '../services/campaigns/default_models_service.dart';
import '../services/campaigns/house_rules_service.dart';
import '../services/campaigns/level_up_service.dart';
import '../services/campaigns/play_style_service.dart';
import '../services/campaigns/relationship_kind_service.dart';
import '../services/campaigns/relationship_pace_service.dart';
import '../services/journal/journal_service.dart';
import '../services/local_cache.dart';
import '../services/model_router.dart';
import '../services/npc_state/npc_state_service.dart';
import '../services/openrouter_model_catalog.dart';
import '../services/outlines/outline_service.dart';
import '../services/places/places_service.dart';
import '../services/portable/story_exporter.dart';
import '../services/secure_key_store.dart';
import '../services/settings/advanced_features_store.dart';
import '../services/crash/turn_events.dart';
import '../services/reports/reply_report_service.dart';
import '../services/settings/director_mode_store.dart';
import '../services/settings/encounters_store.dart';
import '../services/settings/narration_check_store.dart';
import '../services/settings/outline_judge_store.dart';
import '../services/settings/narration_variety_store.dart';
import '../services/settings/read_aloud_settings_store.dart';
import '../services/speech/speech_service.dart';
import '../services/speech/story_voices_service.dart';
import '../services/settings/first_use_store.dart';
import '../services/settings/story_text_size_store.dart';
import '../services/turn_stream_client.dart';
import 'conversation_page.dart';
import 'widgets/save_file.dart';

/// Everything the play screen needs besides the campaign (#573). Every
/// path into play (a new campaign, Resume) opens it through [open], so a
/// new play-screen dependency is added here once and reaches every path.
///
/// Each field is passed to [ConversationPage] under the same name, where it
/// is documented.
class PlayServices {
  const PlayServices({
    required this.streamClient,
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
    this.relationshipKind,
    this.relationshipPace,
    this.defaultModels,
    this.story,
    this.saveStory,
    this.firstUse,
    this._advancedFeatures = true,
    this.advancedSettings,
  });

  final TurnStreamClient streamClient;
  final LocalCacheStore cache;
  final OutlineService? outlines;
  final NpcStateService? npcState;
  final JournalService? journal;
  final PlacesService? places;
  final CampaignCastService? cast;
  final CampaignCharactersService? characters;
  final CharacterSaver? characterSaver;
  final PlayStyleService? playStyle;
  final LevelUpService? levelUps;

  /// Saves a character made to take over after a death (#1330).
  final CampaignStore? campaignStore;
  final ArcService? arcs;
  final ContentLimitsService? contentLimits;
  final HouseRulesService? houseRules;
  final CampaignModelSettingsService? modelSettings;
  final OpenRouterModelCatalog? models;
  final ModelRouter? providers;
  final SecureKeyStore? keyStore;
  final StoryTextSizeStore? textSize;
  final ReadAloudSettingsStore? readAloud;
  final SpeechService? speech;
  final StoryVoicesService? storyVoices;
  final DirectorModeStore? directorMode;

  /// The turn events, for Behind the scenes (#956).
  final TurnEventStore? turnEvents;

  /// The player's reports of replies (#656); null offers none.
  final ReplyReportService? replyReports;
  final NarrationVarietyStore? narrationVariety;
  final OutlineJudgeStore? outlineJudge;
  final NarrationCheckStore? narrationCheck;
  final EncountersStore? encounters;
  final RelationshipKindService? relationshipKind;
  final RelationshipPaceService? relationshipPace;
  final DefaultModelsService? defaultModels;
  final StoryExporter? story;
  final SaveBundle? saveStory;

  /// The first-use coach marks (#937); null shows none.
  final FirstUseStore? firstUse;
  final bool _advancedFeatures;

  /// The Advanced features setting, when the screens opened from here are to
  /// follow it as it changes (#578); [advancedFeatures] is then its value.
  final AdvancedFeaturesStore? advancedSettings;

  /// Whether Advanced features are on: the live setting from
  /// [advancedSettings] when one is given (the app), else the value passed
  /// to the constructor (tests).
  bool get advancedFeatures => advancedSettings?.isOn ?? _advancedFeatures;

  /// The play screen for [campaignId], named [title] in the app bar (#549).
  /// It plays the campaign's opening turn when the campaign has none yet
  /// (#325). The one place the app builds a [ConversationPage].
  ConversationPage page(
    String campaignId, {
    String? title,
    bool gameMaster = false,
  }) => ConversationPage(
    campaignId: campaignId,
    title: title,
    streamClient: streamClient,
    cache: cache,
    outlines: outlines,
    npcState: npcState,
    journal: journal,
    places: places,
    cast: cast,
    characters: characters,
    characterSaver: characterSaver,
    playStyle: playStyle,
    levelUps: levelUps,
    campaignStore: campaignStore,
    arcs: arcs,
    contentLimits: contentLimits,
    relationshipKind: relationshipKind,
    relationshipPace: relationshipPace,
    houseRules: houseRules,
    modelSettings: modelSettings,
    models: models,
    providers: providers,
    keyStore: keyStore,
    textSize: textSize,
    readAloud: readAloud,
    speech: speech,
    storyVoices: storyVoices,
    directorMode: directorMode,
    turnEvents: turnEvents,
    replyReports: replyReports,
    narrationVariety: narrationVariety,
    outlineJudge: outlineJudge,
    narrationCheck: narrationCheck,
    encounters: encounters,
    defaultModels: defaultModels,
    story: story,
    saveStory: saveStory,
    firstUse: firstUse,
    playOpening: true,
    advancedFeatures: advancedFeatures,
    gameMaster: gameMaster,
  );

  Future<bool> _isGameMaster(String campaignId) async {
    try {
      return await playStyle?.isGameMaster(campaignId) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Opens play for [campaignId]. With [replace], it takes the place of the
  /// screen on top. Completes when play is closed.
  Future<void> open(
    BuildContext context,
    String campaignId, {
    String? title,
    bool replace = false,
  }) async {
    final navigator = Navigator.of(context);
    // A story the player directs has its own composer and notes (#782).
    final gameMaster = await _isGameMaster(campaignId);
    // Turning Advanced on or off rebuilds the open play screen (#578).
    final route = MaterialPageRoute<void>(
      builder: (_) {
        Widget build() =>
            page(campaignId, title: title, gameMaster: gameMaster);
        final settings = advancedSettings;
        return settings == null
            ? build()
            : ListenableBuilder(
                listenable: settings,
                builder: (_, _) => build(),
              );
      },
    );
    await (replace
        ? navigator.pushReplacement<void, void>(route)
        : navigator.push(route));
  }
}
