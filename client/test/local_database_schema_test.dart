import 'package:azerpg_client/services/local_database_io.dart';
import 'package:azerpg_client/services/local_database_migrations.dart';
import 'package:azerpg_client/services/portable/campaign_porter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the migration list ends at the schema version, in order', () {
    final versions = [
      for (final step in LocalDatabaseSchema.migrations) step.version,
    ];
    expect(versions.last, LocalDatabase.schemaVersion);
    expect(versions, [for (var v = 2; v <= versions.last; v++) v]);
  });

  test('a bundle records the database schema version', () {
    expect(CampaignPorter.databaseSchema, LocalDatabase.schemaVersion);
  });
}
