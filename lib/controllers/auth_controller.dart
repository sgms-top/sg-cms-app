import 'dart:async';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:passkeys/authenticator.dart';
import 'package:passkeys/types.dart';
import '../core/network/api_client.dart';
import '../core/notifications/fcm_service.dart';
import '../core/realtime/realtime_service.dart';
import '../core/storage/storage_service.dart';
import '../models/realtime_config_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/bootstrap_service.dart';
import 'app_controller.dart';

enum LoginOutcome { success, requires2fa, failed }

class AuthController extends GetxController {
  final AuthService _authService = AuthService();
  final BootstrapService _bootstrapService = BootstrapService();
  final StorageService _storage = StorageService();
  final ApiClient _api = ApiClient();
  final RealtimeService _realtime = RealtimeService();

  final Rxn<UserModel> user = Rxn<UserModel>();
  final Rxn<RealtimeConfigModel> realtimeConfig = Rxn<RealtimeConfigModel>();
  final RxBool isLoading = false.obs;
  final RxBool isRealtimeConnected = false.obs;
  final RxnString error = RxnString();
  final RxnString pendingChallengeToken = RxnString();

  StreamSubscription? _unauthSub;
  StreamSubscription? _realtimeConnSub;

  bool get isAuthenticated => user.value != null;

  @override
  void onInit() {
    super.onInit();
    _unauthSub = _api.onUnauthorized.listen((_) {
      forceLogoutLocal();
    });
    _realtimeConnSub = _realtime.connectionStream.listen((connected) {
      isRealtimeConnected.value = connected;
    });
  }

  bool can(String permissionSlug) =>
      user.value?.hasPermission(permissionSlug) ?? false;

  Future<bool> tryRestoreSession() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) {
      user.value = null;
      return false;
    }

    _api.setToken(token);
    try {
      user.value = await _authService.me();
      await _initRealtime(token);
      unawaited(syncFcmToken());
      return true;
    } catch (_) {
      await forceLogoutLocal();
      return false;
    }
  }

  Future<LoginOutcome> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    error.value = null;
    pendingChallengeToken.value = null;

    try {
      final deviceName = await _getDeviceName();
      final result = await _authService.login(
        email: email,
        password: password,
        deviceName: deviceName,
      );

      if (result.requires2fa &&
          result.challengeToken != null &&
          result.challengeToken!.isNotEmpty) {
        pendingChallengeToken.value = result.challengeToken;
        return LoginOutcome.requires2fa;
      }

      final token = result.token ?? '';
      await _storage.saveToken(token);
      _api.setToken(token);
      user.value = result.user ?? await _authService.me();

      await _initRealtime(token);
      unawaited(syncFcmToken());
      return LoginOutcome.success;
    } catch (e) {
      error.value = e.toString();
      return LoginOutcome.failed;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> verifyTwoFactor({
    String? code,
    String? recoveryCode,
  }) async {
    final challenge = pendingChallengeToken.value;
    if (challenge == null || challenge.isEmpty) {
      error.value = 'Missing 2FA challenge token';
      return false;
    }
    isLoading.value = true;
    error.value = null;

    try {
      final deviceName = await _getDeviceName();
      final result = await _authService.verifyTwoFactor(
        challengeToken: challenge,
        code: code,
        recoveryCode: recoveryCode,
        deviceName: deviceName,
      );
      final token = result.token ?? '';
      await _storage.saveToken(token);
      _api.setToken(token);
      user.value = result.user ?? await _authService.me();
      pendingChallengeToken.value = null;

      await _initRealtime(token);
      unawaited(syncFcmToken());
      return true;
    } catch (e) {
      error.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> loginWithPasskey({String? email}) async {
    isLoading.value = true;
    error.value = null;

    try {
      final opts = await _authService.getPasskeyLoginOptions(email: email);
      final allowRaw = opts['allowCredentials'];
      final allowCredentials = allowRaw is List
          ? allowRaw.whereType<Map>().map((c) {
              final transports = c['transports'] is List
                  ? (c['transports'] as List).map((t) => t.toString()).toList()
                  : <String>[];
              return CredentialType(
                type: c['type']?.toString() ?? 'public-key',
                id: c['id']?.toString() ?? '',
                transports: transports,
              );
            }).toList()
          : <CredentialType>[];

      final request = AuthenticateRequestType(
        relyingPartyId: opts['rpId']?.toString() ?? '',
        challenge: opts['challenge']?.toString() ?? '',
        timeout: opts['timeout'] is int
            ? opts['timeout'] as int
            : int.tryParse(opts['timeout']?.toString() ?? ''),
        userVerification: opts['userVerification']?.toString(),
        allowCredentials: allowCredentials,
        mediation: MediationType.Optional,
        preferImmediatelyAvailableCredentials: false,
      );

      final authenticator = PasskeyAuthenticator();
      final response = await authenticator.authenticate(request);

      final deviceName = await _getDeviceName();
      final result = await _authService.verifyPasskeyLogin(
        id: response.id,
        rawId: response.rawId,
        authenticatorData: response.authenticatorData,
        clientDataJSON: response.clientDataJSON,
        signature: response.signature,
        userHandle: response.userHandle,
        deviceName: deviceName,
      );

      final token = result.token ?? '';
      await _storage.saveToken(token);
      _api.setToken(token);
      user.value = result.user ?? await _authService.me();

      await _initRealtime(token);
      unawaited(syncFcmToken());
      return true;
    } on PasskeyAuthCancelledException {
      return false;
    } catch (e) {
      final msg = e.toString();
      if (!msg.toLowerCase().contains('cancel')) {
        error.value = msg;
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> registerPasskey({required String name}) async {
    isLoading.value = true;
    error.value = null;

    try {
      final opts = await _authService.getPasskeyRegisterOptions();
      final rpMap = opts['rp'] is Map
          ? Map<String, dynamic>.from(opts['rp'] as Map)
          : <String, dynamic>{};
      final userMap = opts['user'] is Map
          ? Map<String, dynamic>.from(opts['user'] as Map)
          : <String, dynamic>{};
      final authSelMap = opts['authenticatorSelection'] is Map
          ? Map<String, dynamic>.from(opts['authenticatorSelection'] as Map)
          : <String, dynamic>{};

      final pubKeyParamsRaw = opts['pubKeyCredParams'];
      final pubKeyCredParams = pubKeyParamsRaw is List
          ? pubKeyParamsRaw
              .whereType<Map>()
              .map((p) => PubKeyCredParamType(
                    type: p['type']?.toString() ?? 'public-key',
                    alg: p['alg'] is int
                        ? p['alg'] as int
                        : int.tryParse(p['alg']?.toString() ?? '-7') ?? -7,
                  ))
              .toList()
          : <PubKeyCredParamType>[
              PubKeyCredParamType(type: 'public-key', alg: -7),
              PubKeyCredParamType(type: 'public-key', alg: -257),
            ];

      final excludeRaw = opts['excludeCredentials'];
      final excludeCredentials = excludeRaw is List
          ? excludeRaw.whereType<Map>().map((c) {
              final transports = c['transports'] is List
                  ? (c['transports'] as List).map((t) => t.toString()).toList()
                  : <String>[];
              return CredentialType(
                type: c['type']?.toString() ?? 'public-key',
                id: c['id']?.toString() ?? '',
                transports: transports,
              );
            }).toList()
          : <CredentialType>[];

      final request = RegisterRequestType(
        challenge: opts['challenge']?.toString() ?? '',
        relyingParty: RelyingPartyType(
          id: rpMap['id']?.toString() ?? '',
          name: rpMap['name']?.toString() ?? 'SG APP',
        ),
        user: UserType(
          id: userMap['id']?.toString() ?? '',
          name: userMap['name']?.toString() ?? '',
          displayName: userMap['displayName']?.toString() ?? '',
        ),
        authSelectionType: authSelMap.isNotEmpty
            ? AuthenticatorSelectionType(
                authenticatorAttachment:
                    authSelMap['authenticatorAttachment']?.toString(),
                requireResidentKey: authSelMap['requireResidentKey'] == true,
                residentKey: authSelMap['residentKey']?.toString() ?? 'preferred',
                userVerification:
                    authSelMap['userVerification']?.toString() ?? 'preferred',
              )
            : null,
        pubKeyCredParams: pubKeyCredParams,
        excludeCredentials: excludeCredentials,
        timeout: opts['timeout'] is int
            ? opts['timeout'] as int
            : int.tryParse(opts['timeout']?.toString() ?? ''),
        attestation: opts['attestation']?.toString(),
      );

      final authenticator = PasskeyAuthenticator();
      final response = await authenticator.register(request);

      final deviceName = await _getDeviceName();
      final transports = response.transports
          .whereType<String>()
          .where((t) => t.isNotEmpty)
          .toList();

      await _authService.verifyPasskeyRegister(
        id: response.id,
        rawId: response.rawId,
        name: name.trim().isEmpty ? deviceName : name.trim(),
        deviceName: deviceName,
        transports: transports,
        attestationObject: response.attestationObject,
        clientDataJSON: response.clientDataJSON,
      );
      return true;
    } on PasskeyAuthCancelledException {
      return false;
    } catch (e) {
      final msg = e.toString();
      if (!msg.toLowerCase().contains('cancel')) {
        error.value = msg;
      }
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<String> getDeviceDisplayName() => _getDeviceName();

  Future<void> refreshUser() async {
    try {
      user.value = await _authService.me();
    } catch (_) {}
  }

  Future<bool> updateProfile({
    String? name,
    String? phone,
    String? jobTitle,
    File? avatarFile,
    bool removeAvatar = false,
  }) async {
    isLoading.value = true;
    error.value = null;

    try {
      user.value = await _authService.updateProfile(
        name: name,
        phone: phone,
        jobTitle: jobTitle,
        avatarFile: avatarFile,
        removeAvatar: removeAvatar,
      );
      return true;
    } catch (e) {
      error.value = e.toString();
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> syncFcmToken() async {
    try {
      if (!Get.isRegistered<AppController>()) return;
      final app = Get.find<AppController>();
      final enabled = app.config.value?.fcmEnabled ?? false;
      if (!enabled) return;
      final deviceName = await _getDeviceName();
      await FcmService().syncToken(
        fcmEnabled: enabled,
        locale: app.langCode,
        deviceName: deviceName,
        fcmConfig: app.config.value?.fcm,
      );
    } catch (e) {
      debugPrint('syncFcmToken skipped: $e');
    }
  }

  Future<void> logout() async {
    try {
      await FcmService().unregisterToken();
    } catch (_) {}
    try {
      await _authService.logout();
    } catch (_) {}
    await forceLogoutLocal();
  }

  Future<void> forceLogoutLocal() async {
    _realtime.disconnect();
    await _storage.clearToken();
    _api.setToken(null);
    user.value = null;
    realtimeConfig.value = null;
    isRealtimeConnected.value = false;
  }

  Future<void> _initRealtime(String token) async {
    try {
      realtimeConfig.value = await _bootstrapService.getRealtimeConfig();
      await _realtime.connect(
        realtimeConfig.value!,
        authToken: token,
        userId: user.value?.id,
      );
    } catch (e) {
      debugPrint('Realtime bootstrap skipped: $e');
    }
  }

  Future<String> _getDeviceName() async {
    try {
      final deviceInfo = DeviceInfoPlugin();
      if (kIsWeb) return 'Web Browser';
      if (Platform.isIOS) {
        final ios = await deviceInfo.iosInfo;
        return '${ios.name} (${ios.model})';
      }
      if (Platform.isAndroid) {
        final android = await deviceInfo.androidInfo;
        return '${android.brand} ${android.model}';
      }
      if (Platform.isMacOS) {
        final mac = await deviceInfo.macOsInfo;
        return mac.computerName;
      }
    } catch (_) {}
    return 'SG CMS Flutter';
  }

  @override
  void onClose() {
    _unauthSub?.cancel();
    _realtimeConnSub?.cancel();
    super.onClose();
  }
}
