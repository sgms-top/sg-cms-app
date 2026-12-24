import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../network/api_client.dart';

class FcmService {
  static final FcmService _instance = FcmService._internal();
  factory FcmService() => _instance;
  FcmService._internal();

  final ApiClient _api = ApiClient();

  bool _initialized = false;
  String? _lastRegisteredToken;
  String _lastLocale = 'en';
  String _lastDeviceName = 'SG APP';

  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _openedAppSub;
  bool _tapHandlersBound = false;

  bool get isInitialized => _initialized;

  Future<FirebaseOptions?> _buildOptionsFromConfig(
      Map<String, dynamic>? cfg) async {
    if (cfg == null) return null;

    final projectId = cfg['project_id']?.toString().trim() ?? '';
    final senderId = cfg['messaging_sender_id']?.toString().trim() ?? '';
    final storageBucket = cfg['storage_bucket']?.toString().trim();

    final String apiKey;
    final String appId;
    String? iosBundleId;

    if (!kIsWeb && (Platform.isIOS || Platform.isMacOS)) {
      apiKey = (cfg['ios_api_key'] ?? cfg['api_key'])?.toString().trim() ?? '';
      appId = (cfg['ios_app_id'] ?? cfg['app_id'])?.toString().trim() ?? '';
      iosBundleId = cfg['ios_bundle_id']?.toString().trim();
      if (iosBundleId == null || iosBundleId.isEmpty) {
        try {
          iosBundleId = (await PackageInfo.fromPlatform()).packageName;
        } catch (_) {}
      }
    } else {
      apiKey =
          (cfg['android_api_key'] ?? cfg['api_key'])?.toString().trim() ?? '';
      appId =
          (cfg['android_app_id'] ?? cfg['app_id'])?.toString().trim() ?? '';
    }

    if (apiKey.isEmpty ||
        appId.isEmpty ||
        senderId.isEmpty ||
        projectId.isEmpty) {
      return null;
    }

    return FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: senderId,
      projectId: projectId,
      storageBucket:
          (storageBucket != null && storageBucket.isNotEmpty)
              ? storageBucket
              : null,
      iosBundleId: iosBundleId,
    );
  }

  Future<void> initFirebase({Map<String, dynamic>? fcmConfig}) async {
    if (_initialized) return;
    if (Firebase.apps.isNotEmpty) {
      _initialized = true;
      return;
    }
    try {
      final options = await _buildOptionsFromConfig(fcmConfig);
      if (options != null) {
        await Firebase.initializeApp(options: options);
      } else {
        await Firebase.initializeApp();
      }
      _initialized = true;
    } catch (e) {
      debugPrint('Firebase not configured / skipped: $e');
      _initialized = false;
    }
  }

  Future<void> syncToken({
    required bool fcmEnabled,
    required String locale,
    required String deviceName,
    Map<String, dynamic>? fcmConfig,
  }) async {
    if (!fcmEnabled) return;
    if (!_initialized) {
      await initFirebase(fcmConfig: fcmConfig);
    }
    if (!_initialized) return;

    _lastLocale = locale;
    _lastDeviceName = deviceName;

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _registerToken(
          token: token,
          locale: locale,
          deviceName: deviceName,
        );
      }

      _tokenRefreshSub ??= messaging.onTokenRefresh.listen((newToken) {
        if (newToken.isNotEmpty) {
          _registerToken(
            token: newToken,
            locale: _lastLocale,
            deviceName: _lastDeviceName,
          );
        }
      });
    } catch (e) {
      debugPrint('FCM syncToken skipped: $e');
    }
  }

  Future<void> _registerToken({
    required String token,
    required String locale,
    required String deviceName,
  }) async {
    try {
      final platform = kIsWeb
          ? 'web'
          : Platform.isIOS
              ? 'ios'
              : 'android';

      await _api.post(
        '/devices/fcm',
        data: {
          'token': token,
          'platform': platform,
          'device_name': deviceName,
          'locale': locale,
        },
      );
      _lastRegisteredToken = token;
    } catch (e) {
      debugPrint('POST /devices/fcm error: $e');
    }
  }

  Future<void> unregisterToken() async {
    if (!_initialized) return;
    try {
      final token = _lastRegisteredToken ??
          await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _api.delete(
          '/devices/fcm',
          data: {'token': token},
        );
      }
      _lastRegisteredToken = null;
    } catch (e) {
      debugPrint('DELETE /devices/fcm error: $e');
    }
  }

  Future<void> bindNotificationTaps(
    void Function(Map<String, dynamic> data) onTap,
  ) async {
    if (!_initialized || _tapHandlersBound) return;
    _tapHandlersBound = true;

    try {
      final messaging = FirebaseMessaging.instance;

      _openedAppSub = FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        if (msg.data.isNotEmpty) {
          onTap(Map<String, dynamic>.from(msg.data));
        }
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null && initial.data.isNotEmpty) {
        onTap(Map<String, dynamic>.from(initial.data));
      }
    } catch (e) {
      debugPrint('FCM bindNotificationTaps error: $e');
    }
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _openedAppSub?.cancel();
    _tokenRefreshSub = null;
    _openedAppSub = null;
    _tapHandlersBound = false;
  }
}
