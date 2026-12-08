class LocalDatabase {
  const LocalDatabase._();

  static LocalDatabase? current;

  static Future<LocalDatabase> open() async => const LocalDatabase._();

  Future<void> close() async {}

  Future<void> put(
      String table, String id, Map<String, dynamic> payload) async {}

  Future<List<Map<String, dynamic>>> list(String table) async => [];
}
