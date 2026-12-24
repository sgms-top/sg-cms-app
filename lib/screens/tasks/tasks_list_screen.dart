import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'task_detail_screen.dart';
import 'task_form_screen.dart';

class TasksListScreen extends StatelessWidget {
  final bool embedded;
  const TasksListScreen({super.key, this.embedded = false});

  void _openFilterSheet(
    BuildContext context,
    AppController app,
    TasksController ctrl,
  ) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => Obx(() {
        final selectedPriority = ctrl.priorityFilter.value;
        final mine = ctrl.mineOnly.value;

        return SafeArea(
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 20, color: brand.primary),
                    const SizedBox(width: 8),
                    Text(
                      app.tr('priority'),
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const Spacer(),
                    if (selectedPriority != null || mine)
                      TextButton(
                        onPressed: () {
                          ctrl.setPriorityFilter('');
                          if (ctrl.mineOnly.value) ctrl.toggleMine(false);
                          Navigator.pop(ctx);
                        },
                        child: Text(app.tr('all')),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _FilterOptionPill(
                      label: app.tr('all'),
                      selected: selectedPriority == null,
                      color: brand.primary,
                      onTap: () {
                        ctrl.setPriorityFilter('');
                        Navigator.pop(ctx);
                      },
                    ),
                    ...TasksController.priorities.map((p) {
                      final color = StatusBadge.colorForStatus(p);
                      return _FilterOptionPill(
                        label: StatusBadge.translate(p, app),
                        selected: selectedPriority == p,
                        color: color,
                        onTap: () {
                          ctrl.setPriorityFilter(p);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 16),
                Divider(height: 1, color: brand.borderSubtle),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    Icons.person_outline_rounded,
                    color: mine ? brand.primary : cs.onSurfaceVariant,
                  ),
                  title: Text(
                    app.tr('my_tasks_only'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  value: mine,
                  onChanged: (v) {
                    ctrl.toggleMine(v);
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final auth = Get.find<AuthController>();
    final ctrl = Get.isRegistered<TasksController>()
        ? Get.find<TasksController>()
        : Get.put(TasksController());
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Obx(() {
      final user = auth.user.value;
      final canCreate = PermissionHelper.hasAny(
        user,
        [Permissions.tasksCreate, Permissions.tasksManage],
      );
      final currentStatus = ctrl.statusFilter.value;
      final currentPriority = ctrl.priorityFilter.value;
      final mine = ctrl.mineOnly.value;

      final body = Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: cardColor,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: isDark ? 0.22 : 0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: ctrl.searchCtrl,
                      onChanged: ctrl.onSearchChanged,
                      onSubmitted: (_) => ctrl.load(refresh: true),
                      textInputAction: TextInputAction.search,
                      style: const TextStyle(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: app.tr('search'),
                        hintStyle: TextStyle(
                          fontSize: 13.5,
                          color: cs.onSurfaceVariant,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: cs.onSurfaceVariant,
                        ),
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
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: app.tr('my_tasks_only'),
                  child: InkWell(
                    onTap: () => ctrl.toggleMine(!mine),
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: mine ? brand.primary : cardColor,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: (mine ? brand.primary : Colors.black)
                                .withValues(
                                    alpha: mine
                                        ? 0.24
                                        : (isDark ? 0.22 : 0.04)),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        mine
                            ? Icons.person_rounded
                            : Icons.person_outline_rounded,
                        size: 20,
                        color: mine ? Colors.white : cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: app.tr('priority'),
                  child: InkWell(
                    onTap: () => _openFilterSheet(context, app, ctrl),
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: currentPriority != null
                            ? StatusBadge.colorForStatus(currentPriority)
                            : cardColor,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.22 : 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 20,
                            color: currentPriority != null
                                ? Colors.white
                                : cs.onSurfaceVariant,
                          ),
                          if (currentPriority != null)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _StatusTabPill(
                  label: app.tr('all'),
                  selected: currentStatus == null,
                  activeColor: brand.primary,
                  inactiveColor: cardColor,
                  onTap: () => ctrl.setStatusFilter(''),
                ),
                ...TasksController.statuses.map((s) {
                  final color = StatusBadge.colorForStatus(s);
                  return Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: _StatusTabPill(
                      label: StatusBadge.translate(s, app),
                      selected: currentStatus == s,
                      activeColor: color,
                      inactiveColor: cardColor,
                      dotColor: color,
                      onTap: () => ctrl.setStatusFilter(s),
                    ),
                  );
                }),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
            child: Row(
              children: [
                Text(
                  '${ctrl.totalCount.value} ${app.tr('tasks')}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                if (mine) ...[
                  const SizedBox(width: 8),
                  _ActiveMiniChip(
                    label: app.tr('my_tasks_only'),
                    color: brand.primary,
                    onRemove: () => ctrl.toggleMine(false),
                  ),
                ],
                if (currentPriority != null) ...[
                  const SizedBox(width: 6),
                  _ActiveMiniChip(
                    label: StatusBadge.translate(currentPriority, app),
                    color: StatusBadge.colorForStatus(currentPriority),
                    onRemove: () => ctrl.setPriorityFilter(''),
                  ),
                ],
                const Spacer(),
                if (ctrl.hasActiveFilters)
                  GestureDetector(
                    onTap: ctrl.clearAllFilters,
                    child: Text(
                      app.tr('all'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: brand.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Expanded(
            child: ctrl.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : ctrl.error.value != null
                    ? ErrorView(
                        message: ctrl.error.value!,
                        retryLabel: app.tr('retry'),
                        onRetry: () => ctrl.load(refresh: true),
                      )
                    : ctrl.tasks.isEmpty
                        ? EmptyState(
                            icon: Icons.task_alt_rounded,
                            message: app.tr('no_data'),
                          )
                        : RefreshIndicator(
                            onRefresh: () => ctrl.load(refresh: true),
                            child: ListView.separated(
                              controller: ctrl.scrollCtrl,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 6, 16, 96),
                              itemCount: ctrl.tasks.length +
                                  (ctrl.isLoadingMore.value ? 1 : 0),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, i) {
                                if (i >= ctrl.tasks.length) {
                                  return const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(16),
                                      child: CircularProgressIndicator(),
                                    ),
                                  );
                                }
                                final task = ctrl.tasks[i];
                                return AnimatedEntrance(
                                  index: i,
                                  child: _TaskCard(
                                    task: task,
                                    app: app,
                                    onTap: () async {
                                      await Get.to(
                                        () => TaskDetailScreen(taskId: task.id),
                                        transition: Transition.cupertino,
                                      );
                                      ctrl.load(refresh: true, silent: true);
                                    },
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      );

      final fab = canCreate
          ? FloatingActionButton.extended(
              heroTag: 'fab_tasks_list',
              backgroundColor: brand.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              onPressed: () async {
                final created = await Get.to<bool>(
                  () => const TaskFormScreen(),
                  transition: Transition.cupertino,
                );
                if (created == true) ctrl.load(refresh: true);
              },
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                app.tr('new_task'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null;

      if (embedded) {
        return Scaffold(body: body, floatingActionButton: fab);
      }
      return Scaffold(
        appBar: AppBar(title: Text(app.tr('tasks'))),
        body: body,
        floatingActionButton: fab,
      );
    });
  }
}

class _TaskCard extends StatelessWidget {
  final TaskModel task;
  final AppController app;
  final VoidCallback onTap;

  const _TaskCard({
    required this.task,
    required this.app,
    required this.onTap,
  });

  bool _isOverdue() {
    if (task.dueAt == null || task.status.toLowerCase() == 'completed') {
      return false;
    }
    final parsed = DateTime.tryParse(task.dueAt!);
    if (parsed == null) return false;
    return parsed.isBefore(DateTime.now());
  }

  int _computeProgress() {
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

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final priorityColor = StatusBadge.colorForStatus(task.priority);
    final overdue = _isOverdue();
    final progress = _computeProgress();
    final isCompleted = task.status.toLowerCase() == 'completed';

    return PressableCard(
      onTap: onTap,
      borderRadius: 10,
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  task.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                        decoration:
                            isCompleted ? TextDecoration.lineThrough : null,
                        color: isCompleted ? cs.onSurfaceVariant : null,
                      ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: priorityColor.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(5),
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
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: priorityColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          if (task.description != null &&
              task.description!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              task.description!.trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    height: 1.4,
                    color: cs.onSurfaceVariant,
                  ),
            ),
          ],

          if (progress > 0 || task.subtasks.isNotEmpty) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: progress / 100.0,
                      minHeight: 4.5,
                      backgroundColor:
                          brand.borderSubtle.withValues(alpha: 0.55),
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
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: progress >= 100
                        ? const Color(0xFF10B981)
                        : cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 12),

          Row(
            children: [
              StatusBadge(label: task.displayStage),
              if (task.dueAt != null) ...[
                const SizedBox(width: 10),
                Icon(
                  Icons.calendar_today_rounded,
                  size: 12,
                  color: overdue
                      ? const Color(0xFFEF4444)
                      : cs.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  AppDateUtils.formatDate(task.dueAt),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: overdue
                        ? const Color(0xFFEF4444)
                        : cs.onSurfaceVariant,
                  ),
                ),
              ],
              const Spacer(),
              if (task.assigneeName != null &&
                  task.assigneeName!.isNotEmpty) ...[
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: brand.primary.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    task.assigneeName![0].toUpperCase(),
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: brand.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              _MetaCount(
                icon: Icons.chat_bubble_outline_rounded,
                count: task.commentsCount,
                color: cs.onSurfaceVariant,
              ),
              if (task.attachmentsCount > 0) ...[
                const SizedBox(width: 9),
                _MetaCount(
                  icon: Icons.attach_file_rounded,
                  count: task.attachmentsCount,
                  color: cs.onSurfaceVariant,
                ),
              ],
              if (task.externals.isNotEmpty) ...[
                const SizedBox(width: 9),
                _MetaCount(
                  icon: Icons.group_outlined,
                  count: task.externals.length,
                  color: cs.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaCount extends StatelessWidget {
  final IconData icon;
  final int count;
  final Color color;

  const _MetaCount({
    required this.icon,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: color),
        const SizedBox(width: 3),
        Text(
          '$count',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}

class _StatusTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final Color? dotColor;
  final VoidCallback onTap;

  const _StatusTabPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : inactiveColor,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveMiniChip extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onRemove;

  const _ActiveMiniChip({
    required this.label,
    required this.color,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(width: 4),
          GestureDetector(
            onTap: onRemove,
            child: Icon(Icons.close_rounded, size: 13, color: color),
          ),
        ],
      ),
    );
  }
}

class _FilterOptionPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _FilterOptionPill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? color : cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : cs.onSurface,
          ),
        ),
      ),
    );
  }
}
