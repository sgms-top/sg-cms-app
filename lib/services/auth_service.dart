import 'dart:io';

import 'package:dio/dio.dart';

import '../core/network/api_client.dart';
import '../models/passkey_model.dart';
import '../models/user_model.dart';

class LoginResult {
  final bool requires2fa;
  final String? challengeToken;
  final String? token;
  final String tokenType;
  final UserModel? user;

  LoginResult({
    this.requires2fa = false,
    this.challengeToken,
    this.token,
    this.tokenType = 'Bearer',
    this.user,
  });
}

class TwoFactorSetupData {
  final String secret;
  final String otpauthUri;
  final String qrCodeUrl;

  TwoFactorSetupData({
    required this.secret,
    required this.otpauthUri,
    required this.qrCodeUrl,
  });

  factory TwoFactorSetupData.fromJson(Map<String, dynamic> json) {
    return TwoFactorSetupData(
      secret: json['secret']?.toString() ?? '',
      otpauthUri: json['otpauth_uri']?.toString() ?? '',
      qrCodeUrl: json['qr_code_url']?.toString() ?? '',
    );
  }
}

class AuthService {
  final ApiClient _api = ApiClient();

  LoginResult _parseLoginData(Map<String, dynamic> data) {
    final requires2fa =
        data['requires_2fa'] == true || data['requires_2fa'] == 1;
    if (requires2fa) {
      return LoginResult(
        requires2fa: true,
        challengeToken: data['challenge_token']?.toString(),
      );
    }

    return LoginResult(
      requires2fa: false,
      token: data['token']?.toString() ?? '',
      tokenType: data['token_type']?.toString() ?? 'Bearer',
      user: data['user'] is Map
          ? _parseUserPayload(data)
          : null,
    );
  }

  Future<LoginResult> login({
    required String email,
    required String password,
    String? deviceName,
  }) async {
    final res = await _api.post(
      '/auth/login',
      data: {
        'email': email,
        'password': password,
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
      },
    );

    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
    return _parseLoginData(data);
  }

  Future<LoginResult> verifyTwoFactor({
    required String challengeToken,
    String? code,
    String? recoveryCode,
    String? deviceName,
  }) async {
    final res = await _api.post(
      '/auth/2fa/verify',
      data: {
        'challenge_token': challengeToken,
        if (code != null && code.trim().isNotEmpty) 'code': code.trim(),
        if (recoveryCode != null && recoveryCode.trim().isNotEmpty)
          'recovery_code': recoveryCode.trim(),
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
      },
    );

    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
    return _parseLoginData(data);
  }

  Future<void> forgotPassword({required String email}) async {
    await _api.post(
      '/auth/forgot-password',
      data: {'email': email.trim()},
    );
  }

  Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.post(
      '/auth/reset-password',
      data: {
        'email': email.trim(),
        'code': code.trim(),
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  Future<void> logout() async {
    await _api.post('/auth/logout');
  }

  UserModel _parseUserPayload(Map<String, dynamic> data) {
    if (data['user'] is Map) {
      final userMap = Map<String, dynamic>.from(data['user'] as Map);
      userMap['permissions'] ??= data['permissions'];
      userMap['role'] ??= data['role'];
      return UserModel.fromJson(userMap);
    }
    return UserModel.fromJson(data);
  }

  Future<UserModel> me() async {
    final res = await _api.get('/auth/me');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return _parseUserPayload(data);
  }

  Future<UserModel> updateProfile({
    String? name,
    String? phone,
    String? jobTitle,
    File? avatarFile,
    bool removeAvatar = false,
  }) async {
    final formMap = <String, dynamic>{
      '_method': 'PATCH',
      'name': ?name,
      'phone': ?phone,
      'job_title': ?jobTitle,
      if (removeAvatar) 'remove_avatar': 1,
    };

    if (avatarFile != null) {
      formMap['avatar'] = await MultipartFile.fromFile(
        avatarFile.path,
        filename: avatarFile.path.split('/').last,
      );
    }

    final res = await _api.post(
      '/profile',
      data: FormData.fromMap(formMap),
      options: Options(contentType: 'multipart/form-data'),
    );

    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    if (data['user'] is Map) {
      return UserModel.fromJson(Map<String, dynamic>.from(data['user'] as Map));
    }
    return UserModel.fromJson(data);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _api.post(
      '/profile/password',
      data: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  Future<TwoFactorSetupData> setupTwoFactor() async {
    final res = await _api.post('/profile/2fa/setup');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
    return TwoFactorSetupData.fromJson(data);
  }

  Future<List<String>> confirmTwoFactor({required String code}) async {
    final res = await _api.post(
      '/profile/2fa/confirm',
      data: {'code': code.trim()},
    );
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
    final raw = data['recovery_codes'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<List<String>> regenerateRecoveryCodes({
    required String password,
  }) async {
    final res = await _api.post(
      '/profile/2fa/recovery-codes',
      data: {'password': password},
    );
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
    final raw = data['recovery_codes'];
    if (raw is List) {
      return raw.map((e) => e.toString()).toList();
    }
    return [];
  }

  Future<void> disableTwoFactor({required String password}) async {
    await _api.delete(
      '/profile/2fa',
      data: {'password': password},
    );
  }

  Future<List<SessionItem>> getSessions() async {
    final res = await _api.get('/auth/sessions');
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => SessionItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<void> revokeSession(String sessionId) async {
    await _api.delete('/auth/sessions/${Uri.encodeComponent(sessionId)}');
  }

  Future<Map<String, dynamic>> getPasskeyLoginOptions({String? email}) async {
    final res = await _api.post(
      '/auth/passkeys/login/options',
      data: {
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
      },
    );
    return res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
  }

  Future<LoginResult> verifyPasskeyLogin({
    required String id,
    required String rawId,
    required String authenticatorData,
    required String clientDataJSON,
    required String signature,
    String? userHandle,
    String? deviceName,
  }) async {
    final res = await _api.post(
      '/auth/passkeys/login/verify',
      data: {
        'id': id,
        'rawId': rawId,
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
        'response': {
          'authenticatorData': authenticatorData,
          'clientDataJSON': clientDataJSON,
          'signature': signature,
          if (userHandle != null && userHandle.isNotEmpty)
            'userHandle': userHandle,
        },
      },
    );

    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
    return _parseLoginData(data);
  }

  Future<List<PasskeyItem>> getPasskeys() async {
    final res = await _api.get('/profile/passkeys');
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => PasskeyItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<Map<String, dynamic>> getPasskeyRegisterOptions() async {
    final res = await _api.post('/profile/passkeys/register/options');
    return res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : Map<String, dynamic>.from(res);
  }

  Future<void> verifyPasskeyRegister({
    required String id,
    required String rawId,
    required String name,
    required String attestationObject,
    required String clientDataJSON,
    String? deviceName,
    List<String>? transports,
  }) async {
    await _api.post(
      '/profile/passkeys/register/verify',
      data: {
        'id': id,
        'rawId': rawId,
        'name': name,
        if (deviceName != null && deviceName.isNotEmpty)
          'device_name': deviceName,
        if (transports != null && transports.isNotEmpty)
          'transports': transports,
        'response': {
          'attestationObject': attestationObject,
          'clientDataJSON': clientDataJSON,
        },
      },
    );
  }

  Future<void> deletePasskey(String id) async {
    await _api.delete('/profile/passkeys/${Uri.encodeComponent(id)}');
  }
}
