import 'package:flutter/foundation.dart';

import '../local_database.dart';
import '../whats_new/whats_new.dart';

/// What this device has been shown of the app's own guidance (#937, step 3
/// of #934): the what's-new card after an update, New dots on moved or added
/// menu items, and the first-use coach marks on the play screen.
///
/// It is three settings of this device, kept in the local database like the
/// others. They are not part of any campaign and are left out of backups, so
/// a device restored from one still explains itself. Everything here is
/// quiet by default: a missing or unreadable value shows nothing, never an
/// error, and a failed save only means a hint may appear once more.
///
/// The app tells a fresh install from an update in [startUp]. Until that has
/// run, as in widget tests that open a screen directly, nothing is pending.
class FirstUseStore extends ChangeNotifier {
  FirstUseStore(this._database);

  final LocalDatabaseApi _database;

  /// The version this device last started. Absent on an install that came
  /// before this setting existed, and on a device that never ran
  /// [startUp].
  static const versionKey = 'whats_new_seen_version';

  /// The version whose what's-new card has not been dismissed yet.
  static const cardKey = 'whats_new_card';

  /// The menu items still carrying a New dot, a list of ids.
  static const dotsKey = 'new_dots_pending';

  /// Whether the play-screen coach marks are still to be shown, a bool.
  static const coachKey = 'coach_marks_pending';

  /// The version before the first one that had a what's-new file.
  static const beforeWhatsNew = '0';

  String? _card;
  Set<String> _dots = {};
  bool _coach = false;

  /// The version whose what's-new card is waiting, or null.
  String? get cardVersion => _card;

  /// Whether [id] still carries a New dot.
  bool isNew(String id) => _dots.contains(id);

  /// Whether any of [ids] still carries a New dot.
  bool anyNew(Iterable<String> ids) => ids.any(_dots.contains);

  /// Whether the coach marks are waiting for the next play screen.
  bool get coachMarksPending => _coach;

  /// Reads the stored state, then decides what an update or a fresh install
  /// shows. Call once at start-up, before the first screen.
  ///
  /// - A fresh install (no version stored, no campaign): nothing is
  ///   explained, the coach marks are armed, and the version is recorded.
  /// - An install from before this setting, with campaigns: its card and the
  ///   dots of every release since `0` are armed, and no coach marks, since
  ///   it has played before.
  /// - A newer version than last time: that version's card and the dots of
  ///   the releases in between are armed.
  /// - The same version: nothing changes.
  Future<void> startUp({
    required List<WhatsNewRelease> releases,
    required String currentVersion,
    required bool hasCampaigns,
  }) async {
    final stored = await _read<String>(versionKey);
    await _load();
    if (stored == currentVersion) return;
    if (stored == null && !hasCampaigns) {
      _coach = true;
      await _save(coachKey, true);
    } else {
      final since = stored ?? beforeWhatsNew;
      final current = releases
          .where((r) => r.version == currentVersion)
          .firstOrNull;
      if (current != null) _card = currentVersion;
      for (final release in releases) {
        if (compareVersions(release.version, since) > 0 &&
            compareVersions(release.version, currentVersion) <= 0) {
          _dots.addAll(release.newDots);
        }
      }
      if (_card != null) await _save(cardKey, _card!);
      await _save(dotsKey, _dots.toList());
    }
    await _save(versionKey, currentVersion);
    notifyListeners();
  }

  /// Dismisses the what's-new card.
  Future<void> dismissCard() async {
    if (_card == null) return;
    _card = null;
    notifyListeners();
    await _save(cardKey, '');
  }

  /// Clears [id]'s New dot: the item was opened.
  Future<void> markOpened(String id) async {
    if (!_dots.remove(id)) return;
    notifyListeners();
    await _save(dotsKey, _dots.toList());
  }

  /// Records that the coach marks were shown or skipped.
  Future<void> finishCoachMarks() async {
    if (!_coach) return;
    _coach = false;
    notifyListeners();
    await _save(coachKey, false);
  }

  Future<void> _load() async {
    final card = await _read<String>(cardKey);
    _card = card == null || card.isEmpty ? null : card;
    final dots = await _read<List<Object?>>(dotsKey);
    _dots = {...?dots?.whereType<String>()};
    _coach = await _read<bool>(coachKey) ?? false;
  }

  Future<T?> _read<T>(String key) async {
    try {
      final value = await _database.getSetting<Object>(key);
      return value is T ? value : null;
    } catch (error) {
      debugPrint('first-use setting $key unreadable: $error');
      return null;
    }
  }

  Future<void> _save(String key, Object value) async {
    try {
      await _database.putSetting(key, value);
    } catch (error) {
      debugPrint('first-use setting $key not saved: $error');
    }
  }
}
