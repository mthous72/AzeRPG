import '../local_database_api.dart';

/// The providers a player starts with on the Providers page (#1057), and
/// lists under "Suggested": no card, and a key in a minute (#449). Not Groq
/// since #1164: its limit of tokens a minute is tight for a story.
const recommendedProviderIds = ['google-ai-studio', 'openrouter'];

/// Which providers this device's player added to **My providers** (#1057).
/// A provider with a key, or used for stories, is listed whatever is here.
class MyProvidersStore {
  MyProvidersStore(this._database);

  final LocalDatabaseApi _database;

  /// The settings key. Global, not per campaign.
  static const key = 'my_providers';

  /// The chosen IDs, or null before any choice (the suggested ones then).
  Future<Set<String>?> load() async {
    final stored = await _database.getSetting<Object>(key);
    return stored is List ? {...stored.whereType<String>()} : null;
  }

  Future<void> save(Set<String> ids) =>
      _database.putSetting(key, ids.toList()..sort());
}
