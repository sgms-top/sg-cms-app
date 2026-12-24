import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';
import '../auth/login_screen.dart';
import '../notes/notes_screen.dart';
import '../notifications/notifications_screen.dart';
import 'change_password_screen.dart';
import 'edit_profile_screen.dart';
import 'passkeys_screen.dart';
import 'sessions_screen.dart';
import 'two_factor_screen.dart';

class ProfileScreen extends StatelessWidget {
  final bool embedded;
  const ProfileScreen({super.key, this.embedded = false});

  Future<void> _confirmLogout(BuildContext context, AppController app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('logout')),
        content: Text(app.tr('logout_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('logout')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await Get.find<AuthController>().logout();
    Get.offAll(() => const LoginScreen());
  }

  Future<void> _toggleBiometric(
      BuildContext context, AppController app, bool enable) async {
    if (!enable) {
      await app.setBiometricLockEnabled(false);
      return;
    }
    final bio = BiometricService();
    final supported = await bio.isSupported();
    if (!supported) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(app.tr('biometric_unavailable'))),
        );
      }
      return;
    }
    final ok = await bio.authenticate(
      localizedReason: app.tr('biometric_reason'),
    );
    if (ok) {
      await app.setBiometricLockEnabled(true);
    }
  }

  Widget _iconTile({
    required IconData icon,
    required Color color,
    required String title,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }

  Widget _avatarFallback(String name) {
    return Container(
      width: 64,
      height: 64,
      color: Colors.white.withValues(alpha: 0.2),
      alignment: Alignment.center,
      child: Text(
        (name.isNotEmpty ? name[0] : 'U').toUpperCase(),
        style: const TextStyle(
          fontSize: 25,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final auth = Get.find<AuthController>();
    final dash = Get.find<DashboardController>();
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final body = Obx(() {
      final user = auth.user.value;
      final unread = dash.unreadNotifications.value;
      final activeLangCode = app.activeLanguage.value?.code;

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
                  const Positioned.fill(
                    child: CustomPaint(
                      painter: BrandOverlayPainter(opacityScale: 0.8),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 10, 24),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              if (!embedded)
                                IconButton(
                                  onPressed: () => Navigator.of(context).pop(),
                                  icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              Text(
                                app.tr('profile'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                tooltip: app.tr('notes'),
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
                                tooltip: app.tr('notifications'),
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
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2.5),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.65),
                                    width: 1.5,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(9),
                                  child: (user?.avatarUrl != null &&
                                          user!.avatarUrl!.isNotEmpty)
                                      ? Image.network(
                                          user.avatarUrl!,
                                          width: 60,
                                          height: 60,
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
                                    Text(
                                      user?.email ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.80),
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (user?.roleName != null &&
                                  user!.roleName!.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    borderRadius: BorderRadius.circular(7),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.24),
                                    ),
                                  ),
                                  child: Text(
                                    user.roleName!,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ],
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
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
              children: [
                AnimatedEntrance(
                  index: 0,
                  child: Card(
                    child: Column(
                      children: [
                        _iconTile(
                          icon: Icons.person_outline_rounded,
                          color: const Color(0xFF38BDF8),
                          title: app.tr('edit_profile'),
                          onTap: () => Get.to(() => const EditProfileScreen(),
                              transition: Transition.cupertino),
                        ),
                        const Divider(height: 1),
                        _iconTile(
                          icon: Icons.lock_outline_rounded,
                          color: const Color(0xFF8B5CF6),
                          title: app.tr('change_password'),
                          onTap: () => Get.to(
                              () => const ChangePasswordScreen(),
                              transition: Transition.cupertino),
                        ),
                        const Divider(height: 1),
                        _iconTile(
                          icon: Icons.verified_user_outlined,
                          color: (user?.twoFactorEnabled ?? false)
                              ? const Color(0xFF10B981)
                              : const Color(0xFFF59E0B),
                          title: app.tr('two_factor_auth'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2.5),
                                decoration: BoxDecoration(
                                  color: ((user?.twoFactorEnabled ?? false)
                                          ? const Color(0xFF10B981)
                                          : cs.outline)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  (user?.twoFactorEnabled ?? false)
                                      ? app.tr('two_factor_enabled')
                                      : app.tr('two_factor_disabled'),
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: (user?.twoFactorEnabled ?? false)
                                        ? const Color(0xFF10B981)
                                        : cs.outline,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.chevron_right_rounded),
                            ],
                          ),
                          onTap: () => Get.to(() => const TwoFactorScreen(),
                              transition: Transition.cupertino),
                        ),
                        const Divider(height: 1),
                        _iconTile(
                          icon: Icons.key_rounded,
                          color: const Color(0xFF3B82F6),
                          title: app.tr('passkeys'),
                          onTap: () => Get.to(() => const PasskeysScreen(),
                              transition: Transition.cupertino),
                        ),
                        const Divider(height: 1),
                        _iconTile(
                          icon: Icons.fingerprint_rounded,
                          color: const Color(0xFF14B8A6),
                          title: app.tr('biometric_lock'),
                          trailing: Switch.adaptive(
                            value: app.biometricLockEnabled.value,
                            onChanged: (v) => _toggleBiometric(context, app, v),
                          ),
                          onTap: () => _toggleBiometric(
                            context,
                            app,
                            !app.biometricLockEnabled.value,
                          ),
                        ),
                        const Divider(height: 1),
                        _iconTile(
                          icon: Icons.devices_rounded,
                          color: brand.accent,
                          title: app.tr('active_sessions'),
                          onTap: () => Get.to(() => const SessionsScreen(),
                              transition: Transition.cupertino),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                AnimatedEntrance(
                  index: 1,
                  child: Card(
                    child: Column(
                      children: [
                        if (app.languages.isNotEmpty) ...[
                          _iconTile(
                            icon: Icons.language_rounded,
                            color: const Color(0xFF0EA5E9),
                            title: app.tr('language'),
                            trailing: PopupMenuButton(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              onSelected: (lang) async {
                                if (lang.code == activeLangCode) return;
                                await app.setLanguage(lang);
                                auth.refreshUser();
                              },
                              itemBuilder: (_) => app.languages.map((lang) {
                                final active = lang.code == activeLangCode;
                                return PopupMenuItem(
                                  value: lang,
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF0EA5E9)
                                              .withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                        child: Text(
                                          lang.code.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF0EA5E9),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          lang.nativeName,
                                          style: TextStyle(
                                            fontWeight: active
                                                ? FontWeight.w800
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      if (active)
                                        const Icon(
                                          Icons.check_rounded,
                                          size: 17,
                                          color: Color(0xFF0EA5E9),
                                        ),
                                    ],
                                  ),
                                );
                              }).toList(),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.08)
                                      : const Color(0xFF0EA5E9)
                                          .withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      app.activeLanguage.value?.nativeName ??
                                          app.langCode.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? Colors.white
                                            : const Color(0xFF0EA5E9),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      size: 17,
                                      color: isDark
                                          ? Colors.white70
                                          : const Color(0xFF0EA5E9),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const Divider(height: 1),
                        ],
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF6366F1)
                                          .withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(7),
                                    ),
                                    child: const Icon(Icons.palette_outlined,
                                        color: Color(0xFF6366F1), size: 20),
                                  ),
                                  const SizedBox(width: 14),
                                  Text(
                                    app.tr('theme'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: SegmentedButton<ThemeMode>(
                                  segments: [
                                    ButtonSegment(
                                      value: ThemeMode.system,
                                      icon: const Icon(
                                          Icons.brightness_auto_rounded,
                                          size: 16),
                                      label: Text(app.tr('system')),
                                    ),
                                    ButtonSegment(
                                      value: ThemeMode.light,
                                      icon: const Icon(Icons.light_mode_rounded,
                                          size: 16),
                                      label: Text(app.tr('light')),
                                    ),
                                    ButtonSegment(
                                      value: ThemeMode.dark,
                                      icon: const Icon(Icons.dark_mode_rounded,
                                          size: 16),
                                      label: Text(app.tr('dark')),
                                    ),
                                  ],
                                  selected: {app.themeMode.value},
                                  onSelectionChanged: (s) =>
                                      app.setThemeMode(s.first),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 18),
                AnimatedEntrance(
                  index: 2,
                  child: PressableCard(
                    borderRadius: 10,
                    color: const Color(0xFFEF4444)
                        .withValues(alpha: isDark ? 0.13 : 0.08),
                    onTap: () => _confirmLogout(context, app),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 13),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEF4444)
                                .withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            color: Color(0xFFEF4444),
                            size: 19,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            app.tr('logout'),
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Color(0xFFEF4444),
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    });

    if (embedded) return body;
    return Scaffold(body: body);
  }
}
