import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  Future<bool> _confirmDialog(
    BuildContext context,
    AppController app, {
    required String title,
    String? message,
    String? confirmLabel,
  }) async {
    final res = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(message ?? app.tr('delete_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirmLabel ?? app.tr('delete')),
          ),
        ],
      ),
    );
    return res == true;
  }

  Future<void> _showCreateFolderDialog(
    BuildContext context,
    AppController app,
    DownloadsController ctrl,
  ) async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.tr('new_folder')),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(labelText: app.tr('folder_name')),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(app.tr('create')),
          ),
        ],
      ),
    );
    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      try {
        await ctrl.createFolder(nameCtrl.text.trim());
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  Future<void> _showFolderActions(
    BuildContext context,
    AppController app,
    DownloadsController ctrl,
    DownloadFolderModel folder,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.drive_file_rename_outline_rounded),
              title: Text(app.tr('rename_folder')),
              onTap: () => Navigator.pop(ctx, 'rename'),
            ),
            ListTile(
              leading: const Icon(
                Icons.delete_outline_rounded,
                color: Color(0xFFEF4444),
              ),
              title: Text(
                app.tr('delete_folder'),
                style: const TextStyle(color: Color(0xFFEF4444)),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (action == 'rename' && context.mounted) {
      final nameCtrl = TextEditingController(text: folder.name);
      final ok = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(app.tr('rename_folder')),
          content: TextField(
            controller: nameCtrl,
            autofocus: true,
            decoration: InputDecoration(labelText: app.tr('folder_name')),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(app.tr('cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(app.tr('save')),
            ),
          ],
        ),
      );
      if (ok == true && nameCtrl.text.trim().isNotEmpty) {
        try {
          await ctrl.renameFolder(folder.id, nameCtrl.text.trim());
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(e.toString())));
          }
        }
      }
    } else if (action == 'delete' && context.mounted) {
      final confirmed = await _confirmDialog(
        context,
        app,
        title: app.tr('delete_folder'),
      );
      if (!confirmed) return;
      try {
        await ctrl.deleteFolder(folder.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  Future<void> _openUploadOrEditModal(
    BuildContext context,
    AppController app,
    DownloadsController ctrl, {
    DownloadItemModel? existing,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => _DownloadFormSheet(
        ctrl: ctrl,
        app: app,
        existing: existing,
      ),
    );
    if (saved == true) {
      ctrl.load(silent: true);
    }
  }

  Future<void> _showMoveToFolderDialog(
    BuildContext context,
    AppController app,
    DownloadsController ctrl,
    DownloadItemModel item,
  ) async {
    final rootFolders = await ctrl.service.getFolders(parentId: 'root');
    if (!context.mounted) return;

    final target = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  app.tr('move_to_folder'),
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: Text(app.tr('root_folder')),
              onTap: () => Navigator.pop(ctx, '__ROOT__'),
            ),
            ...rootFolders.map(
              (f) => ListTile(
                leading: const Icon(Icons.folder_rounded,
                    color: Color(0xFFF59E0B)),
                title: Text(f.name),
                onTap: () => Navigator.pop(ctx, f.id),
              ),
            ),
          ],
        ),
      ),
    );

    if (target == null) return;
    try {
      await ctrl.moveDownload(
        item.id,
        folderId: target == '__ROOT__' ? null : target,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(app.tr('saved_successfully'))),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _showItemActions(
    BuildContext context,
    AppController app,
    DownloadsController ctrl,
    DownloadItemModel item,
  ) async {
    if (ctrl.inTrash.value) {
      final action = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        ),
        builder: (ctx) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.restore_rounded,
                    color: Color(0xFF10B981)),
                title: Text(app.tr('restore')),
                onTap: () => Navigator.pop(ctx, 'restore'),
              ),
              ListTile(
                leading: const Icon(Icons.delete_forever_rounded,
                    color: Color(0xFFEF4444)),
                title: Text(
                  app.tr('delete_permanently'),
                  style: const TextStyle(color: Color(0xFFEF4444)),
                ),
                onTap: () => Navigator.pop(ctx, 'force'),
              ),
            ],
          ),
        ),
      );

      if (action == 'restore') {
        try {
          await ctrl.restoreDownload(item.id);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(e.toString())));
          }
        }
      } else if (action == 'force' && context.mounted) {
        final ok = await _confirmDialog(
          context,
          app,
          title: app.tr('delete_permanently'),
        );
        if (!ok) return;
        try {
          await ctrl.forceDeleteDownload(item.id);
        } catch (e) {
          if (context.mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(e.toString())));
          }
        }
      }
      return;
    }

    final action = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.link_rounded),
              title: Text(app.tr('copy_link')),
              onTap: () => Navigator.pop(ctx, 'copy'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(app.tr('edit')),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            ListTile(
              leading: const Icon(Icons.drive_file_move_outlined),
              title: Text(app.tr('move_to_folder')),
              onTap: () => Navigator.pop(ctx, 'move'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded,
                  color: Color(0xFFEF4444)),
              title: Text(
                app.tr('delete'),
                style: const TextStyle(color: Color(0xFFEF4444)),
              ),
              onTap: () => Navigator.pop(ctx, 'delete'),
            ),
          ],
        ),
      ),
    );

    if (!context.mounted) return;
    if (action == 'copy') {
      if (item.url.isNotEmpty) {
        Clipboard.setData(ClipboardData(text: item.url));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(app.tr('link_copied'))),
        );
      }
    } else if (action == 'edit') {
      _openUploadOrEditModal(context, app, ctrl, existing: item);
    } else if (action == 'move') {
      _showMoveToFolderDialog(context, app, ctrl, item);
    } else if (action == 'delete') {
      final ok = await _confirmDialog(context, app, title: app.tr('delete'));
      if (!ok) return;
      try {
        await ctrl.deleteDownload(item.id);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  Color _extColor(String ext) {
    switch (ext.toUpperCase()) {
      case 'PDF':
        return const Color(0xFFEF4444);
      case 'DOC':
      case 'DOCX':
        return const Color(0xFF2563EB);
      case 'XLS':
      case 'XLSX':
        return const Color(0xFF10B981);
      case 'PPT':
      case 'PPTX':
        return const Color(0xFFF97316);
      case 'ZIP':
        return const Color(0xFF8B5CF6);
      default:
        return const Color(0xFF64748B);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final ctrl = Get.isRegistered<DownloadsController>()
        ? Get.find<DownloadsController>()
        : Get.put(DownloadsController());
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Obx(() {
      final meta = ctrl.meta.value;
      final inTrash = ctrl.inTrash.value;
      final trashedCount = meta?.trashedCount ?? 0;
      final services = meta?.services ?? const <DownloadRefOption>[];
      final posts = meta?.posts ?? const <DownloadRefOption>[];

      return Scaffold(
        appBar: AppBar(
          title: Text(inTrash ? app.tr('trash') : app.tr('downloads')),
          actions: [
            if (!inTrash)
              IconButton(
                tooltip: app.tr('new_folder'),
                icon: const Icon(Icons.create_new_folder_outlined),
                onPressed: () => _showCreateFolderDialog(context, app, ctrl),
              ),
            if (inTrash && ctrl.items.isNotEmpty)
              TextButton.icon(
                onPressed: () async {
                  final ok = await _confirmDialog(
                    context,
                    app,
                    title: app.tr('empty_trash'),
                    confirmLabel: app.tr('empty_trash'),
                  );
                  if (!ok) return;
                  try {
                    await ctrl.emptyTrash();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context)
                          .showSnackBar(SnackBar(content: Text(e.toString())));
                    }
                  }
                },
                icon: const Icon(Icons.delete_sweep_outlined,
                    size: 18, color: Color(0xFFEF4444)),
                label: Text(
                  app.tr('empty_trash'),
                  style: const TextStyle(color: Color(0xFFEF4444)),
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: IconButton(
                tooltip: app.tr('trash'),
                onPressed: ctrl.toggleTrash,
                icon: Badge(
                  isLabelVisible: trashedCount > 0,
                  label: Text('$trashedCount'),
                  child: Icon(
                    inTrash
                        ? Icons.folder_open_rounded
                        : Icons.delete_outline_rounded,
                    color: inTrash ? brand.primary : null,
                  ),
                ),
              ),
            ),
          ],
        ),
        floatingActionButton: !inTrash
            ? FloatingActionButton.extended(
                heroTag: 'fab_downloads_upload',
                backgroundColor: brand.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                onPressed: () => _openUploadOrEditModal(context, app, ctrl),
                icon: const Icon(Icons.upload_file_rounded, size: 20),
                label: Text(app.tr('upload_download')),
              )
            : null,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: TextField(
                  controller: ctrl.searchCtrl,
                  onChanged: ctrl.onSearchChanged,
                  onSubmitted: (_) => ctrl.load(),
                  textInputAction: TextInputAction.search,
                  style: const TextStyle(fontSize: 14),
                  decoration: InputDecoration(
                    hintText: app.tr('search'),
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 20, color: cs.onSurfaceVariant),
                    suffixIcon: ctrl.searchQuery.value.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: ctrl.clearSearch,
                          )
                        : null,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            if (services.isNotEmpty || posts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    if (services.isNotEmpty)
                      Expanded(
                        child: _CompactDropdown(
                          value: services
                                  .any((s) => s.id == ctrl.serviceFilter.value)
                              ? ctrl.serviceFilter.value!
                              : '',
                          hint: app.tr('linked_service'),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(app.tr('linked_service')),
                            ),
                            ...services.map(
                              (s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(
                                  s.titleText,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: ctrl.setServiceFilter,
                        ),
                      ),
                    if (services.isNotEmpty && posts.isNotEmpty)
                      const SizedBox(width: 8),
                    if (posts.isNotEmpty)
                      Expanded(
                        child: _CompactDropdown(
                          value: posts.any((p) => p.id == ctrl.postFilter.value)
                              ? ctrl.postFilter.value!
                              : '',
                          hint: app.tr('linked_post'),
                          items: [
                            DropdownMenuItem(
                              value: '',
                              child: Text(app.tr('linked_post')),
                            ),
                            ...posts.map(
                              (p) => DropdownMenuItem(
                                value: p.id,
                                child: Text(
                                  p.titleText,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                          onChanged: ctrl.setPostFilter,
                        ),
                      ),
                  ],
                ),
              ),

            if (!inTrash)
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _BreadcrumbDropTarget(
                      label: app.tr('root_folder'),
                      isActive: ctrl.breadcrumbs.isEmpty,
                      onTap: () => ctrl.navigateToBreadcrumb(-1),
                      onAcceptDownload: (id) =>
                          ctrl.moveDownload(id, folderId: null),
                    ),
                    ...List.generate(ctrl.breadcrumbs.length, (idx) {
                      final crumb = ctrl.breadcrumbs[idx];
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.chevron_right_rounded,
                              size: 18, color: cs.onSurfaceVariant),
                          _BreadcrumbDropTarget(
                            label: crumb.name,
                            isActive: idx == ctrl.breadcrumbs.length - 1,
                            onTap: () => ctrl.navigateToBreadcrumb(idx),
                            onAcceptDownload: (id) =>
                                ctrl.moveDownload(id, folderId: crumb.id),
                          ),
                        ],
                      );
                    }),
                  ],
                ),
              ),

            const SizedBox(height: 6),

            Expanded(
              child: ctrl.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : ctrl.error.value != null
                      ? ErrorView(
                          message: ctrl.error.value!,
                          retryLabel: app.tr('retry'),
                          onRetry: () => ctrl.load(),
                        )
                      : (ctrl.folders.isEmpty && ctrl.items.isEmpty)
                          ? EmptyState(
                              icon: inTrash
                                  ? Icons.delete_outline_rounded
                                  : Icons.folder_open_rounded,
                              message: app.tr('no_data'),
                            )
                          : RefreshIndicator(
                              onRefresh: () => ctrl.load(),
                              child: ListView(
                                controller: ctrl.scrollCtrl,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 96),
                                children: [
                                  if (!inTrash && ctrl.folders.isNotEmpty) ...[
                                    GridView.builder(
                                      shrinkWrap: true,
                                      padding: EdgeInsets.zero,
                                      physics:
                                          const NeverScrollableScrollPhysics(),
                                      itemCount: ctrl.folders.length,
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 10,
                                        mainAxisSpacing: 10,
                                        childAspectRatio: 2.35,
                                      ),
                                      itemBuilder: (_, idx) {
                                        final folder = ctrl.folders[idx];
                                        return DragTarget<String>(
                                          onAcceptWithDetails: (details) =>
                                              ctrl.moveDownload(details.data,
                                                  folderId: folder.id),
                                          builder: (ctx, cand, _) {
                                            final hovering = cand.isNotEmpty;
                                            return GestureDetector(
                                              onLongPress: () =>
                                                  _showFolderActions(
                                                      context, app, ctrl, folder),
                                              child: PressableCard(
                                                borderRadius: 8,
                                                color: hovering
                                                    ? const Color(0xFFF59E0B)
                                                        .withValues(alpha: 0.16)
                                                    : null,
                                                onTap: () =>
                                                    ctrl.openFolder(folder),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 10),
                                                child: Row(
                                                  children: [
                                                    Container(
                                                      width: 38,
                                                      height: 38,
                                                      decoration: BoxDecoration(
                                                        color: const Color(
                                                                0xFFF59E0B)
                                                            .withValues(
                                                                alpha: 0.16),
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(8),
                                                      ),
                                                      child: const Icon(
                                                        Icons.folder_rounded,
                                                        color:
                                                            Color(0xFFF59E0B),
                                                        size: 22,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 10),
                                                    Expanded(
                                                      child: Column(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .center,
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            folder.name,
                                                            maxLines: 1,
                                                            overflow:
                                                                TextOverflow
                                                                    .ellipsis,
                                                            style:
                                                                const TextStyle(
                                                              fontSize: 13,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              height: 2),
                                                          Text(
                                                            '${folder.totalItems}',
                                                            style: TextStyle(
                                                              fontSize: 11,
                                                              color: cs
                                                                  .onSurfaceVariant,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w600,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                                    const SizedBox(height: 14),
                                  ],

                                  ...ctrl.items.map((item) {
                                    final ext = item.fileExtension;
                                    final extColor = _extColor(ext);
                                    final card = _DownloadFileCard(
                                      item: item,
                                      ext: ext,
                                      extColor: extColor,
                                      app: app,
                                      onTap: () => _showItemActions(
                                          context, app, ctrl, item),
                                    );

                                    if (inTrash) {
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: card,
                                      );
                                    }

                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: LongPressDraggable<String>(
                                        data: item.id,
                                        feedback: Material(
                                          color: Colors.transparent,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 10),
                                            decoration: BoxDecoration(
                                              color: brand.primary,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(
                                                    Icons.description_outlined,
                                                    color: Colors.white,
                                                    size: 18),
                                                const SizedBox(width: 8),
                                                Text(
                                                  item.titleText,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        childWhenDragging: Opacity(
                                          opacity: 0.4,
                                          child: card,
                                        ),
                                        child: card,
                                      ),
                                    );
                                  }),

                                  if (ctrl.isLoadingMore.value)
                                    const Padding(
                                      padding: EdgeInsets.all(16),
                                      child: Center(
                                          child: CircularProgressIndicator()),
                                    ),
                                ],
                              ),
                            ),
            ),
          ],
        ),
      );
    });
  }
}

class _DownloadFileCard extends StatelessWidget {
  final DownloadItemModel item;
  final String ext;
  final Color extColor;
  final AppController app;
  final VoidCallback onTap;

  const _DownloadFileCard({
    required this.item,
    required this.ext,
    required this.extColor,
    required this.app,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;

    return PressableCard(
      borderRadius: 8,
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: extColor.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              ext.length > 4 ? ext.substring(0, 4) : ext,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: extColor,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.titleText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: (item.isActive
                                ? const Color(0xFF10B981)
                                : cs.outline)
                            .withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.isActive ? app.tr('active') : app.tr('inactive'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: item.isActive
                              ? const Color(0xFF10B981)
                              : cs.outline,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    item.fileName,
                    if (item.formattedSize.isNotEmpty) item.formattedSize,
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 7),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (item.serviceTitle != null &&
                        item.serviceTitle!.isNotEmpty)
                      _MiniTag(
                        icon: Icons.design_services_outlined,
                        label: item.serviceTitle!,
                        color: brand.primary,
                      ),
                    if (item.postTitle != null && item.postTitle!.isNotEmpty)
                      _MiniTag(
                        icon: Icons.article_outlined,
                        label: item.postTitle!,
                        color: const Color(0xFF0EA5E9),
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.download_rounded,
                            size: 13, color: cs.onSurfaceVariant),
                        const SizedBox(width: 3),
                        Text(
                          '${item.downloadCount}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          Icon(Icons.more_vert_rounded, size: 19, color: cs.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _MiniTag extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MiniTag({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: color),
          const SizedBox(width: 4),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 120),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactDropdown extends StatelessWidget {
  final String value;
  final String hint;
  final List<DropdownMenuItem<String>> items;
  final void Function(String?) onChanged;

  const _CompactDropdown({
    required this.value,
    required this.hint,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: cs.onSurface,
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }
}

class _BreadcrumbDropTarget extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  final void Function(String downloadId) onAcceptDownload;

  const _BreadcrumbDropTarget({
    required this.label,
    required this.isActive,
    required this.onTap,
    required this.onAcceptDownload,
  });

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    return DragTarget<String>(
      onAcceptWithDetails: (d) => onAcceptDownload(d.data),
      builder: (_, cand, _) {
        final hovering = cand.isNotEmpty;
        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: hovering
                  ? brand.primary.withValues(alpha: 0.2)
                  : (isActive
                      ? brand.primary.withValues(alpha: 0.12)
                      : Colors.transparent),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
                color: isActive ? brand.primary : cs.onSurfaceVariant,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _DownloadFormSheet extends StatefulWidget {
  final DownloadsController ctrl;
  final AppController app;
  final DownloadItemModel? existing;

  const _DownloadFormSheet({
    required this.ctrl,
    required this.app,
    this.existing,
  });

  @override
  State<_DownloadFormSheet> createState() => _DownloadFormSheetState();
}

class _DownloadFormSheetState extends State<_DownloadFormSheet> {
  final TranslateService _translateService = TranslateService();

  late List<LanguageModel> _languages;
  late String _selectedLang;

  final Map<String, String> _titles = {};
  final Map<String, String> _descriptions = {};

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _descCtrl = TextEditingController();

  File? _pickedFile;
  String? _serviceId;
  String? _postId;
  bool _isActive = true;
  bool _saving = false;
  bool _translating = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _languages = widget.app.languages.isNotEmpty
        ? List<LanguageModel>.from(widget.app.languages)
        : [
            LanguageModel(
              code: widget.app.langCode,
              name: widget.app.langCode.toUpperCase(),
              nativeName: widget.app.langCode.toUpperCase(),
              direction: widget.app.textDirection == TextDirection.rtl
                  ? 'rtl'
                  : 'ltr',
              isDefault: true,
            ),
          ];
    _selectedLang = _languages
        .firstWhere(
          (l) => l.code == widget.app.langCode,
          orElse: () => _languages.first,
        )
        .code;

    if (widget.existing != null) {
      final ex = widget.existing!;
      _titles.addAll(ex.title);
      _descriptions.addAll(ex.description);
      _serviceId = ex.serviceId;
      _postId = ex.postId;
      _isActive = ex.isActive;
    }
    _loadLang(_selectedLang);
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _saveLang() {
    _titles[_selectedLang] = _titleCtrl.text;
    _descriptions[_selectedLang] = _descCtrl.text;
  }

  void _loadLang(String lang) {
    _titleCtrl.text = _titles[lang] ?? '';
    _descCtrl.text = _descriptions[lang] ?? '';
  }

  void _switchLang(String lang) {
    if (lang == _selectedLang) return;
    _saveLang();
    setState(() {
      _selectedLang = lang;
      _loadLang(lang);
    });
  }

  Future<void> _autoTranslate() async {
    if (_translating) return;
    _saveLang();
    final items = <TranslateItem>[];
    if (_titleCtrl.text.trim().isNotEmpty) {
      items.add(TranslateItem(key: 'title', text: _titleCtrl.text.trim()));
    }
    if (_descCtrl.text.trim().isNotEmpty) {
      items.add(TranslateItem(key: 'description', text: _descCtrl.text.trim()));
    }
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.app.tr('nothing_to_translate'))),
      );
      return;
    }

    setState(() => _translating = true);
    try {
      final res = await _translateService.translate(
        source: _selectedLang,
        items: items,
      );
      if (!mounted) return;
      setState(() {
        res.forEach((lang, fields) {
          if (fields['title'] != null && fields['title']!.isNotEmpty) {
            _titles[lang] = fields['title']!;
          }
          if (fields['description'] != null &&
              fields['description']!.isNotEmpty) {
            _descriptions[lang] = fields['description']!;
          }
        });
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.app.tr('translated_successfully'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Future<void> _pickFile() async {
    final exts = widget.ctrl.meta.value?.allowedExtensions ??
        DownloadMetaModel.defaultExtensions;
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: exts,
    );
    if (res != null && res.files.single.path != null && mounted) {
      setState(() => _pickedFile = File(res.files.single.path!));
    }
  }

  Future<void> _submit() async {
    if (_saving) return;
    _saveLang();

    final cleanTitles = <String, String>{};
    _titles.forEach((k, v) {
      if (v.trim().isNotEmpty) cleanTitles[k] = v.trim();
    });
    if (cleanTitles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.app.tr('title_required_one_lang'))),
      );
      return;
    }

    if (!_isEdit && _pickedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.app.tr('file_required'))),
      );
      return;
    }

    final cleanDesc = <String, String>{};
    _descriptions.forEach((k, v) {
      if (v.trim().isNotEmpty) cleanDesc[k] = v.trim();
    });

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await widget.ctrl.service.updateDownload(
          widget.existing!.id,
          title: cleanTitles,
          description: cleanDesc,
          serviceId: _serviceId,
          postId: _postId,
          folderId: widget.existing!.folderId,
          isActive: _isActive,
          replacementFile: _pickedFile,
        );
      } else {
        await widget.ctrl.service.createDownload(
          file: _pickedFile!,
          title: cleanTitles,
          description: cleanDesc,
          serviceId: _serviceId,
          postId: _postId,
          folderId: widget.ctrl.currentFolderId,
          isActive: _isActive,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final services =
        widget.ctrl.meta.value?.services ?? const <DownloadRefOption>[];
    final posts = widget.ctrl.meta.value?.posts ?? const <DownloadRefOption>[];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              _isEdit ? app.tr('edit_download') : app.tr('upload_download'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _selectedLang,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: app.tr('language'),
                      prefixIcon: const Icon(Icons.language_rounded, size: 20),
                    ),
                    items: _languages.map((l) {
                      final filled =
                          (_titles[l.code]?.trim().isNotEmpty ?? false) ||
                              (l.code == _selectedLang &&
                                  _titleCtrl.text.trim().isNotEmpty);
                      return DropdownMenuItem(
                        value: l.code,
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                '${l.nativeName} (${l.code.toUpperCase()})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (filled) ...[
                              const SizedBox(width: 6),
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) _switchLang(val);
                    },
                  ),
                ),
                if ((app.config.value?.autoTranslateEnabled ?? false) &&
                    _languages.length > 1) ...[
                  const SizedBox(width: 8),
                  Builder(builder: (context) {
                    final isDark =
                        Theme.of(context).brightness == Brightness.dark;
                    final fg = isDark ? Colors.white : brand.primary;
                    return FilledButton.tonalIcon(
                      onPressed: _translating ? null : _autoTranslate,
                      style: FilledButton.styleFrom(
                        backgroundColor: isDark
                            ? brand.accent.withValues(alpha: 0.22)
                            : brand.primary.withValues(alpha: 0.12),
                        foregroundColor: fg,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: _translating
                          ? SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: fg,
                              ),
                            )
                          : Icon(Icons.auto_awesome_rounded,
                              size: 17, color: fg),
                      label: Text(
                        app.tr('auto_translate'),
                        style: const TextStyle(fontSize: 11.5),
                      ),
                    );
                  }),
                ],
              ],
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: '${app.tr('title')} (${_selectedLang.toUpperCase()})',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText:
                    '${app.tr('description')} (${_selectedLang.toUpperCase()})',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file_rounded, size: 18),
              label: Text(
                _pickedFile != null
                    ? _pickedFile!.path.split('/').last
                    : (_isEdit
                        ? app.tr('replace_file_optional')
                        : app.tr('choose_file')),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(height: 12),

            if (services.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue:
                    services.any((s) => s.id == _serviceId) ? _serviceId : '',
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: app.tr('linked_service'),
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('—')),
                  ...services.map(
                    (s) => DropdownMenuItem(
                      value: s.id,
                      child: Text(s.titleText, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (v) => setState(
                    () => _serviceId = (v == null || v.isEmpty) ? null : v),
              ),
              const SizedBox(height: 12),
            ],

            if (posts.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: posts.any((p) => p.id == _postId) ? _postId : '',
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: app.tr('linked_post'),
                ),
                items: [
                  const DropdownMenuItem(value: '', child: Text('—')),
                  ...posts.map(
                    (p) => DropdownMenuItem(
                      value: p.id,
                      child: Text(p.titleText, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
                onChanged: (v) => setState(
                    () => _postId = (v == null || v.isEmpty) ? null : v),
              ),
              const SizedBox(height: 8),
            ],

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                app.tr('active'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
            const SizedBox(height: 12),

            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(app.tr('save')),
            ),
          ],
        ),
      ),
    );
  }
}
