import 'package:azerpg_client/services/settings/advanced_features_store.dart';

import 'memory_database.dart';

/// [database], or a new one, with Advanced features on: the full app, as it
/// was before simple mode (#430). Pump once after building the app so the
/// home has read it.
MemoryDatabase withAdvancedFeatures([MemoryDatabase? database]) =>
    (database ?? MemoryDatabase())..settings[AdvancedFeaturesStore.key] = true;
