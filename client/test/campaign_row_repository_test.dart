import 'package:azerpg_client/services/campaigns/campaign_row_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/memory_database.dart';

void main() {
  late MemoryDatabase database;
  late CampaignRowRepository rows;

  setUp(() async {
    database = MemoryDatabase();
    rows = CampaignRowRepository(database);
    await database.put('campaigns', 'c1', {'id': 'c1', 'title': 'One'});
  });

  test('update stores the changed row and returns it', () async {
    final updated = await rows.update(
      'c1',
      (row) => {...row, 'title': 'Two'},
      notFound: () => StateError('missing'),
    );
    expect(updated?['title'], 'Two');
    expect((await rows.get('c1'))?['title'], 'Two');
  });

  test('update stores nothing when the change returns null', () async {
    final updated = await rows.update(
      'c1',
      (row) => null,
      notFound: () => StateError('missing'),
    );
    expect(updated, isNull);
    expect((await rows.get('c1'))?['title'], 'One');
  });

  test('update throws what notFound makes for a missing campaign', () {
    expect(
      rows.update('nope', (row) => row, notFound: () => StateError('gone')),
      throwsA(isA<StateError>()),
    );
  });

  test('a change that throws writes nothing', () async {
    await expectLater(
      rows.update(
        'c1',
        (row) => throw StateError('bad'),
        notFound: () => StateError('missing'),
      ),
      throwsA(isA<StateError>()),
    );
    expect((await rows.get('c1'))?['title'], 'One');
  });

  test('alsoWrite rows are saved with the campaign row', () async {
    await rows.update(
      'c1',
      (row) => {...row, 'title': 'Two'},
      notFound: () => StateError('missing'),
      alsoWrite: (_) => [
        (table: 'campaigns', id: 'c2', payload: {'id': 'c2'}),
      ],
    );
    expect(await rows.get('c2'), {'id': 'c2'});
  });

  test(
    'simultaneous updates, even from two repositories, are not lost',
    () async {
      final other = CampaignRowRepository(database);
      await Future.wait([
        for (var i = 0; i < 10; i++)
          (i.isEven ? rows : other).update('c1', (row) async {
            await Future<void>.delayed(Duration.zero);
            return {...row, 'n': (row['n'] as int? ?? 0) + 1};
          }, notFound: () => StateError('missing')),
      ]);
      expect((await rows.get('c1'))?['n'], 10);
    },
  );
}
