import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/widgets/widgets.dart';
import '../main_shell.dart';
import 'forgot_password_screen.dart';
import 'two_factor_challenge_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();
  bool _obscure = true;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    final outcome = await _auth.login(
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    if (outcome == LoginOutcome.success) {
      Get.offAll(
        () => const MainShell(),
        transition: Transition.fadeIn,
        duration: const Duration(milliseconds: 300),
      );
    } else if (outcome == LoginOutcome.requires2fa) {
      Get.to(
        () => const TwoFactorChallengeScreen(),
        transition: Transition.cupertino,
      );
    }
  }

  Future<void> _submitPasskey() async {
    FocusScope.of(context).unfocus();
    final email = _emailCtrl.text.trim();
    final ok = await _auth.loginWithPasskey(
      email: email.isEmpty ? null : email,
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

  String get _emailHint {
    final host = Uri.tryParse(UrlHelper.origin)?.host ?? '';
    return host.isNotEmpty ? 'email@$host' : 'email@domain.com';
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Obx(
      () {
        final errorMsg = _auth.error.value;
        final isLoading = _auth.isLoading.value;

        return Scaffold(
          body: SingleChildScrollView(
            child: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: MediaQuery.of(context).padding.top + 430,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: brand.heroGradient,
                    ),
                    child: const ClipRect(
                      child: CustomPaint(
                        painter: BrandOverlayPainter(opacityScale: 0.65),
                      ),
                    ),
                  ),
                ),

                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (_app.languages.isNotEmpty)
                              PopupMenuButton(
                                onSelected: _app.setLanguage,
                                itemBuilder: (_) => _app.languages
                                    .map(
                                      (lang) => PopupMenuItem(
                                        value: lang,
                                        child: Row(
                                          children: [
                                            if (_app.activeLanguage.value
                                                    ?.code ==
                                                lang.code)
                                              Icon(
                                                Icons.check_rounded,
                                                size: 18,
                                                color: brand.primary,
                                              ),
                                            if (_app.activeLanguage.value
                                                    ?.code ==
                                                lang.code)
                                              const SizedBox(width: 8),
                                            Text(lang.nativeName),
                                          ],
                                        ),
                                      ),
                                    )
                                    .toList(),
                                child: Container(
                                  height: 36,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color:
                                        Colors.white.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.22),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.language_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _app.activeLanguage.value?.nativeName ??
                                            _app.langCode.toUpperCase(),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 16,
                                        color: Colors.white
                                            .withValues(alpha: 0.85),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            Container(
                              height: 36,
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.22),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _ThemePillIcon(
                                    icon: Icons.light_mode_rounded,
                                    active: !isDark,
                                    onTap: () =>
                                        _app.setThemeMode(ThemeMode.light),
                                  ),
                                  const SizedBox(width: 2),
                                  _ThemePillIcon(
                                    icon: Icons.dark_mode_rounded,
                                    active: isDark,
                                    onTap: () =>
                                        _app.setThemeMode(ThemeMode.dark),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 30),

                        const AnimatedEntrance(
                          index: 0,
                          child: Center(
                            child: AppLogo(
                              height: 86,
                              forceDarkBackground: true,
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        AnimatedEntrance(
                          index: 1,
                          child: Column(
                            children: [
                              Text(
                                _app.tr('login'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _app.tr('login_subtitle'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.80),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 36),

                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 440),
                            child: AnimatedEntrance(
                              index: 2,
                              child: Container(
                                padding:
                                    const EdgeInsets.fromLTRB(22, 32, 22, 32),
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
                                child: AutofillGroup(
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
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: Color(0xFFEF4444),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                        ],

                                        Text(
                                          _app.tr('email'),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        TextFormField(
                                          controller: _emailCtrl,
                                          keyboardType:
                                              TextInputType.emailAddress,
                                          autofillHints: const [
                                            AutofillHints.email,
                                          ],
                                          textInputAction: TextInputAction.next,
                                          decoration: InputDecoration(
                                            hintText: _emailHint,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 16,
                                            ),
                                            prefixIcon: const Icon(
                                              Icons.alternate_email_rounded,
                                              size: 20,
                                            ),
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty) {
                                              return _app.tr('required_field');
                                            }
                                            if (!v.contains('@')) {
                                              return _app.tr('invalid_email');
                                            }
                                            return null;
                                          },
                                        ),

                                        const SizedBox(height: 28),

                                        Text(
                                          _app.tr('password'),
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        TextFormField(
                                          controller: _passwordCtrl,
                                          obscureText: _obscure,
                                          autofillHints: const [
                                            AutofillHints.password,
                                          ],
                                          textInputAction: TextInputAction.done,
                                          onFieldSubmitted: (_) => _submit(),
                                          decoration: InputDecoration(
                                            hintText: '••••••••',
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 16,
                                            ),
                                            prefixIcon: const Icon(
                                              Icons.lock_outline_rounded,
                                              size: 20,
                                            ),
                                            suffixIcon: IconButton(
                                              icon: Icon(
                                                _obscure
                                                    ? Icons.visibility_outlined
                                                    : Icons
                                                        .visibility_off_outlined,
                                                size: 20,
                                              ),
                                              onPressed: () => setState(
                                                  () => _obscure = !_obscure),
                                            ),
                                          ),
                                          validator: (v) =>
                                              (v == null || v.isEmpty)
                                                  ? _app.tr('required_field')
                                                  : null,
                                        ),

                                        const SizedBox(height: 8),
                                        Align(
                                          alignment:
                                              AlignmentDirectional.centerEnd,
                                          child: TextButton(
                                            onPressed: () => Get.to(
                                              () => ForgotPasswordScreen(
                                                initialEmail:
                                                    _emailCtrl.text.trim(),
                                              ),
                                              transition: Transition.cupertino,
                                            ),
                                            style: TextButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 4,
                                                      vertical: 2),
                                              minimumSize: Size.zero,
                                              tapTargetSize:
                                                  MaterialTapTargetSize
                                                      .shrinkWrap,
                                            ),
                                            child: Text(
                                              _app.tr('forgot_password'),
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(height: 24),

                                        SizedBox(
                                          height: 48,
                                          child: FilledButton(
                                            onPressed:
                                                isLoading ? null : _submit,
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
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      Text(_app.tr('sign_in')),
                                                      const SizedBox(width: 8),
                                                      const Icon(
                                                        Icons
                                                            .arrow_forward_rounded,
                                                        size: 18,
                                                      ),
                                                    ],
                                                  ),
                                          ),
                                        ),

                                        const SizedBox(height: 18),

                                        Row(
                                          children: [
                                            Expanded(
                                              child: Divider(
                                                color: cs.outlineVariant
                                                    .withValues(alpha: 0.6),
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 12),
                                              child: Text(
                                                _app.tr('or_continue_with'),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Divider(
                                                color: cs.outlineVariant
                                                    .withValues(alpha: 0.6),
                                              ),
                                            ),
                                          ],
                                        ),

                                        const SizedBox(height: 18),

                                        SizedBox(
                                          height: 48,
                                          child: OutlinedButton.icon(
                                            onPressed: isLoading
                                                ? null
                                                : _submitPasskey,
                                            style: OutlinedButton.styleFrom(
                                              side: BorderSide(
                                                color: isDark
                                                    ? Colors.white
                                                        .withValues(alpha: 0.22)
                                                    : brand.primary
                                                        .withValues(alpha: 0.35),
                                              ),
                                              foregroundColor: isDark
                                                  ? Colors.white
                                                  : brand.primary,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.key_rounded,
                                              size: 19,
                                            ),
                                            label: Text(
                                              _app.tr('sign_in_with_passkey'),
                                              style: const TextStyle(
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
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
}

class _ThemePillIcon extends StatelessWidget {
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  const _ThemePillIcon({
    required this.icon,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 30,
        height: 28,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          icon,
          size: 16,
          color: active
              ? const Color(0xFF0F172A)
              : Colors.white.withValues(alpha: 0.78),
        ),
      ),
    );
  }
}
