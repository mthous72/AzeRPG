// Adding the places kept with a character card (#356), or a lorebook (#357),
// to a campaign's map: new places are hidden unless shown from the start,
// and a place the campaign knows only gains new aliases.
import 'package:azerpg_client/engine/engine.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

String id(int n) => '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

Location place(
  int n,
  String name, {
  String source = LocationSource.player,
  bool visible = true,
  String description = '',
  List<String> aliases = const [],
}) => Location.validate({
  'id': id(n),
  'name': name,
  'aliases': aliases,
  'source': source,
  'visibility': visible ? Visibility.player : Visibility.director,
  'description': description,
  'position': {'x': n * 10.0, 'y': 0.0},
  'created_at': '2000-01-01T00:00:00Z',
  'updated_at': '2000-01-01T00:00:00Z',
});

ImportedPlace imported(
  String name, {
  List<String> aliases = const [],
  String description = '',
  bool visible = false,
}) =>
    (name: name, aliases: aliases, description: description, visible: visible);

ImportedPlacesChanges apply(
  List<ImportedPlace> places, {
  List<Location> existing = const [],
  String source = LocationSource.card,
}) => applyImportedPlaces(
  places,
  existing: existing,
  source: source,
  env: TestEnv(),
);

List<String> outcomes(ImportedPlacesChanges changes) => [
  for (final outcome in changes.outcomes) outcome.outcome,
];

void main() {
  group('new places', () {
    test('are hidden card places the player has heard of, laid out', () {
      final changes = apply([
        imported('Ashford Market', aliases: ['market'], description: 'Stalls.'),
      ]);

      expect(outcomes(changes), [ImportedPlaceOutcome.created]);
      final market = changes.created.single;
      expect(market.name, 'Ashford Market');
      expect(market.aliases, ['market']);
      expect(market.description, 'Stalls.');
      expect(market.source, LocationSource.card);
      expect(market.kind, LocationKind.other);
      expect(market.discovery, LocationDiscovery.heardOf);
      expect(market.visibility, Visibility.director);
      expect(market.parentId, isNull);
      expect(market.json['links'], isEmpty);
      expect(market.position, isNotNull);
      expect(changes.rows, [market]);
    });

    test('are player-visible when shown from the start', () {
      final changes = apply([imported('Ashford Market', visible: true)]);
      expect(changes.created.single.visibility, Visibility.player);
    });

    test('may come from a lorebook', () {
      final changes = apply([
        imported('Saltgate Road'),
      ], source: LocationSource.lorebook);
      expect(changes.created.single.source, LocationSource.lorebook);
    });

    test('two places with the same name make one', () {
      final changes = apply([
        imported('Ashford Market', aliases: ['market']),
        imported('the ashford market', aliases: ['Ashford Square']),
      ]);
      expect(outcomes(changes), [
        ImportedPlaceOutcome.created,
        ImportedPlaceOutcome.merged,
      ]);
      expect(changes.created, hasLength(1));
      expect(changes.created.single.aliases, ['market', 'Ashford Square']);
      expect(changes.merged, 1);
    });
  });

  group('known places', () {
    test('a matching name merges and keeps the place as it was', () {
      final known = place(
        1,
        'Ashford Market',
        visible: false,
        source: LocationSource.story,
        description: 'From the story.',
      );
      final changes = apply(
        [
          imported(
            'ashford market',
            aliases: ['Ashford Square'],
            description: 'From the card.',
            visible: true,
          ),
        ],
        existing: [known],
      );

      expect(outcomes(changes), [ImportedPlaceOutcome.merged]);
      expect(changes.outcomes.single.placeId, known.id);
      final merged = changes.updated.single;
      expect(merged.name, 'Ashford Market');
      expect(merged.aliases, ['Ashford Square']);
      expect(merged.description, 'From the story.');
      expect(merged.visibility, Visibility.director);
      expect(merged.source, LocationSource.story);
      expect(changes.created, isEmpty);
    });

    test('a visible place is matched too', () {
      final changes = apply(
        [
          imported('Ashford Market', aliases: ['stalls']),
        ],
        existing: [place(1, 'Ashford Market')],
      );
      expect(changes.updated.single.visibility, Visibility.player);
      expect(changes.updated.single.aliases, ['stalls']);
    });

    test('a place is matched by an alias, and gains its card name', () {
      final changes = apply(
        [
          imported('Ashford Market', aliases: ['the market']),
        ],
        existing: [
          place(1, 'Market Square', aliases: ['market']),
        ],
      );
      expect(outcomes(changes), [ImportedPlaceOutcome.merged]);
      expect(changes.updated.single.aliases, ['market', 'Ashford Market']);
    });

    test('an alias another place has is left out and counted', () {
      final changes = apply(
        [
          imported('Ashford Market', aliases: ['the chapel', 'stalls']),
        ],
        existing: [place(1, 'Ashford Market'), place(2, 'Chapel')],
      );
      expect(outcomes(changes), [ImportedPlaceOutcome.merged]);
      expect(changes.updated.single.aliases, ['stalls']);
      expect(changes.aliasesDropped, 1);
    });

    test('nothing to add is unchanged', () {
      final known = place(1, 'Ashford Market', aliases: ['market']);
      final changes = apply(
        [
          imported('Ashford Market', aliases: ['market']),
        ],
        existing: [known],
      );
      expect(outcomes(changes), [ImportedPlaceOutcome.unchanged]);
      expect(changes.outcomes.single.placeId, known.id);
      expect(changes.unchanged, 1);
      expect(changes.rows, isEmpty);
    });
  });

  test('an invalid place is rejected and the rest are kept', () {
    final changes = apply([
      imported('   '),
      imported('N' * 201),
      imported('Saltgate Road'),
    ]);
    expect(outcomes(changes), [
      ImportedPlaceOutcome.rejected,
      ImportedPlaceOutcome.rejected,
      ImportedPlaceOutcome.created,
    ]);
    expect(changes.rejected, 2);
  });

  test('a source other than card or lorebook throws', () {
    expect(
      () => apply([imported('Market')], source: LocationSource.story),
      throwsArgumentError,
    );
  });
}
