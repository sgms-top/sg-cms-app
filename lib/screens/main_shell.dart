import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'auth/biometric_lock_screen.dart';
import 'auth/login_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'notes/notes_screen.dart';
import 'notifications/notifications_screen.dart';
import 'profile/profile_screen.dart';
import 'submissions/submissions_screen.dart';
import 'tasks/task_detail_screen.dart';
import 'tasks/tasks_list_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();
  final DashboardController _dash = Get.find<DashboardController>();
  int _index = 0;
  DateTime? _pausedAt;
  bool _lockVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    FcmService().bindNotificationTaps(_handlePushNotificationTap);
  }

  void _handlePushNotificationTap(Map<String, dynamic> data) {
    if (!mounted || !_auth.isAuthenticated) return;
    final type = (data['type'] ?? '').toString().toLowerCase();
    final url = (data['url'] ?? '').toString();
    final lowerUrl = url.toLowerCase();

    if (type.contains('task') || lowerUrl.contains('/tasks')) {
      final directId = data['task_id']?.toString();
      final match = RegExp(r'/tasks/([A-Za-z0-9\-_]+)').firstMatch(url);
      final taskId = (directId != null && directId.isNotEmpty)
          ? directId
          : match?.group(1);
      if (taskId != null && taskId.isNotEmpty) {
        Get.to(
          () => TaskDetailScreen(taskId: taskId),
          transition: Transition.cupertino,
        );
        return;
      }
      Get.to(() => const TasksListScreen(), transition: Transition.cupertino);
      return;
    }

    if (type.contains('submission') ||
        type.contains('inquiry') ||
        lowerUrl.contains('/submission')) {
      Get.to(() => const SubmissionsScreen(), transition: Transition.cupertino);
      return;
    }

    Get.to(() => const NotificationsScreen(), transition: Transition.cupertino);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      if (_app.biometricLockEnabled.value &&
          !_lockVisible &&
          _auth.user.value != null &&
          _pausedAt != null &&
          DateTime.now().difference(_pausedAt!) >= const Duration(seconds: 5)) {
        _pausedAt = null;
        _lockVisible = true;
        Get.to(
          () => BiometricLockScreen(
            onUnlocked: () {
              _lockVisible = false;
              Get.back();
            },
          ),
          transition: Transition.noTransition,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Obx(() {
      final user = _auth.user.value;

      if (user == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            Get.offAll(() => const LoginScreen());
          }
        });
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }

      final tabs = <_NavTab>[
        _NavTab(
          label: _app.tr('dashboard'),
          icon: Icons.space_dashboard_outlined,
          selectedIcon: Icons.space_dashboard_rounded,
          page: DashboardScreen(
            onNavigateTab: (idx) {
              if (idx >= 0 && idx < 5) setState(() => _index = idx);
            },
          ),
        ),
        if (PermissionHelper.has(user, Permissions.tasksView))
          _NavTab(
            label: _app.tr('tasks'),
            icon: Icons.check_circle_outline_rounded,
            selectedIcon: Icons.check_circle_rounded,
            page: const TasksListScreen(embedded: true),
          ),
        if (PermissionHelper.has(user, Permissions.submissionsView))
          _NavTab(
            label: _app.tr('inbox'),
            icon: Icons.inbox_outlined,
            selectedIcon: Icons.inbox_rounded,
            page: const SubmissionsScreen(embedded: true),
          ),
        _NavTab(
          label: _app.tr('profile'),
          icon: Icons.person_outline_rounded,
          selectedIcon: Icons.person_rounded,
          page: const ProfileScreen(embedded: true),
        ),
      ];

      final safeIndex = _index >= tabs.length ? 0 : _index;
      final unread = _dash.unreadNotifications.value;
      final hasMergedHeader = safeIndex == 0 || safeIndex == tabs.length - 1;

      return Scaffold(
        appBar: hasMergedHeader
            ? null
            : AppBar(
                automaticallyImplyLeading: false,
                titleSpacing: 16,
                title: Text(tabs[safeIndex].label),
                actions: [
                  IconButton(
                    tooltip: _app.tr('notes'),
                    onPressed: () => Get.to(
                      () => const NotesScreen(),
                      transition: Transition.cupertino,
                    ),
                    icon: const Icon(Icons.sticky_note_2_outlined),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: IconButton(
                      tooltip: _app.tr('notifications'),
                      onPressed: () => Get.to(
                        () => const NotificationsScreen(),
                        transition: Transition.cupertino,
                      ),
                      icon: Badge(
                        isLabelVisible: unread > 0,
                        label: Text('$unread'),
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                  ),
                ],
              ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeIn,
          child: KeyedSubtree(
            key: ValueKey(safeIndex),
            child: tabs[safeIndex].page,
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: Theme.of(context).cardTheme.color,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (i) {
                final tab = tabs[i];
                final active = i == safeIndex;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _index = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      padding: const EdgeInsets.symmetric(
                          vertical: 7, horizontal: 4),
                      decoration: BoxDecoration(
                        color: active
                            ? (isDark
                                ? Colors.white.withValues(alpha: 0.11)
                                : brand.primary.withValues(alpha: 0.13))
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedScale(
                            scale: active ? 1.08 : 1.0,
                            duration: const Duration(milliseconds: 160),
                            child: Icon(
                              active ? tab.selectedIcon : tab.icon,
                              size: 21,
                              color: active
                                  ? (isDark ? Colors.white : brand.primary)
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tab.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active
                                  ? (isDark ? Colors.white : brand.primary)
                                  : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      );
    });
  }
}

class _NavTab {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;

  _NavTab({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });
}
