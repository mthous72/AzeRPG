class LocalDatabase {
  const LocalDatabase._();

  static Future<LocalDatabase> open() async => const LocalDatabase._();

  Future<void> close() async {}
}
