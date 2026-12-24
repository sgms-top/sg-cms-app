import '../core/utils/localized_text.dart';
import '../core/utils/url_helper.dart';

class UserModel {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? jobTitle;
  final String? avatarUrl;
  final String? roleName;
  final List<String> permissions;
  final bool twoFactorEnabled;

  UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.jobTitle,
    this.avatarUrl,
    this.roleName,
    required this.permissions,
    this.twoFactorEnabled = false,
  });

  bool get hasFullAccess => permissions.contains('*');

  bool hasPermission(String slug) {
    if (hasFullAccess) return true;
    return permissions.contains(slug);
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    String? role;
    if (json['role'] is Map) {
      final roleMap = json['role'] as Map;
      role = LocalizedText.resolve(roleMap['name']) ??
          LocalizedText.resolve(roleMap['title']) ??
          LocalizedText.resolve(roleMap);
    } else if (json['role'] != null) {
      role = LocalizedText.resolve(json['role']);
    }

    final rawPerms = json['permissions'];
    final List<String> perms = [];
    if (rawPerms is List) {
      for (final p in rawPerms) {
        if (p is String) {
          perms.add(p);
        } else if (p is Map && p['slug'] != null) {
          perms.add(p['slug'].toString());
        }
      }
    }

    return UserModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString(),
      jobTitle: LocalizedText.resolve(json['job_title']),
      avatarUrl: UrlHelper.resolve(
        json['avatar_url'] ?? json['avatar'],
        assumeStorage: true,
      ),
      roleName: role,
      permissions: perms,
      twoFactorEnabled: json['two_factor_enabled'] == true ||
          json['two_factor_enabled'] == 1,
    );
  }
}

class SessionItem {
  final String id;
  final String type;
  final String name;
  final String? ipAddress;
  final bool isMobile;
  final String? lastUsedAt;
  final String? createdAt;
  final bool isCurrent;

  SessionItem({
    required this.id,
    required this.type,
    required this.name,
    this.ipAddress,
    required this.isMobile,
    this.lastUsedAt,
    this.createdAt,
    required this.isCurrent,
  });

  factory SessionItem.fromJson(Map<String, dynamic> json) {
    final type = json['type']?.toString().toLowerCase() ?? 'app';
    return SessionItem(
      id: json['id']?.toString() ?? '',
      type: type,
      name: json['name']?.toString() ?? 'Unknown Device',
      ipAddress: json['ip_address']?.toString(),
      isMobile: json['is_mobile'] != null
          ? (json['is_mobile'] == true || json['is_mobile'] == 1)
          : type == 'app',
      lastUsedAt: json['last_used_at']?.toString(),
      createdAt: json['created_at']?.toString(),
      isCurrent: json['is_current'] == true || json['current'] == true,
    );
  }
}
