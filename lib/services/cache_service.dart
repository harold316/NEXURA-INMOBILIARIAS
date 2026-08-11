import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants/app_constants.dart';
import '../models/property_model.dart';

/// Cache local con SharedPreferences (TTL configurable).
class CacheService {
  CacheService(this._prefs);

  final SharedPreferences _prefs;

  Future<void> saveProperties(String key, List<Property> items) async {
    final payload = {
      'ts': DateTime.now().millisecondsSinceEpoch,
      'data': items.map((e) => {'id': e.id, ...e.toMap(isUpdate: true)}).toList(),
    };
    // Limpiar FieldValue no serializables: usamos mapa limpio
    final clean = items
        .map(
          (e) => {
            'id': e.id,
            'title': e.title,
            'description': e.description,
            'type': e.type.name,
            'operation': e.operation.name,
            'price': e.price,
            'currency': e.currency.name,
            'city': e.city,
            'zone': e.zone,
            'address': e.address,
            'latitude': e.latitude,
            'longitude': e.longitude,
            'landArea': e.landArea,
            'builtArea': e.builtArea,
            'bedrooms': e.bedrooms,
            'bathrooms': e.bathrooms,
            'hasGarage': e.hasGarage,
            'hasPool': e.hasPool,
            'hasGarden': e.hasGarden,
            'yearBuilt': e.yearBuilt,
            'status': e.status.name,
            'photos': e.photos,
            'videoUrl': e.videoUrl,
            'agentId': e.agentId,
            'agentName': e.agentName,
            'agentPhone': e.agentPhone,
            'agentWhatsapp': e.agentWhatsapp,
            'isFeatured': e.isFeatured,
            'isApproved': e.isApproved,
            'views': e.views,
          },
        )
        .toList();
    await _prefs.setString(
      key,
      jsonEncode({'ts': payload['ts'], 'data': clean}),
    );
  }

  List<Property>? getProperties(String key, {Duration ttl = AppConstants.cacheTtl}) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final ts = map['ts'] as int? ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - ts;
      if (age > ttl.inMilliseconds) return null;
      final list = map['data'] as List<dynamic>? ?? [];
      return list
          .map((e) => Property.fromMap(Map<String, dynamic>.from(e as Map), e['id'] as String))
          .toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveThemeMode(String mode) =>
      _prefs.setString(AppConstants.themeModeKey, mode);

  String? getThemeMode() => _prefs.getString(AppConstants.themeModeKey);

  Future<void> addRecentSearch(String query) async {
    final list = _prefs.getStringList(AppConstants.recentSearchesKey) ?? [];
    list.remove(query);
    list.insert(0, query);
    await _prefs.setStringList(
      AppConstants.recentSearchesKey,
      list.take(8).toList(),
    );
  }

  List<String> getRecentSearches() =>
      _prefs.getStringList(AppConstants.recentSearchesKey) ?? [];

  Future<void> clearKey(String key) => _prefs.remove(key);
}
