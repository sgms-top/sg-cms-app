import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';
import '../main_shell.dart';

class TwoFactorChallengeScreen extends StatefulWidget {
  const TwoFactorChallengeScreen({super.key});

  @override
  State<TwoFactorChallengeScreen> createState() =>
      _TwoFactorChallengeScreenState();
}

class _TwoFactorChallengeScreenState extends State<TwoFactorChallengeScreen> {
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _inputCtrl = TextEditingController();

  bool _useRecovery = false;

  @override
  void dispose() {
    _inputCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final value = _inputCtrl.text.trim();
    final ok = await _auth.verifyTwoFactor(
      code: _useRecovery ? null : value,
      recoveryCode: _useRecovery ? value : null,
    );
    if (!mounted) return;
    if (ok) {
      Get.offAll(
        () => const MainShell(),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 300),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Obx(() {
      final isLoading = _auth.isLoading.value;
      final errorMsg = _auth.error.value;

      return Scaffold(
        body: SingleChildScrollView(
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: MediaQuery.of(context).padding.top + 360,
                child: Container(
                  decoration: BoxDecoration(gradient: brand.heroGradient),
                  child: const ClipRect(
                    child: CustomPaint(
                      painter: BrandOverlayPainter(opacityScale: 0.65),
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          InkWell(
                            borderRadius: BorderRadius.circular(10),
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 22),

                      AnimatedEntrance(
                        index: 0,
                        child: Center(
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.28),
                                width: 1.5,
                              ),
                            ),
                            child: const Icon(
                              Icons.verified_user_outlined,
                              size: 34,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      AnimatedEntrance(
                        index: 1,
                        child: Column(
                          children: [
                            Text(
                              _app.tr('verify_2fa'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                _useRecovery
                                    ? _app.tr('recovery_code')
                                    : _app.tr('enter_2fa_code'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 13.5,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 34),

                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: AnimatedEntrance(
                            index: 2,
                            child: Container(
                              padding:
                                  const EdgeInsets.fromLTRB(22, 30, 22, 26),
                              decoration: BoxDecoration(
                                color: cardColor,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                        alpha: isDark ? 0.30 : 0.08),
                                    blurRadius: 24,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Form(
                                key: _formKey,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (errorMsg != null &&
                                        errorMsg.isNotEmpty) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444)
                                              .withValues(alpha: 0.11),
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.error_outline_rounded,
                                              size: 18,
                                              color: Color(0xFFEF4444),
                                            ),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                errorMsg,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFFEF4444),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 22),
                                    ],

                                    Text(
                                      _useRecovery
                                          ? _app.tr('recovery_code')
                                          : _app.tr('verification_code'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    TextFormField(
                                      controller: _inputCtrl,
                                      autofocus: true,
                                      keyboardType: _useRecovery
                                          ? TextInputType.text
                                          : TextInputType.number,
                                      maxLength: _useRecovery ? null : 6,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 4,
                                      ),
                                      onFieldSubmitted: (_) => _submit(),
                                      decoration: InputDecoration(
                                        hintText: _useRecovery
                                            ? 'XXXX-YYYY'
                                            : '000000',
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 18,
                                        ),
                                        counterText: '',
                                      ),
                                      validator: (v) {
                                        if (v == null || v.trim().isEmpty) {
                                          return _app.tr('required_field');
                                        }
                                        if (!_useRecovery &&
                                            v.trim().length < 6) {
                                          return _app.tr('required_field');
                                        }
                                        return null;
                                      },
                                    ),

                                    const SizedBox(height: 28),

                                    SizedBox(
                                      height: 48,
                                      child: FilledButton(
                                        onPressed: isLoading ? null : _submit,
                                        child: isLoading
                                            ? const SizedBox(
                                                width: 22,
                                                height: 22,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2.5,
                                                  color: Colors.white,
                                                ),
                                              )
                                            : Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Text(_app.tr('verify')),
                                                  const SizedBox(width: 8),
                                                  const Icon(
                                                    Icons.check_rounded,
                                                    size: 19,
                                                  ),
                                                ],
                                              ),
                                      ),
                                    ),

                                    const SizedBox(height: 14),

                                    Center(
                                      child: TextButton.icon(
                                        onPressed: () {
                                          _inputCtrl.clear();
                                          _auth.error.value = null;
                                          setState(() =>
                                              _useRecovery = !_useRecovery);
                                        },
                                        icon: Icon(
                                          _useRecovery
                                              ? Icons.phonelink_lock_rounded
                                              : Icons.key_rounded,
                                          size: 17,
                                        ),
                                        label: Text(
                                          _useRecovery
                                              ? _app.tr('use_auth_code')
                                              : _app.tr('use_recovery_code'),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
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
      );
    });
  }
}
