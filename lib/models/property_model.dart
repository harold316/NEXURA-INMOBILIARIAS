import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'enums.dart';

/// Modelo completo de propiedad inmobiliaria.
class Property extends Equatable {
  const Property({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.operation,
    required this.price,
    required this.currency,
    required this.city,
    required this.zone,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.agentId,
    this.agentName = '',
    this.agentPhone = '',
    this.agentWhatsapp = '',
    this.landArea = 0,
    this.builtArea = 0,
    this.bedrooms = 0,
    this.bathrooms = 0,
    this.hasGarage = false,
    this.hasPool = false,
    this.hasGarden = false,
    this.yearBuilt,
    this.status = PropertyStatus.pendiente,
    this.photos = const [],
    this.videoUrl,
    this.publishedAt,
    this.updatedAt,
    this.isFeatured = false,
    this.isApproved = false,
    this.views = 0,
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final PropertyType type;
  final PropertyOperation operation;
  final double price;
  final Currency currency;
  final String city;
  final String zone;
  final String address;
  final double latitude;
  final double longitude;
  final double landArea;
  final double builtArea;
  final int bedrooms;
  final int bathrooms;
  final bool hasGarage;
  final bool hasPool;
  final bool hasGarden;
  final int? yearBuilt;
  final PropertyStatus status;
  final List<String> photos;
  final String? videoUrl;
  final DateTime? publishedAt;
  final DateTime? updatedAt;
  final DateTime? createdAt;
  final String agentId;
  final String agentName;
  final String agentPhone;
  final String agentWhatsapp;
  final bool isFeatured;
  final bool isApproved;
  final int views;

  String get coverPhoto => photos.isNotEmpty ? photos.first : '';

  String get formattedPrice {
    final symbol = currency.symbol;
    final value = price.toStringAsFixed(price.truncateToDouble() == price ? 0 : 2);
    return '$symbol $value';
  }

  String get locationLabel => '$zone, $city';

  bool get isVisibleToPublic => isApproved && status.isPublic;

  factory Property.fromMap(Map<String, dynamic> map, String id) {
    return Property(
      id: id,
      title: map['title'] as String? ?? '',
      description: map['description'] as String? ?? '',
      type: PropertyType.fromString(map['type'] as String?),
      operation: PropertyOperation.fromString(map['operation'] as String?),
      price: (map['price'] as num?)?.toDouble() ?? 0,
      currency: Currency.fromString(map['currency'] as String?),
      city: map['city'] as String? ?? '',
      zone: map['zone'] as String? ?? '',
      address: map['address'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0,
      landArea: (map['landArea'] as num?)?.toDouble() ?? 0,
      builtArea: (map['builtArea'] as num?)?.toDouble() ?? 0,
      bedrooms: map['bedrooms'] as int? ?? 0,
      bathrooms: map['bathrooms'] as int? ?? 0,
      hasGarage: map['hasGarage'] as bool? ?? false,
      hasPool: map['hasPool'] as bool? ?? false,
      hasGarden: map['hasGarden'] as bool? ?? false,
      yearBuilt: map['yearBuilt'] as int?,
      status: PropertyStatus.fromString(map['status'] as String?),
      photos: List<String>.from(map['photos'] as List? ?? const []),
      videoUrl: map['videoUrl'] as String?,
      publishedAt: _toDate(map['publishedAt']),
      updatedAt: _toDate(map['updatedAt']),
      createdAt: _toDate(map['createdAt']),
      agentId: map['agentId'] as String? ?? '',
      agentName: map['agentName'] as String? ?? '',
      agentPhone: map['agentPhone'] as String? ?? '',
      agentWhatsapp: map['agentWhatsapp'] as String? ?? '',
      isFeatured: map['isFeatured'] as bool? ?? false,
      isApproved: map['isApproved'] as bool? ?? false,
      views: map['views'] as int? ?? 0,
    );
  }

  factory Property.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Property.fromMap(doc.data() ?? {}, doc.id);
  }

  Map<String, dynamic> toMap({bool isUpdate = false}) {
    return {
      'title': title,
      'description': description,
      'type': type.name,
      'operation': operation.name,
      'price': price,
      'currency': currency.name,
      'city': city,
      'zone': zone,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      'landArea': landArea,
      'builtArea': builtArea,
      'bedrooms': bedrooms,
      'bathrooms': bathrooms,
      'hasGarage': hasGarage,
      'hasPool': hasPool,
      'hasGarden': hasGarden,
      'yearBuilt': yearBuilt,
      'status': status.name,
      'photos': photos,
      'videoUrl': videoUrl,
      'publishedAt': publishedAt != null
          ? Timestamp.fromDate(publishedAt!)
          : (isUpdate ? null : FieldValue.serverTimestamp()),
      'updatedAt': FieldValue.serverTimestamp(),
      if (!isUpdate) 'createdAt': FieldValue.serverTimestamp(),
      'agentId': agentId,
      'agentName': agentName,
      'agentPhone': agentPhone,
      'agentWhatsapp': agentWhatsapp,
      'isFeatured': isFeatured,
      'isApproved': isApproved,
      'views': views,
      // Campos denormalizados para búsqueda / filtros
      'titleLower': title.toLowerCase(),
      'cityLower': city.toLowerCase(),
      'zoneLower': zone.toLowerCase(),
      'searchKeywords': _buildKeywords(),
    }..removeWhere((_, v) => v == null);
  }

  List<String> _buildKeywords() {
    final raw = '$title $city $zone $address ${type.label} ${operation.label}'
        .toLowerCase()
        .split(RegExp(r'\s+'));
    return raw.where((e) => e.length > 2).toSet().toList();
  }

  Property copyWith({
    String? id,
    String? title,
    String? description,
    PropertyType? type,
    PropertyOperation? operation,
    double? price,
    Currency? currency,
    String? city,
    String? zone,
    String? address,
    double? latitude,
    double? longitude,
    double? landArea,
    double? builtArea,
    int? bedrooms,
    int? bathrooms,
    bool? hasGarage,
    bool? hasPool,
    bool? hasGarden,
    int? yearBuilt,
    PropertyStatus? status,
    List<String>? photos,
    String? videoUrl,
    DateTime? publishedAt,
    DateTime? updatedAt,
    DateTime? createdAt,
    String? agentId,
    String? agentName,
    String? agentPhone,
    String? agentWhatsapp,
    bool? isFeatured,
    bool? isApproved,
    int? views,
  }) {
    return Property(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      operation: operation ?? this.operation,
      price: price ?? this.price,
      currency: currency ?? this.currency,
      city: city ?? this.city,
      zone: zone ?? this.zone,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      landArea: landArea ?? this.landArea,
      builtArea: builtArea ?? this.builtArea,
      bedrooms: bedrooms ?? this.bedrooms,
      bathrooms: bathrooms ?? this.bathrooms,
      hasGarage: hasGarage ?? this.hasGarage,
      hasPool: hasPool ?? this.hasPool,
      hasGarden: hasGarden ?? this.hasGarden,
      yearBuilt: yearBuilt ?? this.yearBuilt,
      status: status ?? this.status,
      photos: photos ?? this.photos,
      videoUrl: videoUrl ?? this.videoUrl,
      publishedAt: publishedAt ?? this.publishedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdAt: createdAt ?? this.createdAt,
      agentId: agentId ?? this.agentId,
      agentName: agentName ?? this.agentName,
      agentPhone: agentPhone ?? this.agentPhone,
      agentWhatsapp: agentWhatsapp ?? this.agentWhatsapp,
      isFeatured: isFeatured ?? this.isFeatured,
      isApproved: isApproved ?? this.isApproved,
      views: views ?? this.views,
    );
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  @override
  List<Object?> get props => [id, title, price, status, photos, views, isFeatured];
}

/// Filtros del buscador avanzado.
class PropertyFilters extends Equatable {
  const PropertyFilters({
    this.query,
    this.city,
    this.zone,
    this.minPrice,
    this.maxPrice,
    this.operation,
    this.type,
    this.minBedrooms,
    this.minBathrooms,
    this.hasGarage,
    this.hasPool,
    this.minArea,
    this.maxArea,
    this.status,
    this.onlyFeatured = false,
    this.agentId,
  });

  final String? query;
  final String? city;
  final String? zone;
  final double? minPrice;
  final double? maxPrice;
  final PropertyOperation? operation;
  final PropertyType? type;
  final int? minBedrooms;
  final int? minBathrooms;
  final bool? hasGarage;
  final bool? hasPool;
  final double? minArea;
  final double? maxArea;
  final PropertyStatus? status;
  final bool onlyFeatured;
  final String? agentId;

  bool get isEmpty =>
      (query == null || query!.isEmpty) &&
      city == null &&
      zone == null &&
      minPrice == null &&
      maxPrice == null &&
      operation == null &&
      type == null &&
      minBedrooms == null &&
      minBathrooms == null &&
      hasGarage == null &&
      hasPool == null &&
      minArea == null &&
      maxArea == null &&
      status == null &&
      !onlyFeatured &&
      agentId == null;

  PropertyFilters copyWith({
    String? query,
    String? city,
    String? zone,
    double? minPrice,
    double? maxPrice,
    PropertyOperation? operation,
    PropertyType? type,
    int? minBedrooms,
    int? minBathrooms,
    bool? hasGarage,
    bool? hasPool,
    double? minArea,
    double? maxArea,
    PropertyStatus? status,
    bool? onlyFeatured,
    String? agentId,
    bool clearCity = false,
    bool clearZone = false,
    bool clearOperation = false,
    bool clearType = false,
  }) {
    return PropertyFilters(
      query: query ?? this.query,
      city: clearCity ? null : (city ?? this.city),
      zone: clearZone ? null : (zone ?? this.zone),
      minPrice: minPrice ?? this.minPrice,
      maxPrice: maxPrice ?? this.maxPrice,
      operation: clearOperation ? null : (operation ?? this.operation),
      type: clearType ? null : (type ?? this.type),
      minBedrooms: minBedrooms ?? this.minBedrooms,
      minBathrooms: minBathrooms ?? this.minBathrooms,
      hasGarage: hasGarage ?? this.hasGarage,
      hasPool: hasPool ?? this.hasPool,
      minArea: minArea ?? this.minArea,
      maxArea: maxArea ?? this.maxArea,
      status: status ?? this.status,
      onlyFeatured: onlyFeatured ?? this.onlyFeatured,
      agentId: agentId ?? this.agentId,
    );
  }

  @override
  List<Object?> get props => [
        query,
        city,
        zone,
        minPrice,
        maxPrice,
        operation,
        type,
        minBedrooms,
        minBathrooms,
        hasGarage,
        hasPool,
        minArea,
        maxArea,
        status,
        onlyFeatured,
        agentId,
      ];
}

/// Resultado paginado de Firestore.
class PaginatedProperties {
  const PaginatedProperties({
    required this.items,
    this.lastDocument,
    this.hasMore = false,
  });

  final List<Property> items;
  final DocumentSnapshot? lastDocument;
  final bool hasMore;
}
