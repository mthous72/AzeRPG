/// What finishing a quest beat pays (#1345). The SRD 5.2.1 gives no reward
/// for a quest, so both amounts are AzeRPG's own (owner, 2026-12-29).
library;

import 'award_limits.dart';

/// The gold pieces a finished beat pays a character of [level].
int questGold(int level) => level < 5
    ? 10
    : level < 11
    ? 100
    : level < 17
    ? 1000
    : 10000;

/// The XP it pays: a quarter of what [level] takes to pass, half of the most
/// a turn of the story may award.
int questExperience(int level) => experienceLimit(level) ~/ 2;
