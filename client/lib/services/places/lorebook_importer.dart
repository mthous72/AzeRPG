import 'dart:convert';
import 'dart:typed_data';

import '../../engine/engine.dart'
    show
        CampaignFact,
        EngineEnv,
        EngineValueError,
        ImportedLore,
        ImportedPlace,
        Location,
        LocationSource,
        explicitModeBuild,
        hasSexualizedContent,
        sexualImportMessage,
        unsafeImportMessage,
        unsafePassage,
        LoreSource,
        applyImportedLore,
        applyImportedPlaces,
        cutText,
        locationKey;
import '../campaigns/campaign_cards.dart' show campaignCardCopy;
import '../card_import/lorebook_reader.dart';
import '../characters/card_greetings.dart' show fillUserMacro;
import '../characters/lorebook_review.dart';
import '../diagnostic_logger.dart';
import '../engine_state_store.dart';
import '../json_coerce.dart';
import '../local_database_api.dart';

/// The largest lorebook file read (#357).
const maxLorebookFileBytes = 5 * 1024 * 1024;

/// The event logged when a lorebook file is imported into a campaign.
const lorebookImportedEvent = 'lorebook_imported';

/// A lorebook file could not be read or imported. [message] is safe to show
/// the player; [code] is the category for diagnostics.
class LorebookImportException implements Exception {
  const LorebookImportException(this.message, {required this.code});

  /// The file is over [maxLorebookFileBytes].
  static const tooLarge = 'lorebook_too_large';

  /// The file is not JSON, or not a lorebook.
  static const unreadable = 'lorebook_unreadable';

  /// The lorebook has no entries to review.
  static const empty = 'lorebook_empty';

  /// The campaign is not on this device.
  static const campaignNotFound = 'campaign_not_found';

  /// The campaign's places or facts cannot be read.
  static const unsafe = 'unsafe_lorebook';
  static const campaignInvalid = 'campaign_invalid';

  final String message;
  final String code;

  @override
  String toString() => 'LorebookImportException($code): $message';
}

/// A lorebook file as read: its name and its entries.
class LorebookFile {
  const LorebookFile({required this.name, required this.read});

  /// The book's `name` when it has one, else the file name without its
  /// extension.
  final String name;
  final LorebookRead read;
}

/// What importing a lorebook changed.
class LorebookImportResult {
  const LorebookImportResult({
    this.placesCreated = 0,
    this.placesMerged = 0,
    this.loreCreated = 0,
    this.loreUpdated = 0,
  });

  final int placesCreated;

  /// Known places that gained aliases.
  final int placesMerged;
  final int loreCreated;
  final int loreUpdated;

  bool get changed =>
      placesCreated + placesMerged + loreCreated + loreUpdated > 0;
}

/// Imports a standalone lorebook (a SillyTavern World Info file, or a card's
/// `character_book`) into a campaign (#357): its places as locations with
/// the source `lorebook`, its lore as lore facts with the source `lorebook`
/// and no character.
class LorebookImporter {
  LorebookImporter(
    this._database, {
    this._logger = const DiagnosticLogger(),
    this._env = const EngineEnv(),
  });

  final LocalDatabaseApi _database;
  final DiagnosticLogger _logger;
  final EngineEnv _env;

  /// A file over [maxLorebookFileBytes] is refused with this.
  static const tooLarge = LorebookImportException(
    'This file is too large. A lorebook file can be up to 5 MB.',
    code: LorebookImportException.tooLarge,
  );

  static const _notLorebook = LorebookImportException(
    'This file is not a lorebook. Choose a SillyTavern World Info file '
    '(.json).',
    code: LorebookImportException.unreadable,
  );

  static const _notFound = LorebookImportException(
    'This campaign is not on this device.',
    code: LorebookImportException.campaignNotFound,
  );

  static const _invalid = LorebookImportException(
    "This campaign's places or lore could not be read, so nothing was "
    'imported.',
    code: LorebookImportException.campaignInvalid,
  );

  /// The lorebook in [bytes], a file named [fileName], reading at most
  /// [maxLorebookFileEntries] entries. Throws a [LorebookImportException]
  /// when the file is over [maxLorebookFileBytes], is not a JSON object with
  /// `entries`, or has no enabled entry with a name.
  /// With [refusesSexualContent] (a build without Explicit mode, #251), also
  /// when any entry is sexual.
  static LorebookFile read(
    Uint8List bytes, {
    required String fileName,
    bool refusesSexualContent = !explicitModeBuild,
  }) {
    if (bytes.length > maxLorebookFileBytes) throw tooLarge;
    Object? json;
    try {
      var text = utf8.decode(bytes);
      if (text.startsWith('﻿')) text = text.substring(1);
      json = jsonDecode(text);
    } on FormatException {
      throw _notLorebook;
    }
    if (json is! Map) throw _notLorebook;
    final read = readLorebook(json, limit: maxLorebookFileEntries);
    if (read.unreadable) throw _notLorebook;
    if (lorebookTexts(read).any(unsafePassage)) {
      throw const LorebookImportException(
        unsafeImportMessage,
        code: LorebookImportException.unsafe,
      );
    }
    if (refusesSexualContent && lorebookTexts(read).any(hasSexualizedContent)) {
      throw const LorebookImportException(
        sexualImportMessage,
        code: LorebookImportException.unsafe,
      );
    }
    if (read.isEmpty) {
      final skipped = lorebookSkippedMessage(read);
      throw LorebookImportException(
        skipped == null
            ? 'This lorebook has no entries to import.'
            : 'This lorebook has no entries to import. $skipped',
        code: LorebookImportException.empty,
      );
    }
    final name = json['name'] is String ? (json['name'] as String).trim() : '';
    return LorebookFile(
      name: name.isEmpty ? _stem(fileName) : name,
      read: read,
    );
  }

  /// A file name's last extension, such as `.json`.
  static final _extension = RegExp(r'(?<=.)\.[^.]*$');

  static String _stem(String fileName) {
    final base = fileName.split(RegExp(r'[\\/]')).last;
    final stem = base.replaceFirst(_extension, '').trim();
    return stem.isEmpty ? 'Lorebook' : stem;
  }

  /// The choices a review of [read] opens with in [campaignId] after an
  /// earlier lorebook import, or null when the campaign has no place or lore
  /// from a lorebook. An entry is a place when a place in the campaign has
  /// its name as a name or alias, lore when a lore fact from a lorebook has
  /// its name, else skipped. Nothing else is stored for this.
  Future<Map<int, LorebookChoice>?> earlierChoices(
    String campaignId,
    LorebookRead read,
  ) async {
    final List<Location> places;
    final List<CampaignFact> facts;
    try {
      places = await EngineStateStore(_database).locations(campaignId);
      facts = await EngineStateStore(_database)
          .campaignFacts(campaignId, env: _env);
    } on EngineValueError {
      return null;
    } on TypeError {
      return null;
    }
    final lore = {
      for (final fact in facts)
        if (fact.lore case final lore? when lore.source == LoreSource.lorebook)
          locationKey(lore.entry),
    };
    final imported =
        lore.isNotEmpty ||
        places.any((place) => place.source == LocationSource.lorebook);
    if (!imported) return null;
    final placeNames = {
      for (final place in places) ...[
        locationKey(place.name),
        for (final alias in place.aliases) locationKey(alias),
      ],
    };
    return {
      for (final entry in read.reviewable)
        entry.index: switch (locationKey(entry.name)) {
          final key when placeNames.contains(key) => LorebookChoice.place,
          final key when lore.contains(key) => LorebookChoice.lore,
          _ => LorebookChoice.skip,
        },
    };
  }

  /// Saves the entries of [file] that [review] marks place or lore into
  /// [campaignId], in one transaction. A place whose name or alias matches a
  /// known place only gives it new aliases; lore from a lorebook with the
  /// same entry name is updated ([applyImportedPlaces], [applyImportedLore]).
  /// `{{user}}` is the player character's name; `{{char}}` is left as
  /// written. Logs [lorebookImportedEvent] with counts only. Throws a
  /// [LorebookImportException] when the campaign is not on this device or
  /// its places or facts cannot be read.
  Future<LorebookImportResult> keep(
    String campaignId,
    LorebookFile file,
    LorebookReview review,
  ) async {
    final campaign = await _database.get('campaigns', campaignId);
    if (campaign == null) throw _notFound;
    final userId = campaign['user_character_id'];
    final user = userId is String
        ? campaignCardCopy(campaign, userId) ??
              await _database.get('characters', userId)
        : null;
    final userName = jsonText(user?['name']);
    String fill(String text, int max) {
      final filled = fillUserMacro(text, userName: userName);
      return filled.length <= max ? filled : cutText(filled, max).trimRight();
    }

    final stored = StoredLorebookReview.from(file.read, review, now: '');
    final places = <ImportedPlace>[
      for (final place in stored.places)
        (
          name: fill(place.name, maxLorebookNameLength),
          aliases: [
            for (final alias in place.aliases)
              fill(alias, maxLorebookNameLength),
          ],
          description: fill(place.description, maxLorebookContentLength),
          visible: review.showAll,
        ),
    ];
    final lore = <ImportedLore>[
      for (final entry in stored.lore ?? const <CardLore>[])
        (
          entry: fill(entry.name, maxLorebookNameLength),
          keys: [
            for (final key in entry.keys) fill(key, maxLorebookNameLength),
          ],
          content: fill(entry.content, maxLorebookContentLength),
          constant: entry.constant,
          characterId: null,
        ),
    ];

    final List<Location> existingPlaces;
    final List<CampaignFact> existingFacts;
    try {
      final state = EngineStateStore(_database);
      existingPlaces = places.isEmpty
          ? const []
          : await state.locations(campaignId);
      existingFacts = lore.isEmpty
          ? const []
          : await state.campaignFacts(campaignId, env: _env);
    } on EngineValueError {
      throw _invalid;
    } on TypeError {
      throw _invalid;
    }

    final placeChanges = applyImportedPlaces(
      places,
      existing: existingPlaces,
      source: LocationSource.lorebook,
      env: _env,
    );
    final loreChanges = applyImportedLore(
      campaignId,
      lore,
      existing: existingFacts,
      source: LoreSource.lorebook,
      env: _env,
    );
    final rows = LocalChanges(
      rows: [
        for (final location in placeChanges.rows)
          LocationRows.of(campaignId, location),
        for (final fact in loreChanges.facts)
          EngineStateStore.campaignFactRow(fact),
      ],
    );
    if (!rows.isEmpty) await _database.applyChanges(rows);
    _logger.event(lorebookImportedEvent, {
      'shape': file.read.shape.name,
      'entries': file.read.entries.length,
      'over_limit': file.read.overLimit,
      'places': places.length,
      'places_created': placeChanges.created.length,
      'places_merged': placeChanges.merged,
      'places_unchanged': placeChanges.unchanged,
      'places_rejected': placeChanges.rejected,
      'aliases_dropped': placeChanges.aliasesDropped,
      'lore': lore.length,
      'lore_created': loreChanges.created,
      'lore_updated': loreChanges.updated,
      'lore_unchanged': loreChanges.unchanged,
      'lore_kept': loreChanges.kept,
      'lore_rejected': loreChanges.rejected,
    });
    return LorebookImportResult(
      placesCreated: placeChanges.created.length,
      placesMerged: placeChanges.merged,
      loreCreated: loreChanges.created,
      loreUpdated: loreChanges.updated,
    );
  }
}
