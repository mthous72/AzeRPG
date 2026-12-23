import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show RelationshipPace;
import '../../services/campaigns/relationship_pace_service.dart'
    show RelationshipPaceService;
import 'messages.dart';

/// Chooses how fast a relationship moves (#1050), when a campaign is created
/// and in its play settings.
class RelationshipPaceChoice extends StatelessWidget {
  const RelationshipPaceChoice({
    required this.value,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// One of [RelationshipPace.values].
  final String value;
  final ValueChanged<String> onChanged;
  final bool enabled;

  static const _labels = {
    RelationshipPace.slow: ('Slow burn', 'Feelings change a little at a time.'),
    RelationshipPace.steady: ('Steady', 'Feelings change as things happen.'),
    RelationshipPace.quick: ('Quick', 'Feelings can change fast.'),
  };

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('relationship-pace'),
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Relationship pace'),
      for (final MapEntry(key: pace, value: (label, help)) in _labels.entries)
        ListTile(
          key: Key('relationship-pace-$pace'),
          contentPadding: EdgeInsets.zero,
          leading: Icon(
            value == pace
                ? Icons.radio_button_checked
                : Icons.radio_button_unchecked,
          ),
          title: Text(label),
          subtitle: Text(help),
          selected: value == pace,
          onTap: enabled ? () => onChanged(pace) : null,
        ),
    ],
  );
}

/// Saves the [pace] chosen for a new campaign, telling the player when it
/// cannot: the campaign is made either way.
Future<void> savePaceOrTell(
  BuildContext context,
  RelationshipPaceService? service,
  String campaignId,
  String pace,
) async {
  if (service == null || pace == RelationshipPace.steady) return;
  try {
    await service.set(campaignId, pace);
  } catch (_) {
    if (context.mounted) {
      context.showMessage(
        'The relationship pace could not be saved. Change it in campaign '
        'settings.',
      );
    }
  }
}
