/// The starter quests (#936, step 2 of #934): two ready-made stories, each
/// with a fixed hero and one NPC written for AzeRPG, so a new player can be
/// in a story one tap after saving a key, with no card file from elsewhere.
/// They ship in `assets/starter_quests/starter_quests.json` and start as
/// ordinary campaigns.
library;

import 'dart:convert';

import 'package:flutter/services.dart';

import '../../engine/engine.dart';
import '../campaigns/campaign_store.dart';
import '../srd_rules_loader.dart';

/// The bundled quests file.
const starterQuestsAsset = 'assets/starter_quests/starter_quests.json';

/// One quest: the text the player sees on the chooser, and what the campaign
/// is made from.
class StarterQuest {
  const StarterQuest({
    required this.id,
    required this.isAdventure,
    required this.label,
    required this.title,
    required this.summary,
    required this.playStyle,
    required this.campaignType,
    required this.relationshipStart,
    required this.premise,
    required this.storyTone,
    required this.worldRules,
    required this.hero,
    required this.heroSheet,
    required this.npc,
  });

  /// Reads one quest of the bundled file; throws [FormatException] when a
  /// part is missing or the wrong type.
  factory StarterQuest.fromJson(Map<String, dynamic> json) {
    String text(String key) {
      final value = json[key];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('starter quest: "$key" is missing');
      }
      return value;
    }

    Map<String, dynamic> map(Object? value, String what) {
      if (value is! Map) throw FormatException('starter quest: no $what');
      return Map<String, dynamic>.from(value);
    }

    final heroEntry = map(json['hero'], 'hero');
    final sheet = heroEntry['sheet'];
    return StarterQuest(
      id: text('id'),
      isAdventure: text('kind') == 'adventure',
      label: text('label'),
      title: text('title'),
      summary: text('summary'),
      playStyle: text('play_style'),
      campaignType: text('campaign_type'),
      relationshipStart: text('relationship_start'),
      premise: text('premise'),
      storyTone: text('story_tone'),
      worldRules: text('world_rules'),
      hero: map(heroEntry['character'], 'hero character'),
      heroSheet: sheet == null ? null : map(sheet, 'hero sheet'),
      npc: map(json['npc'], 'NPC'),
    );
  }

  final String id;

  /// A D&D adventure, as opposed to a relationship story.
  final bool isAdventure;

  /// The chooser's heading ("A D&D adventure").
  final String label;
  final String title;

  /// One or two sentences on the chooser.
  final String summary;

  /// A [PlayStyle] value.
  final String playStyle;

  /// A [CampaignType] value.
  final String campaignType;

  /// A [RelationshipBand] value; `uncertain` is "Strangers".
  final String relationshipStart;
  final String premise;
  final String storyTone;
  final String worldRules;

  /// The player's character, as the card JSON saved for a character. A
  /// D&D hero has no `mechanical` yet: [heroSheet] gives it.
  final Map<String, dynamic> hero;

  /// The hero's fifth edition sheet, or null for a story with no dice.
  final Map<String, dynamic>? heroSheet;

  /// The one NPC, as the card JSON saved for a character.
  final Map<String, dynamic> npc;

  String get heroName => hero['name'] as String;
  String get npcName => npc['name'] as String;

  /// The content limits the campaign starts with: a relationship story
  /// allows romance and keeps Explicit mode off.
  Map<String, dynamic>? get contentLimits =>
      campaignType == 'relationship' ? const ContentLimits().toJson() : null;
}

/// Reads the bundled quests.
class StarterQuestLibrary {
  StarterQuestLibrary({this._bundle});

  final AssetBundle? _bundle;
  Future<List<StarterQuest>>? _quests;

  /// The quests. A failed read is not kept, so a later call tries again.
  Future<List<StarterQuest>> load() => _quests ??= _load().then(
    (quests) => quests,
    onError: (Object error, StackTrace stack) {
      _quests = null;
      Error.throwWithStackTrace(error, stack);
    },
  );

  Future<List<StarterQuest>> _load() async {
    final text = await (_bundle ?? rootBundle).loadString(starterQuestsAsset);
    return parseStarterQuests(text);
  }
}

/// The quests in [text], the bundled file's contents.
List<StarterQuest> parseStarterQuests(String text) {
  final decoded = jsonDecode(text);
  final quests = decoded is Map ? decoded['quests'] : null;
  if (quests is! List || quests.isEmpty) {
    throw const FormatException('starter quests: no quests');
  }
  return [
    for (final quest in quests)
      StarterQuest.fromJson(Map<String, dynamic>.from(quest as Map)),
  ];
}

/// The hero's card as saved: the card JSON, and for a D&D hero the sheet and
/// the `mechanical` state it gives, so the character plays as a built one.
Map<String, dynamic> starterHeroCard(StarterQuest quest, SrdRules? rules) {
  final card = Map<String, dynamic>.from(quest.hero);
  final sheetJson = quest.heroSheet;
  if (sheetJson != null) {
    if (rules == null) throw StateError('the SRD rules are not loaded');
    final sheet = CharacterSheet.validate(sheetJson);
    final stats = deriveSheet(sheet, rules);
    card['mechanical'] = sheetMechanical(stats, const {});
    card['extensions'] = {
      ...Map<String, dynamic>.from(card['extensions'] as Map? ?? const {}),
      characterSheetKey: sheet.toJson(),
    };
  }
  return Character.validate(card).toJson();
}

/// Starts quests as campaigns.
class StarterQuestStarter {
  StarterQuestStarter({required this.store, SrdRulesLoader? rules})
    : _rules = rules ?? SrdRulesLoader.shared;

  final CampaignStore store;
  final SrdRulesLoader _rules;

  /// Saves the quest's two characters and makes the campaign, which opens
  /// with the NPC's greeting. The characters are saved under fixed IDs, so
  /// starting a quest again does not add duplicates to the library, and the
  /// campaign keeps its own copies (#736).
  Future<CampaignSummary> start(StarterQuest quest) async {
    final rules = quest.isAdventure ? await _rules.load() : null;
    final heroCard = starterHeroCard(quest, rules);
    final npcCard = Character.validate(quest.npc).toJson();
    final hero = await store.saveCharacter(
      character: heroCard,
      expectedRole: CharacterRole.user,
    );
    final npc = await store.saveCharacter(
      character: npcCard,
      expectedRole: CharacterRole.npc,
    );
    return store.createCampaign(
      title: quest.title,
      premise: quest.premise,
      userCharacterId: hero.id,
      primaryNpcId: npc.id,
      playStyle: quest.playStyle,
      campaignType: quest.campaignType,
      contentLimits: quest.contentLimits,
      relationshipStart: quest.relationshipStart,
      openingGreeting: 0,
      storyTone: quest.storyTone,
      worldRules: quest.worldRules,
      characterCopies: {hero.id: heroCard, npc.id: npcCard},
    );
  }
}
