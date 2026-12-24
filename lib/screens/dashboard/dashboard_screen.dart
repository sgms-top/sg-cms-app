import 'dart:io';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';
import '../downloads/downloads_screen.dart';
import '../media/media_library_screen.dart';
import '../notes/notes_screen.dart';
import '../notifications/notifications_screen.dart';
import '../posts/post_form_screen.dart';
import '../posts/posts_list_screen.dart';
import '../submissions/submissions_screen.dart';
import '../tasks/task_detail_screen.dart';
import '../tasks/task_form_screen.dart';
import '../tasks/tasks_list_screen.dart';
import '../testimonials/testimonials_screen.dart';

class DashboardScreen extends StatefulWidget {
  final void Function(int tabIndex)? onNavigateTab;
  const DashboardScreen({super.key, this.onNavigateTab});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();
  final DashboardController _dash = Get.find<DashboardController>();
  final MediaService _mediaService = MediaService();
  final ImagePicker _imagePicker = ImagePicker();

  bool _uploadingImage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _dash.loadStats();
    });
  }

  Future<void> _quickUploadImage() async {
    if (_uploadingImage) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(_app.tr('camera')),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(_app.tr('gallery')),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.perm_media_outlined),
              title: Text(_app.tr('open_media_library')),
              onTap: () => Navigator.pop(ctx, 'library'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'library') {
      Get.to(() => const MediaLibraryScreen(),
          transition: Transition.cupertino);
      return;
    }

    final picked = await _imagePicker.pickImage(
      source: choice == 'camera' ? ImageSource.camera : ImageSource.gallery,
    );
    if (picked == null || !mounted) return;

    setState(() => _uploadingImage = true);
    try {
      await _mediaService.uploadMedia(file: File(picked.path));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('saved_successfully'))),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    } finally {
      if (mounted) setState(() => _uploadingImage = false);
    }
  }

  Future<void> _quickNewNote() async {
    await NotesScreen.showEditor(context);
  }

  Widget _sectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
    Widget? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: Theme.of(context)
              .textTheme
              .titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (trailing != null) ...[
          const SizedBox(width: 8),
          Expanded(child: trailing),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sectionAccent = isDark ? const Color(0xFF38BDF8) : brand.primary;

    return Obx(() {
      final user = _auth.user.value;
      final stats = _dash.stats.value;
      final unread = _dash.unreadNotifications.value;

      final kpiCards = <_StatCardData>[
        if (PermissionHelper.has(user, Permissions.tasksView))
          _StatCardData(
            title: _app.tr('tasks'),
            value: '${stats?.tasksTotal ?? 0}',
            icon: Icons.task_alt_rounded,
            color: brand.accent,
            onTap: () => Get.to(() => const TasksListScreen(),
                transition: Transition.cupertino),
          ),
        if (PermissionHelper.has(user, Permissions.submissionsView)) ...[
          _StatCardData(
            title: _app.tr('submissions'),
            value: '${stats?.submissionsTotal ?? 0}',
            icon: Icons.assignment_turned_in_rounded,
            color: const Color(0xFF6366F1),
            onTap: () => Get.to(
                () => const SubmissionsScreen(initialTab: 0),
                transition: Transition.cupertino),
          ),
          _StatCardData(
            title: _app.tr('inquiries'),
            value: '${stats?.inquiriesTotal ?? 0}',
            icon: Icons.mark_email_unread_rounded,
            color: const Color(0xFFEC4899),
            onTap: () => Get.to(
                () => const SubmissionsScreen(initialTab: 1),
                transition: Transition.cupertino),
          ),
        ],
      ];

      final quickActions = <_QuickActionData>[
        _QuickActionData(
          title: _app.tr('upload_image'),
          icon: Icons.add_photo_alternate_rounded,
          color: const Color(0xFFF59E0B),
          enabled: PermissionHelper.hasAny(
              user, [Permissions.mediaCreate, Permissions.mediaManage]),
          loading: _uploadingImage,
          onTap: _quickUploadImage,
        ),
        _QuickActionData(
          title: _app.tr('new_task'),
          icon: Icons.add_task_rounded,
          color: const Color(0xFF38BDF8),
          enabled: PermissionHelper.hasAny(
              user, [Permissions.tasksCreate, Permissions.tasksManage]),
          onTap: () async {
            final created = await Get.to<bool>(
              () => const TaskFormScreen(),
              transition: Transition.cupertino,
            );
            if (created == true) _dash.loadStats(silent: true);
          },
        ),
        _QuickActionData(
          title: _app.tr('new_note'),
          icon: Icons.note_add_rounded,
          color: brand.accent,
          enabled: true,
          onTap: _quickNewNote,
        ),
        _QuickActionData(
          title: _app.tr('add_post'),
          icon: Icons.post_add_rounded,
          color: const Color(0xFF10B981),
          enabled: PermissionHelper.hasAny(user, Permissions.blogEditAny),
          onTap: () => Get.to(
            () => const PostFormScreen(),
            transition: Transition.cupertino,
          ),
        ),
      ];

      return Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: brand.heroGradient,
              boxShadow: [
                BoxShadow(
                  color: brand.primary.withValues(alpha: 0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: ClipRect(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _HeaderOverlayPainter(),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 22, 12, 26),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.65),
                                width: 1.5,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: (user?.avatarUrl != null &&
                                      user!.avatarUrl!.isNotEmpty)
                                  ? Image.network(
                                      user.avatarUrl!,
                                      width: 50,
                                      height: 50,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          _avatarFallback(user.name),
                                    )
                                  : _avatarFallback(user?.name ?? 'U'),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user?.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                if (user?.roleName != null &&
                                    user!.roleName!.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 9, vertical: 3),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.18),
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      user.roleName!,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: _app.tr('notes'),
                            onPressed: () => Get.to(
                              () => const NotesScreen(),
                              transition: Transition.cupertino,
                            ),
                            icon: const Icon(
                              Icons.sticky_note_2_outlined,
                              color: Colors.white,
                            ),
                          ),
                          IconButton(
                            tooltip: _app.tr('notifications'),
                            onPressed: () => Get.to(
                              () => const NotificationsScreen(),
                              transition: Transition.cupertino,
                            ),
                            icon: Badge(
                              isLabelVisible: unread > 0,
                              label: Text('$unread'),
                              child: const Icon(
                                Icons.notifications_none_rounded,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: (_dash.isLoading.value && stats == null)
                ? const Center(child: CircularProgressIndicator())
                : (_dash.error.value != null && stats == null)
                    ? ErrorView(
                        message: _dash.error.value!,
                        retryLabel: _app.tr('retry'),
                        onRetry: () => _dash.loadStats(),
                      )
                    : RefreshIndicator(
                        onRefresh: () => _dash.loadStats(),
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
                          children: [
                            _sectionHeader(
                              context,
                              icon: Icons.flash_on_rounded,
                              title: _app.tr('quick_actions'),
                              color: sectionAccent,
                            ),
                            const SizedBox(height: 10),
                            AnimatedEntrance(
                              index: 0,
                              child: Row(
                                children:
                                    List.generate(quickActions.length, (i) {
                                  final qa = quickActions[i];
                                  return Expanded(
                                    child: Padding(
                                      padding: EdgeInsetsDirectional.only(
                                        end: i == quickActions.length - 1
                                            ? 0
                                            : 8,
                                      ),
                                      child: Opacity(
                                        opacity: qa.enabled ? 1.0 : 0.45,
                                        child: PressableCard(
                                          onTap: qa.enabled ? qa.onTap : null,
                                          borderRadius: 8,
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 10, horizontal: 6),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.all(7),
                                                decoration: BoxDecoration(
                                                  color: qa.color
                                                      .withValues(alpha: 0.13),
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: qa.loading
                                                    ? SizedBox(
                                                        width: 18,
                                                        height: 18,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: qa.color,
                                                        ),
                                                      )
                                                    : Icon(qa.icon,
                                                        color: qa.color,
                                                        size: 18),
                                              ),
                                              const SizedBox(height: 6),
                                              Text(
                                                qa.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                              ),
                            ),

                            if (kpiCards.isNotEmpty) ...[
                              const SizedBox(height: 28),
                              _sectionHeader(
                                context,
                                icon: Icons.bar_chart_rounded,
                                title: _app.tr('overview'),
                                color: sectionAccent,
                              ),
                              const SizedBox(height: 10),
                              AnimatedEntrance(
                                index: 1,
                                child: PressableCard(
                                  borderRadius: 8,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 14),
                                  child: IntrinsicHeight(
                                    child: Row(
                                      children: List.generate(kpiCards.length,
                                          (idx) {
                                        final item = kpiCards[idx];
                                        return Expanded(
                                          child: Row(
                                            children: [
                                              if (idx > 0)
                                                VerticalDivider(
                                                  width: 1,
                                                  thickness: 1,
                                                  indent: 6,
                                                  endIndent: 6,
                                                  color: brand.borderSubtle,
                                                ),
                                              Expanded(
                                                child: InkWell(
                                                  onTap: item.onTap,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                  child: Padding(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                      horizontal: 10,
                                                      vertical: 2,
                                                    ),
                                                    child: Column(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        SizedBox(
                                                          width:
                                                              double.infinity,
                                                          height: 26,
                                                          child: Stack(
                                                            alignment: Alignment
                                                                .center,
                                                            children: [
                                                              Align(
                                                                alignment:
                                                                    AlignmentDirectional
                                                                        .centerStart,
                                                                child: Icon(
                                                                  item.icon,
                                                                  color: item
                                                                      .color,
                                                                  size: 18,
                                                                ),
                                                              ),
                                                              Text(
                                                                item.value,
                                                                style: Theme.of(
                                                                        context)
                                                                    .textTheme
                                                                    .titleLarge
                                                                    ?.copyWith(
                                                                      fontWeight:
                                                                          FontWeight
                                                                              .w800,
                                                                      height:
                                                                          1.0,
                                                                    ),
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            height: 7),
                                                        Text(
                                                          item.title,
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          textAlign:
                                                              TextAlign.center,
                                                          style: Theme.of(
                                                                  context)
                                                              .textTheme
                                                              .labelSmall
                                                              ?.copyWith(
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
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ),
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 28),
                            _sectionHeader(
                              context,
                              icon: Icons.grid_view_rounded,
                              title: _app.tr('sections'),
                              color: sectionAccent,
                            ),
                            const SizedBox(height: 10),
                            AnimatedEntrance(
                              index: 2,
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Opacity(
                                          opacity: PermissionHelper.has(user,
                                                  Permissions.testimonialsView)
                                              ? 1.0
                                              : 0.45,
                                          child: PressableCard(
                                            borderRadius: 8,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 12),
                                            onTap: PermissionHelper.has(
                                                    user,
                                                    Permissions
                                                        .testimonialsView)
                                                ? () => Get.to(
                                                      () =>
                                                          const TestimonialsScreen(),
                                                      transition:
                                                          Transition.cupertino,
                                                    )
                                                : null,
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(7),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFF8B5CF6)
                                                            .withValues(
                                                                alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: const Icon(
                                                    Icons.star_rounded,
                                                    color: Color(0xFF8B5CF6),
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    _app.tr('testimonials'),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 18,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Opacity(
                                          opacity: PermissionHelper.has(
                                                  user, Permissions.mediaView)
                                              ? 1.0
                                              : 0.45,
                                          child: PressableCard(
                                            borderRadius: 8,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 12),
                                            onTap: PermissionHelper.has(
                                                    user, Permissions.mediaView)
                                                ? () => Get.to(
                                                      () =>
                                                          const MediaLibraryScreen(),
                                                      transition:
                                                          Transition.cupertino,
                                                    )
                                                : null,
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(7),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFF59E0B)
                                                            .withValues(
                                                                alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: const Icon(
                                                    Icons.perm_media_rounded,
                                                    color: Color(0xFFF59E0B),
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    _app.tr('media'),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 18,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Opacity(
                                          opacity: PermissionHelper.hasAny(
                                                  user, Permissions.blogViewAny)
                                              ? 1.0
                                              : 0.45,
                                          child: PressableCard(
                                            borderRadius: 8,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 12),
                                            onTap: PermissionHelper.hasAny(user,
                                                    Permissions.blogViewAny)
                                                ? () => Get.to(
                                                      () =>
                                                          const PostsListScreen(),
                                                      transition:
                                                          Transition.cupertino,
                                                    )
                                                : null,
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(7),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFF0EA5E9)
                                                            .withValues(
                                                                alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: const Icon(
                                                    Icons.article_rounded,
                                                    color: Color(0xFF0EA5E9),
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    _app.tr('blog'),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 18,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Opacity(
                                          opacity: PermissionHelper.has(user,
                                                  Permissions.downloadsManage)
                                              ? 1.0
                                              : 0.45,
                                          child: PressableCard(
                                            borderRadius: 8,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 12),
                                            onTap: PermissionHelper.has(user,
                                                    Permissions.downloadsManage)
                                                ? () => Get.to(
                                                      () =>
                                                          const DownloadsScreen(),
                                                      transition:
                                                          Transition.cupertino,
                                                    )
                                                : null,
                                            child: Row(
                                              children: [
                                                Container(
                                                  padding:
                                                      const EdgeInsets.all(7),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFF10B981)
                                                            .withValues(
                                                                alpha: 0.14),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: const Icon(
                                                    Icons
                                                        .download_for_offline_rounded,
                                                    color: Color(0xFF10B981),
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    _app.tr('downloads'),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                                Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 18,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),

                            if (PermissionHelper.has(
                                user, Permissions.tasksView)) ...[
                              const SizedBox(height: 28),
                              _sectionHeader(
                                context,
                                icon: Icons.bolt_rounded,
                                title: _app.tr('active_tasks'),
                                color: sectionAccent,
                                trailing: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: sectionAccent
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(5),
                                      ),
                                      child: Text(
                                        '${_dash.activeTasks.length}',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: sectionAccent,
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: () => Get.to(
                                        () => const TasksListScreen(),
                                        transition: Transition.cupertino,
                                      ),
                                      child: Text(_app.tr('see_all')),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (_dash.activeTasks.isEmpty)
                                PressableCard(
                                  borderRadius: 8,
                                  padding: const EdgeInsets.all(16),
                                  child: Row(
                                    children: [
                                      Icon(Icons.check_circle_outline_rounded,
                                          color: brand.accent, size: 22),
                                      const SizedBox(width: 10),
                                      Text(
                                        _app.tr('no_data'),
                                        style: TextStyle(
                                          color: cs.onSurfaceVariant,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                ...List.generate(_dash.activeTasks.length, (i) {
                                  final task = _dash.activeTasks[i];
                                  final progress =
                                      (task.progress ?? 0).clamp(0, 100);
                                  final priorityColor =
                                      StatusBadge.colorForStatus(task.priority);
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: AnimatedEntrance(
                                      index: i + 3,
                                      child: PressableCard(
                                        borderRadius: 10,
                                        padding: const EdgeInsets.all(14),
                                        onTap: () async {
                                          await Get.to(
                                            () => TaskDetailScreen(
                                                taskId: task.id),
                                            transition: Transition.cupertino,
                                          );
                                          _dash.loadStats(silent: true);
                                        },
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    task.title,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleSmall
                                                        ?.copyWith(
                                                          fontSize: 14.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 7,
                                                      vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: priorityColor
                                                        .withValues(
                                                            alpha: 0.10),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            5),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        width: 6,
                                                        height: 6,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: priorityColor,
                                                          shape:
                                                              BoxShape.circle,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        StatusBadge.translate(
                                                            task.priority,
                                                            _app),
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: priorityColor,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                    child:
                                                        LinearProgressIndicator(
                                                      value: progress / 100.0,
                                                      minHeight: 5.5,
                                                      backgroundColor: cs
                                                          .onSurface
                                                          .withValues(
                                                              alpha: isDark
                                                                  ? 0.10
                                                                  : 0.08),
                                                      color: progress >= 100
                                                          ? const Color(
                                                              0xFF10B981)
                                                          : sectionAccent,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  '$progress%',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: progress >= 100
                                                        ? const Color(
                                                            0xFF10B981)
                                                        : sectionAccent,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 10),
                                            Row(
                                              children: [
                                                StatusBadge(
                                                    label: task.displayStage),
                                                const Spacer(),
                                                if (task.dueAt != null) ...[
                                                  Icon(
                                                    Icons
                                                        .calendar_today_rounded,
                                                    size: 12.5,
                                                    color: cs.onSurfaceVariant,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    AppDateUtils.formatDate(
                                                        task.dueAt),
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color:
                                                          cs.onSurfaceVariant,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                ],
                                                Icon(
                                                  Icons
                                                      .chat_bubble_outline_rounded,
                                                  size: 13.5,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  '${task.commentsCount}',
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
                                      ),
                                    ),
                                  );
                                }),
                            ],
                          ],
                        ),
                      ),
          ),
        ],
      );
    });
  }

  Widget _avatarFallback(String name) {
    return Container(
      width: 50,
      height: 50,
      color: Colors.white.withValues(alpha: 0.2),
      alignment: Alignment.center,
      child: Text(
        (name.isNotEmpty ? name[0] : 'U').toUpperCase(),
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }
}

class _HeaderOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final orbPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.07)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.15),
      size.height * 0.65,
      orbPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 1.05),
      size.height * 0.55,
      orbPaint,
    );

    final arcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    for (final r in [0.42, 0.62, 0.82]) {
      canvas.drawCircle(
        Offset(size.width * 0.88, size.height * 0.22),
        size.height * r,
        arcPaint,
      );
    }

    final wavePath = Path()
      ..moveTo(0, size.height * 0.78)
      ..quadraticBezierTo(
        size.width * 0.28,
        size.height * 0.55,
        size.width * 0.58,
        size.height * 0.78,
      )
      ..quadraticBezierTo(
        size.width * 0.82,
        size.height * 0.96,
        size.width,
        size.height * 0.72,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(
      wavePath,
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StatCardData {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  _StatCardData({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });
}

class _QuickActionData {
  final String title;
  final IconData icon;
  final Color color;
  final bool enabled;
  final bool loading;
  final VoidCallback? onTap;

  _QuickActionData({
    required this.title,
    required this.icon,
    required this.color,
    required this.enabled,
    this.loading = false,
    this.onTap,
  });
}
