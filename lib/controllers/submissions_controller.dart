import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../core/realtime/realtime_service.dart';
import '../models/submission_model.dart';
import '../services/submission_service.dart';

class SubmissionsController extends GetxController {
  final bool isInquiry;
  SubmissionsController({required this.isInquiry});

  final SubmissionService _service = SubmissionService();
  final TextEditingController searchCtrl = TextEditingController();

  final RxList<SubmissionModel> items = <SubmissionModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final RxnString statusFilter = RxnString();

  StreamSubscription? _rtSub;

  static const statuses = ['new', 'contacted', 'in_progress', 'resolved', 'spam'];

  @override
  void onInit() {
    super.onInit();
    load();
    _rtSub = RealtimeService().submissionEvents.listen((_) {
      load(silent: true);
    });
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = null;
    }
    try {
      final res = await _service.getSubmissions(
        isInquiry: isInquiry,
        status: statusFilter.value,
        search: searchCtrl.text.trim(),
      );
      items.assignAll(res.items);
    } catch (e) {
      if (!silent) error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void setStatusFilter(String value) {
    statusFilter.value = value.isEmpty ? null : value;
    load();
  }

  @override
  void onClose() {
    _rtSub?.cancel();
    searchCtrl.dispose();
    super.onClose();
  }
}
