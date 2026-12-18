import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../services/places/places_service.dart';
import '../../theme/open_book.dart';
import '../map_page.dart';
import '../place_details_page.dart' show TravelTo;
import '../places_page.dart';

/// The two ways to see a campaign's places.
enum PlacesViewKind { map, places }

/// The `Map | Places` switch at the top of both pages
/// (docs/art/m8/portrait-map.png). Choosing the other page replaces this
/// one, with no transition, so back still goes to the page under it.
class PlacesViewSwitch extends StatelessWidget {
  const PlacesViewSwitch({
    required this.selected,
    required this.campaignId,
    required this.places,
    this.onTravel,
    super.key = const Key('places-view-switch'),
  });

  final PlacesViewKind selected;
  final String campaignId;
  final PlacesService places;

  /// Kept on the other page, so Go here still works there (#354).
  final TravelTo? onTravel;

  /// The widest the switch gets in a spread.
  static const double maxSpreadWidth = 360;

  void _show(BuildContext context, PlacesViewKind kind) {
    if (kind == selected) return;
    unawaited(places.rememberView(kind.name));
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        reverseTransitionDuration: Duration.zero,
        pageBuilder: (_, _, _) => switch (kind) {
          PlacesViewKind.map => MapPage(
            campaignId: campaignId,
            places: places,
            onTravel: onTravel,
          ),
          PlacesViewKind.places => PlacesPage(
            campaignId: campaignId,
            places: places,
            onTravel: onTravel,
          ),
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final spread = OpenBook.layoutOf(context) == BookLayout.spread;
    return Align(
      alignment: Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: spread ? maxSpreadWidth : double.infinity,
        ),
        child: SegmentedButton<PlacesViewKind>(
          segments: const [
            ButtonSegment(
              value: PlacesViewKind.map,
              label: Text('Map'),
              icon: Icon(Icons.map_outlined),
            ),
            ButtonSegment(
              value: PlacesViewKind.places,
              label: Text('Places'),
              icon: Icon(Icons.signpost_outlined),
            ),
          ],
          selected: {selected},
          showSelectedIcon: false,
          expandedInsets: EdgeInsets.zero,
          style: SegmentedButton.styleFrom(
            selectedBackgroundColor: colors.inverseSurface,
            selectedForegroundColor: colors.onInverseSurface,
          ),
          onSelectionChanged: (choice) => _show(context, choice.first),
        ),
      ),
    );
  }
}
