import '../../explicit_feature.dart';
import '../campaign_setting_keys.dart';

import 'dart:typed_data';

import '../campaigns/player_switch.dart';
import '../../engine/engine.dart' show maxCampaignNpcs;
import '../campaign_prompt_settings.dart';
import '../campaigns/campaign_cards.dart' show characterCopiesKey;
import '../speech/campaign_voices.dart';
import '../characters/card_characters.dart' show SourceCardLink, sourceCardKey;
import '../characters/hidden_characters.dart';
import '../custom_providers.dart';
import '../engine_campaign.dart';
import '../ids.dart';
import '../engine_state_store.dart';
import '../local_database_api.dart';
import '../local_database_io.dart' show LocalDatabase;
import '../portraits/portrait_store.dart';
import '../snapshot_chain.dart';
import '../settings/explicit_mode_store.dart';
import 'campaign_bundle.dart';

/// What to do with an imported campaign that is already on this device.
enum ImportChoice {
  /// Import it as a separate campaign; the one on the device is unchanged.
  newCopy('Keep both'),

  /// Replace the campaign on the device with the imported one.
  replace('Replace'),

  /// Add the imported turns that continue the campaign on the device. Only
  /// offered when the device's turns are the start of the imported ones.
  merge('Merge');

  const ImportChoice(this.label);
  final String label;
}

/// One campaign of a bundle, checked against this device.
class PlannedCampaign {
  const PlannedCampaign({
    required this.campaign,
    required this.onDevice,
    this.localTurns = 0,
    this.canMerge = false,
  });

  final BundledCampaign campaign;

  /// Whether a campaign with the same ID is already on this device.
  final bool onDevice;

  /// How many turns the device's copy has.
  final int localTurns;

  /// Whether the imported turns continue the device's, so they can be
  /// merged without losing or rewriting any.
  final bool canMerge;

  /// How many turns a merge would add.
  int get newTurns => campaign.turns.length - localTurns;

  /// The choices for a campaign on the device; none for a new one.
  List<ImportChoice> get choices => [
    if (onDevice) ...[
      if (canMerge) ImportChoice.merge,
      ImportChoice.newCopy,
      ImportChoice.replace,
    ],
  ];

  /// The suggested choice: merge when it is safe, otherwise keep both.
  ImportChoice? get suggested => !onDevice
      ? null
      : canMerge
      ? ImportChoice.merge
      : ImportChoice.newCopy;
}

/// A checked bundle, ready to import.
class ImportPlan {
  const ImportPlan(this.bundle, this.campaigns);

  final CampaignBundle bundle;
  final List<PlannedCampaign> campaigns;

  /// The campaigns that are already on this device and need a choice.
  List<PlannedCampaign> get conflicts => [
    for (final c in campaigns)
      if (c.onDevice) c,
  ];
}

/// What an import did.
class ImportResult {
  const ImportResult({
    required this.titles,
    required this.settingsImported,
    this.customProvidersAdded = const [],
    this.backup = false,
    this.charactersAdded = 0,
    this.explicitModeOff = const [],
    this.campaignIds = const [],
    this.portraitsRefused = 0,
  });

  /// How many portraits (#1365) this build's check did not allow (#1372).
  /// Their characters show initials.
  final int portraitsRefused;

  /// What an import message adds for [portraitsRefused], or null when there
  /// are none.
  String? get portraitsRefusedMessage => switch (portraitsRefused) {
    0 => null,
    1 => '1 portrait was left out: it looks sexual or could not be checked.',
    final count =>
      '$count portraits were left out: they look sexual or could not be '
          'checked.',
  };

  /// The imported campaigns' IDs, as saved, in the order of [titles]
  /// (#563).
  final List<String> campaignIds;

  /// The titles, as saved, of the imported campaigns whose Explicit mode
  /// was turned off (#676) because this device has not had the 18+
  /// confirmation.
  final List<String> explicitModeOff;

  /// What an import message adds for [explicitModeOff], or null when there
  /// are none.
  String? get explicitModeMessage => explicitModeOff.isEmpty
      ? null
      : explicitFeature?.importedOffMessage(explicitModeOff) ??
            'Content limits were changed for '
                '${explicitModeOff.map((title) => '"$title"').join(', ')}. '
                'Check them before you play.';

  /// Whether the file was a full backup (#560).
  final bool backup;

  /// How many of a backup's library characters were added (#560). One whose
  /// ID is already on this device is kept as it is here.
  final int charactersAdded;

  /// The imported campaigns' titles, as saved.
  final List<String> titles;

  /// Whether the bundle's default campaign settings were saved. They are
  /// only saved on a device that has none.
  final bool settingsImported;

  /// The names of the custom providers (#447) the bundle added. A provider
  /// whose ID is already on this device is kept as it is here. Their keys
  /// are never exported, so one that needs a key asks for it.
  final List<String> customProvidersAdded;
}

/// An export file, ready to save (#552).
class CampaignExport {
  const CampaignExport(
    this.bytes, {
    this.snapshotsLeftOut = 0,
    this.campaigns = 0,
    this.characters = 0,
    this.portraitsLeftOut = false,
  });

  /// Whether the characters' portraits (#1365) stayed on this device because
  /// the file would have been too large with them.
  final bool portraitsLeftOut;

  /// What an export message adds when [portraitsLeftOut].
  static const portraitsLeftOutMessage =
      'The portraits did not fit in the file, so they stay on this device.';

  /// How many campaigns the file holds.
  final int campaigns;

  /// How many library characters a full backup holds (#560); none in a
  /// campaign export.
  final int characters;

  /// What an export message adds when [restorePointsLeftOut].
  static const leftOutMessage = 'Older restore points stay on this device.';

  /// The encoded bundle. Never larger than the import accepts.
  final Uint8List bytes;

  /// How many snapshots (restore points) stayed on this device because
  /// they are older than their campaign's latest
  /// [CampaignPorter.exportedSnapshots].
  final int snapshotsLeftOut;

  /// Whether any restore point stayed on this device.
  bool get restorePointsLeftOut => snapshotsLeftOut > 0;
}

/// Exports campaigns from the local database as a [CampaignBundle] and
/// imports bundles into it.
class CampaignPorter {
  /// [maxBytes] is the largest file [exportFile] returns: by default the
  /// largest the import accepts, [CampaignBundle.maxBytes]. Tests set a
  /// smaller one.
  CampaignPorter(
    this._database, {
    DateTime Function()? clock,
    String Function()? newId,
    int? maxBytes,
    this._portraits,
  }) : _clock = clock ?? DateTime.now,
       _newId = newId ?? newUuid,
       _maxBytes = maxBytes ?? CampaignBundle.maxBytes;

  final LocalDatabaseApi _database;

  /// The device's portraits (#1365), exported and imported with their
  /// characters. Null leaves them out.
  final PortraitStore? _portraits;
  final DateTime Function() _clock;
  final String Function() _newId;
  final int _maxBytes;

  /// The local database schema a bundle records.
  static const databaseSchema = LocalDatabase.schemaVersion;

  /// How many snapshots (restore points) an export carries for each
  /// campaign: its latest ones (#552). Each snapshot keeps a whole engine
  /// state, so all of a long campaign's snapshots together grow with the
  /// square of its turns, past the size the import accepts. Every turn and
  /// the current engine state are always exported; older snapshots stay on
  /// the device.
  static const exportedSnapshots = 25;

  /// The bytes of [exportFile].
  Future<Uint8List> export(List<String> campaignIds) async =>
      (await exportFile(campaignIds)).bytes;

  /// A bundle file of the campaigns with [campaignIds], in that order, with
  /// their characters, turns, latest snapshots ([exportedSnapshots]),
  /// recaps and engine state and the default campaign settings.
  ///
  /// With [allSnapshots], every snapshot goes in, not only the latest
  /// [exportedSnapshots]: a safety copy (#562) uses it when the file is
  /// still small enough.
  ///
  /// With [compactSnapshots], all but each campaign's latest snapshot keep
  /// only their changes, as the device keeps them (#564, #757), so the
  /// file grows with the turns, not with their square. Such a file is
  /// format 11, which an app from before #757 refuses: a safety copy, read
  /// only on this device, uses it; an export, which may go to an older
  /// app, does not.
  ///
  /// The characters' portraits go in too, unless [portraits] is false: a
  /// safety copy leaves them on this device, where it stays itself. When only
  /// they make the file too large, it is made without them.
  ///
  /// Throws a [BundleException] when one is not on this device, or when the
  /// file would be larger than the import accepts (#552): a file the import
  /// would refuse is never returned, so it is never saved.
  Future<CampaignExport> exportFile(
    List<String> campaignIds, {
    bool allSnapshots = false,
    bool compactSnapshots = false,
    bool portraits = true,
  }) async {
    final (bundle, leftOut) = await _bundle(
      campaignIds,
      allSnapshots: allSnapshots,
      compactSnapshots: compactSnapshots,
      portraits: portraits,
    );
    final (bytes, portraitsLeftOut) = _encode(bundle);
    if (bytes.length > _maxBytes) {
      final one = campaignIds.length == 1;
      final which = one ? 'This campaign is' : 'These campaigns are';
      throw BundleException(
        '$which too large to export as a file that can '
        'be imported (${_size(bytes.length)}; the limit is '
        '${_size(_maxBytes)}).${one ? '' : ' Export them one at a time.'}',
      );
    }
    return CampaignExport(
      bytes,
      snapshotsLeftOut: leftOut,
      campaigns: bundle.campaigns.length,
      portraitsLeftOut: portraitsLeftOut,
    );
  }

  /// A full backup of this device (#560): every campaign, as [exportFile]
  /// exports it (latest [exportedSnapshots] snapshots included), every
  /// library character none of them uses, and the settings worth keeping:
  /// the default campaign settings with the default models, the custom
  /// providers, the theme and the story text size.
  ///
  /// Never a key: keys are in secure storage, which this never reads. Never
  /// per-device state: the settings are only those
  /// [CampaignBundle.portableSettings] and [CampaignBundle.backupSettings]
  /// name. Throws a [BundleException] when the file would be larger than
  /// the import accepts, as [exportFile] does.
  Future<CampaignExport> backupFile() async {
    final ids = [
      for (final campaign in await _database.list('campaigns'))
        '${campaign['id']}',
    ]..sort();
    final (bundle, leftOut) = await _bundle(ids, backup: true);
    final (bytes, portraitsLeftOut) = _encode(bundle);
    if (bytes.length > _maxBytes) {
      throw BundleException(
        'Everything on this device is too large to back '
        'up as one file that can be restored (${_size(bytes.length)}; the '
        'limit is ${_size(_maxBytes)}). With Advanced features on, export '
        'your campaigns one at a time from Resume campaign.',
      );
    }
    return CampaignExport(
      bytes,
      snapshotsLeftOut: leftOut,
      campaigns: bundle.campaigns.length,
      characters: bundle.characters.length,
      portraitsLeftOut: portraitsLeftOut,
    );
  }

  /// [bundle] as file bytes, and whether its portraits were left out because
  /// it was too large with them.
  (Uint8List, bool) _encode(CampaignBundle bundle) {
    final bytes = bundle.encode(databaseSchema: databaseSchema);
    if (bytes.length <= _maxBytes || bundle.portraits.isEmpty) {
      return (bytes, false);
    }
    return (
      bundle.withoutPortraits().encode(databaseSchema: databaseSchema),
      true,
    );
  }

  /// The bundle [export] writes, or with [backup] the one [backupFile]
  /// writes.
  Future<CampaignBundle> bundle(
    List<String> campaignIds, {
    bool backup = false,
  }) async => (await _bundle(campaignIds, backup: backup)).$1;

  /// [bytes] for a message: in MB, rounded up, or in KB below 1 MB.
  static String _size(int bytes) {
    const mb = 1024 * 1024;
    return bytes >= mb
        ? '${(bytes / mb).ceil()} MB'
        : '${(bytes / 1024).ceil()} KB';
  }

  /// The bundle of [campaignIds], and how many snapshots it left out. With
  /// [backup], the full backup of [backupFile]; with [allSnapshots], none
  /// is left out; with [compactSnapshots], they keep their changes
  /// ([exportFile]).
  Future<(CampaignBundle, int)> _bundle(
    List<String> campaignIds, {
    bool backup = false,
    bool allSnapshots = false,
    bool compactSnapshots = false,
    bool portraits = true,
  }) async {
    var leftOut = 0;
    final campaigns = _byId(await _database.list('campaigns'));
    final characters = _byId(await _database.list('characters'));
    final bundled = <BundledCampaign>[];
    for (final id in campaignIds) {
      final stored =
          campaigns[id] ??
          (throw BundleException('Campaign $id is not on this device.'));
      // An other NPC that is no longer a stored NPC is not exported, so
      // the import does not refuse the file for it.
      final others = [
        for (final characterId in additionalNpcIds(stored))
          if (isNpcOfCampaign(
                stored,
                characterId,
                characters[characterId]?['role'],
              ) &&
              characters.containsKey(characterId) &&
              characterId != stored['primary_npc_id'] &&
              characterId != stored['user_character_id'])
            characterId,
      ];
      final characterIds = {
        // A game master story has no player character (#779).
        ?stored['user_character_id'],
        // A simple-mode campaign may have no primary NPC (#432).
        ?stored['primary_npc_id'],
        ...others,
      };
      // The cards its characters were pulled out of (#785) travel with
      // them, so the link survives an import. They are not members; a card
      // no longer on this device is left out.
      final sourceCardIds = {
        for (final characterId in characterIds)
          if (characters[characterId] case final row?)
            if (SourceCardLink.of(row)?.id case final cardId?
                when characters.containsKey(cardId) &&
                    !characterIds.contains(cardId))
              cardId,
      };
      // Only the copies of the characters exported (#515): a removed other
      // NPC's copy stays on this device.
      final copies = {
        if (stored[characterCopiesKey] case final Map saved)
          for (final MapEntry(:key, :value) in saved.entries)
            if (characterIds.contains(key) && value is Map) key: value,
      };
      // The voices chosen for the characters exported (#772).
      final voices = CampaignVoices.ofRow(stored).only(
        (speaker) =>
            speaker == narratorVoiceKey || characterIds.contains(speaker),
      );
      final campaign =
          {
              ...stored,
              if (stored.containsKey(additionalNpcIdsKey))
                additionalNpcIdsKey: others,
              if (copies.isNotEmpty) characterCopiesKey: copies,
              if (!voices.isEmpty) readAloudVoicesKey: voices.toJson(),
            }
            ..removeWhere(
              (key, _) => key == characterCopiesKey && copies.isEmpty,
            )
            ..removeWhere(
              (key, _) => key == readAloudVoicesKey && voices.isEmpty,
            );
      final (whole, older) = await _latestSnapshots(id, all: allSnapshots);
      // The latest stays whole; each older one keeps its changes from the
      // one after it, where they give its state back exactly (#757).
      final snapshots = compactSnapshots ? compactedSnapshots(whole) : whole;
      leftOut += older;
      final recaps = await _database.listCampaignItems('recaps', id);
      bundled.add(
        BundledCampaign(
          campaign: campaign,
          characters: [
            // A file the import would refuse is not written.
            for (final characterId in characterIds)
              characters[characterId] ??
                  (throw BundleException(
                    '"${campaign['title']}" cannot be '
                    'exported: one of its characters is missing.',
                  )),
            for (final cardId in sourceCardIds) characters[cardId]!,
          ]..sort(_compareIds),
          turns: await _database.listCampaignItems('turns', id),
          snapshots: snapshots,
          recap: recaps.isEmpty
              ? null
              : {
                  'summary': recaps.first['summary'],
                  'through_sequence': recaps.first['through_sequence'],
                },
          engineState: await _engineState(id),
        ),
      );
    }
    // A backup's library characters: those no bundled campaign uses (#560).
    final used = {
      for (final campaign in bundled)
        for (final character in campaign.characters) character['id'],
    };
    final library = <Map<String, dynamic>>[
      if (backup)
        for (final character in await _database.list('characters'))
          if (!used.contains(character['id'])) character,
    ]..sort(_compareIds);
    final pictures = <String, Uint8List>{};
    final bundle = CampaignBundle(
      campaigns: bundled,
      settings: {
        // Without their model choices (#510): the default models are a
        // setting of this device. A campaign's own still travel with it. A
        // full backup keeps them (#560).
        if (await _defaultSettings() case final settings?)
          defaultCampaignPromptSettingsKey: backup
              ? settings
              : _withoutModels(settings),
        // The custom providers, as a backup and for campaigns that use
        // them (#447). Left out when there are none, so such an export is
        // what it was before.
        if (await _customProviders() case final providers
            when providers.isNotEmpty)
          CustomProviderStore.key: CustomProviderStore.encode(providers),
        if (backup) ...await _backupSettings(),
      },
      exportedAt: _clock(),
      backup: backup,
      characters: library,
      portraits: pictures,
    );
    // The bundle names the portraits; those on this device go in (#1365).
    if (_portraits case final store? when portraits) {
      for (final id in bundle.portraitIds.toList()..sort()) {
        if (await store.read(id) case final picture?) pictures[id] = picture;
      }
    }
    return (bundle, leftOut);
  }

  /// This device's [CampaignBundle.backupSettings] that hold a value the
  /// import accepts (#560). One that is unreadable, or never saved, is left
  /// out.
  Future<Map<String, Object>> _backupSettings() async {
    final settings = <String, Object>{};
    for (final key in CampaignBundle.backupSettings) {
      try {
        final value = await _database.getSetting<Object>(key);
        if (value != null && CampaignBundle.readsSetting(key, value)) {
          settings[key] = value;
        }
      } on TypeError {
        // Unreadable: the app shows its default, and so will the restore.
      } on FormatException {
        // As above.
      }
    }
    return settings;
  }

  /// Campaign [campaignId]'s latest [exportedSnapshots] snapshots in
  /// sequence order, and how many older ones it has (#552). Only the
  /// snapshots exported are read whole: the older ones' engine state stays
  /// in the database. With [all], every snapshot, and none older.
  ///
  /// Each is exported with its whole state, rebuilt from the later ones
  /// when it keeps only its changes (#564), so a file is read as before.
  Future<(List<Map<String, dynamic>>, int)> _latestSnapshots(
    String campaignId, {
    bool all = false,
  }) async {
    final entries =
        await _database.listCampaignFields('snapshots', campaignId, const [
            'id',
            'sequence',
          ])
          ..sort(compareSnapshots);
    final older = !all && entries.length > exportedSnapshots
        ? entries.length - exportedSnapshots
        : 0;
    final newestFirst = <Map<String, dynamic>>[];
    for (final entry in entries.skip(older).toList().reversed) {
      if (await _database.get('snapshots', entry['id'] as String)
          case final snapshot?) {
        newestFirst.add(snapshot);
      }
    }
    final states = snapshotStatesNewestFirst(newestFirst);
    final snapshots = [
      for (var i = newestFirst.length - 1; i >= 0; i--)
        wholeSnapshot(newestFirst[i], states[i]),
    ];
    return (snapshots, older);
  }

  /// A campaign's engine rows, each list in an order that does not depend
  /// on when the rows were saved.
  Future<BundledEngineState> _engineState(String campaignId) async {
    Future<List<Map<String, dynamic>>> rows(
      String table,
      int Function(Map<String, dynamic>, Map<String, dynamic>) order,
    ) async =>
        (await _database.listCampaignItems(table, campaignId))..sort(order);
    int byKey(String key, Map<String, dynamic> a, Map<String, dynamic> b) {
      final first = a[key], second = b[key];
      final order = first is int && second is int
          ? first.compareTo(second)
          : '$first'.compareTo('$second');
      return order != 0 ? order : _compareIds(a, b);
    }

    return BundledEngineState(
      outlines: await rows(
        EngineTables.outlines,
        (a, b) => byKey('version', a, b),
      ),
      npcStates: await rows(EngineTables.npcStates, _compareIds),
      mechanicalStates: await rows(EngineTables.mechanicalStates, _compareIds),
      journalEntries: await rows(
        EngineTables.journalEntries,
        (a, b) => byKey('created_at', a, b),
      ),
      campaignFacts: await rows(EngineTables.campaignFacts, _compareIds),
      locations: await rows(EngineTables.locations, _compareIds),
      // The summary only: failed attempts (#500) stay on this device.
      storySummaries: [
        for (final row in await rows(EngineTables.storySummaries, _compareIds))
          ?EngineStateStore.bundledStorySummary(row),
      ],
    );
  }

  /// Checks [bundle] against this device: which campaigns are already
  /// here, and whether each can be merged.
  Future<ImportPlan> plan(CampaignBundle bundle) async {
    final local = _byId(await _database.list('campaigns'));
    return ImportPlan(bundle, [
      for (final campaign in bundle.campaigns)
        if (local.containsKey(campaign.id))
          await _planConflict(campaign)
        else
          PlannedCampaign(campaign: campaign, onDevice: false),
    ]);
  }

  Future<PlannedCampaign> _planConflict(BundledCampaign campaign) async {
    final local = await _database.listCampaignItems('turns', campaign.id);
    var canMerge = local.length <= campaign.turns.length;
    for (var i = 0; canMerge && i < local.length; i++) {
      canMerge = local[i]['id'] == campaign.turns[i]['id'];
    }
    return PlannedCampaign(
      campaign: campaign,
      onDevice: true,
      localTurns: local.length,
      canMerge: canMerge,
    );
  }

  /// A copy of campaign [campaignId] on this device, as a new campaign
  /// titled [title] (#563); returns its ID. It has every turn, snapshot,
  /// the recap and engine state, under new IDs, as Keep both imports a
  /// file, but no file is written, so no size limit applies. Its
  /// characters are the original's: they are on this device already, and
  /// each campaign keeps its own copies of them (#515). Nothing of the
  /// original changes. One transaction: all of it is saved, or none.
  Future<String> duplicate(String campaignId, {required String title}) async {
    final (bundle, _) = await _bundle(
      [campaignId],
      allSnapshots: true,
      portraits: false,
    );
    final result = await _apply(
      await plan(bundle),
      choices: {campaignId: ImportChoice.newCopy},
      copyTitles: {campaignId: title},
      keepCharacters: true,
    );
    return result.campaignIds.single;
  }

  /// Imports [plan] in one transaction, using [choices] (by campaign ID) for
  /// campaigns already on this device, or their suggested choice. Nothing
  /// is saved if any write fails.
  ///
  /// Only the device's rows the bundle names are read (#557): its
  /// characters whole, since they are compared, whether each of a backup's
  /// library characters is here (#560), and of its turns, snapshots and
  /// journal entries only which campaign each ID is used by. No other row
  /// of this device is read, however many campaigns it has.
  Future<ImportResult> apply(
    ImportPlan plan, {
    Map<String, ImportChoice> choices = const {},
  }) => _apply(plan, choices: choices);

  /// [row] with its link to a source card (#785) naming the card's ID in
  /// [characterIds] (old ID to imported ID). A row without a link, or whose
  /// card keeps its ID, is returned as it is.
  static Map<String, dynamic> _withSourceCard(
    Map<String, dynamic> row,
    Map<String, String> characterIds,
  ) {
    final link = SourceCardLink.of(row);
    final cardId = link == null ? null : characterIds[link.id];
    if (link == null || cardId == null || cardId == link.id) return row;
    final extensions = Map<String, dynamic>.from(row['extensions'] as Map);
    return {
      ...row,
      'extensions': {
        ...extensions,
        sourceCardKey: {
          ...Map<String, dynamic>.from(extensions[sourceCardKey] as Map),
          'id': cardId,
        },
      },
    };
  }

  /// [apply], and for [duplicate]: a Keep both copy is titled by
  /// [copyTitles] (by campaign ID) instead of "(imported)", and with
  /// [keepCharacters] it keeps its characters' IDs and adds none.
  Future<ImportResult> _apply(
    ImportPlan plan, {
    Map<String, ImportChoice> choices = const {},
    Map<String, String> copyTitles = const {},
    bool keepCharacters = false,
  }) async {
    final bundled = plan.bundle.campaigns;
    Future<Map<String, String>> owners(
      String table,
      List<Map<String, dynamic>> Function(BundledCampaign) rows,
    ) => _database.campaignIdsOf(table, [
      for (final campaign in bundled)
        for (final row in rows(campaign)) row['id'] as String,
    ]);
    final turnOwners = await owners('turns', (c) => c.turns);
    final snapshotOwners = await owners('snapshots', (c) => c.snapshots);
    final journalOwners = await owners(
      EngineTables.journalEntries,
      (c) => c.engineState.journalEntries,
    );
    final localCharacters = <String, Map<String, dynamic>>{
      for (final id in {
        for (final campaign in bundled)
          for (final character in campaign.characters)
            character['id'] as String,
      })
        id: ?await _database.get('characters', id),
    };
    final cleared = <String>{};
    final rows = <LocalRow>[];
    final titles = <String>[];
    final campaignIds = <String>[];
    // An imported campaign keeps Explicit mode only on a device that has
    // had the 18+ confirmation (#676).
    final adult = await ExplicitModeStore.confirmedIn(_database);
    final explicitModeOff = <String>[];

    for (final planned in plan.campaigns) {
      final source = planned.campaign;
      final choice = choices[source.id] ?? planned.suggested;
      if (choice != null && !planned.choices.contains(choice)) {
        throw ArgumentError('$choice is not offered for ${source.title}');
      }
      final copy = choice == ImportChoice.newCopy;
      final campaignId = copy ? _newId() : source.id;
      final title = !copy
          ? source.title
          : copyTitles[source.id] ?? '${source.title} (imported)';

      // An ID already used by another campaign's row gets a new one, so an
      // import never moves or overwrites another campaign's data. [owners]
      // is the campaign of each such ID on the device.
      String rowId(Map<String, String> owners, Object? id) {
        final owner = owners[id];
        if (copy || (owner != null && owner != source.id)) {
          return _newId();
        }
        return id as String;
      }

      // Characters: a replace overwrites them; otherwise a character that
      // differs from the device's copy is imported under a new ID. The IDs
      // are decided first, then the rows are written with each link to a
      // source card (#785) under the card's imported ID.
      final characterIds = <String, String>{};
      final characterRows = <(String, Map<String, dynamic>)>[];
      for (final character in source.characters) {
        final id = character['id'] as String;
        final existing = localCharacters[id];
        final String newId;
        if (copy && keepCharacters) {
          // A copy on this device uses the characters already here (#563).
          characterIds[id] = id;
          continue;
        } else if (copy) {
          newId = _newId();
        } else if (existing == null || choice == ImportChoice.replace) {
          newId = id;
        } else if (canonicalJson(existing) == canonicalJson(character)) {
          characterIds[id] = id;
          continue;
        } else if (choice == ImportChoice.merge) {
          // A merge keeps the device's characters.
          characterIds[id] = id;
          continue;
        } else {
          newId = _newId();
        }
        characterIds[id] = newId;
        characterRows.add((newId, character));
      }
      for (final (newId, character) in characterRows) {
        rows.add((
          table: 'characters',
          id: newId,
          payload: _withSourceCard({...character, 'id': newId}, characterIds),
        ));
      }

      // The campaign's own copies of its characters (#515) in the file,
      // under the IDs its characters are imported with.
      String importedId(Object? id) => characterIds['$id'] ?? '$id';
      final importedCopies = <String, Map<String, dynamic>>{
        if (source.campaign[characterCopiesKey] case final Map copies)
          for (final MapEntry(:key, :value) in copies.entries)
            if (value is Map)
              importedId(key): {
                ...Map<String, dynamic>.from(value),
                'id': importedId(key),
              },
      };
      final merge = choice == ImportChoice.merge;
      final firstTurn = merge ? planned.localTurns : 0;
      if (merge) {
        // A merge that adds turns takes the file's cast and copies, the
        // later story's (#553); every other field stays the device's, such
        // as its title and model settings. One that adds none keeps the
        // device's row as it is.
        if (planned.newTurns > 0
                ? await _database.get('campaigns', campaignId)
                : null
            case final device?) {
          final merged = _mergedCampaign(
            device,
            [
              for (final id in additionalNpcIds(source.campaign))
                characterIds[id] ?? id,
            ],
            importedCopies,
            // A switch of the player's character (#1330) is part of the
            // later story's cast.
            switched:
                playerSwitches(source.campaign).isEmpty &&
                    playerSwitches(device).isEmpty
                ? null
                : _renamedCast(source.campaign, characterIds),
          );
          rows.add((table: 'campaigns', id: campaignId, payload: merged));
        }
      } else {
        final campaign = {
          ...source.campaign,
          'id': campaignId,
          // A game master story has none (#779).
          if (source.campaign['user_character_id'] case final String player)
            'user_character_id': characterIds[player],
          if (source.campaign['primary_npc_id'] case final String npcId)
            'primary_npc_id': characterIds[npcId],
          if (source.campaign[additionalNpcIdsKey] case final List others)
            additionalNpcIdsKey: [
              for (final id in others) characterIds[id] ?? id,
            ],
          if (source.campaign[followedNpcIdsKey] case final List followed)
            followedNpcIdsKey: [
              for (final id in followed) characterIds[id] ?? id,
            ],
          if (playerSwitches(source.campaign).isNotEmpty)
            playerSwitchesKey: _renamedSwitches(source.campaign, characterIds),
          if (copy) 'title': title,
          if (source.campaign[characterCopiesKey] is Map)
            characterCopiesKey: importedCopies,
          // The voices follow their characters to the IDs they import as
          // (#772).
          if (hasReadAloudVoices(source.campaign))
            readAloudVoicesKey: CampaignVoices.ofRow(source.campaign)
                .renamed(importedId)
                .toJson(),
        };
        final limits = campaignContentLimits(
          campaign,
          explicitModeAllowed: true,
        );
        if (!adult && limits != null && limits.explicitMode) {
          campaign[contentLimitsKey] = limits
              .copyWith(explicitMode: false)
              .toJson();
          explicitModeOff.add(title);
        }
        rows.add((table: 'campaigns', id: campaignId, payload: campaign));
        if (choice == ImportChoice.replace) cleared.add(campaignId);
      }
      // Every ID this import changes. Engine state names the campaign, its
      // characters and its turns, so it is rewritten with these.
      final ids = <String, String>{
        if (campaignId != source.id) source.id: campaignId,
        for (final MapEntry(:key, :value) in characterIds.entries)
          if (key != value) key: value,
      };
      for (final turn in source.turns.skip(firstTurn)) {
        final id = rowId(turnOwners, turn['id']);
        if (id != turn['id']) ids[turn['id'] as String] = id;
        rows.add((
          table: 'turns',
          id: id,
          payload: {...turn, 'id': id, 'campaign_id': campaignId},
        ));
      }
      // A merge that adds no turns keeps the device's engine state, as it
      // keeps its recap. Otherwise the imported state is the later one.
      final engineState = merge && planned.newTurns <= 0
          ? const BundledEngineState()
          : source.engineState;
      for (final entry in engineState.journalEntries) {
        final id = rowId(journalOwners, entry['id']);
        if (id != entry['id']) ids[entry['id'] as String] = id;
      }
      Map<String, dynamic> renamed(Map<String, dynamic> row) =>
          ids.isEmpty ? row : _withIds(row, ids) as Map<String, dynamic>;
      // A merge keeps the device's snapshots of the turns it has, and of
      // before its first turn (sequence 0, #556).
      final snapshots = <Map<String, dynamic>>[];
      for (final snapshot in source.snapshots) {
        if (merge && (snapshot['sequence'] as int) <= firstTurn) continue;
        final id = rowId(snapshotOwners, snapshot['id']);
        // The engine state a snapshot keeps is renamed with the rest.
        snapshots.add({
          ...renamed(snapshot),
          'id': id,
          'campaign_id': campaignId,
        });
      }
      // A file's snapshots are whole; all but the latest are kept as
      // changes, as the device keeps them (#564). After a merge, the
      // device's own latest snapshot stays whole below them.
      for (final snapshot in compactedSnapshots(snapshots)) {
        rows.add((
          table: 'snapshots',
          id: snapshot['id'] as String,
          payload: snapshot,
        ));
      }
      for (final (table, engineRows) in [
        (EngineTables.outlines, engineState.outlines),
        (EngineTables.npcStates, engineState.npcStates),
        (EngineTables.mechanicalStates, engineState.mechanicalStates),
        (EngineTables.journalEntries, engineState.journalEntries),
        (EngineTables.campaignFacts, engineState.campaignFacts),
        (EngineTables.locations, engineState.locations),
        // A merge whose file has no story summary keeps the device's, which
        // still covers turns both have.
        (EngineTables.storySummaries, engineState.storySummaries),
      ]) {
        for (final row in engineRows) {
          final payload = renamed(row);
          rows.add((
            table: table,
            id: payload['id'] as String,
            payload: payload,
          ));
        }
      }
      // A merge that adds no turns keeps the device's recap.
      if (source.recap case final recap? when !merge || planned.newTurns > 0) {
        rows.add((
          table: 'recaps',
          id: campaignId,
          payload: {
            'campaign_id': campaignId,
            'summary': recap['summary'],
            'through_sequence': recap['through_sequence'],
          },
        ));
      }
      titles.add(title);
      campaignIds.add(campaignId);
    }

    // A backup's library characters (#560): each is added unless its ID is
    // on this device, where the device's is kept as it is.
    // One the player deleted here while a campaign used it is offered again.
    final hidden = await HiddenCharacters(_database).ids();
    final shown = <String>{};
    var charactersAdded = 0;
    for (final character in plan.bundle.characters) {
      final id = character['id'] as String;
      if (await _database.get('characters', id) != null) {
        if (hidden.contains(id)) {
          shown.add(id);
          charactersAdded++;
        }
        continue;
      }
      rows.add((table: 'characters', id: id, payload: character));
      charactersAdded++;
    }

    final backup = plan.bundle.backup;
    final settings = <String, Object>{};
    if (await _defaultSettings() == null) {
      if (plan.bundle.settings[defaultCampaignPromptSettingsKey]
          case final Map<String, dynamic> defaults) {
        // An older bundle's model choices are not imported (#510): the
        // default models are a setting of this device. A full backup's are
        // the default models of the device it came from (#560).
        settings[defaultCampaignPromptSettingsKey] = backup
            ? defaults
            : _withoutModels(defaults);
      }
    }
    final settingsImported = settings.isNotEmpty;
    // A backup's theme and story text size (#560), like the defaults, only
    // where this device has none of its own.
    for (final key in CampaignBundle.backupSettings) {
      final value = backup ? plan.bundle.settings[key] : null;
      if (value != null && await _database.getSetting<Object>(key) == null) {
        settings[key] = value;
      }
    }
    // Custom providers are added, never replaced: one whose ID is on this
    // device already is kept as it is here (#447).
    final onDevice = await _customProviders();
    final added = [
      for (final provider in CustomProviderStore.parse(
        plan.bundle.settings[CustomProviderStore.key],
      ))
        if (onDevice.every((p) => p.id != provider.id)) provider,
    ];
    if (added.isNotEmpty) {
      settings[CustomProviderStore.key] = CustomProviderStore.encode([
        ...onDevice,
        ...added,
      ]);
    }
    // The portraits first (#1365): should the write below fail, they are
    // unused files, removed at the next start.
    var portraitsRefused = 0;
    if (_portraits case final store?) {
      final named = plan.bundle.portraitIds;
      portraitsRefused = await store.saveAll([
        for (final MapEntry(:key, :value) in plan.bundle.portraits.entries)
          if (named.contains(key)) value,
      ]);
    }
    await _database.applyChanges(
      LocalChanges(
        clearedCampaigns: cleared,
        rows: rows,
        // A replaced campaign's old history and pending turn go with its
        // turns; its preferences stay. A merge keeps them (#555).
        deletedSettings: {
          for (final campaignId in cleared)
            ...CampaignSettingKeys.clearedBy(
              CampaignKeyOperation.replace,
              campaignId,
            ),
        },
        settings: settings,
      ),
    );
    await HiddenCharacters(_database).show(shown);
    return ImportResult(
      titles: titles,
      settingsImported: settingsImported,
      customProvidersAdded: [for (final provider in added) provider.name],
      backup: backup,
      charactersAdded: charactersAdded,
      explicitModeOff: explicitModeOff,
      campaignIds: campaignIds,
      portraitsRefused: portraitsRefused,
    );
  }

  /// The device's campaign row [device] after a merge that adds turns
  /// (#553). Its other NPCs are the file's [fileNpcs], then any only the
  /// device lists, up to [maxCampaignNpcs]: over the limit, the file's come
  /// first. An NPC removed on the other device stays, since a removal
  /// cannot be told from one never added. Its copies are the file's
  /// [fileCopies], and the device's for the characters the file has none
  /// for. Every other field is the device's.
  static Map<String, dynamic> _mergedCampaign(
    Map<String, dynamic> device,
    List<String> fileNpcs,
    Map<String, Map<String, dynamic>> fileCopies, {
    Map<String, dynamic>? switched,
  }) {
    if (switched != null) {
      device = {...device}
        ..remove('primary_npc_id')
        ..remove(followedNpcIdsKey)
        ..remove(playerSwitchesKey)
        ..addAll(switched);
    }
    final main = {device['user_character_id'], device['primary_npc_id']};
    final npcs = <String>[];
    for (final id in [...fileNpcs, ...additionalNpcIds(device)]) {
      if (npcs.length >= maxCampaignNpcs) break;
      if (!main.contains(id) && !npcs.contains(id)) npcs.add(id);
    }
    final copies = {
      if (device[characterCopiesKey] case final Map saved)
        for (final MapEntry(:key, :value) in saved.entries)
          if (value is Map) '$key': value,
      ...fileCopies,
    };
    return {
      ...device,
      if (npcs.isNotEmpty || device.containsKey(additionalNpcIdsKey))
        additionalNpcIdsKey: npcs,
      if (copies.isNotEmpty) characterCopiesKey: copies,
    };
  }

  /// [campaign]'s switches of the player's character (#1330), with the IDs
  /// its characters import as.
  static List<Map<String, dynamic>> _renamedSwitches(
    Map<String, dynamic> campaign,
    Map<String, String> ids,
  ) => [
    for (final made in playerSwitches(campaign))
      {
        ...made.toJson(),
        'from': ids[made.from] ?? made.from,
        'to': ids[made.to] ?? made.to,
      },
  ];

  /// Who [campaign] plays and follows, with the IDs they import as.
  static Map<String, dynamic> _renamedCast(
    Map<String, dynamic> campaign,
    Map<String, String> ids,
  ) => {
    if (campaign['user_character_id'] case final String id)
      'user_character_id': ids[id] ?? id,
    if (campaign['primary_npc_id'] case final String id)
      'primary_npc_id': ids[id] ?? id,
    if (campaign[followedNpcIdsKey] case final List followed)
      followedNpcIdsKey: [for (final id in followed) ids[id] ?? id],
    if (playerSwitches(campaign).isNotEmpty)
      playerSwitchesKey: _renamedSwitches(campaign, ids),
  };

  /// The device's custom providers (#447).
  Future<List<CustomProvider>> _customProviders() async =>
      CustomProviderStore.parse(
        await _database.getSetting<Map<String, dynamic>>(
          CustomProviderStore.key,
        ),
      );

  /// The device's default campaign settings, read as campaign creation
  /// reads them.
  Future<Map<String, dynamic>?> _defaultSettings() async {
    final current = await _database.getSetting<Map<String, dynamic>>(
      defaultCampaignPromptSettingsKey,
    );
    if (current != null) return current;
    final legacy = await _database.getSetting<Map<String, dynamic>>(
      legacyCampaignPromptSettingsKey,
    );
    return legacy == null ? null : unsetLegacyModelDefaults(legacy);
  }

  /// The default campaign settings [settings] without their model
  /// settings, which stay on the device (#510).
  static Map<String, dynamic> _withoutModels(Map<String, dynamic> settings) =>
      {...settings}..remove('model_settings');

  /// [value] with the IDs in [ids] replaced wherever they stand: as a
  /// value, as a key, or as either half of a row ID such as
  /// `<campaign>:<character>`.
  static Object? _withIds(Object? value, Map<String, String> ids) =>
      switch (value) {
        String() => _withId(value, ids),
        Map() => <String, dynamic>{
          for (final MapEntry(:key, value: item) in value.entries)
            _withId('$key', ids): _withIds(item, ids),
        },
        List() => [for (final item in value) _withIds(item, ids)],
        _ => value,
      };

  static String _withId(String text, Map<String, String> ids) {
    final whole = ids[text];
    if (whole != null) return whole;
    final colon = text.indexOf(':');
    if (colon < 0) return text;
    final head = text.substring(0, colon);
    final tail = text.substring(colon + 1);
    return '${ids[head] ?? head}:${ids[tail] ?? tail}';
  }

  static Map<String, Map<String, dynamic>> _byId(
    List<Map<String, dynamic>> rows,
  ) => {for (final row in rows) '${row['id']}': row};

  static int _compareIds(Map<String, dynamic> a, Map<String, dynamic> b) =>
      '${a['id']}'.compareTo('${b['id']}');
}
