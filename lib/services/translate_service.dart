import '../core/network/api_client.dart';

class TranslateItem {
  final String key;
  final String text;
  final bool html;

  const TranslateItem({
    required this.key,
    required this.text,
    this.html = false,
  });

  Map<String, dynamic> toJson() => {
        'key': key,
        'text': text,
        'html': html,
      };
}

class TranslateService {
  final ApiClient _api = ApiClient();

  Future<Map<String, Map<String, String>>> translate({
    required String source,
    List<String>? targets,
    required List<TranslateItem> items,
  }) async {
    final res = await _api.post('/translate', data: {
      'source': source,
      if (targets != null && targets.isNotEmpty) 'targets': targets,
      'items': items.map((e) => e.toJson()).toList(),
    });

    final rawTranslations = res['translations'] ??
        (res['data'] is Map ? (res['data'] as Map)['translations'] : null);

    final result = <String, Map<String, String>>{};
    if (rawTranslations is Map) {
      rawTranslations.forEach((lang, fields) {
        if (fields is Map) {
          final langMap = <String, String>{};
          fields.forEach((k, v) {
            if (v != null) langMap[k.toString()] = v.toString();
          });
          result[lang.toString()] = langMap;
        }
      });
    }
    return result;
  }
}
