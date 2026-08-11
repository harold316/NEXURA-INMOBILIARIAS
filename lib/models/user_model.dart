import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

import 'enums.dart';

/// Modelo de usuario de la colección `users`.
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    this.phone = '',
    this.whatsapp = '',
    this.photoUrl = '',
    this.isActive = true,
    this.fcmTokens = const [],
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String phone;
  final String whatsapp;
  final String photoUrl;
  final bool isActive;
  final List<String> fcmTokens;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAdmin => role == UserRole.admin;
  bool get isAgent => role == UserRole.agent;
  bool get isClient => role == UserRole.user;

  factory AppUser.fromMap(Map<String, dynamic> map, String id) {
    return AppUser(
      id: id,
      email: map['email'] as String? ?? '',
      name: map['name'] as String? ?? '',
      role: UserRole.fromString(map['role'] as String?),
      phone: map['phone'] as String? ?? '',
      whatsapp: map['whatsapp'] as String? ?? '',
      photoUrl: map['photoUrl'] as String? ?? '',
      isActive: map['isActive'] as bool? ?? true,
      fcmTokens: List<String>.from(map['fcmTokens'] as List? ?? const []),
      createdAt: _toDate(map['createdAt']),
      updatedAt: _toDate(map['updatedAt']),
    );
  }

  factory AppUser.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    return AppUser.fromMap(doc.data() ?? {}, doc.id);
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'name': name,
      'role': role.name,
      'phone': phone,
      'whatsapp': whatsapp,
      'photoUrl': photoUrl,
      'isActive': isActive,
      'fcmTokens': fcmTokens,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  AppUser copyWith({
    String? id,
    String? email,
    String? name,
    UserRole? role,
    String? phone,
    String? whatsapp,
    String? photoUrl,
    bool? isActive,
    List<String>? fcmTokens,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AppUser(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      whatsapp: whatsapp ?? this.whatsapp,
      photoUrl: photoUrl ?? this.photoUrl,
      isActive: isActive ?? this.isActive,
      fcmTokens: fcmTokens ?? this.fcmTokens,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static DateTime? _toDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  @override
  List<Object?> get props => [id, email, name, role, phone, isActive];
}
