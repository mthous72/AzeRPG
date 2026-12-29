/// Keeps sexual content out of what a build without Explicit mode (Google
/// Play, #251) saves, imports and plays from, whoever wrote it.
library;

import 'dart:convert';

import '../engine/engine.dart'
    show explicitModeBuild, hasExplicitContent, hasSexualizedContent;
import 'campaign_prompt_settings.dart';
import 'campaigns/campaign_cards.dart';
import 'campaigns/campaign_store.dart';
import 'json_coerce.dart';
import 'local_database_api.dart';
import 'settings/default_house_rules_store.dart';

/// Text refused for its sexual content. Its message is for the player.
class SexualContentException extends CampaignApiException {
  const SexualContentException(super.message);
}

/// Keys whose text is not checked: IDs, pictures, and the limits, which name
/// what the player wants left out.
const _skippedKeys = {
  'id',
  'campaign_id',
  'content_limits',
  'content_boundaries',
  'avoided_themes',
  'model_settings',
  'nsfw_fallback',
  'avatar',
  'provenance',
};

/// Texts that passed each check, so a turn does not read the whole of its
/// cards and state again. Emptied when it is full.
final _passed = {true: <String>{}, false: <String>{}};
const _maxPassed = 5000;

/// Whether [text] may not be kept: as part of a card or a campaign's [setup],
/// or of the story.
bool _isSexual(String text, {required bool setup}) {
  final passed = _passed[setup]!;
  if (passed.contains(text)) return false;
  if (setup ? hasSexualizedContent(text) : hasExplicitContent(text)) {
    return true;
  }
  if (passed.length >= _maxPassed) passed.clear();
  passed.add(text);
  return false;
}

/// A picture or other data kept as text: long, with no space in it.
bool _isData(String text) => text.length > 2000 && !text.contains(' ');

/// Every text in [value], with the name of the field that holds it. Keys are
/// not text, but a card's own field names and tags are found as values.
Iterable<({String field, String text})> _texts(
  Object? value, [
  String field = '',
]) sync* {
  if (value is String) {
    if (!_isData(value)) yield (field: field, text: value);
  } else if (value is List) {
    for (final item in value) {
      yield* _texts(item, field);
    }
  } else if (value is Map) {
    for (final MapEntry(:key, :value) in value.entries) {
      if (!_skippedKeys.contains(key)) yield* _texts(value, '$key');
    }
  }
}

/// The names of card and campaign fields as the player sees them.
const _fieldNames = {
  'first_mes': 'first message',
  'mes_example': 'example messages',
  'alternate_greetings': 'other greetings',
  'creator_notes': "creator's notes",
  'character_book': 'lorebook',
  'content': 'lorebook or place text',
  'system_prompt': 'system prompt',
};

String _named(String field) =>
    _fieldNames[field] ?? field.replaceAll('_', ' ').trim();

/// The first field of [json], a card or a campaign's setup, that is sexual in
/// content or tone, or null.
String? sexualField(Object? json) {
  for (final (:field, :text) in _texts(json)) {
    if (_isSexual(text, setup: true)) return _named(field);
  }
  return null;
}

/// Why the campaign [campaignId] may not be played or planned in this build,
/// or null: its setup or a character it plays with is sexual. This catches
/// what was saved before the app checked it. [row] is the campaign's row when
/// it is already read (#575).
Future<String?> sexualCampaignProblem(
  LocalDatabaseApi database,
  String campaignId, {
  Map<String, dynamic>? row,
  bool explicitModeAllowed = explicitModeBuild,
}) async {
  if (explicitModeAllowed) return null;
  row ??= await database.get('campaigns', campaignId);
  if (row == null) return null;
  for (final card in await CampaignCards(database).memberCards(row)) {
    if (sexualField(card) case final field?) {
      return "${jsonText(card['name'])}'s card has sexual content "
          '($field), which AzeRPG does not allow. Edit the character, then '
          'try again.';
    }
  }
  // A member's copy was checked above, and one of nobody plays no part.
  final setup = {...row}..remove(characterCopiesKey);
  if (sexualField(setup) case final field?) {
    return 'This campaign has sexual content ($field), which AzeRPG does not '
        'allow. Change it, then try again.';
  }
  return null;
}

/// The app's database in a build without Explicit mode: every write goes
/// through it, so no screen, import or tool can save sexual content by a way
/// of its own.
///
/// Characters and campaigns, which set the tone of the story, are checked
/// with [hasSexualizedContent]; the story itself, which may hold romance,
/// with the narrower [hasExplicitContent] that each reply has passed.
class GuardedDatabase implements LocalDatabaseApi {
  GuardedDatabase(this.inner);

  final LocalDatabaseApi inner;

  static const _setupTables = {'characters', 'campaigns'};
  static const _checkedSettings = {
    defaultCampaignPromptSettingsKey,
    legacyCampaignPromptSettingsKey,
    DefaultHouseRulesStore.key,
  };

  static SexualContentException _refused(String field) =>
      SexualContentException(
        'This was not saved: it has sexual content'
        '${field.isEmpty ? '' : ' (${_named(field)})'}, which AzeRPG does not '
        'allow. Change it and try again.',
      );

  /// Throws when [rows] hold sexual content. Text a campaign's stored row
  /// already has does not stop another change to it, so a campaign saved
  /// before the check can be put right one field at a time; it cannot be
  /// played until then ([sexualCampaignProblem]).
  ///
  /// [cleared] campaigns are being replaced whole, so nothing of theirs is
  /// already there.
  Future<void> _checkRows(
    Iterable<LocalRow> rows, {
    Set<String> cleared = const {},
  }) async {
    for (final (:table, :id, :payload) in rows) {
      final setup = _setupTables.contains(table);
      Set<String>? stored;
      for (final (:field, :text) in _texts(payload)) {
        if (!_isSexual(text, setup: setup)) continue;
        if (table == 'campaigns' && !cleared.contains(id)) {
          stored ??= {
            for (final kept in _texts(await inner.get(table, id))) kept.text,
          };
          if (stored.contains(text)) continue;
        }
        throw _refused(field);
      }
    }
  }

  void _checkSettings(Map<String, Object> settings) {
    for (final MapEntry(:key, :value) in settings.entries) {
      if (!_checkedSettings.contains(key)) continue;
      final json = value is String && value.startsWith('{')
          ? jsonDecode(value)
          : value;
      for (final (:field, :text) in _texts(json)) {
        if (_isSexual(text, setup: true)) throw _refused(field);
      }
    }
  }

  @override
  Future<void> put(
    String table,
    String id,
    Map<String, dynamic> payload,
  ) async {
    await _checkRows([(table: table, id: id, payload: payload)]);
    await inner.put(table, id, payload);
  }

  @override
  Future<void> applyChanges(LocalChanges changes) async {
    await _checkRows(changes.rows, cleared: changes.clearedCampaigns);
    _checkSettings(changes.settings);
    await inner.applyChanges(changes);
  }

  @override
  Future<void> putSetting(String key, Object value) async {
    _checkSettings({key: value});
    await inner.putSetting(key, value);
  }

  @override
  Future<void> close() => inner.close();

  @override
  Future<List<Map<String, dynamic>>> list(String table) => inner.list(table);

  @override
  Future<Map<String, dynamic>?> get(String table, String id) =>
      inner.get(table, id);

  @override
  Future<List<Map<String, dynamic>>> listCampaignItems(
    String table,
    String campaignId,
  ) => inner.listCampaignItems(table, campaignId);

  @override
  Future<List<Map<String, dynamic>>> listCampaignFields(
    String table,
    String campaignId,
    List<String> fields,
  ) => inner.listCampaignFields(table, campaignId, fields);

  @override
  Future<Map<String, String>> campaignIdsOf(
    String table,
    Iterable<String> ids,
  ) => inner.campaignIdsOf(table, ids);

  @override
  Future<Map<String, CampaignActivity>> campaignActivity() =>
      inner.campaignActivity();

  @override
  Future<T?> getSetting<T>(String key) => inner.getSetting<T>(key);

  @override
  Future<void> restoreCampaignTo(String campaignId, int sequence) =>
      inner.restoreCampaignTo(campaignId, sequence);
}
