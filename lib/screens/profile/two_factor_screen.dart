import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class TwoFactorScreen extends StatefulWidget {
  const TwoFactorScreen({super.key});

  @override
  State<TwoFactorScreen> createState() => _TwoFactorScreenState();
}

class _TwoFactorScreenState extends State<TwoFactorScreen> {
  final AuthService _authService = AuthService();
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();
  final TextEditingController _codeCtrl = TextEditingController();

  TwoFactorSetupData? _setupData;
  bool _busy = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _startSetup() async {
    setState(() => _busy = true);
    try {
      final data = await _authService.setupTwoFactor();
      if (!mounted) return;
      setState(() {
        _setupData = data;
        _codeCtrl.clear();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmSetup() async {
    final code = _codeCtrl.text.trim();
    if (code.length < 6) return;
    setState(() => _busy = true);
    try {
      final codes = await _authService.confirmTwoFactor(code: code);
      await _auth.refreshUser();
      if (!mounted) return;
      setState(() => _setupData = null);
      if (codes.isNotEmpty) {
        await _showRecoveryCodesDialog(codes);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_app.tr('saved_successfully'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showRecoveryCodesDialog(List<String> codes) async {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(_app.tr('recovery_codes')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _app.tr('recovery_codes_hint'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(ctx)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.55),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: codes
                      .map(
                        (c) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Theme.of(ctx).cardTheme.color,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            c,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: codes.join('\n')));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(_app.tr('copied_to_clipboard'))),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: Text(_app.tr('copy_all')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(_app.tr('close')),
          ),
        ],
      ),
    );
  }

  Future<String?> _promptPassword({
    required String title,
    required String confirmLabel,
    bool destructive = false,
  }) async {
    final ctrl = TextEditingController();
    bool obscure = true;
    return showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text(title),
          content: TextField(
            controller: ctrl,
            obscureText: obscure,
            autofocus: true,
            decoration: InputDecoration(
              labelText: _app.tr('current_password'),
              suffixIcon: IconButton(
                icon: Icon(obscure
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined),
                onPressed: () => setDlgState(() => obscure = !obscure),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, null),
              child: Text(_app.tr('cancel')),
            ),
            FilledButton(
              style: destructive
                  ? FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEF4444),
                    )
                  : null,
              onPressed: () {
                if (ctrl.text.isEmpty) return;
                Navigator.pop(ctx, ctrl.text);
              },
              child: Text(confirmLabel),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _regenerateCodes() async {
    final pwd = await _promptPassword(
      title: _app.tr('regenerate_codes'),
      confirmLabel: _app.tr('confirm'),
    );
    if (pwd == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final codes = await _authService.regenerateRecoveryCodes(password: pwd);
      if (!mounted) return;
      if (codes.isNotEmpty) {
        await _showRecoveryCodesDialog(codes);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disableTwoFactor() async {
    final pwd = await _promptPassword(
      title: _app.tr('disable_2fa'),
      confirmLabel: _app.tr('disable_2fa'),
      destructive: true,
    );
    if (pwd == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await _authService.disableTwoFactor(password: pwd);
      await _auth.refreshUser();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_app.tr('saved_successfully'))),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;

    return Obx(() {
      final enabled = _auth.user.value?.twoFactorEnabled ?? false;

      return Scaffold(
        appBar: AppBar(
          title: Text(_app.tr('two_factor_auth')),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            PressableCard(
              borderRadius: 10,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: (enabled ? const Color(0xFF10B981) : cs.outline)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      enabled
                          ? Icons.verified_user_rounded
                          : Icons.shield_outlined,
                      color: enabled ? const Color(0xFF10B981) : cs.outline,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _app.tr('two_factor_auth'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _app.tr('two_factor_subtitle'),
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: (enabled ? const Color(0xFF10B981) : cs.outline)
                          .withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      enabled
                          ? _app.tr('two_factor_enabled')
                          : _app.tr('two_factor_disabled'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: enabled ? const Color(0xFF10B981) : cs.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            if (enabled) ...[
              PressableCard(
                borderRadius: 10,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _regenerateCodes,
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                      label: Text(_app.tr('regenerate_codes')),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _busy ? null : _disableTwoFactor,
                      icon: const Icon(Icons.gpp_bad_outlined, size: 19),
                      label: Text(_app.tr('disable_2fa')),
                    ),
                  ],
                ),
              ),
            ] else if (_setupData == null) ...[
              SizedBox(
                height: 48,
                child: FilledButton.icon(
                  onPressed: _busy ? null : _startSetup,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.security_rounded, size: 19),
                  label: Text(_app.tr('enable_2fa')),
                ),
              ),
            ] else ...[
              PressableCard(
                borderRadius: 10,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _app.tr('scan_qr_hint'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_setupData!.qrCodeUrl.isNotEmpty)
                      Center(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: CachedNetworkImage(
                            imageUrl: _setupData!.qrCodeUrl,
                            width: 190,
                            height: 190,
                            placeholder: (_, _) => const SizedBox(
                              width: 190,
                              height: 190,
                              child: Center(child: CircularProgressIndicator()),
                            ),
                            errorWidget: (_, _, _) => const SizedBox(
                              width: 190,
                              height: 190,
                              child: Center(
                                child: Icon(Icons.qr_code_2_rounded, size: 64),
                              ),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 16),
                    Text(
                      _app.tr('secret_key'),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              _setupData!.secret,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: _app.tr('copy_link'),
                            icon: Icon(Icons.copy_rounded,
                                size: 18, color: brand.primary),
                            onPressed: () {
                              Clipboard.setData(
                                  ClipboardData(text: _setupData!.secret));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(_app.tr('copied_to_clipboard')),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: _codeCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 4,
                      ),
                      decoration: InputDecoration(
                        labelText: _app.tr('verification_code'),
                        hintText: '000000',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 46,
                      child: FilledButton(
                        onPressed: _busy ? null : _confirmSetup,
                        child: _busy
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_app.tr('confirm')),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}
