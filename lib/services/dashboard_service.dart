import '../core/network/api_client.dart';
import '../models/dashboard_stats_model.dart';

class DashboardService {
  final ApiClient _api = ApiClient();

  Future<DashboardStatsModel> getStats() async {
    final res = await _api.get('/dashboard/stats');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return DashboardStatsModel.fromJson(data);
  }
}
