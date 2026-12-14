import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show CampaignType;
import '../../theme/storybook_theme.dart';
import 'campaign_type_choice.dart';
import 'relationship_start_choice.dart';

/// One text suggestion in the review (#718): the field's [id] (as in
/// `CampaignExpandableField`), its [label], the editable [controller], and
/// whether a regenerate is running.
class FillTextSuggestion {
  const FillTextSuggestion({
    required this.id,
    required this.label,
    required this.controller,
    this.busy = false,
    this.minLines = 1,
    this.maxLines = 4,
  });

  final String id;
  final String label;
  final TextEditingController controller;
  final bool busy;
  final int minLines;
  final int maxLines;
}

/// The campaign type and relationship start suggested together (#718).
///
/// [type] is the shown type. With [typeEditable] the model chose it and the
/// player may change it; otherwise it is the player's own choice and only
/// the start is suggested. [start] applies to a relationship only.
class FillTypeSuggestion {
  const FillTypeSuggestion({
    required this.type,
    required this.start,
    required this.typeEditable,
    this.busy = false,
  });

  final String type;
  final String start;
  final bool typeEditable;
  final bool busy;
}

/// The suggestions "Fill in the rest" made, for the player to edit,
/// regenerate, clear, accept or discard. It changes nothing itself: the
/// page owns the suggestions and what Accept does with them.
class CampaignFillReview extends StatelessWidget {
  const CampaignFillReview({
    required this.texts,
    required this.onRegenerate,
    required this.onClear,
    required this.onAccept,
    required this.onDiscard,
    this.type,
    this.onTypeChanged = _ignoreString,
    this.onStartChanged = _ignoreString,
    this.onRegenerateType = _ignore,
    this.onClearType = _ignore,
    this.intro = defaultIntro,
    this.enabled = true,
    super.key,
  });

  static const defaultIntro =
      'Nothing is applied until you press Accept. Your own text is never replaced.';

  static void _ignore() {}
  static void _ignoreString(String _) {}

  /// The line under the title; the settings page says Accept replaces text.
  final String intro;
  final List<FillTextSuggestion> texts;
  final FillTypeSuggestion? type;
  final bool enabled;
  final ValueChanged<String> onRegenerate;
  final ValueChanged<String> onClear;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<String> onStartChanged;
  final VoidCallback onRegenerateType;
  final VoidCallback onClearType;
  final VoidCallback onAccept;
  final VoidCallback onDiscard;

  Widget _button(String key, String label, String what, VoidCallback? onTap,
          {bool busy = false}) =>
      Semantics(
        button: true,
        enabled: onTap != null,
        label: '$label $what',
        onTap: onTap,
        child: ExcludeSemantics(
          child: TextButton(
            key: Key(key),
            onPressed: onTap,
            child: busy
                ? Row(mainAxisSize: MainAxisSize.min, children: [
                    const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: 8),
                    Text(label),
                  ])
                : Text(label),
          ),
        ),
      );

  Widget _text(FillTextSuggestion suggestion) => Padding(
        padding: const EdgeInsets.only(top: StorybookSpacing.small),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              key: Key('fill-suggestion-${suggestion.id}'),
              controller: suggestion.controller,
              enabled: enabled && !suggestion.busy,
              minLines: suggestion.minLines,
              maxLines: suggestion.maxLines,
              decoration:
                  InputDecoration(labelText: 'Suggested ${suggestion.label}'),
            ),
            Wrap(
              spacing: StorybookSpacing.small,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _button(
                    'fill-regenerate-${suggestion.id}',
                    'Regenerate',
                    suggestion.label,
                    enabled && !suggestion.busy
                        ? () => onRegenerate(suggestion.id)
                        : null,
                    busy: suggestion.busy),
                _button(
                    'fill-clear-${suggestion.id}',
                    'Clear',
                    'suggested ${suggestion.label}',
                    enabled ? () => onClear(suggestion.id) : null),
              ],
            ),
          ],
        ),
      );

  Widget _typeBlock(BuildContext context, FillTypeSuggestion suggestion) {
    final relationship = suggestion.type == CampaignType.relationship;
    final band = RelationshipStartChoice.choices[suggestion.start]?.$1 ??
        suggestion.start;
    return Padding(
      padding: const EdgeInsets.only(top: StorybookSpacing.small),
      child: Column(
        key: const Key('fill-type-start'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Campaign type and relationship start',
              style: Theme.of(context).textTheme.titleSmall),
          Text(relationship ? 'Relationship, starting: $band' : 'Adventure',
              key: const Key('fill-type-summary')),
          if (!relationship)
            const Text('Relationship start does not apply to an adventure.',
                key: Key('fill-start-na')),
          if (suggestion.typeEditable)
            CampaignTypeChoice(
                value: suggestion.type,
                enabled: enabled && !suggestion.busy,
                onChanged: onTypeChanged),
          if (relationship)
            RelationshipStartChoice(
                value: suggestion.start,
                enabled: enabled && !suggestion.busy,
                onChanged: (band) => onStartChanged(band ?? suggestion.start)),
          Wrap(
            spacing: StorybookSpacing.small,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _button(
                  'fill-regenerate-type',
                  'Regenerate',
                  'campaign type and relationship start',
                  enabled && !suggestion.busy ? onRegenerateType : null,
                  busy: suggestion.busy),
              _button(
                  'fill-clear-type',
                  'Clear',
                  'suggested campaign type and relationship start',
                  enabled ? onClearType : null),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
        key: const Key('campaign-fill-review'),
        child: Padding(
          padding: const EdgeInsets.all(StorybookSpacing.medium),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Suggestions',
                  style: Theme.of(context).textTheme.titleSmall),
              Text(intro),
              for (final suggestion in texts) _text(suggestion),
              if (type case final suggestion?) _typeBlock(context, suggestion),
              const SizedBox(height: StorybookSpacing.small),
              Wrap(
                spacing: StorybookSpacing.small,
                children: [
                  FilledButton(
                      key: const Key('fill-accept'),
                      onPressed: enabled ? onAccept : null,
                      child: const Text('Accept')),
                  OutlinedButton(
                      key: const Key('fill-discard'),
                      onPressed: enabled ? onDiscard : null,
                      child: const Text('Discard')),
                ],
              ),
            ],
          ),
        ),
      );
}
