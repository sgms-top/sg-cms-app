import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/media_model.dart';
import '../services/media_service.dart';

class MediaController extends GetxController {
  final MediaService _service = MediaService();
  final TextEditingController searchCtrl = TextEditingController();

  final RxList<MediaFolderModel> folderStack = <MediaFolderModel>[].obs;
  final RxList<MediaFolderModel> folders = <MediaFolderModel>[].obs;
  final RxList<MediaItemModel> files = <MediaItemModel>[].obs;

  final RxnString mimeFilter = RxnString();
  final RxBool isGrid = true.obs;
  final RxBool isLoading = true.obs;
  final RxBool isUploading = false.obs;
  final RxnString error = RxnString();

  MediaFolderModel? get currentFolder =>
      folderStack.isEmpty ? null : folderStack.last;

  @override
  void onInit() {
    super.onInit();
    loadCurrentLevel();
  }

  Future<void> loadCurrentLevel() async {
    isLoading.value = true;
    error.value = null;
    try {
      final parentId = currentFolder?.id ?? 'root';
      final results = await Future.wait([
        _service.getFolders(parentId: parentId),
        _service.getMedia(
          folderId: currentFolder?.id,
          search: searchCtrl.text.trim(),
          mime: mimeFilter.value,
        ),
      ]);
      folders.assignAll(results[0] as List<MediaFolderModel>);
      files.assignAll((results[1] as dynamic).items as List<MediaItemModel>);
    } catch (e) {
      error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void openFolder(MediaFolderModel folder) {
    folderStack.add(folder);
    loadCurrentLevel();
  }

  void navigateToBreadcrumb(int index) {
    if (index < 0 && folderStack.isEmpty) return;
    if (index >= 0 && index == folderStack.length - 1) return;
    if (index < 0) {
      folderStack.clear();
    } else {
      folderStack.removeRange(index + 1, folderStack.length);
    }
    loadCurrentLevel();
  }

  void setMimeFilter(String? value) {
    mimeFilter.value = value;
    loadCurrentLevel();
  }

  void toggleView() => isGrid.value = !isGrid.value;

  void clearSearch() {
    searchCtrl.clear();
    loadCurrentLevel();
  }

  Future<void> createFolder(String name) async {
    await _service.createFolder(name: name, parentId: currentFolder?.id);
    await loadCurrentLevel();
  }

  Future<void> renameFolder(String id, String name) async {
    await _service.renameFolder(id, name);
    await loadCurrentLevel();
  }

  Future<void> deleteFolder(String id) async {
    await _service.deleteFolder(id);
    await loadCurrentLevel();
  }

  Future<void> moveFile(MediaItemModel item, String? targetFolderId) async {
    if (item.folderId == targetFolderId) return;
    await _service.moveMedia(item.id, folderId: targetFolderId);
    await loadCurrentLevel();
  }

  Future<void> uploadFile(File file) async {
    isUploading.value = true;
    try {
      await _service.uploadMedia(file: file, folderId: currentFolder?.id);
      await loadCurrentLevel();
    } finally {
      isUploading.value = false;
    }
  }

  Future<void> deleteFile(String id) async {
    await _service.deleteMedia(id);
    await loadCurrentLevel();
  }

  @override
  void onClose() {
    searchCtrl.dispose();
    super.onClose();
  }
}
