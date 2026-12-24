import '../constants/app_constants.dart';
import '../network/api_client.dart';

class UrlHelper {
  UrlHelper._();

  static String get origin {
    for (final raw in [
      ApiClient().dio.options.baseUrl,
      AppConstants.defaultBaseUrl,
    ]) {
      final uri = Uri.tryParse(raw);
      if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
        return '${uri.scheme}://${uri.host}${uri.hasPort ? ':${uri.port}' : ''}';
      }
    }
    return '';
  }

  static String? resolve(dynamic raw, {bool assumeStorage = false}) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    if (str.isEmpty) return null;

    if (str.startsWith('http://') || str.startsWith('https://')) {
      return str;
    }
    if (str.startsWith('//')) {
      return 'https:$str';
    }
    final base = origin;
    if (str.startsWith('/')) {
      return '$base$str';
    }
    if (assumeStorage && !str.startsWith('storage/')) {
      return '$base/storage/$str';
    }
    return '$base/$str';
  }

  static bool isValidNetworkUrl(String? url) {
    if (url == null || url.isEmpty) return false;
    final uri = Uri.tryParse(url);
    return uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
  }
}
