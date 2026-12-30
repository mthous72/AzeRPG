import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../engine/engine.dart' show CampaignType;

import '../explicit_feature.dart';
import '../engine/engine.dart'
    show
        characterSheetKey,
        characterSheetOf,
        coreTraitsKey,
        coreTraitsOf,
        cutText,
        guardedTopicsKey,
        guardedTopicsOf;
import '../services/characters/card_repair.dart';
import '../services/characters/card_text.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_card_editor.dart';
import '../services/characters/lorebook_review.dart';
import '../theme/storybook_theme.dart';
import 'widgets/card_text_sections.dart';
import 'widgets/confirm_dialog.dart';
import 'widgets/core_traits_section.dart';
import 'widgets/guarded_topics_section.dart';

/// One part of the form for a [CharacterCardEditor]: the form itself, or
/// the card's diagnostics, source and preserved data. Character setup puts
/// them on facing pages of the book; on one page the details follow the
/// form. A narrative editor shows no game statistics: its form has more
/// room for the story fields instead.
class CharacterCardEditorView extends StatelessWidget {
  /// The form: the fields, suggested fixes, and Save, Undo and Restore.
  const CharacterCardEditorView.form({
    required this.editor,
    this.enabled = true,
    this.roleLabel,
    this.onBuildSheet,
    this.onSheetFromCard,
    super.key,
  }) : onReviewLorebook = null,
       _details = false;

  /// The card's diagnostics, its lorebook, source and preserved data.
  const CharacterCardEditorView.details({
    required this.editor,
    this.onReviewLorebook,
    super.key,
  }) : enabled = true,
       roleLabel = null,
       onBuildSheet = null,
       onSheetFromCard = null,
       _details = true;

  final CharacterCardEditor editor;

  /// What the character is, as shown: the slot's label by default, such as
  /// "Player character"; the cast page's other NPCs pass "NPC".
  final String? roleLabel;

  /// False while the page is busy; the fields and buttons are disabled.
  final bool enabled;

  /// Opens the fifth edition sheet builder (#406). Null hides the Character
  /// sheet section: no SRD rules, or a narrative editor.
  final VoidCallback? onBuildSheet;
  final VoidCallback? onSheetFromCard;

  /// Opens the review of the card's lorebook (#356, #474). Null hides the
  /// Lorebook section: the card has no lorebook entries to review.
  final VoidCallback? onReviewLorebook;

  final bool _details;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: editor,
    builder: (context, _) => _details
        ? _CardDetails(
            card: editor.card,
            diagnostics: editor.diagnostics,
            narrative: editor.narrative,
            review: editor.lorebookReview,
            onReviewLorebook: onReviewLorebook,
          )
        : _EditorForm(
            editor: editor,
            enabled: enabled,
            roleLabel: roleLabel ?? editor.slot.label,
            onBuildSheet: onBuildSheet,
            onSheetFromCard: onSheetFromCard,
          ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: StorybookSpacing.page,
      bottom: StorybookSpacing.small,
    ),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleMedium),
    ),
  );
}

class _EditorForm extends StatelessWidget {
  const _EditorForm({
    required this.editor,
    required this.enabled,
    required this.roleLabel,
    this.onBuildSheet,
    this.onSheetFromCard,
  });
  final CharacterCardEditor editor;
  final bool enabled;
  final String roleLabel;
  final VoidCallback? onBuildSheet;
  final VoidCallback? onSheetFromCard;

  /// The stat a sheet derives for [field], for the fields a player may
  /// override in the form.
  static const _overridable = {
    CardField.armorClass: 'armor_class',
    CardField.hitPointsMaximum: 'hit_points_maximum',
    CardField.speed: 'speed',
  };

  /// The helper under a number field while the draft has a sheet.
  String? _sheetHelper(CardField field) {
    if (editor.isSheetDriven(field)) return 'Set by the character sheet';
    final stat = _overridable[field];
    final derived = stat == null ? null : editor.sheetStats?.derived[stat];
    if (derived == null) return null;
    return 'Change to override the sheet (derived $derived)';
  }

  /// "Level 3 Elf Wizard (Evoker), Sage", with the SRD names when the rules
  /// are loaded.
  String _sheetSummary() {
    final sheet = editor.sheet!;
    final rules = editor.rules;
    String words(String key) => key
        .split('-')
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
    final cls = rules?.classNamed(sheet.classKey);
    final species =
        rules?.speciesNamed(sheet.species)?.name ?? words(sheet.species);
    final background =
        rules?.backgroundNamed(sheet.background)?.name ??
        words(sheet.background);
    final subclass = sheet.subclass == null
        ? ''
        : ' (${cls?.subclass.key == sheet.subclass ? cls!.subclass.name : words(sheet.subclass!)})';
    return 'Level ${sheet.level} $species ${cls?.name ?? words(sheet.classKey)}'
        '$subclass, $background';
  }

  Future<void> _confirmRemoveSheet(BuildContext context) async {
    final remove = await confirm(
      context,
      dialogKey: const ValueKey('remove-character-sheet'),
      title: 'Remove the character sheet?',
      message: "The numbers stay; the sheet's choices are removed.",
      confirmLabel: 'Remove',
      cancelLabel: 'Keep the sheet',
      confirmKey: const Key('confirm-remove-sheet'),
    );
    if (remove) editor.removeSheet();
  }

  /// What kind of story the character is for (#1367). Automatic goes by the
  /// campaigns that use it, else by the card.
  List<Widget> _kindSection(BuildContext context) => [
    const _Heading('Story type'),
    Wrap(
      spacing: StorybookSpacing.small,
      children: [
        for (final (value, label) in const [
          (null, 'Automatic'),
          (CampaignType.adventure, 'Adventure'),
          (CampaignType.relationship, 'Relationship'),
        ])
          ChoiceChip(
            key: Key('kind-${value ?? 'automatic'}'),
            label: Text(label),
            selected: editor.kind == value,
            onSelected: enabled ? (_) => editor.kind = value : null,
          ),
      ],
    ),
  ];

  List<Widget> _sheetSection(BuildContext context) {
    final build = onBuildSheet;
    if (build == null || editor.narrative) return const [];
    final hasSheet = editor.sheet != null;
    return [
      const _Heading('Character sheet'),
      if (!hasSheet) ...[
        const Text(
          'Build a fifth edition character sheet from the SRD 5.2.1 '
          'rules, or fill in the numbers below by hand.',
        ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          runSpacing: StorybookSpacing.small,
          children: [
            if (onSheetFromCard case final fromCard?)
              OutlinedButton(
                key: const Key('sheet-from-card'),
                onPressed: enabled ? fromCard : null,
                child: const Text('Build sheet from card'),
              ),
            OutlinedButton(
              key: const Key('build-sheet'),
              onPressed: enabled ? build : null,
              child: const Text('Choose it myself'),
            ),
          ],
        ),
      ] else ...[
        Text(_sheetSummary(), key: const Key('sheet-summary')),
        for (final problem in editor.sheetErrors.values)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              problem,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: StorybookSpacing.small),
        Wrap(
          spacing: StorybookSpacing.small,
          runSpacing: StorybookSpacing.small,
          children: [
            OutlinedButton(
              key: const Key('edit-sheet'),
              onPressed: enabled ? build : null,
              child: const Text('Edit character sheet'),
            ),
            TextButton(
              key: const Key('remove-sheet'),
              onPressed: enabled ? () => _confirmRemoveSheet(context) : null,
              child: const Text('Remove sheet'),
            ),
          ],
        ),
      ],
    ];
  }

  /// [label] after "a" or "an", as in "an NPC" or "a player character".
  static String _article(String label) {
    final text = label.startsWith('NPC')
        ? label
        : label[0].toLowerCase() + label.substring(1);
    final vowel = text.startsWith('NPC') || 'aeiou'.contains(text[0]);
    return '${vowel ? 'an' : 'a'} $text';
  }

  Widget _field(CardField field, {String? helper, int? maxLines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
        child: TextFormField(
          // A new revision (undo, restore, import) resets the field.
          key: ValueKey('${field.name}-${editor.revision}'),
          initialValue: editor.text(field),
          enabled: enabled && !editor.isSheetDriven(field),
          maxLines: maxLines,
          minLines: 1,
          keyboardType: field.kind == CardFieldKind.number
              ? TextInputType.number
              : maxLines == 1
              ? TextInputType.text
              : TextInputType.multiline,
          decoration: InputDecoration(
            labelText: field.label,
            errorText: editor.visibleError(field),
            helperText: editor.warnings[field] ?? helper ?? _sheetHelper(field),
            helperMaxLines: 2,
            errorMaxLines: 2,
          ),
          onChanged: (value) => editor.setText(field, value),
        ),
      );

  Widget _numbers(List<CardField> fields) => Wrap(
    spacing: StorybookSpacing.medium,
    children: [
      for (final field in fields) SizedBox(width: 180, child: _field(field)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // Story play has more room for the story fields.
    final long = editor.narrative ? 8 : 4;
    final status = editor.isDirty
        ? 'Unsaved changes'
        : editor.hasSavedEdits
        ? 'Changes saved'
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            const Expanded(child: _Heading('Character')),
            if (status != null)
              Semantics(
                liveRegion: true,
                child: Chip(
                  avatar: Icon(
                    editor.isDirty ? Icons.edit : Icons.check,
                    size: 18,
                  ),
                  label: Text(status),
                ),
              ),
          ],
        ),
        if (editor.suggestions.isNotEmpty)
          _Suggestions(editor: editor, enabled: enabled),
        _field(CardField.name),
        // The slot sets the role (#326); a card made for another says so.
        Padding(
          padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Role: $roleLabel', key: const Key('character-role')),
              if (editor.roleChanged)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    switch (editor.cardRole) {
                      final made? =>
                        'This card was made as '
                            '${_article(made.label)}; it will be used as '
                            '${_article(roleLabel)}.',
                      null =>
                        'This card did not say who it is for; it will '
                            'be used as ${_article(roleLabel)}.',
                    },
                    key: const Key('character-role-note'),
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ),
            ],
          ),
        ),
        _field(CardField.description, maxLines: long),
        _field(
          CardField.age,
          helper: explicitFeature?.ageHelper ?? 'Under 18 turns romance off.',
        ),
        _field(
          CardField.pronouns,
          helper: 'Such as she/her, he/him or they/them. Blank: the story is told not to guess.',
        ),
        _field(CardField.aliases, helper: 'Separate with commas.'),
        _field(CardField.goals, helper: 'One per line.', maxLines: long),
        _field(CardField.personality, helper: 'One per line.', maxLines: long),
        _field(
          CardField.background,
          helper: 'Where they come from and what shaped them.',
          maxLines: long,
        ),
        _field(
          CardField.speechStyle,
          helper: 'How they talk: tone, habits, favourite words.',
          maxLines: 3,
        ),
        // The player character's are never sent, so their form has none.
        if (editor.slot == CharacterRole.npc) ...[
          CoreTraitsSection(editor: editor, enabled: enabled),
          GuardedTopicsSection(editor: editor, enabled: enabled),
        ],
        if (!editor.narrative) ...[
          ..._kindSection(context),
          ..._sheetSection(context),
          const _Heading('Mechanics'),
          const Text('Leave a field blank if the card does not use it.'),
          const SizedBox(height: StorybookSpacing.small),
          _numbers(CardField.mechanics),
          const _Heading('Ability scores'),
          const Text('Enter all six scores, or none.'),
          const SizedBox(height: StorybookSpacing.small),
          _numbers(CardField.abilities),
        ],
        CardTextSections(editor: editor, enabled: enabled),
        const SizedBox(height: StorybookSpacing.medium),
        Wrap(
          spacing: StorybookSpacing.small,
          runSpacing: StorybookSpacing.small,
          children: [
            FilledButton.tonal(
              onPressed: enabled && editor.isDirty ? editor.save : null,
              child: const Text('Save changes'),
            ),
            OutlinedButton(
              onPressed: enabled && editor.isDirty ? editor.undo : null,
              child: const Text('Undo changes'),
            ),
            TextButton(
              onPressed: enabled && (editor.isDirty || editor.hasSavedEdits)
                  ? editor.reload
                  : null,
              child: const Text('Restore original'),
            ),
          ],
        ),
      ],
    );
  }
}

/// The fixes a language model proposed, each with Use and Dismiss. Using
/// one puts its value in the form, where the player can still edit it.
class _Suggestions extends StatelessWidget {
  const _Suggestions({required this.editor, required this.enabled});
  final CharacterCardEditor editor;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: StorybookSpacing.medium),
    child: Padding(
      padding: const EdgeInsets.all(StorybookSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(child: _Heading('Suggested fixes')),
              TextButton(
                key: const Key('repair-use-all'),
                onPressed: enabled ? editor.useAllSuggestions : null,
                child: const Text('Use all'),
              ),
            ],
          ),
          const Text(
            'Review each fix. A fix you use fills its field; save to keep it.',
          ),
          for (final suggestion in editor.suggestions)
            _SuggestionTile(
              suggestion: suggestion,
              editor: editor,
              enabled: enabled,
            ),
        ],
      ),
    ),
  );
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({
    required this.suggestion,
    required this.editor,
    required this.enabled,
  });
  final CardRepairSuggestion suggestion;
  final CharacterCardEditor editor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final current = editor.text(suggestion.field).trim();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(
        '${suggestion.field.label}: ${suggestion.value}',
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        current.isEmpty
            ? '${suggestion.reason} (Now empty.)'
            : '${suggestion.reason} (Now: $current)',
      ),
      trailing: Wrap(
        spacing: 4,
        children: [
          TextButton(
            key: Key('repair-use-${suggestion.field.name}'),
            onPressed: enabled ? () => editor.useSuggestion(suggestion) : null,
            child: const Text('Use'),
          ),
          IconButton(
            key: Key('repair-dismiss-${suggestion.field.name}'),
            tooltip: 'Dismiss',
            onPressed: enabled
                ? () => editor.dismissSuggestion(suggestion)
                : null,
            icon: const Icon(Icons.close),
          ),
        ],
      ),
    );
  }
}

/// What the card says about itself: problems found, where it came from,
/// and data kept that the form does not edit.
class _CardDetails extends StatelessWidget {
  const _CardDetails({
    required this.card,
    required this.diagnostics,
    required this.narrative,
    this.review,
    this.onReviewLorebook,
  });
  final CharacterCard card;

  /// The places and lore chosen from the card's lorebook, as the draft
  /// holds them.
  final StoredLorebookReview? review;

  /// Opens the lorebook review; null hides the Lorebook section.
  final VoidCallback? onReviewLorebook;

  /// Shown under Lorebook, not as preserved data.
  static const _placeKeys = {lorebookReviewKey, 'markdown_locations'};

  /// The diagnostics the player is shown (see
  /// [CharacterCardEditor.diagnostics]).
  final List<CardDiagnostic> diagnostics;

  /// Hides the mechanics, and all of `extensions.story`.
  final bool narrative;

  static const _editedMechanics = {
    'ability_scores',
    'level',
    'armor_class',
    'hit_points_current',
    'hit_points_maximum',
    'proficiency_bonus',
    'speed',
    'hit_dice',
  };

  static final _editedStory = {
    for (final field in [...CardField.storyExtras, ...CardField.personal])
      field.key,
  };

  /// Whether the form shows the card's core traits. An unreadable value is
  /// listed as preserved data.
  bool get _showsTraits =>
      card.role == CharacterRole.npc.wire &&
      coreTraitsOf(card.character).isNotEmpty;

  /// The same for the guarded topics.
  bool get _showsTopics =>
      card.role == CharacterRole.npc.wire &&
      guardedTopicsOf(card.character).isNotEmpty;

  static String _preview(Object? value) {
    final text = value is String ? value : jsonEncode(value);
    return text.length > 200 ? '${cutText(text, 200)}…' : text;
  }

  static bool _isEmpty(Object? value) =>
      value == null ||
      (value is Map && value.isEmpty) ||
      (value is List && value.isEmpty) ||
      (value is String && value.isEmpty);

  /// Whether the saved card has a character sheet the form shows. Never in
  /// a narrative editor; an invalid sheet is listed as preserved data.
  bool get _hasSheet => !narrative && characterSheetOf(card.character) != null;

  /// The mechanics a sheet writes, listed apart from the preserved data.
  static const _sheetMechanics = [
    'saving_throws',
    'skills',
    'proficiencies',
    'inventory',
    'resources',
  ];

  /// What the card's sheet wrote, and its overrides, as (name, value) pairs.
  List<(String, Object?)> get _fromSheet {
    if (!_hasSheet) return const [];
    final mechanical = card.mechanical;
    final sheet = characterSheetOf(card.character)!;
    return [
      if (mechanical is Map)
        for (final key in _sheetMechanics)
          if (!_isEmpty(mechanical[key])) ('mechanical.$key', mechanical[key]),
      if (sheet.overrides.isNotEmpty) ('overrides', sheet.overrides),
      if (sheet.overrideHistory.isNotEmpty)
        (
          'override history',
          [
            for (final record in sheet.overrideHistory)
              '${record.stat}: ${record.value ?? 'removed'} '
                  '(derived ${record.derived}) at ${record.createdAt}'
                  '${record.reason.isEmpty ? '' : ': ${record.reason}'}',
          ].join('\n'),
        ),
    ];
  }

  /// Extension data and the mechanics the form does not edit, one level
  /// deep, as (name, value) pairs.
  List<(String, Object?)> get _preserved {
    final extensions = card.character['extensions'];
    final mechanical = card.mechanical;
    final hasSheet = _hasSheet;
    return [
      if (extensions is Map)
        for (final entry in extensions.entries)
          if ((narrative && entry.key == 'story') ||
              (entry.key == characterSheetKey && (narrative || hasSheet)) ||
              _placeKeys.contains(entry.key) ||
              cardTextKeys.contains(entry.key))
            ...const <(String, Object?)>[]
          else if (entry.value is Map && (entry.value as Map).isNotEmpty)
            for (final inner in (entry.value as Map).entries)
              // The form edits these.
              if (!(entry.key == 'story' &&
                      (_editedStory.contains(inner.key) ||
                          (inner.key == coreTraitsKey && _showsTraits) ||
                          (inner.key == guardedTopicsKey && _showsTopics))) &&
                  !(entry.key == 'unmapped_fields' &&
                      cardTextKeys.contains(inner.key)))
                ('${entry.key}.${inner.key}', inner.value)
              else
                ...const <(String, Object?)>[]
          else if (!_isEmpty(entry.value))
            (entry.key.toString(), entry.value),
      if (mechanical is Map && !narrative)
        for (final entry in mechanical.entries)
          if (!_editedMechanics.contains(entry.key) &&
              !(hasSheet && _sheetMechanics.contains(entry.key)) &&
              !_isEmpty(entry.value))
            ('mechanical.${entry.key}', entry.value),
    ];
  }

  /// The places chosen, such as "2 places: Ashford Market, The Drowned
  /// Chapel (hidden until found)".
  String get _placesText {
    final places = review?.places ?? const <CardPlace>[];
    if (places.isEmpty) return 'No places chosen yet.';
    const shownNames = 3;
    final names = [
      for (final place in places.take(shownNames)) place.name,
      if (places.length > shownNames) '…',
    ].join(', ');
    final count = places.length == 1 ? '1 place' : '${places.length} places';
    final when = review!.showAll
        ? 'shown from the start'
        : 'hidden until found';
    return '$count: $names ($when)';
  }

  /// The lore chosen, such as "4 lore entries: Captain Ilsa Brand, The
  /// Tidewardens, Saltgate Road, …" (#474).
  String get _loreText {
    final lore = review?.lore ?? const <CardLore>[];
    if (lore.isEmpty) return 'No lore chosen yet.';
    const shownNames = 3;
    final names = [
      for (final entry in lore.take(shownNames)) entry.name,
      if (lore.length > shownNames) '…',
    ].join(', ');
    final count = lore.length == 1
        ? '1 lore entry'
        : '${lore.length} lore entries';
    return '$count: $names';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final provenance = card.provenance;
    final preserved = _preserved;
    final fromSheet = _fromSheet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const _Heading('Diagnostics'),
        if (diagnostics.isEmpty) const Text('No problems found.'),
        for (final diagnostic in diagnostics)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              switch (diagnostic.severity) {
                'error' => Icons.error,
                'warning' => Icons.warning_amber,
                _ => Icons.info_outline,
              },
              color: diagnostic.isError ? colors.error : null,
              semanticLabel: diagnostic.severity ?? 'info',
            ),
            title: Text(diagnostic.message ?? diagnostic.code ?? 'Problem'),
            subtitle: diagnostic.fieldPath == null
                ? null
                : Text(diagnostic.fieldPath!),
          ),
        if (onReviewLorebook case final reviewLorebook?) ...[
          const _Heading('Lorebook'),
          Text(_placesText, key: const Key('card-places')),
          Text(_loreText, key: const Key('card-lore')),
          const SizedBox(height: StorybookSpacing.small),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton(
              key: const Key('review-places'),
              onPressed: reviewLorebook,
              child: const Text('Review lorebook'),
            ),
          ),
        ],
        const _Heading('Source'),
        if (provenance == null)
          const Text('Created in AzeRPG.')
        else
          for (final (label, key) in [
            ('Format', 'source_format'),
            // A card from a link (#973) keeps the link as its source.
            (
              '${provenance['source_name']}'.startsWith('https://')
                  ? 'Link'
                  : 'File',
              'source_name',
            ),
            ('Imported', 'imported_at'),
            ('Repair status', 'repair_status'),
            ('Spec', 'spec'),
            ('Spec version', 'spec_version'),
          ])
            if (provenance[key] case final value? when !_isEmpty(value))
              Text('$label: $value'),
        if (fromSheet.isNotEmpty) ...[
          const _Heading('From the character sheet'),
          const Text('Set by the sheet; change them in the sheet builder.'),
          for (final (name, value) in fromSheet)
            ListTile(
              key: Key('sheet-data-$name'),
              contentPadding: EdgeInsets.zero,
              title: Text(name),
              subtitle: Text(
                _preview(value),
                maxLines: 6,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
        const _Heading('Preserved data'),
        if (preserved.isEmpty)
          const Text('No extra data.')
        else ...[
          const Text('Kept with the character; not edited here.'),
          for (final (name, value) in preserved)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(name),
              subtitle: Text(
                _preview(value),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
        ],
      ],
    );
  }
}
