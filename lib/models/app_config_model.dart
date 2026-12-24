class BrandingPalette {
  final String? primary;
  final String? secondary;
  final String? accent;

  BrandingPalette({this.primary, this.secondary, this.accent});

  factory BrandingPalette.fromJson(Map<String, dynamic>? json) {
    if (json == null) return BrandingPalette();
    return BrandingPalette(
      primary: json['primary']?.toString(),
      secondary: json['secondary']?.toString(),
      accent: json['accent']?.toString(),
    );
  }
}

class BrandingConfig {
  final String? logoLight;
  final String? logoDark;
  final BrandingPalette lightColors;
  final BrandingPalette darkColors;

  BrandingConfig({
    this.logoLight,
    this.logoDark,
    required this.lightColors,
    required this.darkColors,
  });

  factory BrandingConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return BrandingConfig(
        lightColors: BrandingPalette(),
        darkColors: BrandingPalette(),
      );
    }
    final colors = json['colors'] is Map<String, dynamic>
        ? json['colors'] as Map<String, dynamic>
        : null;
    return BrandingConfig(
      logoLight: json['logo_light']?.toString(),
      logoDark: json['logo_dark']?.toString(),
      lightColors: BrandingPalette.fromJson(
        colors?['light'] is Map<String, dynamic>
            ? colors!['light'] as Map<String, dynamic>
            : null,
      ),
      darkColors: BrandingPalette.fromJson(
        colors?['dark'] is Map<String, dynamic>
            ? colors!['dark'] as Map<String, dynamic>
            : null,
      ),
    );
  }
}

class AppConfigModel {
  final bool enabled;
  final bool maintenanceMode;
  final String? maintenanceMessage;
  final String? minVersion;
  final String? latestVersion;
  final bool forceUpdate;
  final bool autoTranslateEnabled;
  final String? androidUrl;
  final String? iosUrl;
  final Map<String, dynamic>? fcm;
  final BrandingConfig branding;

  bool get fcmEnabled => fcm?['enabled'] == true || fcm?['enabled'] == 1;

  AppConfigModel({
    required this.enabled,
    required this.maintenanceMode,
    this.maintenanceMessage,
    this.minVersion,
    this.latestVersion,
    required this.forceUpdate,
    this.autoTranslateEnabled = false,
    this.androidUrl,
    this.iosUrl,
    this.fcm,
    required this.branding,
  });

  factory AppConfigModel.fromJson(Map<String, dynamic> json) {
    return AppConfigModel(
      enabled: json['enabled'] != false,
      maintenanceMode: json['maintenance_mode'] == true,
      maintenanceMessage: json['maintenance_message']?.toString(),
      minVersion: json['min_version']?.toString(),
      latestVersion: json['latest_version']?.toString(),
      forceUpdate: json['force_update'] == true,
      autoTranslateEnabled: json['auto_translate_enabled'] == true ||
          json['auto_translate_enabled'] == 1,
      androidUrl: json['android_url']?.toString(),
      iosUrl: json['ios_url']?.toString(),
      fcm: json['fcm'] is Map<String, dynamic>
          ? json['fcm'] as Map<String, dynamic>
          : null,
      branding: BrandingConfig.fromJson(
        json['branding'] is Map<String, dynamic>
            ? json['branding'] as Map<String, dynamic>
            : null,
      ),
    );
  }
}
