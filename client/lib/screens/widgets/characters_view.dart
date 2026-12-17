import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/campaigns/campaign_characters_service.dart';
import '../../services/campaigns/play_sheet.dart';
import '../../theme/storybook_theme.dart';

/// Loads and holds a campaign's characters for the Characters view (#514).
class CharactersController extends ChangeNotifier {
  CharactersController({required this.campaignId, required this.service});

  final String campaignId;
  final CampaignCharactersService service;

  CampaignCharacters? _characters;
  bool _loading = false;
  String? _error;
  bool _disposed = false;
  bool _started = false;

  /// The load running now, if any.
  Future<void>? _running;

  /// Whether a call came in during [_running]: one more load follows it.
  bool _again = false;

  /// The last good load, or null before the first.
  CampaignCharacters? get characters => _characters;

  /// Whether a load is running.
  bool get loading => _loading;

  /// Shown when nothing could ever be loaded; null otherwise.
  String? get error => _error;

  /// Whether a load has succeeded.
  bool get hasLoaded => _characters != null;

  /// Whether a load was ever asked for: it has loaded, is loading or has an
  /// error (#543). False for a view that was never opened.
  bool get started => _started;

  /// Loads, or reloads after a turn or an edit (#515). A reload keeps the
  /// last good list on screen while it runs, and keeps it on failure
  /// (error only when nothing was ever loaded). Concurrent calls coalesce
  /// (a call during a load schedules one more load after it).
  Future<void> refresh() {
    _started = true;
    if (_running case final running?) {
      _again = true;
      return running;
    }
    return _running = _run();
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        _loading = true;
        _notify();
        try {
          final loaded = await service.load(campaignId);
          if (_disposed) return;
          _characters = loaded;
          _error = null;
        } catch (_) {
          if (_disposed) return;
          if (_characters == null) {
            _error = 'The characters could not be read.';
          }
        }
      } while (_again);
    } finally {
      _loading = false;
      _running = null;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// One character's sheet in the Characters view (#514): a header with the
/// name, the role and identity, and [action] at the end, then the note and
/// each section. Read-only; the look comes from the theme.
class CharacterSheetCard extends StatelessWidget {
  const CharacterSheetCard({
    required this.character,
    required this.sheet,
    this.action,
    super.key,
  });

  final PlayCharacter character;
  final PlaySheet sheet;

  /// Shown at the end of the header, such as the Edit button (#515). Null
  /// for none.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final id = character.id;
    final name = character.name.isEmpty ? 'Unnamed' : character.name;
    final note = sheet.note;
    return Card(
      key: Key('character-sheet-$id'),
      child: Padding(
        padding: const EdgeInsets.all(StorybookSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              key: Key('character-header-$id'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(name, style: textTheme.titleMedium),
                      ),
                      Text(
                        [sheet.roleLabel, sheet.identity].nonNulls.join(' · '),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (action case final action?) action,
              ],
            ),
            if (note != null) ...[
              const SizedBox(height: StorybookSpacing.small),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: StorybookSpacing.small),
                  Expanded(child: Text(note, style: textTheme.bodySmall)),
                ],
              ),
            ],
            for (final section in sheet.sections) ...[
              const SizedBox(height: StorybookSpacing.medium),
              Column(
                key: Key('sheet-$id-${section.id}'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(section.heading, style: textTheme.titleSmall),
                  ),
                  for (final line in section.lines) Text(line),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The campaign's characters' sheets under a [title] heading with a close
/// button (#514), as a bottom sheet, a docked panel or a page. The sheets
/// are read-only; [actionFor] may add an Edit button to each (#515).
class CharactersView extends StatelessWidget {
  const CharactersView({
    required this.controller,
    required this.onClose,
    this.actionFor,
    this.title = 'Characters',
    super.key,
  });

  final CharactersController controller;
  final VoidCallback onClose;

  /// The heading, "Characters" by default.
  final String title;

  /// The action for a character's header, such as Edit (#515), or null for
  /// none.
  final Widget? Function(PlayCharacter character)? actionFor;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final textTheme = Theme.of(context).textTheme;
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              StorybookSpacing.page,
              StorybookSpacing.small,
              StorybookSpacing.small,
              StorybookSpacing.small,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title, style: textTheme.titleLarge),
                  ),
                ),
                IconButton(
                  key: const Key('close-characters'),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          Expanded(child: _body(context)),
        ],
      );
    },
  );

  Widget _body(BuildContext context) {
    final data = controller.characters;
    const padding = EdgeInsets.fromLTRB(
      StorybookSpacing.page,
      0,
      StorybookSpacing.page,
      StorybookSpacing.page,
    );
    if (data == null) {
      final error = controller.error;
      if (error == null || controller.loading) {
        return const Align(
          alignment: Alignment.topCenter,
          child: Padding(
            padding: padding,
            child: LinearProgressIndicator(
              key: Key('characters-loading'),
              semanticsLabel: 'Loading the characters',
            ),
          ),
        );
      }
      return SingleChildScrollView(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(error, key: const Key('characters-error')),
            const SizedBox(height: StorybookSpacing.small),
            TextButton(
              key: const Key('characters-retry'),
              onPressed: () => unawaited(controller.refresh()),
              child: const Text('Try again'),
            ),
          ],
        ),
      );
    }
    if (data.characters.isEmpty) {
      return const Padding(
        padding: padding,
        child: Text('This campaign has no characters on this device.'),
      );
    }
    return SingleChildScrollView(
      key: const Key('characters-scroll'),
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final character in data.characters)
            CharacterSheetCard(
              character: character,
              sheet: playSheetOf(
                character,
                rules: data.rules,
                narrative: data.narrative,
                experience: data.experience,
              ),
              action: actionFor?.call(character),
            ),
        ],
      ),
    );
  }
}

/// Shows the Characters view in a bottom sheet up to 90% of the height
/// (#514), loading it first when it has not loaded yet. [actionFor] gives
/// each character's header action, such as Edit (#515).
Future<void> showCharacters(
  BuildContext context,
  CharactersController controller, {
  Widget? Function(PlayCharacter character)? actionFor,
}) {
  if (!controller.hasLoaded) unawaited(controller.refresh());
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (context) => FractionallySizedBox(
      key: const Key('characters-view'),
      heightFactor: 0.9,
      child: CharactersView(
        controller: controller,
        onClose: () => Navigator.of(context).pop(),
        actionFor: actionFor,
      ),
    ),
  );
}

/// The Characters view docked beside the story on a wide window (#514).
class CharactersPanel extends StatelessWidget {
  const CharactersPanel({
    required this.controller,
    required this.onClose,
    this.actionFor,
    super.key,
  });

  /// The panel's width.
  static const double width = 360;

  final CharactersController controller;
  final VoidCallback onClose;

  /// Each character's header action, such as Edit (#515), or null for none.
  final Widget? Function(PlayCharacter character)? actionFor;

  @override
  Widget build(BuildContext context) => SizedBox(
    key: const Key('characters-view'),
    width: width,
    child: Row(
      children: [
        const VerticalDivider(width: 1),
        Expanded(
          child: CharactersView(
            controller: controller,
            onClose: onClose,
            actionFor: actionFor,
          ),
        ),
      ],
    ),
  );
}
