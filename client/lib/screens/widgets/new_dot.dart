// New dots (#937, step 3 of #934): a small dot on a menu item that moved or
// was added, until it is opened once.
import 'package:material_ui/material_ui.dart';

import '../../services/settings/first_use_store.dart';

/// The ids of the menu items that can carry a New dot. A release lists the
/// ones it adds in `assets/whats_new/whats_new.json`.
abstract final class NewDotIds {
  static const starterQuests = 'starter-quests';
  static const mapAndPlaces = 'map-and-places';
  static const settings = 'settings';
  static const settingsTheme = 'settings-theme';
  static const settingsAdvanced = 'settings-advanced-features';
  static const settingsStartup = 'settings-startup-mode';
  static const settingsUpdates = 'settings-automatic-updates';
  static const settingsWhatsNew = 'settings-whats-new';

  // The items of a campaign row's overflow menu on the resume list (#952).
  static const resumeRename = 'resume-rename';
  static const resumeExportStory = 'resume-export-story';
  static const resumeExport = 'resume-export';
  static const resumeOutline = 'resume-outline';
  static const resumeJournal = 'resume-journal';
  static const resumeSnapshots = 'resume-restore-snapshot';
  static const resumeCharacters = 'resume-edit-characters';
  static const resumeDuplicate = 'resume-duplicate';
  static const resumeDelete = 'resume-delete';

  /// The dots in a resume row's overflow menu, each cleared when its item is
  /// used once.
  static const inResumeMenu = [
    resumeRename,
    resumeExportStory,
    resumeExport,
    resumeOutline,
    resumeJournal,
    resumeSnapshots,
    resumeCharacters,
    resumeDuplicate,
    resumeDelete,
  ];

  // The play settings sheet and its sections (#953).
  static const playSettings = 'play-settings';
  static const sheetPlayStyle = 'sheet-play-style';
  static const sheetHouseRules = 'sheet-house-rules';
  static const sheetContentLimits = 'sheet-content-limits';
  static const sheetModel = 'sheet-model';
  static const sheetNarrationVariety = 'sheet-narration-variety';
  static const sheetOutlineJudge = 'sheet-outline-judge';
  static const sheetNarrationCheck = 'sheet-narration-check';
  static const sheetEncounters = 'sheet-encounters';
  static const sheetNewPlaces = 'sheet-new-places';

  /// The dots on the play settings sheet's sections, each cleared when its
  /// section is opened once.
  static const inPlaySettings = [
    sheetPlayStyle,
    sheetHouseRules,
    sheetContentLimits,
    sheetModel,
    sheetNarrationVariety,
    sheetOutlineJudge,
    sheetNarrationCheck,
    sheetEncounters,
    sheetNewPlaces,
  ];

  // The Characters hub (#954): the entry, and the tabs that took over the
  // Campaign NPCs and NPC state entries.
  static const charactersHub = 'characters-hub';
  static const hubRoster = 'hub-roster';
  static const hubMainNpc = 'hub-main-npc';

  /// The dots on the hub's tabs, each cleared when its tab is opened once.
  static const inCharactersHub = [hubRoster, hubMainNpc];

  // The Story page (#955): the Recap entry, and the tabs that took over the
  // Journal and Campaign outline entries.
  static const storyPage = 'story-page';
  static const storyJournal = 'story-journal';
  static const storyOutline = 'story-outline';

  /// The dots on the Story page's tabs, each cleared when its tab is opened
  /// once.
  static const inStoryPage = [storyJournal, storyOutline];

  // The Behind the scenes page (#956): the entry, and the two tiles that
  // took over Last prompt and Turn events.
  static const diagnostics = 'diagnostics';
  static const diagnosticsLastPrompt = 'diagnostics-last-prompt';
  static const diagnosticsTurnEvents = 'diagnostics-turn-events';

  /// The dots on the page's tiles, each cleared when its tile is opened.
  static const inDiagnostics = [diagnosticsLastPrompt, diagnosticsTurnEvents];

  /// The dots inside the Settings screen, cleared when it is closed.
  static const inSettings = [
    settingsTheme,
    settingsAdvanced,
    settingsStartup,
    settingsUpdates,
    settingsWhatsNew,
  ];
}

/// [child] with a "New" dot after it while [id] is new in [store].
class NewDot extends StatelessWidget {
  const NewDot({
    required this.store,
    required this.id,
    required this.child,
    super.key,
  });

  final FirstUseStore store;
  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: store,
    builder: (context, _) {
      if (!store.isNew(id)) return child;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Wraps at large text on a narrow menu or tile instead of
          // overflowing (#953).
          Flexible(child: child),
          const SizedBox(width: 8),
          Semantics(
            label: 'New',
            child: Badge(key: Key('new-dot-$id'), smallSize: 8),
          ),
        ],
      );
    },
  );
}
