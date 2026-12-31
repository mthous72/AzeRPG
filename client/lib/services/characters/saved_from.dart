import '../json_coerce.dart';

/// The card extension that says which campaign a saved character came from
/// (#1462). It names a campaign, so an exported card leaves it out.
const savedFromKey = 'saved_from';

/// Where a saved character came from.
class SavedFrom {
  const SavedFrom(this.campaign, {this.level});

  /// The campaign's title when the character was saved.
  final String campaign;

  /// Their level then, or null when they had none.
  final int? level;

  /// The line the library shows.
  String get line =>
      'From campaign $campaign${level == null ? '' : ' at level $level'}';

  Map<String, dynamic> toJson() => {'campaign': campaign, 'level': level};

  /// The record on the character [row], or null when it has none.
  static SavedFrom? of(Map<String, dynamic> row) {
    final record = jsonMap(jsonMap(row['extensions'])[savedFromKey]);
    final campaign = jsonText(record['campaign']).trim();
    if (campaign.isEmpty) return null;
    final level = record['level'];
    return SavedFrom(campaign, level: level is int ? level : null);
  }
}
