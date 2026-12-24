import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/download_model.dart';
import '../services/download_service.dart';

class DownloadBreadcrumb {
  final String? id;
  final String name;
  DownloadBreadcrumb({required this.id, required this.name});
}

class DownloadsController extends GetxController {
  final DownloadService service = DownloadService();
  final TextEditingController searchCtrl = TextEditingController();
  final ScrollController scrollCtrl = ScrollController();

  final Rxn<DownloadMetaModel> meta = Rxn<DownloadMetaModel>();
  final RxList<DownloadFolderModel> folders = <DownloadFolderModel>[].obs;
  final RxList<DownloadItemModel> items = <DownloadItemModel>[].obs;
  final RxList<DownloadBreadcrumb> breadcrumbs = <DownloadBreadcrumb>[].obs;

  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxnString error = RxnString();

  final RxBool inTrash = false.obs;
  final RxnString serviceFilter = RxnString();
  final RxnString postFilter = RxnString();
  final RxString searchQuery = ''.obs;

  int _page = 1;
  bool _hasMore = false;
  Timer? _searchDebounce;

  String? get currentFolderId =>
      breadcrumbs.isEmpty ? null : breadcrumbs.last.id;

  @override
  void onInit() {
    super.onInit();
    scrollCtrl.addListener(_onScroll);
    load();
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

  void onSearchChanged(String val) {
    searchQuery.value = val;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      load();
    });
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchCtrl.clear();
    searchQuery.value = '';
    load();
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = null;
    }
    try {
      final folderId = currentFolderId;
      final results = await Future.wait([
        service.getMeta().catchError((_) => DownloadMetaModel(
              services: [],
              posts: [],
              trashedCount: 0,
              allowedExtensions: DownloadMetaModel.defaultExtensions,
              maxSizeKb: 20480,
            )),
        if (!inTrash.value)
          service.getFolders(parentId: folderId ?? 'root')
        else
          Future.value(<DownloadFolderModel>[]),
        service.getDownloads(
          folderId: folderId,
          trash: inTrash.value,
          serviceId: serviceFilter.value,
          postId: postFilter.value,
          search: searchCtrl.text.trim(),
          page: 1,
        ),
      ]);

      meta.value = results[0] as DownloadMetaModel;
      folders.assignAll(results[1] as List<DownloadFolderModel>);
      final pageRes = results[2] as dynamic;
      items.assignAll(pageRes.items as List<DownloadItemModel>);
      _page = pageRes.currentPage as int;
      _hasMore = pageRes.hasMore as bool;
    } catch (e) {
      if (!silent) error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    isLoadingMore.value = true;
    try {
      final res = await service.getDownloads(
        folderId: currentFolderId,
        trash: inTrash.value,
        serviceId: serviceFilter.value,
        postId: postFilter.value,
        search: searchCtrl.text.trim(),
        page: _page + 1,
      );
      items.addAll(res.items);
      _page = res.currentPage;
      _hasMore = res.hasMore;
    } catch (_) {
    } finally {
      isLoadingMore.value = false;
    }
  }

  void openFolder(DownloadFolderModel folder) {
    inTrash.value = false;
    breadcrumbs.add(DownloadBreadcrumb(id: folder.id, name: folder.name));
    load();
  }

  void navigateToBreadcrumb(int index) {
    inTrash.value = false;
    if (index < 0) {
      breadcrumbs.clear();
    } else if (index < breadcrumbs.length) {
      breadcrumbs.removeRange(index + 1, breadcrumbs.length);
    }
    load();
  }

  void toggleTrash() {
    inTrash.value = !inTrash.value;
    load();
  }

  void setServiceFilter(String? val) {
    serviceFilter.value = (val == null || val.isEmpty) ? null : val;
    load();
  }

  void setPostFilter(String? val) {
    postFilter.value = (val == null || val.isEmpty) ? null : val;
    load();
  }

  Future<void> createFolder(String name) async {
    await service.createFolder(name: name, parentId: currentFolderId);
    await load(silent: true);
  }

  Future<void> renameFolder(String folderId, String name) async {
    await service.renameFolder(folderId, name);
    await load(silent: true);
  }

  Future<void> deleteFolder(String folderId) async {
    await service.deleteFolder(folderId);
    await load(silent: true);
  }

  Future<void> moveDownload(String downloadId, {String? folderId}) async {
    await service.moveDownload(downloadId, folderId: folderId);
    await load(silent: true);
  }

  Future<void> deleteDownload(String id) async {
    await service.deleteDownload(id);
    await load(silent: true);
  }

  Future<void> restoreDownload(String id) async {
    await service.restoreDownload(id);
    await load(silent: true);
  }

  Future<void> forceDeleteDownload(String id) async {
    await service.forceDeleteDownload(id);
    await load(silent: true);
  }

  Future<void> emptyTrash() async {
    await service.emptyTrash();
    await load(silent: true);
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchCtrl.dispose();
    scrollCtrl.dispose();
    super.onClose();
  }
}
