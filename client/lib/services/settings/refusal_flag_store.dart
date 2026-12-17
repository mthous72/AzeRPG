import 'package:flutter/foundation.dart';

import '../local_database_api.dart';

/// The provider and model pairs that refused an Explicit-mode turn (#700).
///
/// A setting of this device, kept as provider ID to model IDs. It is never
/// exported or backed up with campaigns (not in `CampaignBundle`'s
/// settings): it describes what a provider did for this player, not a
/// campaign.
///
/// A flag is a warning, never a block: a refusal read from plain prose can
/// be wrong, so the player clears it, and a flagged model still plays.
/// Reading and saving never fail the caller: an unreadable value is no
/// flags, and a failed save is logged.
class RefusalFlagStore extends ChangeNotifier {
  RefusalFlagStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'refuses_explicit';

  /// The most models kept per provider, and providers kept.
  static const maxEntries = 200;

  final Map<String, Set<String>> _flags = {};
  bool _disposed = false;
  Future<void>? _loading;

  /// Reads the saved flags once; later calls return the same future. It
  /// never fails.
  Future<void> load() => _loading ??= _read();

  Future<void> _read() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(key);
    } catch (error) {
      debugPrint('refusal flags unreadable: $error');
    }
    if (_disposed || stored is! Map) return;
    var changed = false;
    for (final MapEntry(key: provider, value: models) in stored.entries) {
      if (provider is! String || provider.isEmpty || models is! List) continue;
      for (final model in models) {
        if (model is String && model.isNotEmpty) {
          changed |= (_flags[provider] ??= {}).add(model);
        }
      }
    }
    if (changed) notifyListeners();
  }

  /// Whether [model] of [provider] is flagged. False until [load] has read
  /// the saved flags.
  bool isFlagged(String provider, String model) =>
      _flags[provider]?.contains(model) ?? false;

  /// Every flagged pair, sorted.
  List<({String provider, String model})> get flagged =>
      [
        for (final entry in _flags.entries)
          for (final model in entry.value) (provider: entry.key, model: model),
      ]..sort(
        (a, b) =>
            '${a.provider}/${a.model}'.compareTo('${b.provider}/${b.model}'),
      );

  /// Flags [model] of [provider], as when it refused an Explicit-mode turn.
  /// Never throws.
  Future<void> flag(String provider, String model) async {
    if (provider.isEmpty || model.isEmpty) return;
    await load();
    if (isFlagged(provider, model)) return;
    if (_count >= maxEntries) return;
    (_flags[provider] ??= {}).add(model);
    notifyListeners();
    await _save();
  }

  /// Clears the flag on [model] of [provider]. Never throws.
  Future<void> clear(String provider, String model) async {
    await load();
    if (_flags[provider]?.remove(model) != true) return;
    if (_flags[provider]!.isEmpty) _flags.remove(provider);
    notifyListeners();
    await _save();
  }

  int get _count => _flags.values.fold(0, (sum, set) => sum + set.length);

  Future<void> _save() async {
    try {
      await _database.putSetting(key, {
        for (final entry in _flags.entries)
          entry.key: entry.value.toList()..sort(),
      });
    } catch (error) {
      debugPrint('refusal flags not saved: $error');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
