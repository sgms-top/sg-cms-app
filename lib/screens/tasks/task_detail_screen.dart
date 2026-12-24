import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'task_chat_screen.dart';
import 'task_form_screen.dart';

class TaskDetailScreen extends StatefulWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  State<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends State<TaskDetailScreen>
    with SingleTickerProviderStateMixin {
  static const int _activitiesPageSize = 10;

  final TaskService _service = TaskService();
  late final TabController _tabCtrl;

  TaskModel? _task;
  bool _loading = true;
  bool _updatingStatus = false;
  bool _uploadingAttachment = false;
  bool _showInternalNotes = true;
  String? _error;
  int _activitiesVisible = _activitiesPageSize;
  StreamSubscription? _rtSub;
  Timer? _fallbackPollTimer;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
    _load();
    _rtSub = RealtimeService().taskEvents.listen((event) {
      final id = event.payload['id']?.toString() ??
          event.payload['task_id']?.toString();
      if (id == null || id.isEmpty || id == widget.taskId) {
        _load(silent: true);
      }
    });
    _fallbackPollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (mounted &&
          !RealtimeService().isConnected &&
          !_loading &&
          !_updatingStatus) {
        _load(silent: true);
      }
    });
  }

  void _syncParentLists() {
    if (Get.isRegistered<TasksController>()) {
      Get.find<TasksController>().load(refresh: true, silent: true);
    }
    if (Get.isRegistered<DashboardController>()) {
      Get.find<DashboardController>().loadStats(silent: true);
    }
  }

  @override
  void dispose() {
    _fallbackPollTimer?.cancel();
    _rtSub?.cancel();
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final task = await _service.getTask(widget.taskId);
      if (!mounted) return;
      setState(() {
        _task = task;
        _loading = false;
        if (!silent) {
          _activitiesVisible = _activitiesPageSize;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (!silent) _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _changeStage(String newStage) async {
    if (_task == null || _task!.displayStage == newStage || _updatingStatus) {
      return;
    }
    setState(() => _updatingStatus = true);
    try {
      final updated = await _service.updateTask(_task!.id, stage: newStage);
      if (!mounted) return;
      setState(() => _task = updated);
      _syncParentLists();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _updatingStatus = false);
    }
  }

  void _showStatusPicker(AppController app) {
    if (_task == null) return;
    final cs = Theme.of(context).colorScheme;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                app.tr('stage'),
                style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 12),
              ...TasksController.manualStages.map((s) {
                final active = _task!.displayStage == s;
                final color = StatusBadge.colorForStatus(s);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      Navigator.pop(ctx);
                      _changeStage(s);
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: active
                            ? color.withValues(alpha: 0.14)
                            : cs.surfaceContainerHighest.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              StatusBadge.translate(s, app),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: active ? color : cs.onSurface,
                              ),
                            ),
                          ),
                          if (active)
                            Icon(Icons.check_rounded, size: 18, color: color),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _toggleSubtask(TaskMissionModel mission,
      [TaskMissionItem? item]) async {
    if (_task == null) return;
    setState(() {
      if (item != null) {
        item.done = !item.done;
        if (mission.items.isNotEmpty) {
          mission.done = mission.items.every((it) => it.done);
        }
      } else {
        mission.done = !mission.done;
        for (final it in mission.items) {
          it.done = mission.done;
        }
      }
    });
    final newProgress = _computeProgress(_task!);
    try {
      final updated = await _service.updateTask(
        _task!.id,
        subtasks: _task!.subtasks,
        progress: newProgress,
      );
      if (mounted) {
        setState(() => _task = updated);
        _syncParentLists();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
        _load(silent: true);
      }
    }
  }

  Future<void> _deleteTask(AppController app) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.tr('delete')),
        content: Text(app.tr('delete_confirm')),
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
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _service.deleteTask(widget.taskId);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _addExternalDialog(AppController app) async {
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.tr('add_external')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: app.tr('name')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(labelText: app.tr('email')),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(app.tr('add')),
          ),
        ],
      ),
    );

    if (ok == true && nameCtrl.text.trim().isNotEmpty) {
      try {
        await _service.addExternal(
          widget.taskId,
          name: nameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
        );
        _load(silent: true);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(e.toString())));
        }
      }
    }
  }

  Future<void> _confirmRemoveExternal(
      TaskExternalModel ext, AppController app) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.tr('delete')),
        content: Text(app.tr('delete_confirm')),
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
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _service.removeExternal(widget.taskId, ext.id);
      _load(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _openNoteFormSheet(
    AppController app, {
    TaskNoteModel? existing,
  }) async {
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => _TaskNoteFormSheet(
        taskId: widget.taskId,
        service: _service,
        app: app,
        existing: existing,
        initialIsInternal: _showInternalNotes,
      ),
    );
    if (saved == true) {
      _load(silent: true);
    }
  }

  Future<void> _confirmDeleteNote(
    TaskNoteModel note,
    AppController app,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(app.tr('delete')),
        content: Text(app.tr('delete_confirm')),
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
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _service.deleteTaskNote(widget.taskId, note.id);
      _load(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _uploadAttachment(AppController app) async {
    if (_uploadingAttachment) return;
    final res = await FilePicker.platform.pickFiles();
    if (res == null || res.files.single.path == null || !mounted) return;
    final file = File(res.files.single.path!);

    setState(() => _uploadingAttachment = true);
    try {
      await _service.uploadAttachment(widget.taskId, file);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(app.tr('saved_successfully'))),
        );
        _load(silent: true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _uploadingAttachment = false);
    }
  }

  Future<void> _handleAttachmentTap(TaskAttachmentModel att) async {
    final resolved = UrlHelper.resolve(att.url);
    final valid = UrlHelper.isValidNetworkUrl(resolved);
    if (!valid) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Attachment URL unavailable (${att.name})')),
        );
      }
      return;
    }
    final encoded = Uri.encodeFull(resolved!);
    final headers = ApiClient().authHeaders;

    if (att.isImage) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InteractiveViewer(
                child: CachedNetworkImage(
                  imageUrl: encoded,
                  httpHeaders: headers,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => const Padding(
                    padding: EdgeInsets.all(36),
                    child: CircularProgressIndicator(),
                  ),
                  errorWidget: (_, _, _) => const Padding(
                    padding: EdgeInsets.all(36),
                    child: Icon(Icons.broken_image_outlined, size: 54),
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        att.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }

    try {
      final dir = await getTemporaryDirectory();
      final savePath = '${dir.path}/${att.name}';
      await ApiClient().dio.download(
        encoded,
        savePath,
        options: Options(headers: headers),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Downloaded ${att.name}')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Download failed: $e')),
        );
      }
    }
  }

  bool _isOverdue(TaskModel task) {
    if (task.dueAt == null || task.status.toLowerCase() == 'completed') {
      return false;
    }
    final parsed = DateTime.tryParse(task.dueAt!);
    if (parsed == null) return false;
    return parsed.isBefore(DateTime.now());
  }

  int _computeProgress(TaskModel task) {
    if (task.subtasks.isNotEmpty) {
      int total = 0;
      int done = 0;
      for (final m in task.subtasks) {
        if (m.items.isNotEmpty) {
          total += m.items.length;
          done += m.items.where((it) => it.done).length;
        } else {
          total += 1;
          if (m.done) done += 1;
        }
      }
      if (total > 0) return ((done / total) * 100).round();
    }
    if (task.progress != null && task.progress! > 0) {
      return task.progress!.clamp(0, 100);
    }
    return 0;
  }

  Widget _sectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    int? count,
    Widget? action,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 7),
        Text(
          title,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
        ),
        if (count != null) ...[
          const SizedBox(width: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(5),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
        const Spacer(),
        ?action,
      ],
    );
  }

  int _unreadChatCount(TaskModel task, String? currentUserId) {
    final seenAt = StorageService().getTaskChatSeenAt(task.id);
    int unread = 0;
    for (final c in task.comments) {
      if (currentUserId != null &&
          c.authorId != null &&
          c.authorId == currentUserId) {
        continue;
      }
      if (seenAt == null) {
        unread += 1;
        continue;
      }
      final created = c.createdAt != null
          ? DateTime.tryParse(c.createdAt!)?.toUtc()
          : null;
      if (created == null || created.isAfter(seenAt)) {
        unread += 1;
      }
    }
    return unread;
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final user = Get.find<AuthController>().user.value;
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final canEdit = PermissionHelper.hasAny(
        user, [Permissions.tasksEdit, Permissions.tasksManage]);
    final canDelete = PermissionHelper.hasAny(
        user, [Permissions.tasksDelete, Permissions.tasksManage]);
    final unreadChat =
        _task != null ? _unreadChatCount(_task!, user?.id) : 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _task?.title ?? app.tr('tasks'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_task != null && canEdit)
            IconButton(
              tooltip: app.tr('edit'),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () async {
                final updated = await Get.to<bool>(
                  () => TaskFormScreen(task: _task),
                  transition: Transition.cupertino,
                );
                if (updated == true) _load(silent: true);
              },
            ),
          if (_task != null && canDelete)
            IconButton(
              tooltip: app.tr('delete'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _deleteTask(app),
            ),
        ],
      ),
      floatingActionButton: _task != null
          ? FloatingActionButton.extended(
              heroTag: 'fab_task_detail_chat',
              backgroundColor: brand.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              onPressed: () async {
                await Get.to(
                  () => TaskChatScreen(
                    taskId: _task!.id,
                    taskTitle: _task!.title,
                  ),
                  transition: Transition.cupertino,
                );
                _load(silent: true);
              },
              icon: const Icon(Icons.chat_rounded, size: 19),
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    app.tr('open_chat'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (unreadChat > 0) ...[
                    const SizedBox(width: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEF4444),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '$unreadChat',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(
                  message: _error!,
                  retryLabel: app.tr('retry'),
                  onRetry: _load,
                )
              : _buildTabbedBody(context, _task!, app, brand, cs, canEdit),
    );
  }

  Widget _buildTabbedBody(
    BuildContext context,
    TaskModel task,
    AppController app,
    BrandColors brand,
    ColorScheme cs,
    bool canEdit,
  ) {
    final priorityColor = StatusBadge.colorForStatus(task.priority);
    final progress = _computeProgress(task);
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: PressableCard(
            borderRadius: 10,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Builder(builder: (_) {
                      final canSwitchStage =
                          canEdit && task.canChangeStageManually;
                      return InkWell(
                        onTap: canSwitchStage
                            ? () => _showStatusPicker(app)
                            : null,
                        borderRadius: BorderRadius.circular(6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_updatingStatus)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              StatusBadge(label: task.displayStage),
                            if (canSwitchStage && !_updatingStatus) ...[
                              const SizedBox(width: 3),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: cs.onSurfaceVariant,
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3.5),
                      decoration: BoxDecoration(
                        color: priorityColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: priorityColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            StatusBadge.translate(task.priority, app),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: priorityColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (progress > 0 || task.subtasks.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress / 100.0,
                            minHeight: 5,
                            backgroundColor:
                                brand.borderSubtle.withValues(alpha: 0.6),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress >= 100
                                  ? const Color(0xFF10B981)
                                  : brand.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$progress%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: progress >= 100
                              ? const Color(0xFF10B981)
                              : brand.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: TabBar(
              controller: _tabCtrl,
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(
                color: brand.primary,
                borderRadius: BorderRadius.circular(6),
              ),
              labelColor: Colors.white,
              unselectedLabelColor: cs.onSurfaceVariant,
              labelStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
              labelPadding: const EdgeInsets.symmetric(horizontal: 12),
              tabs: [
                Tab(text: app.tr('overview')),
                Tab(
                  child: _TabWithCount(
                    label: app.tr('task_notes'),
                    count: task.notes.length,
                  ),
                ),
                Tab(
                  child: _TabWithCount(
                    label: app.tr('attachments'),
                    count: task.attachments.length,
                  ),
                ),
                Tab(
                  child: _TabWithCount(
                    label: app.tr('activities'),
                    count: task.activities.length,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildOverviewTab(context, task, app, brand, cs, canEdit),
              _buildNotesTab(context, task, app, brand, cs),
              _buildAttachmentsTab(context, task, app, brand, cs),
              _buildActivitiesTab(context, task, app, brand, cs),
            ],
          ),
        ),
      ],
    );
  }

  void _showExternalShareSheet({
    required BuildContext context,
    required AppController app,
    required TaskModel task,
    required TaskExternalModel ext,
    required String link,
  }) {
    final message = '${task.title}\n$link';
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: cs.onSurfaceVariant.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                app.tr('share_link'),
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                ext.name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: cs.onSurface.withValues(alpha: isDark ? 0.07 : 0.05),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  link,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF38BDF8).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.copy_rounded,
                      color: Color(0xFF38BDF8), size: 20),
                ),
                title: Text(
                  app.tr('copy_link'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  Clipboard.setData(ClipboardData(text: link));
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(app.tr('link_copied'))),
                  );
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF22C55E).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.chat_rounded,
                      color: Color(0xFF22C55E), size: 20),
                ),
                title: Text(
                  app.tr('share_whatsapp'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse(
                    'https://wa.me/?text=${Uri.encodeComponent(message)}',
                  );
                  if (!await launchUrl(uri,
                      mode: LaunchMode.externalApplication)) {
                    await Share.share(message);
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF3B82F6).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.forum_rounded,
                      color: Color(0xFF3B82F6), size: 20),
                ),
                title: Text(
                  app.tr('share_messenger'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  final uri = Uri.parse(
                    'fb-messenger://share/?link=${Uri.encodeComponent(link)}',
                  );
                  try {
                    final opened = await launchUrl(
                      uri,
                      mode: LaunchMode.externalApplication,
                    );
                    if (!opened) {
                      await Share.share(message);
                    }
                  } catch (_) {
                    await Share.share(message);
                  }
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8B5CF6).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(Icons.ios_share_rounded,
                      color: Color(0xFF8B5CF6), size: 20),
                ),
                title: Text(
                  app.tr('more_share'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  await Share.share(message);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewTab(
    BuildContext context,
    TaskModel task,
    AppController app,
    BrandColors brand,
    ColorScheme cs,
    bool canEdit,
  ) {
    final overdue = _isOverdue(task);
    final metaTiles = <Widget>[
      if (task.assigneeName != null && task.assigneeName!.isNotEmpty)
        _MetaTile(
          icon: Icons.person_outline_rounded,
          label: app.tr('assignee'),
          value: task.assigneeName!,
          color: brand.primary,
        ),
      if (task.dueAt != null)
        _MetaTile(
          icon: Icons.calendar_today_rounded,
          label: app.tr('due_date'),
          value: AppDateUtils.formatDate(task.dueAt),
          color: overdue ? const Color(0xFFEF4444) : brand.accent,
          highlightValue: overdue,
        ),
      if (task.estimatedHours != null)
        _MetaTile(
          icon: Icons.schedule_rounded,
          label: app.tr('estimated_hours'),
          value: '${task.estimatedHours}h',
          color: const Color(0xFF6366F1),
        ),
      if (task.createdAt != null)
        _MetaTile(
          icon: Icons.event_note_rounded,
          label: app.tr('created_at'),
          value: AppDateUtils.formatDate(task.createdAt),
          color: cs.onSurfaceVariant,
        ),
    ];

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          if (task.description != null &&
              task.description!.trim().isNotEmpty) ...[
            PressableCard(
              borderRadius: 8,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.description_outlined,
                          size: 17, color: brand.primary),
                      const SizedBox(width: 6),
                      Text(
                        app.tr('description'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    task.description!.trim(),
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          if (metaTiles.isNotEmpty) ...[
            PressableCard(
              borderRadius: 8,
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 12,
                runSpacing: 14,
                children: metaTiles
                    .map((tile) => SizedBox(
                          width: (MediaQuery.of(context).size.width - 76) / 2,
                          child: tile,
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 20),
          ],

          if (task.subtasks.isNotEmpty) ...[
            _sectionHeader(
              context,
              icon: Icons.checklist_rounded,
              title: app.tr('subtasks'),
              color: brand.primary,
              count: task.subtasks.length,
            ),
            const SizedBox(height: 10),
            PressableCard(
              borderRadius: 8,
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: List.generate(task.subtasks.length, (i) {
                  final mission = task.subtasks[i];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 14,
                          endIndent: 14,
                          color: brand.borderSubtle.withValues(alpha: 0.55),
                        ),
                      InkWell(
                        onTap: canEdit ? () => _toggleSubtask(mission) : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          child: Row(
                            children: [
                              Icon(
                                mission.done
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                size: 20,
                                color: mission.done
                                    ? const Color(0xFF10B981)
                                    : cs.onSurfaceVariant,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  mission.text,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    decoration: mission.done
                                        ? TextDecoration.lineThrough
                                        : null,
                                    color: mission.done
                                        ? cs.onSurfaceVariant
                                        : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (mission.items.isNotEmpty)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                              start: 34, end: 14, bottom: 8),
                          child: Column(
                            children: mission.items.map((it) {
                              return InkWell(
                                onTap: canEdit
                                    ? () => _toggleSubtask(mission, it)
                                    : null,
                                borderRadius: BorderRadius.circular(6),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    children: [
                                      Icon(
                                        it.done
                                            ? Icons.check_box_rounded
                                            : Icons
                                                .check_box_outline_blank_rounded,
                                        size: 17,
                                        color: it.done
                                            ? const Color(0xFF10B981)
                                            : cs.onSurfaceVariant,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          it.text,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            decoration: it.done
                                                ? TextDecoration.lineThrough
                                                : null,
                                            color: it.done
                                                ? cs.onSurfaceVariant
                                                : cs.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 20),
          ],

          _sectionHeader(
            context,
            icon: Icons.group_outlined,
            title: app.tr('externals'),
            color: const Color(0xFF6366F1),
            count: task.externals.length,
            action: canEdit
                ? TextButton.icon(
                    onPressed: () => _addExternalDialog(app),
                    icon: const Icon(Icons.person_add_outlined, size: 17),
                    label: Text(app.tr('add')),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          if (task.externals.isEmpty)
            PressableCard(
              borderRadius: 8,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.person_off_outlined,
                      size: 18, color: cs.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Text(
                    app.tr('no_data'),
                    style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            )
          else
            PressableCard(
              borderRadius: 8,
              child: Column(
                children: List.generate(task.externals.length, (i) {
                  final ext = task.externals[i];
                  return Column(
                    children: [
                      if (i > 0)
                        Divider(
                          height: 1,
                          indent: 14,
                          endIndent: 14,
                          color: brand.borderSubtle.withValues(alpha: 0.55),
                        ),
                      ListTile(
                        dense: true,
                        leading: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: const Color(0xFF6366F1)
                                .withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            (ext.name.isNotEmpty ? ext.name[0] : 'E')
                                .toUpperCase(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF6366F1),
                            ),
                          ),
                        ),
                        title: Text(
                          ext.name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: (ext.email != null && ext.email!.isNotEmpty)
                            ? Text(
                                ext.email!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: cs.onSurfaceVariant,
                                ),
                              )
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (ext.hasShareLink)
                              IconButton(
                                tooltip: app.tr('share_link'),
                                icon: Icon(
                                  Icons.share_rounded,
                                  size: 19,
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? const Color(0xFF38BDF8)
                                      : brand.primary,
                                ),
                                onPressed: () {
                                  final taskRef = (task.code != null &&
                                          task.code!.isNotEmpty)
                                      ? task.code!
                                      : task.id;
                                  final link = ext.resolveShareLink(
                                    baseOrigin: UrlHelper.origin,
                                    taskIdentifier: taskRef,
                                  );
                                  if (link != null && link.isNotEmpty) {
                                    _showExternalShareSheet(
                                      context: context,
                                      app: app,
                                      task: task,
                                      ext: ext,
                                      link: link,
                                    );
                                  }
                                },
                              ),
                            if (canEdit)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                  color: Color(0xFFEF4444),
                                ),
                                onPressed: () =>
                                    _confirmRemoveExternal(ext, app),
                              ),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildNotesTab(
    BuildContext context,
    TaskModel task,
    AppController app,
    BrandColors brand,
    ColorScheme cs,
  ) {
    final internalNotes = task.notes.where((n) => n.isInternal).toList();
    final sharedNotes = task.notes.where((n) => !n.isInternal).toList();
    final displayedNotes = _showInternalNotes ? internalNotes : sharedNotes;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _NoteVisibilityTab(
                    icon: Icons.lock_outline_rounded,
                    label: app.tr('internal_notes'),
                    count: internalNotes.length,
                    selected: _showInternalNotes,
                    activeColor: brand.primary,
                    onTap: () => setState(() => _showInternalNotes = true),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _NoteVisibilityTab(
                    icon: Icons.public_rounded,
                    label: app.tr('shared_notes'),
                    count: sharedNotes.length,
                    selected: !_showInternalNotes,
                    activeColor: const Color(0xFF0EA5E9),
                    onTap: () => setState(() => _showInternalNotes = false),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  _showInternalNotes
                      ? app.tr('internal_note_hint')
                      : app.tr('shared_note_hint'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () => _openNoteFormSheet(app),
                icon: const Icon(Icons.note_add_outlined, size: 17),
                label: Text(app.tr('add_note')),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (displayedNotes.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: EmptyState(
                icon: _showInternalNotes
                    ? Icons.lock_outline_rounded
                    : Icons.public_rounded,
                message: app.tr('no_data'),
              ),
            )
          else
            ...displayedNotes.map((n) {
              final catColor = Color(n.resolvedCategoryColorHex);
              final catLabel =
                  (n.categoryLabel != null && n.categoryLabel!.isNotEmpty)
                      ? n.categoryLabel!
                      : app.tr('note_cat_${n.category}');
              final hasAvatar =
                  UrlHelper.isValidNetworkUrl(n.authorAvatar);
              final voiceUrl =
                  (n.voiceUrl != null && n.voiceUrl!.isNotEmpty)
                      ? n.voiceUrl!
                      : _service.noteVoiceStreamUrl(task.id, n.id);

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: PressableCard(
                  borderRadius: 8,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      decoration: BoxDecoration(
                        border: BorderDirectional(
                          start: BorderSide(color: catColor, width: 4),
                        ),
                      ),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: catColor.withValues(alpha: 0.13),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  catLabel,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: catColor,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: (n.isInternal
                                          ? cs.onSurfaceVariant
                                          : const Color(0xFF0EA5E9))
                                      .withValues(alpha: 0.11),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      n.isInternal
                                          ? Icons.lock_outline_rounded
                                          : Icons.public_rounded,
                                      size: 11.5,
                                      color: n.isInternal
                                          ? cs.onSurfaceVariant
                                          : const Color(0xFF0EA5E9),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      n.isInternal
                                          ? app.tr('internal_note')
                                          : app.tr('shared_note'),
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: n.isInternal
                                            ? cs.onSurfaceVariant
                                            : const Color(0xFF0EA5E9),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (n.isPinned) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.push_pin_rounded,
                                  size: 15,
                                  color: catColor,
                                ),
                              ],
                              const Spacer(),
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () =>
                                    _openNoteFormSheet(app, existing: n),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    size: 17,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              InkWell(
                                borderRadius: BorderRadius.circular(6),
                                onTap: () => _confirmDeleteNote(n, app),
                                child: const Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 17,
                                    color: Color(0xFFEF4444),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 10),

                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(7),
                                child: SizedBox(
                                  width: 30,
                                  height: 30,
                                  child: hasAvatar
                                      ? CachedNetworkImage(
                                          imageUrl:
                                              Uri.encodeFull(n.authorAvatar!),
                                          fit: BoxFit.cover,
                                          errorWidget: (_, _, _) =>
                                              _noteAvatarFallback(
                                                  n.authorName, catColor),
                                        )
                                      : _noteAvatarFallback(
                                          n.authorName, catColor),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (n.authorName != null &&
                                        n.authorName!.isNotEmpty)
                                      Text(
                                        n.authorName!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    if (n.authorSubtitle != null)
                                      Text(
                                        n.authorSubtitle!,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              if (n.createdAt != null)
                                Text(
                                  AppDateUtils.formatDateTime(n.createdAt),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),

                          if (n.title != null && n.title!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              n.title!,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],

                          if (n.body != null && n.body!.isNotEmpty) ...[
                            SizedBox(
                                height: (n.title != null && n.title!.isNotEmpty)
                                    ? 5
                                    : 10),
                            Text(
                              n.body!,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.45,
                                color: cs.onSurface.withValues(alpha: 0.9),
                              ),
                            ),
                          ],

                          if (n.hasVoice) ...[
                            const SizedBox(height: 10),
                            VoicePlayerWidget(
                              url: voiceUrl,
                              durationSeconds: n.voiceDuration,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildAttachmentsTab(
    BuildContext context,
    TaskModel task,
    AppController app,
    BrandColors brand,
    ColorScheme cs,
  ) {
    final imageAttachments =
        task.attachments.where((a) => a.isImage).toList();
    final fileAttachments =
        task.attachments.where((a) => !a.isImage).toList();

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Row(
            children: [
              Text(
                '${task.attachments.length} ${app.tr('attachments')}',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: _uploadingAttachment
                    ? null
                    : () => _uploadAttachment(app),
                icon: _uploadingAttachment
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.upload_file_outlined, size: 17),
                label: Text(app.tr('upload_file')),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (task.attachments.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 40),
              child: EmptyState(
                icon: Icons.attach_file_rounded,
                message: app.tr('no_data'),
              ),
            )
          else ...[
            if (imageAttachments.isNotEmpty)
              GridView.builder(
                shrinkWrap: true,
                padding: EdgeInsets.zero,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: imageAttachments.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (_, idx) {
                  final att = imageAttachments[idx];
                  final resolved = UrlHelper.resolve(att.url);
                  final valid = UrlHelper.isValidNetworkUrl(resolved);
                  final encoded = valid ? Uri.encodeFull(resolved!) : '';
                  return PressableCard(
                    borderRadius: 8,
                    onTap: () => _handleAttachmentTap(att),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (valid)
                            CachedNetworkImage(
                              imageUrl: encoded,
                              httpHeaders: ApiClient().authHeaders,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => const Center(
                                child: CircularProgressIndicator(
                                    strokeWidth: 2),
                              ),
                              errorWidget: (_, _, _) => const Center(
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            )
                          else
                            const Center(
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 5),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.bottomCenter,
                                  end: Alignment.topCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.65),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                              child: Text(
                                att.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            if (imageAttachments.isNotEmpty && fileAttachments.isNotEmpty)
              const SizedBox(height: 12),
            if (fileAttachments.isNotEmpty)
              PressableCard(
                borderRadius: 8,
                child: Column(
                  children: List.generate(fileAttachments.length, (i) {
                    final att = fileAttachments[i];
                    return Column(
                      children: [
                        if (i > 0)
                          Divider(
                            height: 1,
                            indent: 14,
                            endIndent: 14,
                            color:
                                brand.borderSubtle.withValues(alpha: 0.55),
                          ),
                        ListTile(
                          dense: true,
                          leading: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF59E0B)
                                  .withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: const Icon(
                              Icons.insert_drive_file_outlined,
                              size: 18,
                              color: Color(0xFFF59E0B),
                            ),
                          ),
                          title: Text(
                            att.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          trailing: Icon(
                            Icons.download_rounded,
                            size: 19,
                            color: brand.primary,
                          ),
                          onTap: () => _handleAttachmentTap(att),
                        ),
                      ],
                    );
                  }),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildActivitiesTab(
    BuildContext context,
    TaskModel task,
    AppController app,
    BrandColors brand,
    ColorScheme cs,
  ) {
    final total = task.activities.length;
    final visibleCount = math.min(_activitiesVisible, total);
    final visibleItems = task.activities.take(visibleCount).toList();
    final remaining = total - visibleCount;

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: total == 0
          ? ListView(
              padding: const EdgeInsets.only(top: 60),
              children: [
                EmptyState(
                  icon: Icons.history_rounded,
                  message: app.tr('no_data'),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    '$visibleCount / $total ${app.tr('activities')}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
                PressableCard(
                  borderRadius: 8,
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                  child: Column(
                    children: List.generate(visibleItems.length, (i) {
                      final act = visibleItems[i];
                      final isLast = i == visibleItems.length - 1;
                      final subtitle = [
                        act.actorName,
                        AppDateUtils.formatDateTime(act.createdAt),
                      ].where((e) => e != null && e.isNotEmpty).join(' • ');

                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: 20,
                              child: Column(
                                children: [
                                  Container(
                                    width: 9,
                                    height: 9,
                                    margin: const EdgeInsets.only(top: 4),
                                    decoration: BoxDecoration(
                                      color: i == 0
                                          ? brand.primary
                                          : cs.outlineVariant,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  if (!isLast)
                                    Expanded(
                                      child: Container(
                                        width: 1.5,
                                        margin: const EdgeInsets.symmetric(
                                            vertical: 3),
                                        color: brand.borderSubtle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Padding(
                                padding:
                                    EdgeInsets.only(bottom: isLast ? 8 : 14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      act.description,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        subtitle,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ),
                ),
                if (remaining > 0) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        setState(() {
                          _activitiesVisible += _activitiesPageSize;
                        });
                      },
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      icon: const Icon(Icons.expand_more_rounded, size: 19),
                      label: Text(
                        '${app.tr('load_more')} (+${math.min(remaining, _activitiesPageSize)})',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  Widget _noteAvatarFallback(String? name, Color color) {
    final initial =
        (name != null && name.trim().isNotEmpty) ? name.trim()[0].toUpperCase() : null;
    return Container(
      color: color.withValues(alpha: 0.14),
      alignment: Alignment.center,
      child: initial != null
          ? Text(
              initial,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            )
          : Icon(Icons.sticky_note_2_outlined, size: 15, color: color),
    );
  }
}

class _TabWithCount extends StatelessWidget {
  final String label;
  final int count;

  const _TabWithCount({required this.label, required this.count});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '$count',
              style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetaTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool highlightValue;

  const _MetaTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    this.highlightValue = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: highlightValue ? color : cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskNoteFormSheet extends StatefulWidget {
  final String taskId;
  final TaskService service;
  final AppController app;
  final TaskNoteModel? existing;
  final bool initialIsInternal;

  const _TaskNoteFormSheet({
    required this.taskId,
    required this.service,
    required this.app,
    this.existing,
    this.initialIsInternal = true,
  });

  @override
  State<_TaskNoteFormSheet> createState() => _TaskNoteFormSheetState();
}

class _TaskNoteFormSheetState extends State<_TaskNoteFormSheet> {
  late final TextEditingController _titleCtrl;
  late final TextEditingController _bodyCtrl;
  final AudioRecorder _recorder = AudioRecorder();

  late String _category;
  late bool _isPinned;
  late bool _isInternal;
  bool _saving = false;

  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  File? _voiceFile;
  int? _voiceDuration;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.existing?.title ?? '');
    _bodyCtrl = TextEditingController(text: widget.existing?.body ?? '');
    _category = TaskNoteModel.allowedCategories
            .contains(widget.existing?.category)
        ? widget.existing!.category
        : 'info';
    _isPinned = widget.existing?.isPinned ?? false;
    _isInternal = widget.existing?.isInternal ?? widget.initialIsInternal;
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _recorder.dispose();
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleRecording() async {
    if (_isRecording) {
      _recordTimer?.cancel();
      final path = await _recorder.stop();
      if (!mounted) return;
      setState(() {
        _isRecording = false;
        if (path != null && path.isNotEmpty) {
          _voiceFile = File(path);
          _voiceDuration = _recordSeconds > 0 ? _recordSeconds : 1;
        }
      });
      return;
    }

    if (!await _recorder.hasPermission()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission required')),
        );
      }
      return;
    }

    final dir = await getTemporaryDirectory();
    final path =
        '${dir.path}/task_note_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 96000,
        sampleRate: 44100,
      ),
      path: path,
    );
    if (!mounted) return;
    setState(() {
      _isRecording = true;
      _recordSeconds = 0;
      _voiceFile = null;
      _voiceDuration = null;
    });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds += 1);
    });
  }

  Future<void> _submit() async {
    if (_saving || _isRecording) return;
    final body = _bodyCtrl.text.trim();
    final title = _titleCtrl.text.trim();
    if (body.isEmpty && _voiceFile == null) return;

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await widget.service.updateTaskNote(
          widget.taskId,
          widget.existing!.id,
          title: title,
          body: body,
          category: _category,
          isPinned: _isPinned,
          isInternal: _isInternal,
        );
      } else {
        await widget.service.addTaskNote(
          widget.taskId,
          title: title.isEmpty ? null : title,
          body: body.isEmpty ? null : body,
          category: _category,
          isPinned: _isPinned,
          isInternal: _isInternal,
          voiceFile: _voiceFile,
          voiceDuration: _voiceDuration,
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

  String _fmtDur(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final app = widget.app;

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
              _isEdit ? app.tr('edit_note') : app.tr('add_note'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: _NoteVisibilityTab(
                    icon: Icons.lock_outline_rounded,
                    label: app.tr('internal_note'),
                    selected: _isInternal,
                    activeColor: Theme.of(context).colorScheme.primary,
                    onTap: () => setState(() => _isInternal = true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _NoteVisibilityTab(
                    icon: Icons.public_rounded,
                    label: app.tr('shared_note'),
                    selected: !_isInternal,
                    activeColor: const Color(0xFF0EA5E9),
                    onTap: () => setState(() => _isInternal = false),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              _isInternal
                  ? app.tr('internal_note_hint')
                  : app.tr('shared_note_hint'),
              style: TextStyle(
                fontSize: 11.5,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: TaskNoteModel.allowedCategories.map((cat) {
                final color = Color(TaskNoteModel.colorHexForCategory(cat));
                final active = _category == cat;
                return InkWell(
                  onTap: () => setState(() => _category = cat),
                  borderRadius: BorderRadius.circular(7),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? color : color.withValues(alpha: 0.11),
                      borderRadius: BorderRadius.circular(7),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: active ? Colors.white : color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          app.tr('note_cat_$cat'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: active ? Colors.white : color,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            TextField(
              controller: _titleCtrl,
              decoration: InputDecoration(
                labelText: app.tr('note_title'),
              ),
            ),
            const SizedBox(height: 12),

            TextField(
              controller: _bodyCtrl,
              maxLines: 4,
              decoration: InputDecoration(
                labelText: app.tr('note_details'),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                app.tr('pin_note'),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              value: _isPinned,
              onChanged: (v) => setState(() => _isPinned = v),
            ),

            if (!_isEdit) ...[
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _toggleRecording,
                      style: IconButton.styleFrom(
                        backgroundColor: _isRecording
                            ? const Color(0xFFEF4444)
                            : Theme.of(context).colorScheme.primary,
                        foregroundColor: Colors.white,
                      ),
                      icon: Icon(
                        _isRecording ? Icons.stop_rounded : Icons.mic_rounded,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _isRecording
                            ? '${app.tr('recording')} ${_fmtDur(_recordSeconds)}'
                            : _voiceFile != null
                                ? '${app.tr('voice_attached')} (${_fmtDur(_voiceDuration ?? 0)})'
                                : app.tr('record_voice'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: _isRecording
                              ? const Color(0xFFEF4444)
                              : cs.onSurface,
                        ),
                      ),
                    ),
                    if (_voiceFile != null && !_isRecording)
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        onPressed: () => setState(() {
                          _voiceFile = null;
                          _voiceDuration = null;
                        }),
                      ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),
            FilledButton(
              onPressed: (_saving || _isRecording) ? null : _submit,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      app.tr('save'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteVisibilityTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final int? count;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _NoteVisibilityTab({
    required this.icon,
    required this.label,
    this.count,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? activeColor
              : cs.surfaceContainerHighest.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: selected ? Colors.white : cs.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: selected ? Colors.white : cs.onSurfaceVariant,
                ),
              ),
            ),
            if (count != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: selected
                      ? Colors.white.withValues(alpha: 0.22)
                      : cs.onSurfaceVariant.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : cs.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
