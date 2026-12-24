import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';
import '../auth/biometric_lock_screen.dart';
import '../auth/login_screen.dart';
import '../main_shell.dart';
import 'force_update_screen.dart';
import 'maintenance_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();

  late final AnimationController _pulseCtrl;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _floatAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    _scaleAnim = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOutSine),
    );
    _floatAnim = Tween<double>(begin: 5.0, end: -5.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOutSine),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    if (!_app.hasBootstrapped.value) {
      await _app.bootstrap();
    }
    if (!mounted) return;

    if (_app.bootstrapError.value != null && _app.config.value == null) {
      return;
    }

    if (_app.isMaintenance) {
      Get.offAll(() => const MaintenanceScreen());
      return;
    }

    if (_app.needsForceUpdate.value) {
      Get.offAll(() => const ForceUpdateScreen());
      return;
    }

    final restored = await _auth.tryRestoreSession();
    if (!mounted) return;

    if (restored && _app.biometricLockEnabled.value) {
      Get.offAll(
        () => BiometricLockScreen(
          onUnlocked: () => Get.offAll(
            () => const MainShell(),
            transition: Transition.fadeIn,
            duration: const Duration(milliseconds: 300),
          ),
        ),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 300),
      );
      return;
    }

    Get.offAll(
      () => restored ? const MainShell() : const LoginScreen(),
      transition: Transition.fadeIn,
      duration: const Duration(milliseconds: 350),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: brand.heroGradient,
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(
                painter: BrandOverlayPainter(opacityScale: 0.5),
              ),
            ),
            SafeArea(
              child: Obx(() {
                if (_app.bootstrapError.value != null &&
                    !_app.isBootstrapping.value &&
                    _app.config.value == null) {
                  return ErrorView(
                    message: _app.bootstrapError.value!,
                    retryLabel: _app.tr('retry'),
                    onRetry: _init,
                  );
                }
                return Stack(
                  children: [
                    Center(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: const Duration(milliseconds: 550),
                        curve: Curves.easeOutCubic,
                        builder: (context, opacity, child) => Opacity(
                          opacity: opacity,
                          child: child,
                        ),
                        child: AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (context, child) => Transform.translate(
                            offset: Offset(0, _floatAnim.value),
                            child: Transform.scale(
                              scale: _scaleAnim.value,
                              child: child,
                            ),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 32),
                            child: AppLogo(
                              height: 220,
                              forceDarkBackground: true,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 52),
                        child: SizedBox(
                          width: 26,
                          height: 26,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.6,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
