import '../campaign_setting_keys.dart';

import 'dart:convert';

import '../ids.dart';
import '../local_database_api.dart';
import 'campaign_bundle.dart';
import 'campaign_porter.dart';

/// Why a safety copy was kept (#562).
enum SafetyCopyReason {
  /// The campaign was deleted.
  delete('Deleted'),

  /// The campaign was restored to a snapshot, which removed its later turns.
  restore('Before a snapshot restore'),

  /// An import replaced the campaign.
  replace('Before an import replaced it'),

  /// A safety copy was brought back over the campaign.
  bringBack('Before a safety copy was brought back');

  const SafetyCopyReason(this.label);

  /// What the Safety copies page says.
  final String label;

  static SafetyCopyReason? named(Object? name) {
    for (final reason in values) {
      if (reason.name == name) return reason;
    }
    return null;
  }
}

/// A safety copy could not be made (#562): the action it was for has not
/// started, and nothing was changed.
class SafetyCopyException implements Exception {
  const SafetyCopyException(this.message);

  /// Why, in the player's words.
  final String message;

  @override
  String toString() => 'SafetyCopyException: $message';
}

/// One kept safety copy, as the Safety copies page lists it.
class SafetyCopy {
  const SafetyCopy({
    required this.id,
    required this.reason,
    required this.createdAt,
    required this.campaignIds,
    required this.titles,
    required this.turns,
    required this.bytes,
    this.portraits = const [],
  });

  final String id;
  final SafetyCopyReason reason;

  /// When it was kept, in UTC.
  final DateTime createdAt;

  /// The campaigns it holds: one, or every campaign one import replaced.
  final List<String> campaignIds;

  /// Their titles when it was kept.
  final List<String> titles;

  /// How many turns it holds, in all.
  final int turns;

  /// The size of the copy, in bytes.
  final int bytes;

  /// The portraits its characters have (#1365). The copy names them and does
  /// not hold them, so they stay on this device while it is kept.
  final List<String> portraits;

  /// Its titles, quoted: `"Marsh Lights"`, or several with commas.
  String get title => titles.map((title) => '"$title"').join(', ');

  Map<String, dynamic> toJson() => {
    'id': id,
    'reason': reason.name,
    'created_at': createdAt.toUtc().toIso8601String(),
    'campaign_ids': campaignIds,
    'titles': titles,
    'turns': turns,
    'bytes': bytes,
    if (portraits.isNotEmpty) 'portraits': portraits,
  };

  /// The copy [json] names, or null when it cannot be read.
  static SafetyCopy? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    final reason = SafetyCopyReason.named(json['reason']);
    final createdAt = DateTime.tryParse('${json['created_at']}');
    final ids = json['campaign_ids'];
    final titles = json['titles'];
    if (id is! String || reason == null || createdAt == null) return null;
    if (ids is! List || titles is! List) return null;
    return SafetyCopy(
      id: id,
      reason: reason,
      createdAt: createdAt.toUtc(),
      campaignIds: [for (final id in ids) '$id'],
      titles: [for (final title in titles) '$title'],
      turns: json['turns'] is int ? json['turns'] as int : 0,
      bytes: json['bytes'] is int ? json['bytes'] as int : 0,
      portraits: [
        if (json['portraits'] case final List ids)
          for (final id in ids) '$id',
      ],
    );
  }
}

/// Safety copies (#562): before a campaign is deleted, restored to a
/// snapshot or replaced by an import, a copy of it is kept for
/// [keepFor], so the player can bring it back.
///
/// A copy is a campaign bundle, made by [CampaignPorter.exportFile] as an
/// export is, so it holds everything an export does (turns, snapshots,
/// engine state, house rules, engine rules, relationship start, content
/// limits) by construction. It is kept in this device's database, as a
/// setting no export, backup or sync reads: it never leaves the device.
/// So its snapshots keep only their changes, as the device keeps them
/// (bundle format 11, #757), and a copy grows with the campaign's turns.
/// With it goes the campaign's state from before its first turn (#546),
/// which an export leaves out.
///
/// At most [maxCopies] are kept, together no larger than [maxTotalBytes];
/// past either, the oldest go first. The newest is always kept.
class SafetyCopies {
  SafetyCopies(
    this._database, {
    CampaignPorter? porter,
    DateTime Function()? clock,
    String Function()? newId,
  }) : _porter = porter ?? CampaignPorter(_database),
       _clock = clock ?? DateTime.now,
       _newId = newId ?? newUuid;

  final LocalDatabaseApi _database;
  final CampaignPorter _porter;
  final DateTime Function() _clock;
  final String Function() _newId;

  /// The setting that lists the kept copies.
  static const indexKey = 'safety_copies';

  /// The setting that keeps copy [id].
  static String copyKey(String id) => 'safety_copy_$id';

  /// How long a copy is kept.
  static const keepFor = Duration(days: 7);

  /// How many copies are kept at most.
  static const maxCopies = 10;

  /// How large all copies may be together.
  static const maxTotalBytes = 200 * 1024 * 1024;

  /// What the player is told about where copies are and how long they stay.
  static const whereMessage =
      'A safety copy is kept for 7 days: bring it '
      'back from Safety copies on the Resume campaign page.';

  /// The kept copies, newest first. Copies kept longer than [keepFor] are
  /// deleted here.
  Future<List<SafetyCopy>> list() async {
    final (kept, dropped) = _pruned(await _index());
    if (dropped.isNotEmpty) {
      await _database.applyChanges(_indexChanges(kept, dropped: dropped));
    }
    return kept;
  }

  /// The changes that keep a copy of the campaigns [campaignIds] for
  /// [reason], to apply with the action it is for, or before it. Throws a
  /// [SafetyCopyException] when the copy cannot be made, such as for a
  /// campaign too large for an export.
  Future<LocalChanges> changesToKeep(
    List<String> campaignIds,
    SafetyCopyReason reason,
  ) async {
    final CampaignExport export;
    final CampaignBundle bundle;
    try {
      // Every restore point when they fit; otherwise the latest, as an
      // export has them. Kept as changes (#757): a copy is only read on
      // this device, so it need not be a file an older app can import.
      CampaignExport file;
      try {
        file = await _porter.exportFile(
          campaignIds,
          allSnapshots: true,
          compactSnapshots: true,
          portraits: false,
        );
      } on BundleException {
        file = await _porter.exportFile(
          campaignIds,
          compactSnapshots: true,
          portraits: false,
        );
      }
      export = file;
      // A copy that could not be brought back is never kept.
      bundle = CampaignBundle.decode(export.bytes);
    } on BundleException catch (error) {
      throw SafetyCopyException(error.message);
    }
    // Stored per campaign as `start_states` (the one carried key today),
    // so copies already stored still load.
    final carried = CampaignSettingKeys.carriedBySafetyCopy;
    final startStates = <String, Object>{
      for (final id in campaignIds)
        for (final key in carried)
          id: ?await _database.getSetting<Object>(key.of(id)),
    };
    final copy = SafetyCopy(
      id: _newId(),
      reason: reason,
      createdAt: _clock().toUtc(),
      campaignIds: [for (final campaign in bundle.campaigns) campaign.id],
      titles: [for (final campaign in bundle.campaigns) campaign.title],
      turns: bundle.campaigns.fold(
        0,
        (turns, campaign) => turns + campaign.turns.length,
      ),
      bytes: export.bytes.length,
      portraits: bundle.portraitIds.toList()..sort(),
    );
    final (kept, dropped) = _pruned([copy, ...await _index()]);
    return _indexChanges(
      kept,
      dropped: dropped,
      added: {
        copyKey(copy.id): {
          'bundle': utf8.decode(export.bytes),
          if (startStates.isNotEmpty) 'start_states': startStates,
        },
      },
    );
  }

  /// Keeps a copy of the campaigns [campaignIds] for [reason], as
  /// [changesToKeep] makes it.
  Future<void> keep(List<String> campaignIds, SafetyCopyReason reason) async =>
      _database.applyChanges(await changesToKeep(campaignIds, reason));

  /// Keeps a copy of the campaigns that importing [plan] with [choices]
  /// replaces, if any: one copy for them all. Returns whether one was kept.
  Future<bool> keepBeforeImport(
    ImportPlan plan,
    Map<String, ImportChoice> choices,
  ) async {
    final replaced = [
      for (final planned in plan.conflicts)
        if ((choices[planned.campaign.id] ?? planned.suggested) ==
            ImportChoice.replace)
          planned.campaign.id,
    ];
    if (replaced.isEmpty) return false;
    await keep(replaced, SafetyCopyReason.replace);
    return true;
  }

  /// Brings back copy [id]: each of its campaigns is put back as it was
  /// when the copy was kept. One that is on this device now is replaced,
  /// and a safety copy of it is kept first, so this can be undone too. The
  /// copy brought back is then deleted.
  ///
  /// Throws a [BundleException] when the copy is gone or cannot be read,
  /// and a [SafetyCopyException] when the campaign on this device cannot
  /// be copied first; nothing is changed then.
  Future<ImportResult> bringBack(String id) async {
    final stored = await _database.getSetting<Map<String, dynamic>>(
      copyKey(id),
    );
    final text = stored?['bundle'];
    if (text is! String) {
      throw const BundleException(
        'This safety copy is no longer on this device.',
      );
    }
    final plan = await _porter.plan(CampaignBundle.decode(utf8.encode(text)));
    final onDevice = [for (final c in plan.conflicts) c.campaign.id];
    if (onDevice.isNotEmpty) await keep(onDevice, SafetyCopyReason.bringBack);
    final result = await _porter.apply(
      plan,
      choices: {for (final id in onDevice) id: ImportChoice.replace},
    );
    final kept = [
      for (final copy in await _index())
        if (copy.id != id) copy,
    ];
    final startStates = stored!['start_states'];
    await _database.applyChanges(
      _indexChanges(
        kept,
        dropped: const [],
        added: {
          if (startStates is Map)
            for (final MapEntry(:key, :value) in startStates.entries)
              if (value != null)
                for (final carried in CampaignSettingKeys.carriedBySafetyCopy)
                  carried.of('$key'): value as Object,
        },
        deleted: {copyKey(id)},
      ),
    );
    return result;
  }

  /// The listed copies, newest first; none when the list cannot be read.
  Future<List<SafetyCopy>> _index() async {
    Object? stored;
    try {
      stored = await _database.getSetting<Object>(indexKey);
    } on FormatException {
      return const [];
    } on TypeError {
      return const [];
    }
    return [
      if (stored is List)
        for (final item in stored) ?SafetyCopy.fromJson(item),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// [copies] split into those kept and those dropped: older than
  /// [keepFor], past [maxCopies], or past [maxTotalBytes]. The newest is
  /// kept whatever its size.
  (List<SafetyCopy>, List<SafetyCopy>) _pruned(List<SafetyCopy> copies) {
    final newestFirst = [...copies]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final oldest = _clock().toUtc().subtract(keepFor);
    final kept = <SafetyCopy>[];
    final dropped = <SafetyCopy>[];
    var bytes = 0;
    for (final copy in newestFirst) {
      final fits =
          kept.isEmpty ||
          (kept.length < maxCopies && bytes + copy.bytes <= maxTotalBytes);
      if (copy.createdAt.isAfter(oldest) && fits) {
        kept.add(copy);
        bytes += copy.bytes;
      } else {
        dropped.add(copy);
      }
    }
    return (kept, dropped);
  }

  /// The changes that list [kept], delete the [dropped] copies and the
  /// [deleted] settings, and save the [added] settings.
  static LocalChanges _indexChanges(
    List<SafetyCopy> kept, {
    required List<SafetyCopy> dropped,
    Map<String, Object> added = const {},
    Set<String> deleted = const {},
  }) => LocalChanges(
    settings: {
      ...added,
      indexKey: [for (final copy in kept) copy.toJson()],
    },
    deletedSettings: {for (final copy in dropped) copyKey(copy.id), ...deleted},
  );
}
