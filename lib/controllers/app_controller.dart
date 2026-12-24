import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../core/localization/app_strings.dart';
import '../core/network/api_client.dart';
import '../core/storage/storage_service.dart';
import '../models/app_config_model.dart';
import '../models/language_model.dart';
import '../services/bootstrap_service.dart';
import 'auth_controller.dart';

class AppController extends GetxController {
  final BootstrapService _bootstrapService = BootstrapService();
  final StorageService _storage = StorageService();
  final ApiClient _api = ApiClient();

  final RxList<LanguageModel> languages = <LanguageModel>[].obs;
  final Rxn<LanguageModel> activeLanguage = Rxn<LanguageModel>();
  final Rxn<AppConfigModel> config = Rxn<AppConfigModel>();
  final Rx<ThemeMode> themeMode = ThemeMode.system.obs;
  final RxBool isBootstrapping = false.obs;
  final RxBool hasBootstrapped = false.obs;
  final RxBool needsForceUpdate = false.obs;
  final RxBool biometricLockEnabled = false.obs;
  final RxnString bootstrapError = RxnString();

  String get langCode => activeLanguage.value?.code ?? 'en';
  TextDirection get textDirection =>
      (activeLanguage.value?.isRtl ?? false)
          ? TextDirection.rtl
          : TextDirection.ltr;

  bool get isMaintenance =>
      config.value != null &&
      (!config.value!.enabled || config.value!.maintenanceMode);

  String tr(String key) => AppStrings.tr(key, langCode);

  @override
  void onInit() {
    super.onInit();
    initLocalSettings();
  }

  void initLocalSettings() {
    biometricLockEnabled.value = _storage.isBiometricLockEnabled();
    final savedTheme = _storage.getThemeMode();
    themeMode.value = switch (savedTheme) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };

    final savedLang = _storage.getLanguageCode();
    if (savedLang != null && savedLang.isNotEmpty) {
      _api.setLanguageCode(savedLang);
      final normalized = savedLang.toLowerCase().split('_').first;
      final savedDir = _storage.getLanguageDirection() ??
          (['ar', 'he', 'fa', 'ur'].contains(normalized) ? 'rtl' : 'ltr');
      activeLanguage.value = LanguageModel(
        code: savedLang,
        name: savedLang.toUpperCase(),
        nativeName: savedLang.toUpperCase(),
        direction: savedDir,
        isDefault: false,
      );
    }

    if (config.value == null) {
      final cachedBranding = _storage.getBrandingCache();
      if (cachedBranding != null) {
        config.value = AppConfigModel(
          enabled: true,
          maintenanceMode: false,
          forceUpdate: false,
          branding: BrandingConfig.fromJson(cachedBranding),
        );
      }
    }
  }

  Future<void> bootstrap() async {
    isBootstrapping.value = true;
    bootstrapError.value = null;

    try {
      initLocalSettings();

      String? langErr;
      String? cfgErr;
      List<LanguageModel> fetchedLangs = [];
      AppConfigModel? fetchedCfg;

      await Future.wait([
        _bootstrapService.getLanguages().then((v) {
          fetchedLangs = v;
        }).catchError((e) {
          langErr = 'GET /languages: $e';
        }),
        _bootstrapService.getConfig().then((v) {
          fetchedCfg = v;
        }).catchError((e) {
          cfgErr = 'GET /config: $e';
        }),
      ]);

      if (fetchedLangs.isEmpty && fetchedCfg == null && config.value == null) {
        bootstrapError.value =
            [langErr, cfgErr].where((e) => e != null).join('\n');
        return;
      }

      if (langErr != null || cfgErr != null) {
        bootstrapError.value =
            [langErr, cfgErr].where((e) => e != null).join('\n');
      }

      if (fetchedCfg != null) {
        config.value = fetchedCfg;
        final b = fetchedCfg!.branding;
        await _storage.saveBrandingCache({
          'logo_light': b.logoLight,
          'logo_dark': b.logoDark,
          'colors': {
            'light': {
              'primary': b.lightColors.primary,
              'secondary': b.lightColors.secondary,
              'accent': b.lightColors.accent,
            },
            'dark': {
              'primary': b.darkColors.primary,
              'secondary': b.darkColors.secondary,
              'accent': b.darkColors.accent,
            },
          },
        });
      } else {
        config.value ??= AppConfigModel(
          enabled: true,
          maintenanceMode: false,
          forceUpdate: false,
          branding: BrandingConfig(
            lightColors: BrandingPalette(),
            darkColors: BrandingPalette(),
          ),
        );
      }

      if (fetchedLangs.isEmpty) {
        fetchedLangs = [
          LanguageModel(
            code: 'en',
            name: 'English',
            nativeName: 'English',
            direction: 'ltr',
            isDefault: true,
          ),
          LanguageModel(
            code: 'ar',
            name: 'Arabic',
            nativeName: 'العربية',
            direction: 'rtl',
            isDefault: false,
          ),
        ];
      }
      languages.assignAll(fetchedLangs);

      final savedCode = _storage.getLanguageCode();
      LanguageModel? picked;
      if (savedCode != null) {
        picked = languages.where((l) => l.code == savedCode).firstOrNull;
      }
      picked ??= languages.where((l) => l.isDefault).firstOrNull;
      picked ??= languages.first;

      activeLanguage.value = picked;
      _api.setLanguageCode(picked.code);
      await _storage.saveLanguageDirection(picked.direction);
      Get.updateLocale(Locale(picked.code));

      needsForceUpdate.value = await _checkForceUpdate(config.value!);
      hasBootstrapped.value = true;
    } catch (e) {
      bootstrapError.value = e.toString();
    } finally {
      isBootstrapping.value = false;
    }
  }

  Future<bool> _checkForceUpdate(AppConfigModel cfg) async {
    if (!cfg.forceUpdate) return false;
    final minVer = cfg.minVersion;
    if (minVer == null || minVer.isEmpty) return true;
    try {
      final info = await PackageInfo.fromPlatform();
      return _compareVersions(info.version, minVer) < 0;
    } catch (_) {
      return false;
    }
  }

  int _compareVersions(String current, String minimum) {
    final c = current.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final m = minimum.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = c.length > m.length ? c.length : m.length;
    for (var i = 0; i < len; i++) {
      final cv = i < c.length ? c[i] : 0;
      final mv = i < m.length ? m[i] : 0;
      if (cv != mv) return cv.compareTo(mv);
    }
    return 0;
  }

  Future<void> setLanguage(LanguageModel lang) async {
    activeLanguage.value = lang;
    _api.setLanguageCode(lang.code);
    await _storage.saveLanguageCode(lang.code);
    await _storage.saveLanguageDirection(lang.direction);
    Get.updateLocale(Locale(lang.code));
    if (Get.isRegistered<AuthController>()) {
      final auth = Get.find<AuthController>();
      if (auth.isAuthenticated) {
        auth.syncFcmToken();
      }
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode.value = mode;
    final raw = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _storage.saveThemeMode(raw);
    Get.changeThemeMode(mode);
  }

  Future<void> setBiometricLockEnabled(bool enabled) async {
    biometricLockEnabled.value = enabled;
    await _storage.setBiometricLockEnabled(enabled);
  }
}
