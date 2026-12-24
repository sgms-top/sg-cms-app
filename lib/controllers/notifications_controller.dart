import 'dart:async';
import 'package:get/get.dart';
import '../core/realtime/realtime_service.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import 'dashboard_controller.dart';

class NotificationsController extends GetxController {
  final NotificationService _service = NotificationService();

  final RxList<NotificationModel> items = <NotificationModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool unreadOnly = false.obs;
  final RxnString error = RxnString();

  StreamSubscription? _rtSub;

  @override
  void onInit() {
    super.onInit();
    load();
    _rtSub = RealtimeService().notificationEvents.listen((_) {
      load(silent: true);
    });
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = null;
    }
    try {
      final res = await _service.getNotifications(unread: unreadOnly.value);
      items.assignAll(res.items);
    } catch (e) {
      if (!silent) error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void toggleUnreadOnly(bool value) {
    unreadOnly.value = value;
    load();
  }

  Future<void> markAsRead(String id) async {
    await _service.markAsRead(id);
    Get.find<DashboardController>().decrementUnread();
    await load(silent: true);
  }

  Future<void> markAllRead() async {
    await _service.markAllAsRead();
    Get.find<DashboardController>().clearUnread();
    await load(silent: true);
  }

  @override
  void onClose() {
    _rtSub?.cancel();
    super.onClose();
  }
}
