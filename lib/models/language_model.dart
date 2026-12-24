class LanguageModel {
  final String code;
  final String name;
  final String nativeName;
  final String direction;
  final bool isDefault;

  LanguageModel({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.direction,
    required this.isDefault,
  });

  bool get isRtl => direction.toLowerCase() == 'rtl';

  factory LanguageModel.fromJson(Map<String, dynamic> json) {
    return LanguageModel(
      code: json['code']?.toString() ?? 'en',
      name: json['name']?.toString() ?? 'English',
      nativeName: json['native_name']?.toString() ??
          json['name']?.toString() ??
          'English',
      direction: json['direction']?.toString() ?? 'ltr',
      isDefault: json['is_default'] == true || json['is_default'] == 1,
    );
  }
}
