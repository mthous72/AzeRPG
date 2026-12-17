import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show RelationshipBand;

/// Where a relationship campaign's relationship starts (#648): one of
/// [RelationshipBand]'s values, coolest to warmest, each with a line of
/// help. With [offLabel], the first choice is Off (null): no relationship,
/// an adventure.
///
/// The NPC state page offers the same choices to set the relationship
/// during play, with [help] lines that fit it ([playHelp]).
class RelationshipStartChoice extends StatelessWidget {
  const RelationshipStartChoice({
    required this.value,
    required this.onChanged,
    this.title = 'Where the relationship starts',
    this.offLabel,
    this.enabled = true,
    this.help,
    this.note,
    super.key,
  });

  /// One of [RelationshipBand]'s values, or null for Off.
  final String? value;
  final ValueChanged<String?> onChanged;
  final String title;

  /// The label of the Off choice; null offers none.
  final String? offLabel;
  final bool enabled;

  /// Each band's help line in place of the one [choices] has; null keeps
  /// those.
  final Map<String, String>? help;

  /// A short line under [title], such as "Suggested from the card" (#667);
  /// null shows none.
  final String? note;

  /// The label and help line of each band's choice.
  static const choices = <String, (String, String)>{
    RelationshipBand.hostile: (
      'Hostile',
      'Already enemies: old rivals or sworn foes.',
    ),
    RelationshipBand.wary: (
      'Wary',
      'They know you, and they do not trust you yet.',
    ),
    RelationshipBand.uncertain: ('Strangers', 'You meet for the first time.'),
    RelationshipBand.warming: (
      'Warming',
      'Already friendly: they like you and want to know you better.',
    ),
    RelationshipBand.close: (
      'Close',
      'Already close: old friends, partners or family.',
    ),
  };

  /// The help lines for setting the relationship during play (#648).
  static const playHelp = <String, String>{
    RelationshipBand.hostile: 'They are against you.',
    RelationshipBand.wary: 'They know you, and they do not trust you.',
    RelationshipBand.uncertain: 'They do not know what to make of you yet.',
    RelationshipBand.warming: 'They like you and want to know you better.',
    RelationshipBand.close: 'Close: old friends, partners or family.',
  };

  Widget _option(String key, String? band, String label, String help) =>
      ListTile(
        key: Key(key),
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          value == band
              ? Icons.radio_button_checked
              : Icons.radio_button_unchecked,
        ),
        title: Text(label),
        subtitle: Text(help),
        selected: value == band,
        onTap: enabled ? () => onChanged(band) : null,
      );

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: title,
    child: Column(
      key: const Key('relationship-start-choice'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title),
        if (note case final note?)
          Text(
            note,
            key: const Key('relationship-start-note'),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        if (offLabel case final off?)
          _option(
            'relationship-start-off',
            null,
            off,
            'An adventure, with no relationship to follow.',
          ),
        for (final band in RelationshipBand.values)
          _option(
            'relationship-start-$band',
            band,
            choices[band]!.$1,
            help?[band] ?? choices[band]!.$2,
          ),
      ],
    ),
  );
}
