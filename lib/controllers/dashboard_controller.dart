import 'dart:async';
import 'package:get/get.dart';
import '../core/realtime/realtime_service.dart';
import '../models/dashboard_stats_model.dart';
import '../models/task_model.dart';
import '../services/dashboard_service.dart';
import '../services/task_service.dart';

class DashboardController extends GetxController {
  final DashboardService _service = DashboardService();
  final TaskService _taskService = TaskService();
  final RealtimeService _realtime = RealtimeService();

  final Rxn<DashboardStatsModel> stats = Rxn<DashboardStatsModel>();
  final RxList<TaskModel> activeTasks = <TaskModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxnString error = RxnString();
  final RxInt unreadNotifications = 0.obs;

  StreamSubscription? _notifSub;
  StreamSubscription? _subSub;
  StreamSubscription? _taskSub;

  @override
  void onInit() {
    super.onInit();
    _notifSub = _realtime.notificationEvents.listen((_) {
      unreadNotifications.value += 1;
      loadStats(silent: true);
    });
    _subSub = _realtime.submissionEvents.listen((_) {
      loadStats(silent: true);
    });
    _taskSub = _realtime.taskEvents.listen((_) {
      loadStats(silent: true);
    });
  }

  Future<void> loadStats({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = null;
    }
    try {
      stats.value = await _service.getStats();
      unreadNotifications.value = stats.value!.unreadNotifications;
    } catch (e) {
      if (!silent) error.value = e.toString();
    } finally {
      isLoading.value = false;
    }

    await loadActiveTasks();
  }

  Future<void> loadActiveTasks() async {
    try {
      final res = await _taskService.getTasks(mine: true, perPage: 20);
      final incomplete = res.items.where((t) {
        final s = t.status.toLowerCase();
        return s != 'completed' && s != 'done' && s != 'cancelled';
      }).toList();
      activeTasks.assignAll(incomplete);
    } catch (_) {
    }
  }

  void decrementUnread() {
    if (unreadNotifications.value > 0) {
      unreadNotifications.value -= 1;
    }
  }

  void clearUnread() {
    unreadNotifications.value = 0;
  }

  @override
  void onClose() {
    _notifSub?.cancel();
    _subSub?.cancel();
    _taskSub?.cancel();
    super.onClose();
  }
}
