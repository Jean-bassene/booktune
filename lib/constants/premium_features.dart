/// Premium features constants - centralize all feature flags
class PremiumFeatures {
  // Playback features
  static const String playbackSpeed = 'playback_speed';
  static const String sleepTimer = 'sleep_timer';
  static const String ambientMixing = 'ambient_mixing';

  // Library features
  static const String unlimitedLibrary = 'unlimited_library';
  static const String advancedSearch = 'advanced_search';
  static const String customPlaylists = 'custom_playlists';

  // Export/Import features
  static const String exportLibrary = 'export_library';
  static const String importFromCloud = 'import_from_cloud';

  // Analytics features
  static const String detailedStats = 'detailed_stats';
  static const String listeningHistory = 'listening_history';

  // Get all feature keys
  static const List<String> allFeatures = [
    playbackSpeed,
    sleepTimer,
    ambientMixing,
    unlimitedLibrary,
    advancedSearch,
    customPlaylists,
    exportLibrary,
    importFromCloud,
    detailedStats,
    listeningHistory,
  ];
}

/// Limitation messages for features
class PremiumLimitations {
  static const Map<String, String> messages = {
    'playback_speed': 'Vitesses limitées à 1.0x en version gratuite',
    'sleep_timer': 'Minuteur d\'arrêt limité à 15 minutes',
    'ambient_mixing': 'Mixage d\'ambiance limité à 2 minutes',
    'unlimited_library': 'Limite de 100 livres en version gratuite',
    'advanced_search': 'Recherche avancée réservée aux abonnés',
    'custom_playlists': 'Maximum 3 playlists en version gratuite',
    'export_library': 'Export réservé aux abonnés Premium',
    'import_from_cloud': 'Import cloud réservé aux abonnés',
    'detailed_stats': 'Statistiques détaillées réservées aux abonnés',
    'listening_history': 'Historique complet réservé aux abonnés',
  };

  static String? getMessage(String featureKey) {
    return messages[featureKey];
  }
}
