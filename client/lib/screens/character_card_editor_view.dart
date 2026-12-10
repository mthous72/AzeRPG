import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../services/characters/card_repair.dart';
import '../services/characters/character_card.dart';
import '../services/characters/character_card_editor.dart';
import '../theme/storybook_theme.dart';

/// One part of the form for a [CharacterCardEditor]: the form itself, or
/// the card's diagnostics, source and preserved data. Character setup puts
/// them on facing pages of the book; on one page the details follow the
/// form. A narrative editor shows no game statistics: its form has more
/// room for the story fields instead.
class CharacterCardEditorView extends StatelessWidget {
  /// The form: the fields, suggested fixes, and Save, Undo and Restore.
  const CharacterCardEditorView.form(
      {required this.editor, this.enabled = true, this.roleLabel, super.key})
      : _details = false;

  /// The card's diagnostics, source and preserved data.
  const CharacterCardEditorView.details({required this.editor, super.key})
      : enabled = true,
        roleLabel = null,
        _details = true;

  final CharacterCardEditor editor;

  /// What the character is, as shown: the slot's label by default, such as
  /// "Player character"; the cast page's other NPCs pass "NPC".
  final String? roleLabel;

  /// False while the page is busy; the fields and buttons are disabled.
  final bool enabled;

  final bool _details;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: editor,
        builder: (context, _) => _details
            ? _CardDetails(
                card: editor.card,
                diagnostics: editor.diagnostics,
                narrative: editor.narrative)
            : _EditorForm(
                editor: editor,
                enabled: enabled,
                roleLabel: roleLabel ?? editor.slot.label),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(
            top: StorybookSpacing.page, bottom: StorybookSpacing.small),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleMedium),
        ),
      );
}

class _EditorForm extends StatelessWidget {
  const _EditorForm(
      {required this.editor, required this.enabled, required this.roleLabel});
  final CharacterCardEditor editor;
  final bool enabled;
  final String roleLabel;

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
          enabled: enabled,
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
            helperText: editor.warnings[field] ?? helper,
            helperMaxLines: 2,
            errorMaxLines: 2,
          ),
          onChanged: (value) => editor.setText(field, value),
        ),
      );

  Widget _numbers(List<CardField> fields) => Wrap(
        spacing: StorybookSpacing.medium,
        children: [
          for (final field in fields)
            SizedBox(width: 180, child: _field(field)),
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
        Row(children: [
          const Expanded(child: _Heading('Character')),
          if (status != null)
            Semantics(
              liveRegion: true,
              child: Chip(
                avatar:
                    Icon(editor.isDirty ? Icons.edit : Icons.check, size: 18),
                label: Text(status),
              ),
            ),
        ]),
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
                      final made? => 'This card was made as '
                          '${_article(made.label)}; it will be used as '
                          '${_article(roleLabel)}.',
                      null => 'This card did not say who it is for; it will '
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
        _field(CardField.aliases, helper: 'Separate with commas.'),
        _field(CardField.goals, helper: 'One per line.', maxLines: long),
        _field(CardField.personality, helper: 'One per line.', maxLines: long),
        if (editor.narrative) ...[
          _field(CardField.background,
              helper: 'Where they come from and what shaped them.',
              maxLines: long),
          _field(CardField.speechStyle,
              helper: 'How they talk: tone, habits, favourite words.',
              maxLines: 3),
        ] else ...[
          const _Heading('Mechanics'),
          const Text('Leave a field blank if the card does not use it.'),
          const SizedBox(height: StorybookSpacing.small),
          _numbers(CardField.mechanics),
          const _Heading('Ability scores'),
          const Text('Enter all six scores, or none.'),
          const SizedBox(height: StorybookSpacing.small),
          _numbers(CardField.abilities),
        ],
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
            ]),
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
              Row(children: [
                const Expanded(child: _Heading('Suggested fixes')),
                TextButton(
                  key: const Key('repair-use-all'),
                  onPressed: enabled ? editor.useAllSuggestions : null,
                  child: const Text('Use all'),
                ),
              ]),
              const Text(
                  'Review each fix. A fix you use fills its field; save to keep it.'),
              for (final suggestion in editor.suggestions)
                _SuggestionTile(
                    suggestion: suggestion, editor: editor, enabled: enabled),
            ],
          ),
        ),
      );
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile(
      {required this.suggestion, required this.editor, required this.enabled});
  final CardRepairSuggestion suggestion;
  final CharacterCardEditor editor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final current = editor.text(suggestion.field).trim();
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text('${suggestion.field.label}: ${suggestion.value}',
          maxLines: 4, overflow: TextOverflow.ellipsis),
      subtitle: Text(current.isEmpty
          ? '${suggestion.reason} (Now empty.)'
          : '${suggestion.reason} (Now: $current)'),
      trailing: Wrap(spacing: 4, children: [
        TextButton(
          key: Key('repair-use-${suggestion.field.name}'),
          onPressed: enabled ? () => editor.useSuggestion(suggestion) : null,
          child: const Text('Use'),
        ),
        IconButton(
          key: Key('repair-dismiss-${suggestion.field.name}'),
          tooltip: 'Dismiss',
          onPressed:
              enabled ? () => editor.dismissSuggestion(suggestion) : null,
          icon: const Icon(Icons.close),
        ),
      ]),
    );
  }
}

/// What the card says about itself: problems found, where it came from,
/// and data kept that the form does not edit.
class _CardDetails extends StatelessWidget {
  const _CardDetails(
      {required this.card, required this.diagnostics, required this.narrative});
  final CharacterCard card;

  /// The diagnostics the player is shown (see
  /// [CharacterCardEditor.diagnostics]).
  final List<CardDiagnostic> diagnostics;

  /// Hides the mechanics, and the story fields the form already edits.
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

  static String _preview(Object? value) {
    final text = value is String ? value : jsonEncode(value);
    return text.length > 200 ? '${text.substring(0, 200)}…' : text;
  }

  static bool _isEmpty(Object? value) =>
      value == null ||
      (value is Map && value.isEmpty) ||
      (value is List && value.isEmpty) ||
      (value is String && value.isEmpty);

  /// Extension data and the mechanics the form does not edit, one level
  /// deep, as (name, value) pairs.
  List<(String, Object?)> get _preserved {
    final extensions = card.character['extensions'];
    final mechanical = card.mechanical;
    return [
      if (extensions is Map)
        for (final entry in extensions.entries)
          if (narrative && entry.key == 'story')
            ...const <(String, Object?)>[]
          else if (entry.value is Map && (entry.value as Map).isNotEmpty)
            for (final inner in (entry.value as Map).entries)
              ('${entry.key}.${inner.key}', inner.value)
          else if (!_isEmpty(entry.value))
            (entry.key.toString(), entry.value),
      if (mechanical is Map && !narrative)
        for (final entry in mechanical.entries)
          if (!_editedMechanics.contains(entry.key) && !_isEmpty(entry.value))
            ('mechanical.${entry.key}', entry.value),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final provenance = card.provenance;
    final preserved = _preserved;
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
        const _Heading('Source'),
        if (provenance == null)
          const Text('Created in AzeRPG.')
        else
          for (final (label, key) in const [
            ('Format', 'source_format'),
            ('File', 'source_name'),
            ('Imported', 'imported_at'),
            ('Repair status', 'repair_status'),
            ('Spec', 'spec'),
            ('Spec version', 'spec_version'),
          ])
            if (provenance[key] case final value? when !_isEmpty(value))
              Text('$label: $value'),
        const _Heading('Preserved data'),
        if (preserved.isEmpty)
          const Text('No extra data.')
        else ...[
          const Text('Kept with the character; not edited here.'),
          for (final (name, value) in preserved)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(name),
              subtitle: Text(_preview(value),
                  maxLines: 3, overflow: TextOverflow.ellipsis),
            ),
        ],
      ],
    );
  }
}
