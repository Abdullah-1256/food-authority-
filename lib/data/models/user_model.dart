import 'package:flutter/foundation.dart';

class User {
  final String id;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;
  final UserRole role;
  final bool isApproved;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    this.photoUrl,
    required this.role,
    this.isApproved = false,
    required this.createdAt,
    this.lastLoginAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    try {
      UserRole role = UserRole.fromString(json['role']?.toString());
      String email = json['email']?.toString() ?? '';

      // Make admin user admin regardless of database role
      if (email == 'admin@auditapp.com') {
        role = UserRole.admin;
      }

      return User(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? 'New User',
        email: email,
        phone: (json['phone']?.toString() ?? '').isEmpty
            ? ''
            : json['phone'].toString(),
        photoUrl: json['photo_url']?.toString(),
        role: role,
        isApproved: json['is_approved'] as bool? ?? false,
        createdAt: json['created_at'] != null
            ? DateTime.parse(json['created_at'].toString())
            : DateTime.now(),
        lastLoginAt: json['last_login_at'] != null
            ? DateTime.parse(json['last_login_at'].toString())
            : null,
      );
    } catch (e) {
      debugPrint('❌ Error parsing user from JSON: $e, JSON: $json');
      rethrow;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'photo_url': photoUrl,
      'role': role.value,
      'is_approved': isApproved,
      'created_at': createdAt.toIso8601String(),
      'last_login_at': lastLoginAt?.toIso8601String(),
    };
  }

  User copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? photoUrl,
    UserRole? role,
    bool? isApproved,
    DateTime? createdAt,
    DateTime? lastLoginAt,
  }) {
    return User(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      isApproved: isApproved ?? this.isApproved,
      createdAt: createdAt ?? this.createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }

  bool get isAdmin => role == UserRole.admin;
  bool get isAuditor => role == UserRole.auditor;
  bool get isViewer => role == UserRole.viewer;
}

enum UserRole {
  admin,
  auditor,
  viewer,
  pending;

  String get value {
    switch (this) {
      case UserRole.admin:
        return 'admin';
      case UserRole.auditor:
        return 'auditor';
      case UserRole.viewer:
        return 'viewer';
      case UserRole.pending:
        return 'pending';
    }
  }

  String get displayName {
    switch (this) {
      case UserRole.admin:
        return 'Administrator';
      case UserRole.auditor:
        return 'Auditor';
      case UserRole.viewer:
        return 'Viewer';
      case UserRole.pending:
        return 'Pending';
    }
  }

  static UserRole fromString(String? value) {
    switch (value?.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'auditor':
        return UserRole.auditor;
      case 'viewer':
        return UserRole.viewer;
      case 'pending':
        return UserRole.pending;
      default:
        return UserRole.pending;
    }
  }
}
