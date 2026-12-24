import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../models/note_model.dart';
import '../services/note_service.dart';

class NotesController extends GetxController {
  final NoteService _service = NoteService();
  final TextEditingController searchCtrl = TextEditingController();

  final RxList<NoteModel> notes = <NoteModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxnString error = RxnString();
  final RxnString colorFilter = RxnString();
  final RxString searchQuery = ''.obs;
  final RxBool pinnedExpanded = true.obs;
  final RxBool selectionMode = false.obs;
  final RxSet<String> selectedIds = <String>{}.obs;
  final RxBool isBulkProcessing = false.obs;

  Timer? _searchDebounce;

  void toggleSelectionMode([bool? enable]) {
    final next = enable ?? !selectionMode.value;
    selectionMode.value = next;
    if (!next) selectedIds.clear();
  }

  void toggleSelect(String id) {
    if (selectedIds.contains(id)) {
      selectedIds.remove(id);
    } else {
      selectionMode.value = true;
      selectedIds.add(id);
    }
  }

  void selectAllUnpinned() {
    final unpinnedIds = unpinnedNotes.map((n) => n.id).toSet();
    if (unpinnedIds.isEmpty) return;
    final allUnpinnedSelected =
        unpinnedIds.every((id) => selectedIds.contains(id));
    if (allUnpinnedSelected) {
      selectedIds.removeAll(unpinnedIds);
    } else {
      selectedIds.addAll(unpinnedIds);
    }
  }

  Future<void> bulkDelete() async {
    if (selectedIds.isEmpty) return;
    isBulkProcessing.value = true;
    try {
      await Future.wait(
        selectedIds.toList().map((id) => _service.deleteNote(id)),
      );
      selectedIds.clear();
      selectionMode.value = false;
      await load(silent: true);
    } finally {
      isBulkProcessing.value = false;
    }
  }

  List<NoteModel> get filteredNotes {
    final color = colorFilter.value;
    if (color == null || color.isEmpty) return notes;
    return notes.where((n) => n.color.toLowerCase() == color).toList();
  }

  List<NoteModel> get pinnedNotes =>
      filteredNotes.where((n) => n.isPinned).toList();

  List<NoteModel> get unpinnedNotes =>
      filteredNotes.where((n) => !n.isPinned).toList();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  void onSearchChanged(String val) {
    searchQuery.value = val;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      load(silent: true);
    });
  }

  void setColorFilter(String? color) {
    colorFilter.value = (color == null || color.isEmpty) ? null : color;
  }

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      error.value = null;
    }
    try {
      final res = await _service.getNotes(search: searchCtrl.text.trim());
      notes.assignAll(res.items);
    } catch (e) {
      if (!silent) error.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> saveNote({
    NoteModel? existing,
    required String content,
    required String color,
    required bool isPinned,
  }) async {
    if (existing == null) {
      await _service.createNote(
        content: content,
        color: color,
        isPinned: isPinned,
      );
    } else {
      await _service.updateNote(
        existing.id,
        content: content,
        color: color,
        isPinned: isPinned,
      );
    }
    await load(silent: true);
  }

  Future<void> togglePin(NoteModel note) async {
    await _service.updateNote(
      note.id,
      content: note.content,
      color: note.color,
      isPinned: !note.isPinned,
    );
    await load(silent: true);
  }

  Future<void> deleteNote(String id) async {
    await _service.deleteNote(id);
    await load(silent: true);
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchCtrl.clear();
    searchQuery.value = '';
    load(silent: true);
  }

  @override
  void onClose() {
    _searchDebounce?.cancel();
    searchCtrl.dispose();
    super.onClose();
  }
}
