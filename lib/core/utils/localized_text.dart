import 'dart:convert';
import '../network/api_client.dart';

class LocalizedText {
  LocalizedText._();

  static String? resolve(dynamic value, {String? langCode}) {
    if (value == null) return null;

    if (value is Map) {
      return _pickFromMap(value, langCode);
    }

    final str = value.toString().trim();
    if (str.isEmpty) return null;

    if (str.startsWith('{') && str.endsWith('}')) {
      try {
        final decoded = jsonDecode(str);
        if (decoded is Map) {
          return _pickFromMap(decoded, langCode);
        }
      } catch (_) {
        final code = (langCode ?? ApiClient().activeLanguageCode)
            .toLowerCase()
            .split('_')
            .first;
        for (final key in [code, 'en', 'ar']) {
          final match = RegExp('$key\\s*:\\s*([^,}]+)').firstMatch(str);
          if (match != null) {
            final extracted = match.group(1)?.trim();
            if (extracted != null && extracted.isNotEmpty) return extracted;
          }
        }
      }
    }

    return str;
  }

  static String? _pickFromMap(Map map, String? langCode) {
    if (map.isEmpty) return null;
    final code = (langCode ?? ApiClient().activeLanguageCode)
        .toLowerCase()
        .split('_')
        .first;

    final direct = map[code];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString().trim();
    }

    for (final fallbackKey in ['en', 'ar']) {
      final val = map[fallbackKey];
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }

    for (final val in map.values) {
      if (val != null && val.toString().trim().isNotEmpty) {
        return val.toString().trim();
      }
    }
    return null;
  }
}
