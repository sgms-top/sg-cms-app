import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/testimonial_model.dart';
import '../services/testimonial_service.dart';

class TestimonialsController extends GetxController {
  final TestimonialService _service = TestimonialService();
  final TextEditingController searchCtrl = TextEditingController();

  final RxList<TestimonialModel> items = <TestimonialModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();

  final RxString filter = 'all'.obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    error.value = null;
    try {
      final f = filter.value;
      final res = await _service.getTestimonials(
        isVisible: f == 'visible' ? true : null,
        isLegalApproved: f == 'approved' ? true : null,
        needsAction: f == 'needs_action' ? true : null,
        search: searchCtrl.text.trim(),
      );
      items.assignAll(res.items);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void setFilter(String value) {
    filter.value = value;
    load();
  }

  Future<void> updateTestimonial(
    String id, {
    required bool isVisible,
    required bool isLegalApproved,
    required int rating,
    int? sortOrder,
  }) async {
    await _service.updateTestimonial(
      id,
      isVisible: isVisible,
      isLegalApproved: isLegalApproved,
      rating: rating,
      sortOrder: sortOrder,
    );
    await load();
  }

  Future<void> deleteTestimonial(String id) async {
    await _service.deleteTestimonial(id);
    await load();
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }
}
