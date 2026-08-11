/// Constantes globales de la aplicación NEXURA.
class AppConstants {
  AppConstants._();

  static const String appName = 'NEXURA';
  static const String appTagline = 'Tu próxima propiedad, más cerca';

  /// Colecciones Firestore
  static const String usersCollection = 'users';
  static const String propertiesCollection = 'properties';
  static const String favoritesCollection = 'favorites';
  static const String messagesCollection = 'messages';
  static const String notificationsCollection = 'notifications';
  static const String bannersCollection = 'banners';

  /// Storage paths
  static const String propertyImagesPath = 'properties/images';
  static const String propertyVideosPath = 'properties/videos';
  static const String userAvatarsPath = 'users/avatars';

  /// Paginación
  static const int pageSize = 12;

  /// Cache
  static const Duration cacheTtl = Duration(minutes: 15);

  /// WhatsApp business por defecto (reemplazar en producción)
  static const String defaultWhatsApp = '59170000000';
  static const String defaultPhone = '+59170000000';

  /// SharedPreferences keys
  static const String themeModeKey = 'theme_mode';
  static const String recentSearchesKey = 'recent_searches';
  static const String cachedPropertiesKey = 'cached_properties';
}
