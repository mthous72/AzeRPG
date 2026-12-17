/// The story of a campaign as a Markdown document (#548), to keep or share
/// outside the app.
library;

import '../../engine/engine.dart'
    show PlayStyle, gameMasterContinueDirection, stripSpeakerTags;
import '../campaigns/campaign_cards.dart';
import '../conversation/roleplay_markup.dart';
import '../engine_campaign.dart' show campaignPlayStyle, isGameMasterStory;
import '../json_coerce.dart';
import '../local_database_api.dart';
import '../local_repositories.dart';
import '../turns/turn_record.dart';

/// A campaign's story, ready to save.
typedef ExportedStory = ({String title, String markdown});

/// Exports a campaign's story from the local database as Markdown (#548).
///
/// It reads only what the play screen shows: each turn's action, its
/// checks (not in a Narrative campaign) and its narration. Director notes,
/// hidden facts and lore, the outline, NPC state, continuity warnings and
/// prompts are never read (ADR-006).
class StoryExporter {
  StoryExporter(this._database, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  /// The file extension of an exported story.
  static const fileExtension = '.md';

  final LocalDatabaseApi _database;
  final DateTime Function() _clock;

  /// [campaignId]'s story. Throws a [StateError] when the campaign is not
  /// on this device.
  Future<ExportedStory> export(String campaignId) async {
    final campaign =
        await _database.get('campaigns', campaignId) ??
        (throw StateError('No campaign $campaignId'));
    final title = jsonText(campaign['title']);
    final player = jsonText(
      (await CampaignCards(_database)
          .cardIn(campaign, campaign['user_character_id']))?['name'],
    );
    // A Narrative campaign shows no checks, even ones rolled before.
    final checks = campaignPlayStyle(campaign) != PlayStyle.narrative;
    final turns = [
      for (final turn in await LocalTurnRepository(
        _database,
      ).listForCampaign(campaignId))
        TurnRecord.fromJson(turn, checks: checks),
    ];
    return (
      title: title,
      markdown: storyMarkdown(
        title: title,
        player: player,
        exported: _clock(),
        turns: turns,
        gameMaster: isGameMasterStory(campaign),
      ),
    );
  }
}

const _months = [
  'January', 'February', 'March', 'April', 'May', 'June', //
  'July', 'August', 'September', 'October', 'November', 'December',
];

/// The Markdown of a story (#548): [title] and the date it was [exported]
/// at the top, then each of [turns] in order: its action, labelled with
/// [player], the player character's name, then its checks, in italics, and
/// its narration. A turn with no action, such as the opening scene, or
/// whose action was only notes to the narrator (#745), has no action
/// line; notes in an action are left out. Continuity warnings are left out.
String storyMarkdown({
  required String title,
  required String player,
  required DateTime exported,
  required List<TurnRecord> turns,
  bool gameMaster = false,
}) {
  final local = exported.toLocal();
  final name = player.isEmpty ? 'Player' : player;
  final blocks = [
    '# ${title.isEmpty ? 'Untitled campaign' : title}',
    '*Exported ${local.day} ${_months[local.month - 1]} ${local.year}*',
    for (final turn in turns) ...[
      // The player's notes to the narrator stay out, as on the play screen
      // (#745); asterisk text is already Markdown italics.
      if (withoutDirectives(turn.playerInput).trim() case final action
          when action.isNotEmpty)
        // A game master story has no player: its directions are notes, and
        // an empty turn has none (#782).
        if (!gameMaster)
          '**$name:** $action'
        else if (action != gameMasterContinueDirection)
          '*Direction: $action*',
      for (final check in turn.checks) '*$check*',
      if (stripSpeakerTags(turn.narration).trim() case final narration
          when narration.isNotEmpty)
        narration,
    ],
  ];
  return '${blocks.join('\n\n')}\n';
}
