import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/realtime/realtime_service.dart';
import '../models/task_model.dart';
import '../services/task_service.dart';

class TasksController extends GetxController {
  final TaskService _service = TaskService();
  final TextEditingController searchCtrl = TextEditingController();
  final ScrollController scrollCtrl = ScrollController();

  final RxList<TaskModel> tasks = <TaskModel>[].obs;
  final RxInt totalCount = 0.obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxnString error = RxnString();
  final RxnString statusFilter = RxnString();
  final RxnString priorityFilter = RxnString();
  final RxBool mineOnly = false.obs;
  final RxString searchQuery = ''.obs;

  int _page = 1;
  bool _hasMore = false;
  StreamSubscription? _rtSub;
  Timer? _searchDebounce;

  static const allStages = [
    'new',
    'in_progress',
    'awaiting_review',
    'in_review',
    'revision',
    'completed',
  ];
  static const manualStages = ['in_review', 'revision', 'completed'];
  static const statuses = allStages;
  static const priorities = ['low', 'medium', 'high'];

  bool get hasActiveFilters =>
      statusFilter.value != null ||
      priorityFilter.value != null ||
      mineOnly.value ||
      searchQuery.value.trim().isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    load(refresh: true);
    scrollCtrl.addListener(_onScroll);
    _rtSub = RealtimeService().taskEvents.listen((_) {
      load(refresh: true, silent: true);
    });
  }

  void _onScroll() {
    if (scrollCtrl.hasClients &&
        scrollCtrl.position.pixels >=
            scrollCtrl.position.maxScrollExtent - 200 &&
        !isLoadingMore.value &&
        _hasMore) {
      loadMore();
    }
  }

  void onSearchChanged(String value) {
    searchQuery.value = value;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      load(refresh: true);
    });
  }

  Future<void> load({bool refresh = false, bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = null;
    }
    try {
      final res = await _service.getTasks(
        status: statusFilter.value,
        priority: priorityFilter.value,
        search: searchCtrl.text.trim(),
        mine: mineOnly.value,
        page: 1,
      );
      tasks.assignAll(res.items);
      totalCount.value = res.total;
      _page = res.currentPage;
      _hasMore = res.hasMore;
    } catch (e) {
      if (!silent) error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    isLoadingMore.value = true;
    try {
      final res = await _service.getTasks(
        status: statusFilter.value,
        priority: priorityFilter.value,
        search: searchCtrl.text.trim(),
        mine: mineOnly.value,
        page: _page + 1,
      );
      tasks.addAll(res.items);
      totalCount.value = res.total;
      _page = res.currentPage;
      _hasMore = res.hasMore;
    } catch (_) {
    } finally {
      isLoadingMore.value = false;
    }
  }

  void toggleMine(bool value) {
    mineOnly.value = value;
    load(refresh: true);
  }

  void setStatusFilter(String value) {
    statusFilter.value = value.isEmpty ? null : value;
    load(refresh: true);
  }

  void setPriorityFilter(String value) {
    priorityFilter.value = value.isEmpty ? null : value;
    load(refresh: true);
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchCtrl.clear();
    searchQuery.value = '';
    load(refresh: true);
  }

  void clearAllFilters() {
    _searchDebounce?.cancel();
    searchCtrl.clear();
    searchQuery.value = '';
    statusFilter.value = null;
    priorityFilter.value = null;
    mineOnly.value = false;
    load(refresh: true);
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    _rtSub?.cancel();
    searchCtrl.dispose();
    scrollCtrl.dispose();
    super.onClose();
  }
}
