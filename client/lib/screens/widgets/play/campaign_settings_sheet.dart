// The play screen's one settings sheet (#953, merge 4 of 7 under #938): Play
// style, House rules, Content limits, Model, Narration variety and New places, in
// place of five toolbar dialogs and a setting on the Places page. Each
// section holds the editor the dialog held and saves through the same
// service, so nothing about how a setting is stored has changed.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../engine/engine.dart' show NewPlaces;
import '../../../services/campaigns/campaign_model_settings_service.dart';
import '../../../services/campaigns/content_limits_service.dart';
import '../../../services/campaigns/house_rules_service.dart';
import '../../../services/campaigns/play_style_service.dart';
import '../../../services/campaigns/relationship_kind_service.dart';
import '../../../services/campaigns/relationship_pace_service.dart';
import '../../../services/model_router.dart';
import '../../../services/openrouter_model_catalog.dart';
import '../../../services/places/place_editor.dart' show PlaceEditException;
import '../../../services/places/places_service.dart';
import '../../../services/settings/director_mode_store.dart';
import '../../../services/settings/encounters_store.dart';
import '../../../services/settings/narration_check_store.dart';
import '../../../services/settings/outline_judge_store.dart';
import '../../../services/settings/first_use_store.dart';
import '../../../services/settings/narration_variety_store.dart';
import '../../../services/user_messages.dart' show describeFailure;
import '../../../theme/storybook_theme.dart';
import '../campaign_model_panel.dart';
import '../director_mode.dart';
import '../encounters_panel.dart';
import '../narration_check_panel.dart';
import '../outline_judge_panel.dart';
import '../house_rules_field.dart';
import '../loader.dart';
import '../messages.dart';
import '../narration_variety_panel.dart';
import '../new_dot.dart';
import '../new_places_field.dart';
import '../relationship_kind_choice.dart';
import '../relationship_pace_choice.dart';
import 'play_panels.dart';

/// The settings a campaign has on the sheet, for opening it on one (#953).
enum CampaignSetting {
  playStyle,
  houseRules,
  contentLimits,
  model,
  narrationVariety,
  encounters,
  newPlaces,
  outlineJudge,
  narrationCheck,
}

/// What the play screen gives the sheet: the services behind each section,
/// and what to do after a section saves. A section whose service is null is
/// left out.
class CampaignSettingsServices {
  const CampaignSettingsServices({
    required this.campaignId,
    required this.advanced,
    this.playStyle,
    this.contentLimits,
    this.houseRules,
    this.modelSettings,
    this.narrationVariety,
    this.outlineJudge,
    this.narrationCheck,
    this.encounters,
    this.relationshipKind,
    this.relationshipPace,
    this.places,
    this.directorMode,
    this.models,
    this.providers,
    this.onMakeDefaults,
    this.firstUse,
    this.onPlayStyleSaved,
    this.onRelationshipKindSaved,
    this.onModelSaved,
    this.editCharacter,
  });

  final String campaignId;

  /// Whether the advanced features are on. Off, only the Model section is
  /// shown, with just the story turns' provider and model (#535).
  final bool advanced;
  final PlayStyleService? playStyle;
  final ContentLimitsService? contentLimits;
  final HouseRulesService? houseRules;
  final CampaignModelSettingsService? modelSettings;
  final NarrationVarietyStore? narrationVariety;
  final OutlineJudgeStore? outlineJudge;
  final NarrationCheckStore? narrationCheck;
  final EncountersStore? encounters;
  final RelationshipKindService? relationshipKind;
  final RelationshipPaceService? relationshipPace;
  final PlacesService? places;
  final DirectorModeStore? directorMode;
  final OpenRouterModelCatalog? models;
  final ModelRouter? providers;
  final Future<void> Function(CampaignModelSettings models)? onMakeDefaults;
  final FirstUseStore? firstUse;

  /// The play style changed: the status lines and checks depend on it.
  final Future<void> Function()? onPlayStyleSaved;

  /// Called once the kind of relationship is saved: the status line's words
  /// depend on it (#1147).
  final Future<void> Function()? onRelationshipKindSaved;

  /// The model was saved: the provider may have changed.
  final Future<void> Function()? onModelSaved;

  /// Opens a character's card in this campaign, to add an age (#1049).
  final Future<void> Function(SceneMember member)? editCharacter;
}

/// Opens the play settings sheet, on [open] when given (#953).
Future<void> showCampaignSettingsSheet(
  BuildContext context,
  CampaignSettingsServices services, {
  CampaignSetting? open,
}) {
  // A section that starts open counts as opened (#937).
  if (open != null) {
    unawaited(services.firstUse?.markOpened(_dotOf[open]!));
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => CampaignSettingsSheet(services: services, open: open),
  );
}

const _dotOf = {
  CampaignSetting.playStyle: NewDotIds.sheetPlayStyle,
  CampaignSetting.houseRules: NewDotIds.sheetHouseRules,
  CampaignSetting.contentLimits: NewDotIds.sheetContentLimits,
  CampaignSetting.model: NewDotIds.sheetModel,
  CampaignSetting.narrationVariety: NewDotIds.sheetNarrationVariety,
  CampaignSetting.outlineJudge: NewDotIds.sheetOutlineJudge,
  CampaignSetting.narrationCheck: NewDotIds.sheetNarrationCheck,
  CampaignSetting.encounters: NewDotIds.sheetEncounters,
  CampaignSetting.newPlaces: NewDotIds.sheetNewPlaces,
};

/// The sheet: a title, the Director mode explanation, and a section for each
/// setting. A section loads its setting when it is opened, and shows a New
/// dot until then (#937).
class CampaignSettingsSheet extends StatelessWidget {
  const CampaignSettingsSheet({required this.services, this.open, super.key});

  final CampaignSettingsServices services;

  /// The section that starts open.
  final CampaignSetting? open;

  @override
  Widget build(BuildContext context) {
    final s = services;
    final advanced = s.advanced;
    final sections = <Widget>[
      if (advanced && s.playStyle != null)
        _section(
          setting: CampaignSetting.playStyle,
          sectionKey: 'play-style',
          dotId: NewDotIds.sheetPlayStyle,
          title: 'Play style',
          body: _playStyle(s.playStyle!),
        ),
      if (advanced && s.houseRules != null)
        _section(
          setting: CampaignSetting.houseRules,
          sectionKey: 'open-house-rules',
          dotId: NewDotIds.sheetHouseRules,
          title: 'House rules',
          body: _houseRules(s.houseRules!),
        ),
      if (advanced && s.contentLimits != null)
        _section(
          setting: CampaignSetting.contentLimits,
          sectionKey: 'content-limits',
          dotId: NewDotIds.sheetContentLimits,
          title: 'Content limits',
          body: _contentLimits(s.contentLimits!),
        ),
      if (advanced && s.relationshipKind != null)
        // Only a relationship campaign has a kind.
        _Loaded<RelationshipKindView?>(
          load: () => s.relationshipKind!.load(s.campaignId),
          loading: const SizedBox.shrink(),
          builder: (context, current) => current == null
              ? const SizedBox.shrink()
              : _SettingSection(
                  key: const Key('open-relationship-kind'),
                  firstUse: null,
                  dotId: '',
                  initiallyExpanded: false,
                  title: 'Relationship kind and status',
                  body: _RelationshipKindPanel(
                    campaignId: s.campaignId,
                    service: s.relationshipKind!,
                    onKindSaved: s.onRelationshipKindSaved,
                    current: current,
                  ),
                ),
        ),
      if (advanced && s.relationshipPace != null)
        // Only a relationship campaign has a pace.
        _Loaded<String?>(
          load: () => s.relationshipPace!.load(s.campaignId),
          loading: const SizedBox.shrink(),
          builder: (context, current) => current == null
              ? const SizedBox.shrink()
              // No New dot: those are listed with a release (#937).
              : _SettingSection(
                  key: const Key('open-relationship-pace'),
                  firstUse: null,
                  dotId: '',
                  initiallyExpanded: false,
                  title: 'Relationship pace',
                  body: _RelationshipPacePanel(
                    campaignId: s.campaignId,
                    service: s.relationshipPace!,
                    current: current,
                  ),
                ),
        ),
      if (s.modelSettings != null)
        _section(
          setting: CampaignSetting.model,
          sectionKey: 'campaign-model',
          dotId: NewDotIds.sheetModel,
          title: 'Model',
          body: _model(s.modelSettings!),
        ),
      if (advanced && s.narrationVariety != null)
        _section(
          setting: CampaignSetting.narrationVariety,
          sectionKey: 'narration-variety',
          dotId: NewDotIds.sheetNarrationVariety,
          title: 'Narration variety',
          body: _narrationVariety(s.narrationVariety!),
        ),
      if (advanced && s.outlineJudge != null)
        _section(
          setting: CampaignSetting.outlineJudge,
          sectionKey: 'outline-judge',
          dotId: NewDotIds.sheetOutlineJudge,
          title: 'Follow the story',
          body: _outlineJudge(s.outlineJudge!),
        ),
      if (advanced && s.narrationCheck != null)
        _section(
          setting: CampaignSetting.narrationCheck,
          sectionKey: 'narration-check',
          dotId: NewDotIds.sheetNarrationCheck,
          title: 'Check the dice',
          body: _narrationCheck(s.narrationCheck!),
        ),
      if (advanced && s.encounters != null)
        _section(
          setting: CampaignSetting.encounters,
          sectionKey: 'encounters',
          dotId: NewDotIds.sheetEncounters,
          title: 'Encounters',
          body: _encounters(s.encounters!),
        ),
      if (advanced && s.places != null)
        _section(
          setting: CampaignSetting.newPlaces,
          sectionKey: 'campaign-new-places',
          dotId: NewDotIds.sheetNewPlaces,
          title: 'New places',
          body: _newPlaces(s.places!),
        ),
    ];
    return ScaffoldMessenger(
      // Messages show on the sheet, not behind it.
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          key: const Key('campaign-settings-sheet'),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 4, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Play settings',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              // A column, not a lazy list: a section is a few rows, and every
              // one is there to find.
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (advanced && s.directorMode != null)
                      _DirectorModeRow(
                        campaignId: s.campaignId,
                        store: s.directorMode!,
                      ),
                    ...sections,
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section({
    required CampaignSetting setting,
    required String sectionKey,
    required String dotId,
    required String title,
    required Widget body,
  }) => _SettingSection(
    key: Key(sectionKey),
    title: title,
    dotId: dotId,
    firstUse: services.firstUse,
    initiallyExpanded: open == setting,
    body: body,
  );

  Widget _playStyle(PlayStyleService service) {
    final id = services.campaignId;
    return _Loaded<String>(
      load: () => service.load(id),
      builder: (context, current) => PlayStylePanel(
        current: current,
        onSave: (chosen) async {
          if (chosen == current) return;
          try {
            await service.set(id, chosen);
          } on PlayStyleException catch (error) {
            if (context.mounted) context.showMessage(error.message);
            return;
          }
          if (context.mounted) context.showMessage('Play style saved.');
          await services.onPlayStyleSaved?.call();
        },
      ),
    );
  }

  Widget _contentLimits(ContentLimitsService service) {
    final id = services.campaignId;
    final router = services.providers;
    return _Loaded<(ContentLimits?, ModelChoice?, CampaignCastState)>(
      load: () async {
        final current = await service.load(id);
        // The story model, for the warning when it refused Explicit mode
        // before (#700). No warning when it cannot be read.
        return (
          current,
          await router?.storyModelOf(id),
          await service.castState(id),
        );
      },
      builder: (context, loaded) {
        final (current, storyModel, cast) = loaded;
        final edit = services.editCharacter;
        return ContentLimitsPanel(
          cast: cast,
          onAddAge: edit == null
              ? null
              : (member) async {
                  await edit(member);
                  return service.castState(id);
                },
          onScene: (childIds, otherChild) async {
            try {
              await service.setScene(
                id,
                childIds: childIds,
                otherChild: otherChild,
              );
            } on ContentLimitsException catch (error) {
              if (context.mounted) context.showMessage(error.message);
            }
          },
          current: current ?? const ContentLimits(),
          explicitMode: service.explicitMode,
          refusals: router?.refusalFlags,
          storyModel: storyModel,
          onSave: (chosen) async {
            if (chosen == current) return;
            try {
              await service.set(id, chosen);
              if (context.mounted) {
                context.showMessage('Content limits saved.');
              }
            } on ContentLimitsException catch (error) {
              if (context.mounted) context.showMessage(error.message);
            }
          },
        );
      },
    );
  }

  Widget _houseRules(HouseRulesService service) {
    final id = services.campaignId;
    return _Loaded<CampaignHouseRules>(
      load: () => service.loadAll(id),
      builder: (context, current) => HouseRulesPanel(
        current: current.text,
        engineRules: current.engineRules,
        onSave: (chosen) async {
          try {
            if (chosen.text != current.text) {
              await service.set(id, chosen.text);
            }
            if (chosen.engineRules case final rules?
                when rules != current.engineRules) {
              await service.setEngineRules(id, rules);
            }
            if (context.mounted) context.showMessage('House rules saved.');
          } on HouseRulesException catch (error) {
            if (context.mounted) context.showMessage(error.message);
          }
        },
      ),
    );
  }

  Widget _narrationVariety(NarrationVarietyStore store) {
    final id = services.campaignId;
    return _Loaded<bool>(
      load: () => store.isOn(id),
      builder: (context, current) => NarrationVarietyPanel(
        current: current,
        onSave: (chosen) async {
          if (chosen == current) return;
          try {
            await store.set(id, on: chosen);
            if (context.mounted) {
              context.showMessage('Narration variety saved.');
            }
          } catch (_) {
            if (context.mounted) {
              context.showMessage('The setting could not be saved.');
            }
          }
        },
      ),
    );
  }

  Widget _outlineJudge(OutlineJudgeStore store) {
    final id = services.campaignId;
    return _Loaded<bool>(
      load: () => store.isOn(id),
      builder: (context, current) => OutlineJudgePanel(
        current: current,
        onSave: (chosen) async {
          if (chosen == current) return;
          try {
            await store.set(id, on: chosen);
            if (context.mounted) context.showMessage('Setting saved.');
          } catch (_) {
            if (context.mounted) {
              context.showMessage('The setting could not be saved.');
            }
          }
        },
      ),
    );
  }

  Widget _narrationCheck(NarrationCheckStore store) {
    final id = services.campaignId;
    return _Loaded<bool>(
      load: () => store.isOn(id),
      builder: (context, current) => NarrationCheckPanel(
        current: current,
        onSave: (chosen) async {
          if (chosen == current) return;
          try {
            await store.set(id, on: chosen);
            if (context.mounted) context.showMessage('Setting saved.');
          } catch (_) {
            if (context.mounted) {
              context.showMessage('The setting could not be saved.');
            }
          }
        },
      ),
    );
  }

  Widget _encounters(EncountersStore store) {
    final id = services.campaignId;
    return _Loaded<bool>(
      load: () => store.isOn(id),
      builder: (context, current) => EncountersPanel(
        current: current,
        onSave: (chosen) async {
          if (chosen == current) return;
          try {
            await store.set(id, on: chosen);
            if (context.mounted) context.showMessage('Encounters saved.');
          } catch (_) {
            if (context.mounted) {
              context.showMessage('The setting could not be saved.');
            }
          }
        },
      ),
    );
  }

  Widget _model(CampaignModelSettingsService service) {
    final id = services.campaignId;
    return _Loaded<(CampaignModelSettings, int?)>(
      load: () async {
        final current = await service.load(id);
        int? cardTokens;
        try {
          // For the note when the cards are large for the model (#531).
          cardTokens = await service.cardTokens(id);
        } catch (_) {
          // No note.
        }
        return (current, cardTokens);
      },
      builder: (context, loaded) {
        final (current, cardTokens) = loaded;
        final makeDefaults = services.onMakeDefaults;
        return CampaignModelPanel(
          current: current,
          catalog: services.models,
          router: services.providers,
          advanced: services.advanced,
          cardTokens: cardTokens,
          onMakeDefaults: makeDefaults,
          onSave: (chosen) async {
            try {
              if (await service.set(id, chosen) && context.mounted) {
                context.showMessage('Model saved. Applies from the next turn.');
              }
            } on CampaignModelSettingsException catch (error) {
              if (context.mounted) context.showMessage(error.message);
              return;
            }
            // The provider may have changed, and may have a key where the
            // last had none (#446).
            await services.onModelSaved?.call();
          },
        );
      },
    );
  }

  Widget _newPlaces(PlacesService places) {
    final id = services.campaignId;
    return _Loaded<String>(
      load: () => places.suggestions.newPlaces(id),
      builder: (context, current) => _NewPlacesSection(
        initial: current,
        save: (value) => places.suggestions.setNewPlaces(id, value),
      ),
    );
  }
}

/// One setting: a tile with its title and New dot, and the editor below it
/// once opened. The editor is built only while open, so it loads the
/// setting afresh each time.
class _SettingSection extends StatelessWidget {
  const _SettingSection({
    required this.title,
    required this.dotId,
    required this.firstUse,
    required this.initiallyExpanded,
    required this.body,
    super.key,
  });

  final String title;
  final String dotId;
  final FirstUseStore? firstUse;
  final bool initiallyExpanded;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final store = firstUse;
    final label = Text(title);
    return ExpansionTile(
      initiallyExpanded: initiallyExpanded,
      tilePadding: EdgeInsets.zero,
      childrenPadding: const EdgeInsets.only(bottom: 12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      title: store == null
          ? label
          : NewDot(store: store, id: dotId, child: label),
      onExpansionChanged: (open) {
        if (open && store != null) unawaited(store.markOpened(dotId));
      },
      children: [body],
    );
  }
}

/// Loads a section's setting, then builds its editor from it.
class _Loaded<T> extends StatefulWidget {
  const _Loaded({required this.load, required this.builder, this.loading});

  /// Shown while loading; a spinner when null.
  final Widget? loading;

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T value) builder;

  @override
  State<_Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T> extends State<_Loaded<T>> {
  late final Future<T> _future = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
    future: _future,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text('This setting could not be loaded.');
      }
      // A loaded value may itself be null.
      if (snapshot.connectionState != ConnectionState.done) {
        if (widget.loading case final loading?) return loading;
        return const Padding(
          padding: EdgeInsets.all(StorybookSpacing.medium),
          child: LoadingSpinner(),
        );
      }
      return widget.builder(context, snapshot.data as T);
    },
  );
}

/// New places: saves as soon as the choice is made, as it did on the Places
/// page (#806).
class _NewPlacesSection extends StatefulWidget {
  const _NewPlacesSection({required this.initial, required this.save});

  final String initial;
  final Future<void> Function(String value) save;

  @override
  State<_NewPlacesSection> createState() => _NewPlacesSectionState();
}

class _NewPlacesSectionState extends State<_NewPlacesSection> {
  late String _value = widget.initial;

  Future<void> _choose(String value) async {
    final before = _value;
    setState(() => _value = value);
    try {
      await widget.save(value);
    } catch (error) {
      if (!mounted) return;
      setState(() => _value = before);
      context.showMessage(
        error is PlaceEditException
            ? error.message
            : describeFailure('That did not work', error),
      );
    }
  }

  @override
  Widget build(BuildContext context) => NewPlacesField(
    key: const Key('places-new-places'),
    value: NewPlaces.values.contains(_value) ? _value : NewPlaces.auto,
    onChanged: _choose,
  );
}

/// The Director mode switch, with what it does (#953): said once here
/// rather than on each page that has a switch.
class _DirectorModeRow extends StatefulWidget {
  const _DirectorModeRow({required this.campaignId, required this.store});

  final String campaignId;
  final DirectorModeStore store;

  @override
  State<_DirectorModeRow> createState() => _DirectorModeRowState();
}

class _DirectorModeRowState extends State<_DirectorModeRow> {
  bool? _on;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final on = await widget.store.isOn(widget.campaignId);
      if (mounted) setState(() => _on = on);
    } catch (_) {
      if (mounted) setState(() => _on = false);
    }
  }

  Future<void> _set(bool on) async {
    setState(() => _on = on);
    try {
      await widget.store.set(widget.campaignId, on: on);
    } catch (error) {
      if (!mounted) return;
      setState(() => _on = !on);
      context.showMessage(describeFailure('That did not work', error));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: DirectorModeSwitch(
      value: _on ?? false,
      onChanged: _on == null ? null : _set,
      reveals:
          'the last prompt, places hidden from the player, and the '
          "outline's director notes",
    ),
  );
}

/// What a relationship campaign's two characters are to each other (#1146),
/// saved as soon as it is chosen.
class _RelationshipKindPanel extends StatefulWidget {
  const _RelationshipKindPanel({
    required this.campaignId,
    required this.service,
    required this.current,
    this.onKindSaved,
  });

  final String campaignId;
  final RelationshipKindService service;
  final Future<void> Function()? onKindSaved;
  final RelationshipKindView current;

  @override
  State<_RelationshipKindPanel> createState() => _RelationshipKindPanelState();
}

class _RelationshipKindPanelState extends State<_RelationshipKindPanel> {
  late RelationshipKindView _view = widget.current;
  bool _saving = false;

  // The section is built anew each time it is opened, and what it shows may
  // have changed since the sheet was, here or in the content limits.
  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  Future<void> _reload() async {
    try {
      final view = await widget.service.load(widget.campaignId);
      if (mounted && view != null) setState(() => _view = view);
    } catch (_) {
      // What is shown stays; a change says what is wrong.
    }
  }

  Future<void> _save(Future<void> Function() change, String message) async {
    if (_saving) return;
    _saving = true;
    try {
      await change();
      if (mounted) context.showMessage(message);
    } catch (error) {
      if (mounted) {
        context.showMessage(
          error is RelationshipKindException
              ? error.message
              : describeFailure('That did not work', error),
        );
      }
    } finally {
      await _reload();
      _saving = false;
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      RelationshipKindChoice(
        value: _view.kind,
        romanceProblem: _view.romanceProblem,
        onChanged: (kind) => _save(() async {
          await widget.service.setKind(widget.campaignId, kind);
          await widget.onKindSaved?.call();
        }, 'Kind of relationship saved.'),
      ),
      RelationshipStatusChoice(
        kind: _view.kind,
        value: _view.status,
        onChanged: (status) => _save(
          () => widget.service.setStatus(widget.campaignId, status),
          'Relationship status saved.',
        ),
      ),
    ],
  );
}

/// The pace of a relationship campaign, saved as soon as it is chosen.
class _RelationshipPacePanel extends StatefulWidget {
  const _RelationshipPacePanel({
    required this.campaignId,
    required this.service,
    required this.current,
  });

  final String campaignId;
  final RelationshipPaceService service;
  final String current;

  @override
  State<_RelationshipPacePanel> createState() => _RelationshipPacePanelState();
}

class _RelationshipPacePanelState extends State<_RelationshipPacePanel> {
  late String _pace = widget.current;

  // As for the kind: the section may be opened again after a change.
  @override
  void initState() {
    super.initState();
    unawaited(_reload());
  }

  Future<void> _reload() async {
    try {
      final pace = await widget.service.load(widget.campaignId);
      if (mounted && pace != null) setState(() => _pace = pace);
    } catch (_) {
      // What is shown stays.
    }
  }

  Future<void> _choose(String pace) async {
    try {
      await widget.service.set(widget.campaignId, pace);
    } on RelationshipPaceException catch (error) {
      if (mounted) context.showMessage(error.message);
      return;
    }
    if (!mounted) return;
    setState(() => _pace = pace);
    context.showMessage('Relationship pace saved.');
  }

  @override
  Widget build(BuildContext context) =>
      RelationshipPaceChoice(value: _pace, onChanged: _choose);
}
