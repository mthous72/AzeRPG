import 'package:material_ui/material_ui.dart';

import '../../theme/storybook_theme.dart';

/// The sites a pasted card link can come from, as the dialog names them.
const cardLinkSitesNote =
    'A link to a card on Chub, RisuRealm, Pygmalion or AICharacterCards, '
    'or a direct link to a PNG or JSON card.';

/// Asks for the link to a character card (#973). Pops the trimmed link, or
/// null on Cancel.
class CardLinkDialog extends StatefulWidget {
  const CardLinkDialog({super.key});

  /// Shows the dialog and returns the link the player entered, or null.
  static Future<String?> show(BuildContext context) => showDialog<String>(
    context: context,
    builder: (_) => const CardLinkDialog(),
  );

  @override
  State<CardLinkDialog> createState() => _CardLinkDialogState();
}

class _CardLinkDialogState extends State<CardLinkDialog> {
  final _link = TextEditingController();

  @override
  void initState() {
    super.initState();
    _link.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  void _submit() {
    final link = _link.text.trim();
    if (link.isNotEmpty) Navigator.of(context).pop(link);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Import from link'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(cardLinkSitesNote),
        const SizedBox(height: StorybookSpacing.medium),
        TextField(
          key: const Key('card-link-field'),
          controller: _link,
          autofocus: true,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration: const InputDecoration(
            labelText: 'Card link',
            hintText: 'https://',
          ),
          onSubmitted: (_) => _submit(),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(
        key: const Key('card-link-import'),
        onPressed: _link.text.trim().isEmpty ? null : _submit,
        child: const Text('Import'),
      ),
    ],
  );
}
