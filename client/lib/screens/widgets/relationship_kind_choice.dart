import 'package:material_ui/material_ui.dart';

import '../../engine/engine.dart' show RelationshipKind, RelationshipStatus;
import '../../services/campaigns/relationship_kind_service.dart';
import 'messages.dart';

/// Chooses what kind of relationship a campaign is about (#1146), when it is
/// created and in its play settings.
class RelationshipKindChoice extends StatelessWidget {
  const RelationshipKindChoice({
    required this.value,
    required this.onChanged,
    this.romanceProblem,
    this.enabled = true,
    super.key,
  });

  /// One of [RelationshipKind.values].
  final String value;
  final ValueChanged<String> onChanged;

  /// Why Romance cannot be chosen, or null when it can.
  final String? romanceProblem;
  final bool enabled;

  static const _labels = {
    RelationshipKind.open: ('Open', 'No kind: it goes where the story goes.'),
    RelationshipKind.friendship: ('Friendship', 'From strangers to friends.'),
    RelationshipKind.romance: ('Romance', 'From strangers to partners.'),
    RelationshipKind.rivalry: ('Rivalry', 'Rivals, enemies or allies.'),
    RelationshipKind.family: ('Family', 'Relatives, close or apart.'),
  };

  @override
  Widget build(BuildContext context) => Column(
    key: const Key('relationship-kind'),
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      const Text('Kind of relationship'),
      for (final MapEntry(key: kind, value: (label, help)) in _labels.entries)
        _tile(
          key: Key('relationship-kind-$kind'),
          selected: value == kind,
          label: label,
          help: kind == RelationshipKind.romance
              ? romanceProblem ?? help
              : help,
          onTap:
              enabled &&
                  (kind != RelationshipKind.romance || romanceProblem == null)
              ? () => onChanged(kind)
              : null,
        ),
    ],
  );
}

/// Sets what the two characters are to each other now (#1146).
class RelationshipStatusChoice extends StatelessWidget {
  const RelationshipStatusChoice({
    required this.kind,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// One of [RelationshipKind.values]; [RelationshipKind.open] has nothing to
  /// choose.
  final String kind;

  /// One of the kind's statuses, or null for none.
  final String? value;
  final ValueChanged<String?> onChanged;

  static String label(String status) => switch (status) {
    RelationshipStatus.strangers => 'Strangers',
    RelationshipStatus.acquaintances => 'Acquaintances',
    RelationshipStatus.friends => 'Friends',
    RelationshipStatus.bestFriends => 'Best friends',
    RelationshipStatus.estranged => 'Estranged',
    RelationshipStatus.courting => 'Courting',
    RelationshipStatus.partners => 'Partners',
    RelationshipStatus.separated => 'Separated',
    RelationshipStatus.rivals => 'Rivals',
    RelationshipStatus.respectedRivals => 'Respected rivals',
    RelationshipStatus.allies => 'Allies',
    RelationshipStatus.enemies => 'Enemies',
    RelationshipStatus.close => 'Close',
    RelationshipStatus.distant => 'Distant',
    RelationshipStatus.reconciled => 'Reconciled',
    _ => status,
  };

  @override
  Widget build(BuildContext context) {
    final statuses = RelationshipStatus.of(kind);
    if (statuses.isEmpty) return const SizedBox.shrink();
    return Column(
      key: const Key('relationship-status'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('What they are to each other now'),
        _tile(
          key: const Key('relationship-status-none'),
          selected: value == null,
          label: 'Not set',
          onTap: () => onChanged(null),
        ),
        for (final status in statuses)
          _tile(
            key: Key('relationship-status-$status'),
            selected: value == status,
            label: label(status),
            onTap: () => onChanged(status),
          ),
      ],
    );
  }
}

Widget _tile({
  required Key key,
  required bool selected,
  required String label,
  required VoidCallback? onTap,
  String? help,
}) => ListTile(
  key: key,
  contentPadding: EdgeInsets.zero,
  leading: Icon(
    selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
  ),
  title: Text(label),
  subtitle: help == null ? null : Text(help),
  selected: selected,
  enabled: onTap != null,
  onTap: onTap,
);

/// Saves the [kind] chosen for a new campaign, telling the player when it
/// cannot: the campaign is made either way.
Future<void> saveKindOrTell(
  BuildContext context,
  RelationshipKindService? service,
  String campaignId,
  String kind,
) async {
  if (service == null || kind == RelationshipKind.open) return;
  try {
    await service.setKind(campaignId, kind);
  } catch (error) {
    if (context.mounted) {
      context.showMessage(
        'The kind of relationship could not be saved. '
        '${error is RelationshipKindException ? error.message : 'Change it in campaign settings.'}',
      );
    }
  }
}
