import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

class NotesScreen extends StatelessWidget {
  final bool embedded;
  const NotesScreen({super.key, this.embedded = false});

  static Future<void> showEditor(
    BuildContext context, {
    NoteModel? note,
  }) async {
    final app = Get.find<AppController>();
    final ctrl = Get.isRegistered<NotesController>()
        ? Get.find<NotesController>()
        : Get.put(NotesController());
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _NoteEditorSheet(
        ctrl: ctrl,
        app: app,
        note: note,
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    NotesController ctrl,
    NoteModel note,
    AppController app,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr('delete')),
        content: Text(app.tr('delete_confirm')),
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
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ctrl.deleteNote(note.id);
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  Future<void> _confirmBulkDelete(
    BuildContext context,
    NotesController ctrl,
    AppController app,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${app.tr('delete')} (${ctrl.selectedIds.length})'),
        content: Text(app.tr('delete_confirm')),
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
            child: Text(app.tr('delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ctrl.bulkDelete();
    } catch (e) {
      Get.snackbar(app.tr('error_occurred'), e.toString());
    }
  }

  Future<void> _openPreview(
    BuildContext context,
    NotesController ctrl,
    AppController app,
    NoteModel note,
  ) async {
    final accent = NoteModel.colorForName(note.color);
    final parsed =
        DateTime.tryParse(note.updatedAt ?? note.createdAt ?? '')?.toLocal();
    final dateLine1 =
        parsed != null ? DateFormat('EEE, d MMM').format(parsed) : '';
    final dateLine2 =
        parsed != null ? DateFormat('yyyy • hh:mm a').format(parsed) : '';
    final hasHtml =
        RegExp(r'<[a-z][\s\S]*>', caseSensitive: false).hasMatch(note.content);

    final action = await showDialog<String>(
      context: context,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        final cardColor = Theme.of(ctx).cardTheme.color ?? cs.surface;
        return Dialog(
          backgroundColor: cardColor,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(height: 4, color: accent),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
                  child: Row(
                    children: [
                      _MiniNoteBadge(color: accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (dateLine1.isNotEmpty)
                              Text(
                                dateLine1,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            Row(
                              children: [
                                if (dateLine2.isNotEmpty)
                                  Text(
                                    dateLine2,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                if (note.isPinned) ...[
                                  const SizedBox(width: 6),
                                  const Icon(
                                    Icons.push_pin_rounded,
                                    size: 13.5,
                                    color: Color(0xFFF59E0B),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                ),

                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),

                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 140),
                      child: hasHtml
                          ? RichHtmlView(html: note.content)
                          : SelectableText(
                              note.content,
                              style: const TextStyle(
                                fontSize: 14.5,
                                height: 1.65,
                              ),
                            ),
                    ),
                  ),
                ),

                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.45),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Row(
                    children: [
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          foregroundColor: const Color(0xFF0F172A),
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: () => Navigator.pop(ctx, 'edit'),
                        child: Text(
                          app.tr('edit'),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFF43F5E),
                          backgroundColor:
                              const Color(0xFFF43F5E).withValues(alpha: 0.08),
                          side: BorderSide(
                            color:
                                const Color(0xFFF43F5E).withValues(alpha: 0.35),
                          ),
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: () => Navigator.pop(ctx, 'delete'),
                        child: Text(app.tr('delete')),
                      ),
                      const Spacer(),
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 38),
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: Text(app.tr('close')),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (!context.mounted) return;
    if (action == 'edit') {
      _openEditor(context, ctrl, app, note: note);
    } else if (action == 'delete') {
      _confirmDelete(context, ctrl, note, app);
    }
  }

  Future<void> _openEditor(
    BuildContext context,
    NotesController ctrl,
    AppController app, {
    NoteModel? note,
  }) async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _NoteEditorSheet(
        ctrl: ctrl,
        app: app,
        note: note,
      ),
    );
  }

  List<Widget> _buildAdaptiveRows(
    BuildContext context,
    List<NoteModel> list,
    NotesController ctrl,
    AppController app,
  ) {
    final rows = <Widget>[];
    final selecting = ctrl.selectionMode.value;
    final selected = ctrl.selectedIds;

    Widget buildCard(NoteModel n) {
      final isSelected = selected.contains(n.id);
      return _NoteCard(
        note: n,
        selectionMode: selecting,
        selected: isSelected,
        onTap: selecting
            ? () => ctrl.toggleSelect(n.id)
            : () => _openPreview(context, ctrl, app, n),
        onLongPress: () => ctrl.toggleSelect(n.id),
        onPin: () => ctrl.togglePin(n),
        onEdit: () => _openEditor(context, ctrl, app, note: n),
        onDelete: () => _confirmDelete(context, ctrl, n, app),
      );
    }

    for (int i = 0; i < list.length; i += 2) {
      final first = list[i];
      final hasSecond = i + 1 < list.length;
      if (!hasSecond) {
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: buildCard(first),
          ),
        );
      } else {
        final second = list[i + 1];
        rows.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: buildCard(first)),
                  const SizedBox(width: 10),
                  Expanded(child: buildCard(second)),
                ],
              ),
            ),
          ),
        );
      }
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final ctrl = Get.isRegistered<NotesController>()
        ? Get.find<NotesController>()
        : Get.put(NotesController());
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Obx(() {
      final pinned = ctrl.pinnedNotes;
      final unpinned = ctrl.unpinnedNotes;
      final selectedColor = ctrl.colorFilter.value;
      final totalCount = ctrl.notes.length;
      final selecting = ctrl.selectionMode.value;
      final selectedCount = ctrl.selectedIds.length;

      final body = Column(
        children: [
          if (selecting)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF43F5E).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: const Color(0xFFF43F5E).withValues(alpha: 0.30),
                ),
              ),
              child: Row(
                children: [
                  OutlinedButton(
                    onPressed: ctrl.selectAllUnpinned,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                    ),
                    child: Text(
                      app.tr('select_all'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '$selectedCount ${app.tr('selected_count')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => ctrl.toggleSelectionMode(false),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(
                      app.tr('cancel'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 4),
                  FilledButton.icon(
                    onPressed: (selectedCount > 0 && !ctrl.isBulkProcessing.value)
                        ? () => _confirmBulkDelete(context, ctrl, app)
                        : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFE11D48),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 32),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    icon: ctrl.isBulkProcessing.value
                        ? const SizedBox(
                            width: 13,
                            height: 13,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.delete_outline_rounded, size: 15),
                    label: Text(
                      app.tr('delete_selected'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: TextField(
                controller: ctrl.searchCtrl,
                onChanged: ctrl.onSearchChanged,
                onSubmitted: (_) => ctrl.load(),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: app.tr('search'),
                  prefixIcon: Icon(Icons.search_rounded,
                      size: 20, color: cs.onSurfaceVariant),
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
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  InkWell(
                    onTap: () => ctrl.setColorFilter(null),
                    borderRadius: BorderRadius.circular(6),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: selectedColor == null
                            ? const Color(0xFFF59E0B)
                            : cs.surfaceContainerHighest.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        app.tr('all'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: selectedColor == null
                              ? const Color(0xFF0F172A)
                              : cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: NoteModel.allowedColors.map((name) {
                          final color = NoteModel.colorForName(name);
                          final active = selectedColor == name;
                          return Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: GestureDetector(
                              onTap: () =>
                                  ctrl.setColorFilter(active ? null : name),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(6),
                                  border: active
                                      ? Border.all(
                                          color: cs.onSurface,
                                          width: 2,
                                        )
                                      : null,
                                ),
                                child: active
                                    ? const Icon(Icons.check_rounded,
                                        size: 14, color: Colors.white)
                                    : null,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          Expanded(
            child: ctrl.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : ctrl.error.value != null
                    ? ErrorView(
                        message: ctrl.error.value!,
                        retryLabel: app.tr('retry'),
                        onRetry: ctrl.load,
                      )
                    : (pinned.isEmpty && unpinned.isEmpty)
                        ? EmptyState(
                            icon: Icons.sticky_note_2_outlined,
                            message: app.tr('no_data'),
                          )
                        : RefreshIndicator(
                            onRefresh: ctrl.load,
                            child: ListView(
                              padding:
                                  const EdgeInsets.fromLTRB(16, 4, 16, 96),
                              children: [
                                if (pinned.isNotEmpty) ...[
                                  InkWell(
                                    onTap: () => ctrl.pinnedExpanded.toggle(),
                                    borderRadius: BorderRadius.circular(6),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 6),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.push_pin_rounded,
                                            size: 15,
                                            color: Color(0xFFF59E0B),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Container(
                                              height: 1,
                                              color: const Color(0xFFF59E0B)
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            ctrl.pinnedExpanded.value
                                                ? Icons.keyboard_arrow_up_rounded
                                                : Icons
                                                    .keyboard_arrow_down_rounded,
                                            size: 18,
                                            color: const Color(0xFFF59E0B),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  if (ctrl.pinnedExpanded.value)
                                    ..._buildAdaptiveRows(
                                        context, pinned, ctrl, app),
                                ],
                                if (pinned.isNotEmpty && unpinned.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 10),
                                    child: Divider(
                                      height: 1,
                                      color: brand.borderSubtle
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                if (unpinned.isNotEmpty)
                                  ..._buildAdaptiveRows(
                                      context, unpinned, ctrl, app),
                              ],
                            ),
                          ),
          ),
        ],
      );

      final fab = !selecting
          ? FloatingActionButton.extended(
              heroTag: 'fab_notes_list',
              backgroundColor: const Color(0xFFF59E0B),
              foregroundColor: const Color(0xFF0F172A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              onPressed: () => _openEditor(context, ctrl, app),
              icon: const Icon(Icons.add_rounded, size: 20),
              label: Text(
                app.tr('new_note'),
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null;

      if (embedded) {
        return Scaffold(body: body, floatingActionButton: fab);
      }
      return Scaffold(
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(app.tr('notes')),
              if (totalCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '$totalCount',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Bulk Select',
              onPressed: () => ctrl.toggleSelectionMode(),
              icon: Icon(
                selecting
                    ? Icons.check_circle_rounded
                    : Icons.check_circle_outline_rounded,
                color: selecting ? const Color(0xFFF43F5E) : null,
              ),
            ),
          ],
        ),
        body: body,
        floatingActionButton: fab,
      );
    });
  }
}

class _NoteEditorSheet extends StatefulWidget {
  final NotesController ctrl;
  final AppController app;
  final NoteModel? note;

  const _NoteEditorSheet({
    required this.ctrl,
    required this.app,
    this.note,
  });

  @override
  State<_NoteEditorSheet> createState() => _NoteEditorSheetState();
}

class _NoteEditorSheetState extends State<_NoteEditorSheet> {
  late final WebViewController _webCtrl;
  late String _selectedColor;
  late bool _isPinned;
  String _htmlContent = '';
  bool _webReady = false;
  bool _loadedShell = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedColor = widget.note?.color ?? 'amber';
    _isPinned = widget.note?.isPinned ?? false;
    _htmlContent = widget.note?.content ?? '';

    _webCtrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'NoteEditorBridge',
        onMessageReceived: (msg) {
          _htmlContent = msg.message;
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _webReady = true;
            _webCtrl.runJavaScript(
              'window.setNoteHtml(${jsonEncode(_htmlContent)});',
            );
          },
        ),
      );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedShell) {
      _loadedShell = true;
      _loadShell();
    }
  }

  void _loadShell() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? '#F1F5F9' : '#0F172A';
    final bgColor = isDark ? '#0B1120' : '#FFFFFF';
    final dir = widget.app.textDirection == TextDirection.rtl ? 'rtl' : 'ltr';

    _webCtrl.loadHtmlString('''
<!DOCTYPE html>
<html dir="$dir">
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
<link href="https://fonts.googleapis.com/css2?family=Almarai:wght@400;700;800&display=swap" rel="stylesheet">
<style>
  * { box-sizing: border-box; font-family: 'Almarai', -apple-system, sans-serif; }
  html, body { margin: 0; padding: 0; background: $bgColor; color: $textColor; font-size: 14.5px; line-height: 1.6; }
  #ed { min-height: 165px; padding: 12px; outline: none; word-wrap: break-word; }
  ul, ol { padding-inline-start: 20px; margin: 4px 0; }
</style>
</head>
<body>
  <div id="ed" contenteditable="true"></div>
  <script>
    const ed = document.getElementById('ed');
    function sync() { NoteEditorBridge.postMessage(ed.innerHTML); }
    ed.addEventListener('input', sync);
    window.setNoteHtml = function(h) { ed.innerHTML = h || ''; ed.focus(); };
    window.runCmd = function(c) { ed.focus(); document.execCommand(c, false, null); sync(); };
    window.getNoteHtml = function() { return ed.innerHTML; };
  </script>
</body>
</html>
''');
  }

  Future<void> _cmd(String c) async {
    if (!_webReady) return;
    await _webCtrl.runJavaScript('window.runCmd(${jsonEncode(c)});');
  }

  Future<void> _save() async {
    if (_saving) return;
    if (_webReady) {
      try {
        final raw = await _webCtrl
            .runJavaScriptReturningResult('window.getNoteHtml()');
        final decoded = raw is String ? raw : raw.toString();
        if (decoded.startsWith('"') && decoded.endsWith('"')) {
          _htmlContent = jsonDecode(decoded) as String;
        } else {
          _htmlContent = decoded;
        }
      } catch (_) {}
    }

    final plainCheck = _htmlContent
        .replaceAll(RegExp(r'<[^>]+>'), '')
        .replaceAll('&nbsp;', '')
        .trim();
    if (plainCheck.isEmpty) return;

    setState(() => _saving = true);
    try {
      await widget.ctrl.saveNote(
        existing: widget.note,
        content: _htmlContent.trim(),
        color: _selectedColor,
        isPinned: _isPinned,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;
    final accent = NoteModel.colorForName(_selectedColor);
    final app = widget.app;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        child: Material(
          color: cardColor,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: 4,
                  color: accent,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        widget.note == null
                            ? app.tr('new_note')
                            : app.tr('edit'),
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: app.tr('pin_note'),
                        onPressed: () =>
                            setState(() => _isPinned = !_isPinned),
                        icon: Icon(
                          _isPinned
                              ? Icons.push_pin_rounded
                              : Icons.push_pin_outlined,
                          size: 19,
                          color: _isPinned ? accent : cs.onSurfaceVariant,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.4)),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.6),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest
                                .withValues(alpha: 0.35),
                            border: Border(
                              bottom: BorderSide(
                                color: cs.outlineVariant.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              _NoteToolBtn(Icons.format_bold_rounded,
                                  () => _cmd('bold')),
                              _NoteToolBtn(Icons.format_italic_rounded,
                                  () => _cmd('italic')),
                              _NoteToolBtn(Icons.format_underlined_rounded,
                                  () => _cmd('underline')),
                              Container(
                                width: 1,
                                height: 18,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                color: cs.outlineVariant.withValues(alpha: 0.6),
                              ),
                              _NoteToolBtn(Icons.format_list_bulleted_rounded,
                                  () => _cmd('insertUnorderedList')),
                              _NoteToolBtn(Icons.format_list_numbered_rounded,
                                  () => _cmd('insertOrderedList')),
                            ],
                          ),
                        ),
                        SizedBox(
                          height: 175,
                          child: WebViewWidget(
                            controller: _webCtrl,
                            gestureRecognizers: {
                              Factory<VerticalDragGestureRecognizer>(
                                () => VerticalDragGestureRecognizer(),
                              ),
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: NoteModel.allowedColors.map((name) {
                      final color = NoteModel.colorForName(name);
                      final active = _selectedColor == name;
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: GestureDetector(
                          onTap: () => setState(() => _selectedColor = name),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: active ? color : Colors.transparent,
                                width: 2,
                              ),
                            ),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 16),
                Divider(height: 1, color: cs.outlineVariant.withValues(alpha: 0.4)),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(app.tr('cancel')),
                      ),
                      const SizedBox(width: 10),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFF59E0B),
                          foregroundColor: const Color(0xFF0F172A),
                        ),
                        onPressed: _saving ? null : _save,
                        child: _saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0F172A),
                                ),
                              )
                            : Text(
                                app.tr('save'),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoteToolBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _NoteToolBtn(this.icon, this.onTap);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Icon(
          icon,
          size: 18,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
  }
}

class _NoteCard extends StatelessWidget {
  final NoteModel note;
  final bool selectionMode;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onPin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _NoteCard({
    required this.note,
    required this.selectionMode,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
    required this.onPin,
    required this.onEdit,
    required this.onDelete,
  });

  (String, String) _formatDateParts(String? raw) {
    if (raw == null || raw.isEmpty) return ('', '');
    final parsed = DateTime.tryParse(raw)?.toLocal();
    if (parsed == null) return (AppDateUtils.formatDate(raw), '');
    final top = DateFormat('EEE, d MMM').format(parsed);
    final bottom = DateFormat('yyyy • hh:mm a').format(parsed);
    return (top, bottom);
  }

  bool _hasHtmlTags(String text) =>
      RegExp(r'<[a-z][\s\S]*>', caseSensitive: false).hasMatch(text);

  @override
  Widget build(BuildContext context) {
    final accent = NoteModel.colorForName(note.color);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (dateLine1, dateLine2) =
        _formatDateParts(note.updatedAt ?? note.createdAt);

    return PressableCard(
      borderRadius: 10,
      border: selected
          ? Border.all(color: const Color(0xFFF43F5E), width: 1.8)
          : null,
      onTap: onTap,
      onLongPress: onLongPress,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 3.5,
            width: double.infinity,
            color: accent,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _MiniNoteBadge(color: accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (dateLine1.isNotEmpty)
                            Text(
                              dateLine1,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                              ),
                            ),
                          if (dateLine2.isNotEmpty)
                            Text(
                              dateLine2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurfaceVariant,
                                height: 1.35,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 4),
                    if (selectionMode)
                      Icon(
                        selected
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 20,
                        color: selected
                            ? const Color(0xFFF43F5E)
                            : cs.onSurfaceVariant,
                      )
                    else
                      Container(
                        width: 11,
                        height: 11,
                        margin: const EdgeInsets.only(top: 3),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),

                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 54),
                  child: _hasHtmlTags(note.content)
                      ? RichHtmlView(
                          html: note.content,
                          textStyle: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: cs.onSurface.withValues(alpha: 0.9),
                          ),
                        )
                      : Text(
                          note.content,
                          maxLines: 6,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            color: cs.onSurface.withValues(alpha: 0.9),
                          ),
                        ),
                ),

                const SizedBox(height: 12),

                Container(
                  height: 34,
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.05)
                        : cs.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: InkWell(
                          borderRadius: const BorderRadiusDirectional.only(
                            topStart: Radius.circular(18),
                            bottomStart: Radius.circular(18),
                          ).resolve(Directionality.of(context)),
                          onTap: onPin,
                          child: Center(
                            child: Icon(
                              note.isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.push_pin_outlined,
                              size: 15,
                              color: note.isPinned
                                  ? const Color(0xFFF59E0B)
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 14,
                        color: cs.outlineVariant.withValues(alpha: 0.45),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: onEdit,
                          child: Center(
                            child: Icon(
                              Icons.edit_outlined,
                              size: 15,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 14,
                        color: cs.outlineVariant.withValues(alpha: 0.45),
                      ),
                      Expanded(
                        child: InkWell(
                          borderRadius: const BorderRadiusDirectional.only(
                            topEnd: Radius.circular(18),
                            bottomEnd: Radius.circular(18),
                          ).resolve(Directionality.of(context)),
                          onTap: onDelete,
                          child: const Center(
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 15,
                              color: Color(0xFFF43F5E),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniNoteBadge extends StatelessWidget {
  final Color color;
  const _MiniNoteBadge({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(height: 8, width: double.infinity, color: color),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  Container(
                    height: 2,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                  Container(
                    height: 2,
                    width: 12,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE2E8F0),
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
