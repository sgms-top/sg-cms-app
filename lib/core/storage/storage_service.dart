import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_storage/get_storage.dart';
import '../constants/app_constants.dart';

class StorageService {
  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  final GetStorage _box = GetStorage();

  Future<void> init() async {
    await GetStorage.init();
  }

  Future<void> saveToken(String token) async {
    await _secureStorage.write(key: AppConstants.tokenKey, value: token);
  }

  Future<String?> getToken() async {
    return _secureStorage.read(key: AppConstants.tokenKey);
  }

  Future<void> clearToken() async {
    await _secureStorage.delete(key: AppConstants.tokenKey);
  }

  Future<void> saveLanguageCode(String code) async {
    await _box.write(AppConstants.languageCodeKey, code);
  }

  String? getLanguageCode() {
    return _box.read<String>(AppConstants.languageCodeKey);
  }

  Future<void> saveLanguageDirection(String direction) async {
    await _box.write('language_direction', direction);
  }

  String? getLanguageDirection() {
    return _box.read<String>('language_direction');
  }

  Future<void> saveBrandingCache(Map<String, dynamic> brandingJson) async {
    await _box.write('cached_branding', brandingJson);
  }

  Map<String, dynamic>? getBrandingCache() {
    final raw = _box.read('cached_branding');
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    return null;
  }

  Future<void> saveThemeMode(String mode) async {
    await _box.write(AppConstants.themeModeKey, mode);
  }

  String getThemeMode() {
    return _box.read<String>(AppConstants.themeModeKey) ?? 'system';
  }

  Future<void> saveBaseUrl(String url) async {
    await _box.write(AppConstants.customBaseUrlKey, url);
  }

  String getBaseUrl() {
    final custom = _box.read<String>(AppConstants.customBaseUrlKey);
    if (custom != null && custom.trim().isNotEmpty) {
      return custom.trim();
    }
    return AppConstants.defaultBaseUrl;
  }

  DateTime? getTaskChatSeenAt(String taskId) {
    final raw = _box.read<String>('task_chat_seen_$taskId');
    if (raw == null || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> markTaskChatSeen(String taskId, {String? latestMessageAt}) async {
    final now = DateTime.now().toUtc();
    DateTime mark = now;
    if (latestMessageAt != null && latestMessageAt.isNotEmpty) {
      final parsed = DateTime.tryParse(latestMessageAt)?.toUtc();
      if (parsed != null && parsed.isAfter(mark)) {
        mark = parsed;
      }
    }
    await _box.write('task_chat_seen_$taskId', mark.toIso8601String());
  }

  bool isBiometricLockEnabled() {
    return _box.read<bool>('biometric_lock_enabled') ?? false;
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    await _box.write('biometric_lock_enabled', enabled);
  }
}
