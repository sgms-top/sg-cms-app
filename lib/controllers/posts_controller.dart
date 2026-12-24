import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/post_model.dart';
import '../services/post_service.dart';

class PostsController extends GetxController {
  final PostService _service = PostService();
  final TextEditingController searchCtrl = TextEditingController();
  final ScrollController scrollCtrl = ScrollController();

  final RxList<PostModel> posts = <PostModel>[].obs;
  final Rxn<PostMetaModel> meta = Rxn<PostMetaModel>();
  final RxInt totalCount = 0.obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxnString error = RxnString();

  final RxnString statusFilter = RxnString();
  final RxnString categoryFilter = RxnString();
  final RxString searchQuery = ''.obs;

  int _page = 1;
  bool _hasMore = false;
  Timer? _searchDebounce;

  bool get hasActiveFilters =>
      statusFilter.value != null ||
      categoryFilter.value != null ||
      searchQuery.value.trim().isNotEmpty;

  @override
  void onInit() {
    super.onInit();
    _loadMeta();
    load(refresh: true);
    scrollCtrl.addListener(_onScroll);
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

  Future<void> _loadMeta() async {
    try {
      meta.value = await _service.getMeta();
    } catch (_) {}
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
      if (meta.value == null) {
        _loadMeta();
      }
      final res = await _service.getPosts(
        status: statusFilter.value,
        categoryId: categoryFilter.value,
        search: searchCtrl.text.trim(),
        page: 1,
        perPage: 18,
      );
      posts.assignAll(res.items);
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
      final res = await _service.getPosts(
        status: statusFilter.value,
        categoryId: categoryFilter.value,
        search: searchCtrl.text.trim(),
        page: _page + 1,
        perPage: 18,
      );
      posts.addAll(res.items);
      totalCount.value = res.total;
      _page = res.currentPage;
      _hasMore = res.hasMore;
    } catch (_) {
    } finally {
      isLoadingMore.value = false;
    }
  }

  void setStatusFilter(String value) {
    statusFilter.value = value.isEmpty ? null : value;
    load(refresh: true);
  }

  void setCategoryFilter(String? value) {
    categoryFilter.value = (value == null || value.isEmpty) ? null : value;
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
    categoryFilter.value = null;
    load(refresh: true);
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchCtrl.dispose();
    scrollCtrl.dispose();
    super.onClose();
  }
}
