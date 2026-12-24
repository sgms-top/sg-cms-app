import '../core/network/api_client.dart';
import '../models/app_config_model.dart';
import '../models/language_model.dart';
import '../models/realtime_config_model.dart';

class BootstrapService {
  final ApiClient _api = ApiClient();

  Future<List<LanguageModel>> getLanguages() async {
    final res = await _api.get('/languages');
    final data = res['data'];
    List<dynamic> rawList = [];
    if (data is List) {
      rawList = data;
    } else if (data is Map && data['languages'] is List) {
      rawList = data['languages'] as List;
    } else if (data is Map && data['data'] is List) {
      rawList = data['data'] as List;
    }
    return rawList
        .whereType<Map>()
        .map((e) => LanguageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<AppConfigModel> getConfig() async {
    final res = await _api.get('/config');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return AppConfigModel.fromJson(data);
  }

  Future<RealtimeConfigModel> getRealtimeConfig() async {
    final res = await _api.get('/realtime/config');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return RealtimeConfigModel.fromJson(data);
  }
}
