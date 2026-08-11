import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Favorito: relación usuario ↔ propiedad.
class Favorite extends Equatable {
  const Favorite({
    required this.id,
    required this.userId,
    required this.propertyId,
    this.createdAt,
  });

  final String id;
  final String userId;
  final String propertyId;
  final DateTime? createdAt;

  factory Favorite.fromMap(Map<String, dynamic> map, String id) {
    return Favorite(
      id: id,
      userId: map['userId'] as String? ?? '',
      propertyId: map['propertyId'] as String? ?? '',
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  factory Favorite.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return Favorite.fromMap(doc.data() ?? {}, doc.id);
  }

  Map<String, dynamic> toMap() => {
        'userId': userId,
        'propertyId': propertyId,
        'createdAt': FieldValue.serverTimestamp(),
      };

  @override
  List<Object?> get props => [id, userId, propertyId];
}

/// Mensaje / consulta sobre una propiedad.
class AppMessage extends Equatable {
  const AppMessage({
    required this.id,
    required this.propertyId,
    required this.propertyTitle,
    required this.senderId,
    required this.senderName,
    required this.senderEmail,
    required this.receiverId,
    required this.content,
    this.senderPhone = '',
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String propertyId;
  final String propertyTitle;
  final String senderId;
  final String senderName;
  final String senderEmail;
  final String senderPhone;
  final String receiverId;
  final String content;
  final bool isRead;
  final DateTime? createdAt;

  factory AppMessage.fromMap(Map<String, dynamic> map, String id) {
    return AppMessage(
      id: id,
      propertyId: map['propertyId'] as String? ?? '',
      propertyTitle: map['propertyTitle'] as String? ?? '',
      senderId: map['senderId'] as String? ?? '',
      senderName: map['senderName'] as String? ?? '',
      senderEmail: map['senderEmail'] as String? ?? '',
      senderPhone: map['senderPhone'] as String? ?? '',
      receiverId: map['receiverId'] as String? ?? '',
      content: map['content'] as String? ?? '',
      isRead: map['isRead'] as bool? ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  factory AppMessage.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AppMessage.fromMap(doc.data() ?? {}, doc.id);
  }

  Map<String, dynamic> toMap() => {
        'propertyId': propertyId,
        'propertyTitle': propertyTitle,
        'senderId': senderId,
        'senderName': senderName,
        'senderEmail': senderEmail,
        'senderPhone': senderPhone,
        'receiverId': receiverId,
        'content': content,
        'isRead': isRead,
        'createdAt': FieldValue.serverTimestamp(),
      };

  AppMessage copyWith({
    String? id,
    String? propertyId,
    String? propertyTitle,
    String? senderId,
    String? senderName,
    String? senderEmail,
    String? senderPhone,
    String? receiverId,
    String? content,
    bool? isRead,
    DateTime? createdAt,
  }) {
    return AppMessage(
      id: id ?? this.id,
      propertyId: propertyId ?? this.propertyId,
      propertyTitle: propertyTitle ?? this.propertyTitle,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      senderEmail: senderEmail ?? this.senderEmail,
      senderPhone: senderPhone ?? this.senderPhone,
      receiverId: receiverId ?? this.receiverId,
      content: content ?? this.content,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [id, propertyId, senderId, receiverId, isRead];
}

/// Notificación in-app / push.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    this.userId,
    this.propertyId,
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String type;
  final String? userId;
  final String? propertyId;
  final bool isRead;
  final DateTime? createdAt;

  factory AppNotification.fromMap(Map<String, dynamic> map, String id) {
    return AppNotification(
      id: id,
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      type: map['type'] as String? ?? 'general',
      userId: map['userId'] as String?,
      propertyId: map['propertyId'] as String?,
      isRead: map['isRead'] as bool? ?? false,
      createdAt: map['createdAt'] is Timestamp
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
    );
  }

  factory AppNotification.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return AppNotification.fromMap(doc.data() ?? {}, doc.id);
  }

  Map<String, dynamic> toMap() => {
        'title': title,
        'body': body,
        'type': type,
        'userId': userId,
        'propertyId': propertyId,
        'isRead': isRead,
        'createdAt': FieldValue.serverTimestamp(),
      };

  @override
  List<Object?> get props => [id, title, type, isRead];
}

/// Banner del home.
class BannerItem extends Equatable {
  const BannerItem({
    required this.id,
    required this.title,
    required this.imageUrl,
    this.subtitle = '',
    this.linkPropertyId,
    this.isActive = true,
    this.order = 0,
  });

  final String id;
  final String title;
  final String subtitle;
  final String imageUrl;
  final String? linkPropertyId;
  final bool isActive;
  final int order;

  factory BannerItem.fromMap(Map<String, dynamic> map, String id) {
    return BannerItem(
      id: id,
      title: map['title'] as String? ?? '',
      subtitle: map['subtitle'] as String? ?? '',
      imageUrl: map['imageUrl'] as String? ?? '',
      linkPropertyId: map['linkPropertyId'] as String?,
      isActive: map['isActive'] as bool? ?? true,
      order: map['order'] as int? ?? 0,
    );
  }

  factory BannerItem.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return BannerItem.fromMap(doc.data() ?? {}, doc.id);
  }

  @override
  List<Object?> get props => [id, title, imageUrl, order];
}

/// Estadísticas del dashboard admin.
class DashboardStats extends Equatable {
  const DashboardStats({
    this.totalProperties = 0,
    this.totalUsers = 0,
    this.totalAgents = 0,
    this.available = 0,
    this.sold = 0,
    this.rented = 0,
    this.reserved = 0,
    this.pending = 0,
    this.featured = 0,
  });

  final int totalProperties;
  final int totalUsers;
  final int totalAgents;
  final int available;
  final int sold;
  final int rented;
  final int reserved;
  final int pending;
  final int featured;

  @override
  List<Object?> get props => [
        totalProperties,
        totalUsers,
        totalAgents,
        available,
        sold,
        rented,
        reserved,
        pending,
        featured,
      ];
}
