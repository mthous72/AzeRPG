/// How fast a relationship moves (#1050), a setting of a relationship
/// campaign: how far its score moves in one turn (#1046), and one line that
/// tells the model the pace.
library;

import 'relationship_status.dart' show relationshipStep;

abstract final class RelationshipPace {
  static const slow = 'slow';

  /// The pace of a campaign that has chosen none.
  static const steady = 'steady';
  static const quick = 'quick';

  static const values = [slow, steady, quick];

  /// [stored] when it is one of [values], else [steady].
  static String of(Object? stored) =>
      stored is String && values.contains(stored) ? stored : steady;

  /// The furthest the score moves in one turn at [pace].
  static double step(String pace) => switch (pace) {
    slow => 0.07,
    quick => 0.3,
    _ => relationshipStep,
  };

  /// What a turn's engine instructions say of [pace]; empty for [steady].
  static String instructions(String pace) => switch (pace) {
    slow =>
      'This relationship is a slow burn: let it build very gradually, over many scenes, '
          'and do not hurry a turning point.',
    quick =>
      'This relationship moves quickly: let it change readily when something happens, '
          'without long delays.',
    _ => '',
  };
}
