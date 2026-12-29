import 'package:material_ui/material_ui.dart';

import '../services/characters/character_sheet_builder.dart';
import '../theme/storybook_theme.dart';

/// What a level-up gives, and the choices it asks for (#1136, SRD 5.2.1,
/// `character-creation.md`, Gaining a Level): the new features, hit points
/// by roll or average, and what is still to choose further down the page.
class LevelUpPanel extends StatelessWidget {
  const LevelUpPanel({super.key, required this.builder});

  final CharacterSheetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final now = builder.levelUpLevel;
    if (now == null) return const SizedBox.shrink();
    final features = [
      ...now.cls.level(now.level).features,
      for (final feature in now.cls.subclass.features)
        if (feature.level == now.level) feature.name,
    ];
    final roll = builder.levelUpRoll;
    // The first level of the first class takes the die's maximum.
    final first =
        now.level == 1 && builder.classEntries.first.classKey == now.cls.key;
    final average = now.cls.hitDie ~/ 2 + 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: StorybookSpacing.small),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            features.isEmpty
                ? '${now.cls.name} level ${now.level} has no new features.'
                : 'New at ${now.cls.name} level ${now.level}: '
                      '${features.join(', ')}.',
            key: const Key('level-up-features'),
          ),
          if (!first) ...[
            const SizedBox(height: StorybookSpacing.small),
            Text(
              'Hit points: the d${now.cls.hitDie} '
              '${roll == null ? 'average of $average' : 'roll of $roll'}, '
              'plus your Constitution modifier.',
              key: const Key('level-up-hit-points'),
            ),
            if (roll == null)
              TextButton(
                key: const Key('roll-hit-die'),
                onPressed: builder.rollHitDie,
                child: Text(
                  'Roll the d${now.cls.hitDie} instead (the roll stands)',
                ),
              ),
          ],
          for (final choice in builder.unspent)
            Text(choice, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}
