import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../theme/storybook_theme.dart';

/// A short review of an imported character card, for the import-only
/// character step (#433): the picked PNG as a portrait, the name and the
/// start of the description.
class CardImportReview extends StatelessWidget {
  const CardImportReview(
      {required this.name,
      required this.description,
      this.portrait,
      super.key});

  final String name;
  final String description;

  /// The picked PNG file's bytes, or null for a card that is not a PNG. It
  /// is shown for the review only; the card does not keep it.
  final Uint8List? portrait;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final portrait = this.portrait;
    final description = this.description.trim();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (portrait != null) ...[
          Center(
            child: Image.memory(portrait,
                key: const Key('import-review-portrait'),
                height: 240,
                fit: BoxFit.contain,
                semanticLabel: 'Portrait of $name',
                // A PNG whose image cannot be decoded shows no portrait.
                errorBuilder: (context, error, stack) =>
                    const SizedBox.shrink()),
          ),
          const SizedBox(height: StorybookSpacing.medium),
        ],
        Text(name,
            key: const Key('import-review-name'), style: textTheme.titleLarge),
        if (description.isNotEmpty) ...[
          const SizedBox(height: StorybookSpacing.small),
          Text(description,
              key: const Key('import-review-description'),
              maxLines: 4,
              overflow: TextOverflow.ellipsis),
        ],
      ],
    );
  }
}
