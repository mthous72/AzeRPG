/// Level-ups at milestones (#572): every act the story finishes earns the
/// player's character one level, which the player takes in the sheet
/// builder or skips.
///
/// The backend has no counterpart (ADR-009: new engine features are built
/// here), so this has no parity fixtures.
library;

import 'models.dart';
import 'outline_position.dart';

/// The key on a campaign row that lists the acts whose level-up has been
/// taken or skipped. The row is JSON, so it needs no schema change.
const rewardedActsKey = 'level_up_acts';

/// The key on a campaign row that holds the XP the player skipped a level-up
/// at, in a campaign that levels up by experience (#801): the level is not
/// offered again until the character earns more.
const skippedExperienceKey = 'level_up_skipped';

/// The XP the player last skipped a level-up at in [campaign]; -1 when
/// never.
int skippedExperience(Map<String, dynamic>? campaign) =>
    switch (campaign?[skippedExperienceKey]) {
      final int xp => xp,
      _ => -1,
    };

/// The highest level a character sheet has.
const maxCharacterLevel = 20;

/// The acts of [outline] that are finished: each has a beat, and none of its
/// beats is still planned or active. Beats that were completed, skipped,
/// invalidated or replaced all count as played out.
List<Act> finishedActs(OutlineDraft? outline) {
  if (outline == null) return const [];
  final open = <String, bool>{};
  for (final position in outlineStoryOrder(outline)) {
    final isOpen = position.beat.status == BeatStatus.planned ||
        position.beat.status == BeatStatus.active;
    open[position.act.id] = (open[position.act.id] ?? false) || isOpen;
  }
  return [
    for (final act in outline.acts)
      if (open[act.id] == false) act,
  ];
}

/// The IDs of the acts [campaign] has already been rewarded for.
Set<String> rewardedActIds(Map<String, dynamic>? campaign) => {
      if (campaign?[rewardedActsKey] case final List list)
        for (final id in list)
          if (id is String) id,
    };

/// The first finished act of [outline] whose level-up is still open, or
/// null. Acts in story order, so a campaign that finished two acts is
/// offered two level-ups one after the other.
Act? pendingLevelUpAct(OutlineDraft? outline, Set<String> rewarded) {
  for (final act in finishedActs(outline)) {
    if (!rewarded.contains(act.id)) return act;
  }
  return null;
}
