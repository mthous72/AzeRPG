// The Places service (#349): what a reader may see of a campaign's places,
// as a tree, and what is known of one place.
import 'package:azerpg_client/engine/engine.dart';
import 'package:azerpg_client/screens/widgets/place_labels.dart';
import 'package:azerpg_client/services/engine_state_store.dart';
import 'package:azerpg_client/services/local_database.dart';
import 'package:azerpg_client/services/places/places_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/campaign_rows.dart';
import 'support/memory_database.dart';

const campaignId = 'c';

/// The ID of the [n]th test place.
String placeId(int n) =>
    '00000000-0000-4000-8000-${n.toString().padLeft(12, '0')}';

void main() {
  late MemoryDatabase database;
  late EngineStateStore state;
  late PlacesService places;
  var saved = 0;

  setUp(() async {
    database = MemoryDatabase();
    state = EngineStateStore(database);
    places = PlacesService(database);
    saved = 0;
    await saveCampaignRows(database, campaignId);
  });

  /// Saves a place, each one newer than the last.
  Future<Location> savePlace(
    String name, {
    bool visible = true,
    String discovery = LocationDiscovery.visited,
    String kind = LocationKind.other,
    Location? parent,
    List<Map<String, dynamic>> links = const [],
  }) async {
    saved++;
    final place = Location.validate({
      'id': placeId(saved),
      'name': name,
      'kind': kind,
      'source': LocationSource.card,
      'visibility': visible ? 'player' : 'director',
      'discovery': discovery,
      'parent_id': parent?.id,
      'links': links,
      'director_notes': 'Notes on $name.',
      'created_at': '2026-01-01T00:00:${saved.toString().padLeft(2, '0')}Z',
    });
    await state.saveLocation(campaignId, place);
    return place;
  }

  /// A turn row, as the turn store saves one, ending at [place].
  Future<void> turn(int sequence, {Location? place, String? input}) =>
      database.put('turns', 't$sequence', {
        'id': 't$sequence',
        'campaign_id': campaignId,
        'sequence': sequence,
        'player_input': input ?? 'act $sequence',
        'narration': 'Result $sequence.',
        if (place != null) 'location_id': place.id,
      });

  List<String> names(PlacesView view) =>
      [for (final item in view.places) item.place.name];

  group('list', () {
    test('an unknown campaign is reported', () async {
      await expectLater(
          places.load('no-such-campaign'),
          throwsA(isA<PlacesException>().having((error) => error.code, 'code',
              PlacesException.campaignNotFound)));
      await expectLater(
          places.details('no-such-campaign', placeId(1)),
          throwsA(isA<PlacesException>().having((error) => error.code, 'code',
              PlacesException.campaignNotFound)));
    });

    test('no places gives an empty list', () async {
      final view = await places.load(campaignId);
      expect(view.places, isEmpty);
      expect(view.grouped, isTrue);
      expect(view.director, isFalse);
    });

    test('hidden places are listed only for the director', () async {
      await savePlace('Harbour');
      await savePlace('Vault of Ashes', visible: false);

      expect(names(await places.load(campaignId)), ['Harbour']);
      final director = await places.load(campaignId, director: true);
      expect(names(director), ['Harbour', 'Vault of Ashes']);
      expect(director.director, isTrue);
    });

    test('parents come before their places, siblings oldest first', () async {
      final town = await savePlace('Town', kind: LocationKind.settlement);
      final coast = await savePlace('Coast', kind: LocationKind.region);
      await savePlace('Inn', parent: town);
      await savePlace('Mill', parent: town);
      await savePlace('Cove', parent: coast);

      final view = await places.load(campaignId);

      expect(names(view), ['Town', 'Inn', 'Mill', 'Coast', 'Cove']);
      expect([for (final item in view.places) item.depth], [0, 1, 1, 0, 1]);
      expect([for (final item in view.places) item.parentName],
          [null, 'Town', 'Town', null, 'Coast']);
    });

    test('a place under a hidden one is listed under the nearest shown one',
        () async {
      final town = await savePlace('Town');
      final keep = await savePlace('Keep', visible: false, parent: town);
      await savePlace('Cellar', parent: keep);
      final tower = await savePlace('Tower', visible: false);
      await savePlace('Attic', parent: tower);

      final view = await places.load(campaignId);
      expect(names(view), ['Town', 'Cellar', 'Attic']);
      expect([for (final item in view.places) item.depth], [0, 1, 0]);
      expect([for (final item in view.places) item.parentName],
          [null, 'Town', null]);

      final director = await places.load(campaignId, director: true);
      expect(names(director), ['Town', 'Keep', 'Cellar', 'Tower', 'Attic']);
      expect([for (final item in director.places) item.depth], [0, 1, 2, 0, 1]);
    });

    test('the current place is the latest turn\'s, when shown', () async {
      final harbour = await savePlace('Harbour');
      final vault = await savePlace('Vault', visible: false);
      await turn(1, place: harbour);

      var view = await places.load(campaignId);
      expect([for (final item in view.places) item.current], [true]);

      await turn(2, place: vault);
      view = await places.load(campaignId);
      expect([for (final item in view.places) item.current], [false]);
      view = await places.load(campaignId, director: true);
      expect([for (final item in view.places) item.current], [false, true]);
    });

    test('places that do not fit together are listed flat', () async {
      final town = await savePlace('Town');
      await savePlace('Inn', parent: town);
      // A second place of the same name, saved past the checks.
      await savePlace('town');

      final view = await places.load(campaignId);

      expect(view.grouped, isFalse);
      expect(names(view), ['Town', 'Inn', 'town']);
      expect([for (final item in view.places) item.depth], [0, 0, 0]);
      expect([for (final item in view.places) item.parentName],
          everyElement(isNull));
    });
  });

  group('details', () {
    test('a hidden place is not known to the player; an unknown ID to anyone',
        () async {
      final vault = await savePlace('Vault', visible: false);

      expect(await places.details(campaignId, vault.id), isNull);
      expect(
          (await places.details(campaignId, vault.id, director: true))!
              .place
              .name,
          'Vault');
      expect(await places.details(campaignId, placeId(99), director: true),
          isNull);
    });

    test('inside and contains name only shown places', () async {
      final coast = await savePlace('Coast');
      final town = await savePlace('Town', parent: coast);
      final keep = await savePlace('Keep', visible: false, parent: town);
      final cellar = await savePlace('Cellar', parent: keep);
      await savePlace('Inn', parent: town);

      final details = (await places.details(campaignId, town.id))!;
      expect([for (final place in details.inside) place.name], ['Coast']);
      expect([for (final place in details.contains) place.name],
          ['Cellar', 'Inn']);

      final inCellar = (await places.details(campaignId, cellar.id))!;
      expect(
          [for (final place in inCellar.inside) place.name], ['Town', 'Coast']);

      final forDirector =
          (await places.details(campaignId, town.id, director: true))!;
      expect([for (final place in forDirector.contains) place.name],
          ['Keep', 'Inn']);
    });

    test('routes read from either end, and skip hidden places', () async {
      final mill = await savePlace('Mill');
      final vault = await savePlace('Vault', visible: false);
      final village = await savePlace('Village', links: [
        {'to': mill.id, 'direction': 'north_east', 'distance': 'near'},
        {'to': vault.id, 'direction': 'south'},
      ]);

      final fromVillage = (await places.details(campaignId, village.id))!;
      expect([for (final route in fromVillage.routes) route.to.name], ['Mill']);
      expect(fromVillage.routes.single.direction, 'north_east');
      expect(fromVillage.routes.single.distance, 'near');

      final fromMill = (await places.details(campaignId, mill.id))!;
      expect(fromMill.routes.single.to.name, 'Village');
      expect(fromMill.routes.single.direction, 'south_west');
      expect(fromMill.routes.single.distance, 'near');

      final forDirector =
          (await places.details(campaignId, village.id, director: true))!;
      expect([for (final route in forDirector.routes) route.to.name],
          ['Mill', 'Vault']);
    });

    test('visits and entries come from the turns that ended there', () async {
      final harbour = await savePlace('Harbour');
      final inn = await savePlace('Inn');
      await turn(1, place: harbour, input: 'land');
      await turn(2, place: inn, input: 'drink');
      await turn(3, place: harbour, input: 'sail');
      await turn(4, place: harbour, input: 'wait');

      final details = (await places.details(campaignId, harbour.id))!;
      expect(details.firstVisit, 1);
      expect(details.lastVisit, 4);
      expect(details.current, isTrue);
      expect([for (final item in details.entries) item.sequence], [1, 3, 4]);
      expect([for (final item in details.entries) item.title],
          ['Turn: land', 'Turn: sail', 'Turn: wait']);
      expect(details.entries.map((item) => item.placeId),
          everyElement(harbour.id));

      final atInn = (await places.details(campaignId, inn.id))!;
      expect(atInn.current, isFalse);
      expect([atInn.firstVisit, atInn.lastVisit], [2, 2]);
    });

    test('a place no turn ended at has no visits', () async {
      final harbour = await savePlace('Harbour');
      await turn(1);

      final details = (await places.details(campaignId, harbour.id))!;
      expect(details.firstVisit, isNull);
      expect(details.lastVisit, isNull);
      expect(details.entries, isEmpty);
      expect(details.current, isFalse);
    });

    test('a journal that cannot be read gives no entries', () async {
      final harbour = await savePlace('Harbour');
      await turn(1, place: harbour);
      await database.put(EngineTables.journalEntries, 'bad', {
        'id': 'bad',
        'campaign_id': campaignId,
        'turn_id': 't1',
        'title': '',
      });

      final details = (await places.details(campaignId, harbour.id))!;
      expect(details.entries, isEmpty);
      expect(details.firstVisit, 1);
    });

    test('places that do not fit together have no routes or parents', () async {
      final mill = await savePlace('Mill');
      final town = await savePlace('Town', links: [
        {'to': mill.id, 'direction': 'north'},
      ]);
      final inn = await savePlace('Inn', parent: town);
      await savePlace('mill');

      final details = (await places.details(campaignId, town.id))!;
      expect(details.grouped, isFalse);
      expect(details.routes, isEmpty);
      expect(details.contains, isEmpty);
      expect((await places.details(campaignId, inn.id))!.inside, isEmpty);
    });
  });

  group('journal items', () {
    test('keep the place ID, even of a hidden place', () async {
      final vault = await savePlace('Vault', visible: false);
      await turn(1, place: vault);
      await turn(2);

      final details =
          (await places.details(campaignId, vault.id, director: true))!;
      expect(details.entries.single.placeId, vault.id);
      expect(details.entries.single.placeName, isNull);
    });
  });

  group('labels', () {
    test('kinds, building types, directions and distances read as words', () {
      expect(placeKindLabel(LocationKind.building, BuildingType.inn), 'Inn');
      expect(placeKindLabel(LocationKind.building, null), 'Building');
      expect(placeKindLabel(LocationKind.settlement, null), 'Settlement');
      expect(placeKindLabel('unknown', null), 'Place');
      expect(routeLabel('north_east', 'near'), 'North-east, near');
      expect(routeLabel(null, LinkDistance.far), 'Far');
      expect(routeLabel(null, LinkDistance.medium), 'A fair way');
      expect(routeLabel('south', null), 'South');
      expect(routeLabel(null, null), 'Direction not known');
    });
  });
}
