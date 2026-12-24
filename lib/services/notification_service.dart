import '../core/network/api_client.dart';
import '../models/notification_model.dart';
import '../models/paginated_response.dart';

class NotificationService {
  final ApiClient _api = ApiClient();

  Future<PaginatedResponse<NotificationModel>> getNotifications({
    bool? unread,
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _api.get('/notifications', queryParameters: {
      if (unread == true) 'unread': 1,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, NotificationModel.fromJson);
  }

  Future<void> markAsRead(String id) async {
    await _api.post('/notifications/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _api.post('/notifications/read-all');
  }
}
