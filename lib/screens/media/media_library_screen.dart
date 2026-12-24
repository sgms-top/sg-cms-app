import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/widgets/widgets.dart';

class MediaLibraryScreen extends StatelessWidget {
  const MediaLibraryScreen({super.key});

  static const Color _gold = Color(0xFFF59E0B);
  static const Color _goldDark = Color(0xFFD97706);

  Future<void> _createFolderDialog(
    BuildContext context,
    MediaController ctrl,
    AppController app,
  ) async {
    final nameCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('new_folder')),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(hintText: app.tr('folder_name')),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('create')),
          ),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    try {
      await ctrl.createFolder(nameCtrl.text.trim());
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  Future<void> _renameFolderDialog(
    BuildContext context,
    MediaController ctrl,
    MediaFolderModel folder,
    AppController app,
  ) async {
    final nameCtrl = TextEditingController(text: folder.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('rename_folder')),
        content: TextField(
          controller: nameCtrl,
          autofocus: true,
          decoration: InputDecoration(hintText: app.tr('new_name')),
          onSubmitted: (_) => Navigator.pop(ctx, true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('save')),
          ),
        ],
      ),
    );
    if (ok != true || nameCtrl.text.trim().isEmpty) return;
    try {
      await ctrl.renameFolder(folder.id, nameCtrl.text.trim());
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  Future<void> _confirmDeleteFolder(
    BuildContext context,
    MediaController ctrl,
    MediaFolderModel folder,
    AppController app,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('delete')),
        content: Text(app.tr('delete_folder_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ctrl.deleteFolder(folder.id);
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  Future<void> _showFolderMenu(
    BuildContext context,
    MediaController ctrl,
    MediaFolderModel folder,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) async {
    if (!canEdit && !canDelete) return;
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.folder_rounded, color: _gold),
              title: Text(
                folder.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${folder.totalCount} ${app.tr('items_count')}'),
            ),
            const Divider(height: 1),
            if (canEdit)
              ListTile(
                leading: const Icon(Icons.drive_file_rename_outline_rounded),
                title: Text(app.tr('rename')),
                onTap: () {
                  Navigator.pop(ctx);
                  _renameFolderDialog(context, ctrl, folder, app);
                },
              ),
            if (canDelete)
              ListTile(
                leading:
                    const Icon(Icons.delete_outline_rounded, color: Colors.red),
                title: Text(
                  app.tr('delete'),
                  style: const TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmDeleteFolder(context, ctrl, folder, app);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _moveFile(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    String? targetFolderId, {
    required String targetName,
  }) async {
    if (item.folderId == targetFolderId) return;
    try {
      await ctrl.moveFile(item, targetFolderId);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Moved "${item.originalName}" to $targetName')),
        );
      }
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  Future<void> _showMoveDialog(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    AppController app,
  ) async {
    final destinations = <({String? id, String label, IconData icon})>[
      (id: null, label: app.tr('root_folder'), icon: Icons.home_outlined),
      for (final crumb in ctrl.folderStack)
        if (crumb.id != ctrl.currentFolder?.id)
          (id: crumb.id, label: crumb.name, icon: Icons.folder_open_rounded),
      for (final f in ctrl.folders)
        (id: f.id, label: f.name, icon: Icons.folder_rounded),
    ];

    final picked = await showDialog<({String? id, String label})>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('move_to_folder')),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: destinations.length,
            itemBuilder: (_, idx) {
              final d = destinations[idx];
              return ListTile(
                leading: Icon(d.icon, color: _goldDark),
                title: Text(d.label),
                onTap: () => Navigator.pop(ctx, (id: d.id, label: d.label)),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(app.tr('cancel')),
          ),
        ],
      ),
    );

    if (picked == null || !context.mounted) return;
    await _moveFile(context, ctrl, item, picked.id, targetName: picked.label);
  }

  Future<void> _confirmDeleteFile(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    AppController app,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('delete')),
        content: Text(app.tr('delete_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ctrl.deleteFile(item.id);
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  Future<void> _showFilePreview(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 280),
                  color: Theme.of(ctx).colorScheme.surfaceContainerHighest,
                  child: item.isImage && UrlHelper.isValidNetworkUrl(item.url)
                      ? CachedNetworkImage(
                          imageUrl: item.url,
                          fit: BoxFit.contain,
                          errorWidget: (_, _, _) => const SizedBox(
                            height: 160,
                            child: Center(
                              child: Icon(Icons.broken_image_outlined, size: 54),
                            ),
                          ),
                        )
                      : SizedBox(
                          height: 150,
                          child: Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  item.isVideo
                                      ? Icons.play_circle_fill_rounded
                                      : Icons.insert_drive_file_rounded,
                                  size: 54,
                                  color: Theme.of(ctx).colorScheme.primary,
                                ),
                                const SizedBox(height: 6),
                                Chip(label: Text(item.extensionLabel)),
                              ],
                            ),
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                item.originalName,
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                '${item.mimeType ?? item.extensionLabel} • ${item.formattedSize}',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: item.url));
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(app.tr('url_copied'))),
                        );
                      }
                    },
                    icon: const Icon(Icons.copy_rounded, size: 18),
                    label: Text(app.tr('copy_url')),
                  ),
                  if (canEdit)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _showMoveDialog(context, ctrl, item, app);
                      },
                      icon: const Icon(Icons.drive_file_move_outlined, size: 18),
                      label: Text(app.tr('move_to_folder')),
                    ),
                  if (canDelete)
                    OutlinedButton.icon(
                      style:
                          OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _confirmDeleteFile(context, ctrl, item, app);
                      },
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: Text(app.tr('delete')),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadFromSource(
    BuildContext context,
    MediaController ctrl,
    AppController app,
  ) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(app.tr('camera')),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(app.tr('gallery')),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.upload_file_outlined),
              title: Text(app.tr('pick_file')),
              onTap: () => Navigator.pop(ctx, 'file'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;

    final imagePicker = ImagePicker();
    File? picked;
    if (choice == 'camera') {
      final x = await imagePicker.pickImage(source: ImageSource.camera);
      if (x != null) picked = File(x.path);
    } else if (choice == 'gallery') {
      final x = await imagePicker.pickImage(source: ImageSource.gallery);
      if (x != null) picked = File(x.path);
    } else {
      final res = await FilePicker.platform.pickFiles();
      if (res != null && res.files.single.path != null) {
        picked = File(res.files.single.path!);
      }
    }

    if (picked == null) return;
    try {
      await ctrl.uploadFile(picked);
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final auth = Get.find<AuthController>();
    final ctrl = Get.put(MediaController());

    return Obx(() {
      final user = auth.user.value;
      final canCreate = PermissionHelper.hasAny(
          user, [Permissions.mediaCreate, Permissions.mediaManage]);
      final canEdit = PermissionHelper.hasAny(
          user, [Permissions.mediaEdit, Permissions.mediaManage]);
      final canDelete = PermissionHelper.hasAny(
          user, [Permissions.mediaDelete, Permissions.mediaManage]);

      return Scaffold(
        appBar: AppBar(
          title: Text(app.tr('media')),
          actions: [
            IconButton(
              tooltip: ctrl.isGrid.value
                  ? app.tr('list_view')
                  : app.tr('grid_view'),
              icon: Icon(
                ctrl.isGrid.value
                    ? Icons.view_list_rounded
                    : Icons.grid_view_rounded,
              ),
              onPressed: ctrl.toggleView,
            ),
            if (canCreate)
              IconButton(
                tooltip: app.tr('new_folder'),
                icon: const Icon(Icons.create_new_folder_outlined),
                onPressed: () => _createFolderDialog(context, ctrl, app),
              ),
          ],
        ),
        floatingActionButton: canCreate
            ? FloatingActionButton.extended(
                heroTag: 'fab_media_upload',
                onPressed: ctrl.isUploading.value
                    ? null
                    : () => _uploadFromSource(context, ctrl, app),
                icon: ctrl.isUploading.value
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.cloud_upload_outlined),
                label: Text(app.tr('upload_media')),
              )
            : null,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
              child: TextField(
                controller: ctrl.searchCtrl,
                decoration: InputDecoration(
                  hintText: app.tr('search'),
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: ctrl.searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: ctrl.clearSearch,
                        )
                      : null,
                ),
                onSubmitted: (_) => ctrl.loadCurrentLevel(),
              ),
            ),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _mimeChip(ctrl, app.tr('all'), null),
                  const SizedBox(width: 8),
                  _mimeChip(ctrl, app.tr('images'), 'image'),
                  const SizedBox(width: 8),
                  _mimeChip(ctrl, app.tr('videos'), 'video'),
                  const SizedBox(width: 8),
                  _mimeChip(ctrl, app.tr('documents'), 'application'),
                ],
              ),
            ),
            const SizedBox(height: 8),
            _buildBreadcrumbBar(context, ctrl, app),
            const Divider(height: 1),
            Expanded(
              child: ctrl.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : ctrl.error.value != null
                      ? ErrorView(
                          message: ctrl.error.value!,
                          retryLabel: app.tr('retry'),
                          onRetry: ctrl.loadCurrentLevel,
                        )
                      : (ctrl.folders.isEmpty && ctrl.files.isEmpty)
                          ? EmptyState(
                              icon: Icons.perm_media_outlined,
                              message: app.tr('no_data'),
                            )
                          : RefreshIndicator(
                              onRefresh: ctrl.loadCurrentLevel,
                              child: CustomScrollView(
                                slivers: [
                                  if (ctrl.folders.isNotEmpty) ...[
                                    SliverPadding(
                                      padding: const EdgeInsets.fromLTRB(
                                          16, 14, 16, 8),
                                      sliver: SliverToBoxAdapter(
                                        child: Text(
                                          app.tr('folders'),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                  fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                    ctrl.isGrid.value
                                        ? SliverPadding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 16),
                                            sliver: SliverGrid(
                                              gridDelegate:
                                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 2,
                                                crossAxisSpacing: 12,
                                                mainAxisSpacing: 12,
                                                childAspectRatio: 1.55,
                                              ),
                                              delegate:
                                                  SliverChildBuilderDelegate(
                                                (_, i) => _buildFolderCard(
                                                  context,
                                                  ctrl,
                                                  ctrl.folders[i],
                                                  app,
                                                  canEdit,
                                                  canDelete,
                                                ),
                                                childCount: ctrl.folders.length,
                                              ),
                                            ),
                                          )
                                        : SliverPadding(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 16),
                                            sliver: SliverList(
                                              delegate:
                                                  SliverChildBuilderDelegate(
                                                (_, i) => Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: 8),
                                                  child: _buildFolderListTile(
                                                    context,
                                                    ctrl,
                                                    ctrl.folders[i],
                                                    app,
                                                    canEdit,
                                                    canDelete,
                                                  ),
                                                ),
                                                childCount: ctrl.folders.length,
                                              ),
                                            ),
                                          ),
                                  ],
                                  if (ctrl.files.isNotEmpty) ...[
                                    SliverPadding(
                                      padding: const EdgeInsets.fromLTRB(
                                          16, 16, 16, 8),
                                      sliver: SliverToBoxAdapter(
                                        child: Text(
                                          '${app.tr('files')} (${ctrl.files.length})',
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelLarge
                                              ?.copyWith(
                                                  fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                    ctrl.isGrid.value
                                        ? SliverPadding(
                                            padding: const EdgeInsets.fromLTRB(
                                                16, 0, 16, 96),
                                            sliver: SliverGrid(
                                              gridDelegate:
                                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 3,
                                                crossAxisSpacing: 10,
                                                mainAxisSpacing: 10,
                                                childAspectRatio: 0.85,
                                              ),
                                              delegate:
                                                  SliverChildBuilderDelegate(
                                                (_, i) => _buildDraggableFile(
                                                  context,
                                                  ctrl,
                                                  ctrl.files[i],
                                                  app,
                                                  canEdit,
                                                  canDelete,
                                                  isGrid: true,
                                                ),
                                                childCount: ctrl.files.length,
                                              ),
                                            ),
                                          )
                                        : SliverPadding(
                                            padding: const EdgeInsets.fromLTRB(
                                                16, 0, 16, 96),
                                            sliver: SliverList(
                                              delegate:
                                                  SliverChildBuilderDelegate(
                                                (_, i) => Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                          bottom: 8),
                                                  child: _buildDraggableFile(
                                                    context,
                                                    ctrl,
                                                    ctrl.files[i],
                                                    app,
                                                    canEdit,
                                                    canDelete,
                                                    isGrid: false,
                                                  ),
                                                ),
                                                childCount: ctrl.files.length,
                                              ),
                                            ),
                                          ),
                                  ],
                                  if (ctrl.files.isEmpty)
                                    const SliverToBoxAdapter(
                                      child: SizedBox(height: 96),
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

  Widget _mimeChip(MediaController ctrl, String label, String? value) {
    return ChoiceChip(
      label: Text(label),
      selected: ctrl.mimeFilter.value == value,
      onSelected: (_) => ctrl.setMimeFilter(value),
    );
  }

  Widget _buildBreadcrumbBar(
    BuildContext context,
    MediaController ctrl,
    AppController app,
  ) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          _breadcrumbTarget(
            context,
            ctrl,
            label: app.tr('root_folder'),
            icon: Icons.home_rounded,
            folderId: null,
            isActive: ctrl.folderStack.isEmpty,
            onTap: () => ctrl.navigateToBreadcrumb(-1),
          ),
          for (int i = 0; i < ctrl.folderStack.length; i++) ...[
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4),
              child: Icon(Icons.chevron_right_rounded, size: 18),
            ),
            _breadcrumbTarget(
              context,
              ctrl,
              label: ctrl.folderStack[i].name,
              folderId: ctrl.folderStack[i].id,
              isActive: i == ctrl.folderStack.length - 1,
              onTap: () => ctrl.navigateToBreadcrumb(i),
            ),
          ],
        ],
      ),
    );
  }

  Widget _breadcrumbTarget(
    BuildContext context,
    MediaController ctrl, {
    required String label,
    IconData? icon,
    required String? folderId,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return DragTarget<MediaItemModel>(
      onWillAcceptWithDetails: (d) => d.data.folderId != folderId,
      onAcceptWithDetails: (d) => _moveFile(
        context,
        ctrl,
        d.data,
        folderId,
        targetName: label,
      ),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: hovering
                  ? _gold.withValues(alpha: 0.22)
                  : (isActive
                      ? cs.primaryContainer.withValues(alpha: 0.5)
                      : Colors.transparent),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: hovering ? _gold : Colors.transparent,
                width: 2,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: hovering ? _goldDark : cs.primary),
                  const SizedBox(width: 4),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: isActive || hovering
                        ? FontWeight.bold
                        : FontWeight.w500,
                    color: hovering ? _goldDark : null,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFolderCard(
    BuildContext context,
    MediaController ctrl,
    MediaFolderModel folder,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DragTarget<MediaItemModel>(
      onAcceptWithDetails: (d) =>
          _moveFile(context, ctrl, d.data, folder.id, targetName: folder.name),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return GestureDetector(
          onTap: () => ctrl.openFolder(folder),
          onLongPress: () =>
              _showFolderMenu(context, ctrl, folder, app, canEdit, canDelete),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: hovering
                  ? [
                      BoxShadow(
                        color: _gold.withValues(alpha: 0.45),
                        blurRadius: 10,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 64,
                  height: 14,
                  margin: const EdgeInsets.only(left: 10),
                  decoration: BoxDecoration(
                    color: hovering
                        ? _gold
                        : (isDark ? const Color(0xFFB45309) : _gold),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                  ),
                ),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: isDark
                          ? null
                          : const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFFFEF3C7), Color(0xFFFDE68A)],
                            ),
                      color: isDark ? const Color(0xFF1E293B) : null,
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(14),
                        bottomLeft: Radius.circular(14),
                        bottomRight: Radius.circular(14),
                      ),
                      border: Border.all(
                        color: hovering
                            ? _gold
                            : (isDark
                                ? _gold.withValues(alpha: 0.55)
                                : _gold.withValues(alpha: 0.4)),
                        width: hovering ? 2.5 : 1.2,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(
                              Icons.folder_rounded,
                              color: isDark ? _gold : _goldDark,
                              size: 26,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: _gold.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${folder.totalCount}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isDark
                                      ? const Color(0xFFFCD34D)
                                      : const Color(0xFF92400E),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          folder.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF78350F),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFolderListTile(
    BuildContext context,
    MediaController ctrl,
    MediaFolderModel folder,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DragTarget<MediaItemModel>(
      onAcceptWithDetails: (d) =>
          _moveFile(context, ctrl, d.data, folder.id, targetName: folder.name),
      builder: (context, candidates, _) {
        final hovering = candidates.isNotEmpty;
        return Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: hovering ? _gold : _gold.withValues(alpha: 0.45),
              width: hovering ? 2.5 : 1,
            ),
          ),
          color: hovering
              ? _gold.withValues(alpha: 0.14)
              : (isDark ? const Color(0xFF1E293B) : const Color(0xFFFFFBEB)),
          child: ListTile(
            leading: Icon(Icons.folder_rounded,
                color: isDark ? _gold : _goldDark, size: 30),
            title: Text(
              folder.name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle: Text('${folder.totalCount} ${app.tr('items_count')}'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => ctrl.openFolder(folder),
            onLongPress: () =>
                _showFolderMenu(context, ctrl, folder, app, canEdit, canDelete),
          ),
        );
      },
    );
  }

  Widget _buildDraggableFile(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    AppController app,
    bool canEdit,
    bool canDelete, {
    required bool isGrid,
  }) {
    final content = isGrid
        ? _buildFileGridCard(context, ctrl, item, app, canEdit, canDelete)
        : _buildFileListTile(context, ctrl, item, app, canEdit, canDelete);

    if (!canEdit) return content;

    return LongPressDraggable<MediaItemModel>(
      data: item,
      feedback: Material(
        elevation: 8,
        borderRadius: BorderRadius.circular(12),
        color: Colors.transparent,
        child: Opacity(
          opacity: 0.85,
          child: Container(
            width: 110,
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _gold, width: 2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  item.isImage
                      ? Icons.image_rounded
                      : (item.isVideo
                          ? Icons.videocam_rounded
                          : Icons.insert_drive_file_rounded),
                  color: _goldDark,
                  size: 28,
                ),
                const SizedBox(height: 4),
                Text(
                  item.originalName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.35, child: content),
      child: content,
    );
  }

  Widget _buildFileGridCard(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () =>
          _showFilePreview(context, ctrl, item, app, canEdit, canDelete),
      child: Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: item.isImage &&
                      UrlHelper.isValidNetworkUrl(item.thumbnailUrl ?? item.url)
                  ? CachedNetworkImage(
                      imageUrl: item.thumbnailUrl ?? item.url,
                      fit: BoxFit.cover,
                      errorWidget: (_, _, _) => Container(
                        color: cs.surfaceContainerHighest,
                        child: const Icon(Icons.broken_image_outlined),
                      ),
                    )
                  : Container(
                      color: cs.surfaceContainerHighest,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.isVideo
                                  ? Icons.play_circle_fill_rounded
                                  : Icons.insert_drive_file_outlined,
                              size: 30,
                              color: cs.primary,
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: cs.primary.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                item.extensionLabel,
                                style: TextStyle(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: cs.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.originalName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    item.formattedSize,
                    style: TextStyle(
                      fontSize: 9,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFileListTile(
    BuildContext context,
    MediaController ctrl,
    MediaItemModel item,
    AppController app,
    bool canEdit,
    bool canDelete,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 44,
            height: 44,
            child: item.isImage &&
                    UrlHelper.isValidNetworkUrl(item.thumbnailUrl ?? item.url)
                ? CachedNetworkImage(
                    imageUrl: item.thumbnailUrl ?? item.url,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) =>
                        const Icon(Icons.broken_image_outlined),
                  )
                : Container(
                    color: cs.surfaceContainerHighest,
                    child: Icon(
                      item.isVideo
                          ? Icons.play_circle_fill_rounded
                          : Icons.insert_drive_file_outlined,
                      color: cs.primary,
                    ),
                  ),
          ),
        ),
        title: Text(
          item.originalName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('${item.extensionLabel} • ${item.formattedSize}'),
        trailing: const Icon(Icons.more_horiz_rounded),
        onTap: () =>
            _showFilePreview(context, ctrl, item, app, canEdit, canDelete),
      ),
    );
  }
}
