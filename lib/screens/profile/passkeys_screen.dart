import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class PasskeysScreen extends StatefulWidget {
  const PasskeysScreen({super.key});

  @override
  State<PasskeysScreen> createState() => _PasskeysScreenState();
}

class _PasskeysScreenState extends State<PasskeysScreen> {
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();
  final AuthService _authService = AuthService();

  List<PasskeyItem> _items = [];
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _authService.getPasskeys();
      if (!mounted) return;
      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _addPasskey() async {
    final defaultName = await _auth.getDeviceDisplayName();
    if (!mounted) return;

    final name = await showDialog<String>(
      context: context,
      builder: (_) => _PasskeyNameDialog(
        initialName: defaultName,
        title: _app.tr('add_passkey'),
        labelText: _app.tr('passkey_name'),
        hintText: _app.tr('passkey_name_hint'),
        cancelLabel: _app.tr('cancel'),
        confirmLabel: _app.tr('add'),
      ),
    );

    if (name == null || !mounted) return;

    setState(() => _busy = true);
    final ok = await _auth.registerPasskey(name: name);
    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('passkey_added'))),
      );
      await _load();
    } else if (_auth.error.value != null && _auth.error.value!.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_auth.error.value!),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    }
  }

  Future<void> _confirmDelete(PasskeyItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_app.tr('delete_passkey')),
        content: Text(_app.tr('delete_passkey_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(_app.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(_app.tr('delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await _authService.deletePasskey(item.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('passkey_deleted'))),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: const Color(0xFFEF4444),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return _app.tr('never_used');
    return DateFormat('yyyy-MM-dd · HH:mm').format(dt.toLocal());
  }

  IconData _deviceIcon(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('mac') ||
        lower.contains('book') ||
        lower.contains('windows') ||
        lower.contains('desktop') ||
        lower.contains('laptop')) {
      return Icons.laptop_mac_rounded;
    }
    if (lower.contains('ipad') || lower.contains('tablet')) {
      return Icons.tablet_mac_rounded;
    }
    if (lower.contains('iphone') ||
        lower.contains('android') ||
        lower.contains('pixel') ||
        lower.contains('samsung') ||
        lower.contains('phone')) {
      return Icons.phone_iphone_rounded;
    }
    return Icons.fingerprint_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final brand = AppTheme.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: isDark ? const Color(0xFF3B82F6) : brand.primary,
        foregroundColor: Colors.white,
        onPressed: _busy ? null : _addPasskey,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          _app.tr('add_passkey'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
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
                      painter: BrandOverlayPainter(opacityScale: 0.75),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 16, 22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.of(context).pop(),
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  _app.tr('passkeys'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (_busy)
                                const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                                start: 10, end: 4),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(11),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(11),
                                    border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.24),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.key_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    _app.tr('passkeys_subtitle'),
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.86),
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                              ],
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
            child: RefreshIndicator(
              onRefresh: _load,
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? ErrorView(
                          message: _error!,
                          retryLabel: _app.tr('retry'),
                          onRetry: _load,
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 22, 16, 96),
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.verified_user_outlined,
                                  size: 18,
                                  color: isDark
                                      ? const Color(0xFF38BDF8)
                                      : brand.primary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _app.tr('registered_passkeys'),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: (isDark
                                            ? const Color(0xFF38BDF8)
                                            : brand.primary)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${_items.length}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: isDark
                                          ? const Color(0xFF38BDF8)
                                          : brand.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (_items.isEmpty)
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 20, vertical: 36),
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF3B82F6)
                                              .withValues(alpha: 0.12),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.fingerprint_rounded,
                                          size: 40,
                                          color: Color(0xFF3B82F6),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        _app.tr('no_passkeys'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: cs.onSurfaceVariant,
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                      FilledButton.icon(
                                        onPressed: _busy ? null : _addPasskey,
                                        icon: const Icon(Icons.add_rounded,
                                            size: 18),
                                        label: Text(_app.tr('add_passkey')),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ...List.generate(_items.length, (i) {
                                final item = _items[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: AnimatedEntrance(
                                    index: i,
                                    child: Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: const Color(0xFF14B8A6)
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                _deviceIcon(item.name),
                                                color: const Color(0xFF14B8A6),
                                                size: 22,
                                              ),
                                            ),
                                            const SizedBox(width: 13),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.name,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: const TextStyle(
                                                      fontSize: 15,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 4),
                                                  Row(
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .schedule_rounded,
                                                        size: 13,
                                                        color:
                                                            cs.onSurfaceVariant,
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Expanded(
                                                        child: Text(
                                                          '${_app.tr('last_used')}: ${_formatDate(item.lastUsedAt)}',
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                          style: TextStyle(
                                                            fontSize: 11.5,
                                                            color: cs
                                                                .onSurfaceVariant,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  if (item
                                                      .transports.isNotEmpty) ...[
                                                    const SizedBox(height: 7),
                                                    Wrap(
                                                      spacing: 6,
                                                      runSpacing: 4,
                                                      children: item.transports
                                                          .map(
                                                            (t) => Container(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                horizontal: 7,
                                                                vertical: 2,
                                                              ),
                                                              decoration:
                                                                  BoxDecoration(
                                                                color: cs
                                                                    .onSurface
                                                                    .withValues(
                                                                        alpha: isDark
                                                                            ? 0.08
                                                                            : 0.06),
                                                                borderRadius:
                                                                    BorderRadius
                                                                        .circular(
                                                                            5),
                                                              ),
                                                              child: Text(
                                                                t,
                                                                style:
                                                                    TextStyle(
                                                                  fontSize:
                                                                      10.5,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                  color: cs
                                                                      .onSurfaceVariant,
                                                                ),
                                                              ),
                                                            ),
                                                          )
                                                          .toList(),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Material(
                                              color: const Color(0xFFEF4444)
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(9),
                                              child: InkWell(
                                                borderRadius:
                                                    BorderRadius.circular(9),
                                                onTap: _busy
                                                    ? null
                                                    : () =>
                                                        _confirmDelete(item),
                                                child: const Padding(
                                                  padding: EdgeInsets.all(9),
                                                  child: Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    color: Color(0xFFEF4444),
                                                    size: 20,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              }),
                          ],
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PasskeyNameDialog extends StatefulWidget {
  final String initialName;
  final String title;
  final String labelText;
  final String hintText;
  final String cancelLabel;
  final String confirmLabel;

  const _PasskeyNameDialog({
    required this.initialName,
    required this.title,
    required this.labelText,
    required this.hintText,
    required this.cancelLabel,
    required this.confirmLabel,
  });

  @override
  State<_PasskeyNameDialog> createState() => _PasskeyNameDialogState();
}

class _PasskeyNameDialogState extends State<_PasskeyNameDialog> {
  late final TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => Navigator.pop(context, _ctrl.text.trim()),
        decoration: InputDecoration(
          labelText: widget.labelText,
          hintText: widget.hintText,
          prefixIcon: const Icon(Icons.key_rounded, size: 20),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}
