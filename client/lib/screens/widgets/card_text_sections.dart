import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/characters/card_text.dart';
import '../../services/characters/character_card_editor.dart';
import '../../theme/storybook_theme.dart';
import 'confirm_dialog.dart';

/// The card's greetings, long texts and lorebook entries (#1311), each
/// closed until opened. A row shows the start of its text and opens it in a
/// dialog with room to edit it.
class CardTextSections extends StatelessWidget {
  const CardTextSections({
    required this.editor,
    required this.enabled,
    super.key,
  });

  final CharacterCardEditor editor;
  final bool enabled;

  static String _preview(String text) => text.trim().isEmpty ? 'Empty' : text;

  Widget _section(String key, String title, List<Widget> children) =>
      ExpansionTile(
        key: Key(key),
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.zero,
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        title: Text(title),
        children: children,
      );

  Widget _textTile({
    required String key,
    required String title,
    required String text,
    required VoidCallback onTap,
    Widget? trailing,
  }) => ListTile(
    key: Key(key),
    contentPadding: EdgeInsets.zero,
    enabled: enabled,
    title: Text(title),
    subtitle: Text(
      _preview(text),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: trailing ?? const Icon(Icons.edit_outlined),
    onTap: onTap,
  );

  Widget _add(String key, String label, VoidCallback onPressed) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: OutlinedButton.icon(
      key: Key(key),
      onPressed: enabled ? onPressed : null,
      icon: const Icon(Icons.add),
      label: Text(label),
    ),
  );

  Future<String?> _editText(BuildContext context, String title, String text) =>
      showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _TextDialog(title: title, text: text),
      );

  Future<void> _editGreeting(BuildContext context, int index) async {
    final old = editor.greetings[index];
    final text = await _editText(context, _greetingName(index), old);
    if (text != null && text != old) editor.setGreeting(index, text);
  }

  Future<void> _addGreeting(BuildContext context) async {
    final text = await _editText(context, 'New alternate greeting', '');
    if (text != null && text.trim().isNotEmpty) editor.addGreeting(text);
  }

  static String _greetingName(int index) =>
      index == 0 ? 'First message' : 'Alternate greeting $index';

  Future<void> _deleteGreeting(BuildContext context, int index) async {
    final delete = await confirm(
      context,
      dialogKey: const ValueKey('delete-greeting'),
      title: 'Delete ${_greetingName(index).toLowerCase()}?',
      message: 'Nothing is kept until you save the character.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      confirmKey: const Key('confirm-delete-greeting'),
    );
    if (delete) editor.removeGreeting(index);
  }

  Widget _greetingMenu(BuildContext context, int index, int count) =>
      PopupMenuButton<String>(
        key: Key('greeting-menu-$index'),
        enabled: enabled,
        tooltip: 'Move or delete ${_greetingName(index).toLowerCase()}',
        onSelected: (action) {
          switch (action) {
            case 'up':
              editor.swapGreetings(index, index - 1);
            case 'down':
              editor.swapGreetings(index, index + 1);
            default:
              unawaited(_deleteGreeting(context, index));
          }
        },
        itemBuilder: (_) => [
          if (index > 0)
            const PopupMenuItem(value: 'up', child: Text('Move up')),
          if (index < count - 1)
            const PopupMenuItem(value: 'down', child: Text('Move down')),
          const PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      );

  Future<void> _editEntry(
    BuildContext context,
    Map<String, dynamic>? entry,
  ) async {
    final value = await showDialog<LorebookEntryText>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _EntryDialog(
        value: entry == null
            ? (title: '', keys: const [], content: '', enabled: true)
            : CardTextDraft.textOf(entry),
        isNew: entry == null,
      ),
    );
    if (value == null) return;
    if (entry == null) {
      editor.addLorebookEntry(value);
    } else {
      editor.updateLorebookEntry(entry, value);
    }
  }

  Future<void> _deleteEntry(
    BuildContext context,
    Map<String, dynamic> entry,
  ) async {
    final delete = await confirm(
      context,
      dialogKey: const ValueKey('delete-lorebook-entry'),
      title: 'Delete this lorebook entry?',
      message: 'Nothing is kept until you save the character.',
      confirmLabel: 'Delete',
      cancelLabel: 'Keep',
      confirmKey: const Key('confirm-delete-entry'),
    );
    if (delete) editor.removeLorebookEntry(entry);
  }

  @override
  Widget build(BuildContext context) {
    final greetings = editor.greetings;
    final entries = editor.canEditLorebook ? editor.lorebookEntries : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: StorybookSpacing.medium),
        _section('card-greetings', 'Greetings (${greetings.length})', [
          for (var i = 0; i < greetings.length; i++)
            _textTile(
              key: 'greeting-$i',
              title: _greetingName(i),
              text: greetings[i],
              onTap: () => _editGreeting(context, i),
              trailing: _greetingMenu(context, i, greetings.length),
            ),
          _add(
            'add-greeting',
            'Add alternate greeting',
            () => _addGreeting(context),
          ),
        ]),
        _section('card-texts', 'Scenario and instructions', [
          for (final field in CardText.values)
            if (field != CardText.locations ||
                editor.cardText(field).isNotEmpty)
              _textTile(
                key: 'card-text-${field.name}',
                title: field.label,
                text: editor.cardText(field),
                onTap: () async {
                  final old = editor.cardText(field);
                  final text = await _editText(context, field.label, old);
                  if (text != null && text != old) {
                    editor.setCardText(field, text);
                  }
                },
              ),
        ]),
        if (entries != null)
          _section('card-entries', 'Lorebook entries (${entries.length})', [
            for (var i = 0; i < entries.length; i++)
              if (CardTextDraft.textOf(entries[i]) case final value)
                _textTile(
                  key: 'lorebook-entry-$i',
                  title: [
                    value.title.trim().isEmpty ? 'Untitled entry' : value.title,
                    if (!value.enabled) '(turned off)',
                  ].join(' '),
                  text: value.content,
                  onTap: () => _editEntry(context, entries[i]),
                  trailing: IconButton(
                    key: Key('delete-entry-$i'),
                    tooltip: 'Delete entry',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: enabled
                        ? () => _deleteEntry(context, entries[i])
                        : null,
                  ),
                ),
            _add(
              'add-lorebook-entry',
              'Add lorebook entry',
              () => _editEntry(context, null),
            ),
          ]),
      ],
    );
  }
}

/// One long text, returned by Done; null on Cancel.
class _TextDialog extends StatefulWidget {
  const _TextDialog({required this.title, required this.text});
  final String title;
  final String text;

  @override
  State<_TextDialog> createState() => _TextDialogState();
}

class _TextDialogState extends State<_TextDialog> {
  late final _text = TextEditingController(text: widget.text);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.all(StorybookSpacing.medium),
    scrollable: true,
    title: Text(widget.title),
    content: SizedBox(
      width: 640,
      child: TextField(
        key: const Key('card-text-field'),
        controller: _text,
        minLines: 6,
        maxLines: null,
        keyboardType: TextInputType.multiline,
        decoration: InputDecoration(labelText: widget.title),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('card-text-done'),
        onPressed: () => Navigator.of(context).pop(_text.text),
        child: const Text('Done'),
      ),
    ],
  );
}

/// One lorebook entry, returned by Done; null on Cancel.
class _EntryDialog extends StatefulWidget {
  const _EntryDialog({required this.value, required this.isNew});
  final LorebookEntryText value;
  final bool isNew;

  @override
  State<_EntryDialog> createState() => _EntryDialogState();
}

class _EntryDialogState extends State<_EntryDialog> {
  late final _title = TextEditingController(text: widget.value.title);
  // One per line: a keyword may hold a comma.
  late final _keys = TextEditingController(text: widget.value.keys.join('\n'));
  late final _content = TextEditingController(text: widget.value.content);
  late bool _enabled = widget.value.enabled;

  @override
  void dispose() {
    _title.dispose();
    _keys.dispose();
    _content.dispose();
    super.dispose();
  }

  Widget _field(
    String key,
    String label,
    TextEditingController controller, {
    String? helper,
    int minLines = 1,
    int? maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: StorybookSpacing.medium),
    child: TextField(
      key: Key(key),
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        helperText: helper,
        helperMaxLines: 2,
      ),
    ),
  );

  void _done() => Navigator.of(context).pop((
    title: _title.text,
    // Untouched keywords stay exactly as the card has them.
    keys: _keys.text == widget.value.keys.join('\n')
        ? widget.value.keys
        : [
            for (final line in _keys.text.split('\n'))
              if (line.trim().isNotEmpty) line.trim(),
          ],
    content: _content.text,
    enabled: _enabled,
  ));

  @override
  Widget build(BuildContext context) => AlertDialog(
    insetPadding: const EdgeInsets.all(StorybookSpacing.medium),
    scrollable: true,
    title: Text(widget.isNew ? 'New lorebook entry' : 'Lorebook entry'),
    content: SizedBox(
      width: 640,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _field('entry-title', 'Title', _title),
          _field(
            'entry-keys',
            'Keywords',
            _keys,
            helper: 'One per line. The entry comes up when one is mentioned.',
            maxLines: null,
          ),
          _field(
            'entry-content',
            'Content',
            _content,
            minLines: 4,
            maxLines: null,
          ),
          SwitchListTile(
            key: const Key('entry-enabled'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Turned on'),
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('entry-done'),
        onPressed: _done,
        child: const Text('Done'),
      ),
    ],
  );
}
