import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class WysiwygHtmlEditor extends StatefulWidget {
  final String initialHtml;
  final bool isRtl;
  final String editorLabel;
  final String htmlLabel;
  final ValueChanged<String> onChanged;
  final Future<String?> Function()? onPickImage;

  const WysiwygHtmlEditor({
    super.key,
    required this.initialHtml,
    required this.isRtl,
    required this.editorLabel,
    required this.htmlLabel,
    required this.onChanged,
    this.onPickImage,
  });

  @override
  State<WysiwygHtmlEditor> createState() => WysiwygHtmlEditorState();
}

class WysiwygHtmlEditorState extends State<WysiwygHtmlEditor> {
  static const List<String> _fonts = [
    'Default Font',
    'Montserrat Arabic',
    'Cairo',
    'Tajawal',
    'Almarai',
    'Amiri',
    'El Messiri',
    'IBM Plex Arabic',
    'Inter',
    'Playfair Display',
    'Georgia',
    'Monospace',
  ];

  static const List<(String, String)> _headings = [
    ('P', 'Normal'),
    ('H1', 'Heading 1'),
    ('H2', 'Heading 2'),
    ('H3', 'Heading 3'),
    ('H4', 'Heading 4'),
  ];

  static const List<(String, String)> _sizes = [
    ('small', 'Small'),
    ('normal', 'Normal'),
    ('large', 'Large'),
    ('huge', 'Huge'),
  ];

  late final WebViewController _webCtrl;
  late final TextEditingController _rawCtrl;

  bool _rawHtmlMode = false;
  bool _webReady = false;
  String _currentHtml = '';

  String _selectedFont = 'Default Font';
  String _selectedHeading = 'P';
  String _selectedSize = 'normal';

  @override
  void initState() {
    super.initState();
    _currentHtml = widget.initialHtml;
    _rawCtrl = TextEditingController(text: _currentHtml);

    _webCtrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel(
        'EditorBridge',
        onMessageReceived: (msg) {
          _currentHtml = msg.message;
          if (_rawCtrl.text != _currentHtml) {
            _rawCtrl.text = _currentHtml;
          }
          widget.onChanged(_currentHtml);
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            _webReady = true;
            setHtml(_currentHtml, isRtl: widget.isRtl);
          },
        ),
      );
  }

  bool _loadedShell = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadedShell) {
      _loadedShell = true;
      _loadEditorShell();
    }
  }

  @override
  void dispose() {
    _rawCtrl.dispose();
    super.dispose();
  }

  void _loadEditorShell() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? '#F1F5F9' : '#0F172A';
    final bgColor = isDark ? '#131C31' : '#FFFFFF';
    final dir = widget.isRtl ? 'rtl' : 'ltr';

    final shell = '''
<!DOCTYPE html>
<html dir="$dir">
<head>
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Almarai:wght@300;400;700;800&family=Amiri:wght@400;700&family=Cairo:wght@400;700&family=El+Messiri:wght@400;700&family=IBM+Plex+Sans+Arabic:wght@400;700&family=Inter:wght@400;700&family=Montserrat+Alternates:wght@400;700&family=Playfair+Display:wght@400;700&family=Tajawal:wght@400;700&display=swap" rel="stylesheet">
<style>
  * { box-sizing: border-box; }
  html, body {
    margin: 0;
    padding: 0;
    background: $bgColor;
    color: $textColor;
    font-family: 'Almarai', -apple-system, BlinkMacSystemFont, sans-serif;
    font-size: 15px;
    line-height: 1.65;
  }
  #editor {
    min-height: 220px;
    padding: 12px;
    outline: none;
    word-wrap: break-word;
  }
  #editor:empty:before {
    content: attr(data-placeholder);
    color: #94A3B8;
  }
  h1 { font-size: 2em; font-weight: 800; margin: 0.5em 0; }
  h2 { font-size: 1.5em; font-weight: 800; margin: 0.45em 0; }
  h3 { font-size: 1.25em; font-weight: 700; margin: 0.4em 0; }
  h4 { font-size: 1.05em; font-weight: 700; margin: 0.35em 0; }
  .ql-size-small { font-size: 0.75em; }
  .ql-size-large { font-size: 1.5em; }
  .ql-size-huge { font-size: 2.5em; }
  .ql-align-center { text-align: center; }
  .ql-align-right { text-align: right; }
  .ql-align-left { text-align: left; }
  .ql-align-justify { text-align: justify; }
  blockquote {
    border-inline-start: 3px solid #6366F1;
    margin: 8px 0;
    padding: 4px 12px;
    opacity: 0.9;
  }
  code, pre {
    font-family: monospace;
    background: rgba(148, 163, 184, 0.16);
    padding: 2px 6px;
    border-radius: 4px;
  }
  img { max-width: 100%; height: auto; border-radius: 8px; }
  iframe { max-width: 100%; border-radius: 8px; }
</style>
</head>
<body>
  <div id="editor" contenteditable="true" data-placeholder="..."></div>
  <script>
    const ed = document.getElementById('editor');
    function notify() {
      EditorBridge.postMessage(ed.innerHTML);
    }
    ed.addEventListener('input', notify);
    window.setEditorHtml = function(html, dir) {
      document.documentElement.setAttribute('dir', dir);
      ed.innerHTML = html || '';
    };
    window.execCmd = function(cmd, val) {
      ed.focus();
      try { document.execCommand('styleWithCSS', false, true); } catch(e) {}
      document.execCommand(cmd, false, val || null);
      notify();
    };
    window.applyFont = function(fontName) {
      ed.focus();
      try { document.execCommand('styleWithCSS', false, true); } catch(e) {}
      const target = (fontName === 'Default Font') ? 'Almarai' :
                     (fontName === 'IBM Plex Arabic') ? 'IBM Plex Sans Arabic' :
                     fontName;
      document.execCommand('fontName', false, target);
      notify();
    };
    window.applySize = function(sizeKey) {
      ed.focus();
      const sel = window.getSelection();
      if (!sel || sel.rangeCount === 0) return;
      const range = sel.getRangeAt(0);
      if (range.collapsed) return;
      const span = document.createElement('span');
      if (sizeKey === 'small') span.className = 'ql-size-small';
      else if (sizeKey === 'large') span.className = 'ql-size-large';
      else if (sizeKey === 'huge') span.className = 'ql-size-huge';
      else span.style.fontSize = '1em';
      try {
        span.appendChild(range.extractContents());
        range.insertNode(span);
        sel.removeAllRanges();
        const next = document.createRange();
        next.selectNodeContents(span);
        sel.addRange(next);
      } catch(e) {
        const map = { small: '2', normal: '3', large: '5', huge: '7' };
        document.execCommand('fontSize', false, map[sizeKey] || '3');
      }
      notify();
    };
    window.insertHtmlAtCursor = function(html) {
      ed.focus();
      document.execCommand('insertHTML', false, html);
      notify();
    };
  </script>
</body>
</html>
''';
    _webCtrl.loadHtmlString(shell);
  }

  Future<void> setHtml(String html, {required bool isRtl}) async {
    _currentHtml = html;
    _rawCtrl.text = html;
    if (_webReady) {
      final encodedHtml = jsonEncode(html);
      final encodedDir = jsonEncode(isRtl ? 'rtl' : 'ltr');
      await _webCtrl.runJavaScript(
          'window.setEditorHtml($encodedHtml, $encodedDir);');
    }
  }

  Future<void> _exec(String cmd, [String? value]) async {
    if (!_webReady) return;
    final c = jsonEncode(cmd);
    final v = value != null ? jsonEncode(value) : 'null';
    await _webCtrl.runJavaScript('window.execCmd($c, $v);');
  }

  Future<void> _applyFont(String font) async {
    setState(() => _selectedFont = font);
    if (!_webReady) return;
    await _webCtrl.runJavaScript('window.applyFont(${jsonEncode(font)});');
  }

  Future<void> _applyHeading(String tag) async {
    setState(() => _selectedHeading = tag);
    await _exec('formatBlock', tag);
  }

  Future<void> _applySize(String sizeKey) async {
    setState(() => _selectedSize = sizeKey);
    if (!_webReady) return;
    await _webCtrl.runJavaScript('window.applySize(${jsonEncode(sizeKey)});');
  }

  Future<void> _insertHtml(String html) async {
    if (_rawHtmlMode) {
      final text = _rawCtrl.text;
      final sel = _rawCtrl.selection;
      final idx = sel.isValid ? sel.start : text.length;
      final next = text.replaceRange(idx, sel.isValid ? sel.end : idx, html);
      _rawCtrl.text = next;
      _currentHtml = next;
      widget.onChanged(next);
      return;
    }
    if (!_webReady) return;
    await _webCtrl
        .runJavaScript('window.insertHtmlAtCursor(${jsonEncode(html)});');
  }

  Future<void> _toggleMode(bool toRaw) async {
    if (_rawHtmlMode == toRaw) return;
    if (!toRaw) {
      _currentHtml = _rawCtrl.text;
      widget.onChanged(_currentHtml);
      setState(() => _rawHtmlMode = false);
      await setHtml(_currentHtml, isRtl: widget.isRtl);
    } else {
      _rawCtrl.text = _currentHtml;
      setState(() => _rawHtmlMode = true);
    }
  }

  Future<void> _insertLinkDialog() async {
    final urlCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Insert Link'),
        content: TextField(
          controller: urlCtrl,
          keyboardType: TextInputType.url,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'URL (https://...)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true && urlCtrl.text.trim().isNotEmpty) {
      await _exec('createLink', urlCtrl.text.trim());
    }
  }

  Future<void> _insertYouTubeDialog() async {
    final urlCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Embed YouTube Video'),
        content: TextField(
          controller: urlCtrl,
          keyboardType: TextInputType.url,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'YouTube URL',
            hintText: 'https://www.youtube.com/watch?v=...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (ok == true && urlCtrl.text.trim().isNotEmpty) {
      final raw = urlCtrl.text.trim();
      final match = RegExp(
        r'(?:youtu\.be/|youtube\.com/(?:watch\?v=|embed/|shorts/))([A-Za-z0-9_-]{6,})',
      ).firstMatch(raw);
      final embed = match != null
          ? 'https://www.youtube.com/embed/${match.group(1)}'
          : raw;
      await _insertHtml(
        '<p class="ql-align-center"><iframe width="100%" height="220" src="$embed" frameborder="0" allowfullscreen></iframe></p>',
      );
    }
  }

  String get _headingLabel =>
      _headings.firstWhere((e) => e.$1 == _selectedHeading).$2;

  String get _sizeLabel =>
      _sizes.firstWhere((e) => e.$1 == _selectedSize).$2;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeColor = isDark ? const Color(0xFF3B82F6) : cs.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _ModeBtn(
              icon: Icons.edit_note_rounded,
              label: widget.editorLabel,
              active: !_rawHtmlMode,
              color: activeColor,
              onTap: () => _toggleMode(false),
            ),
            const SizedBox(width: 6),
            _ModeBtn(
              icon: Icons.code_rounded,
              label: widget.htmlLabel,
              active: _rawHtmlMode,
              color: activeColor,
              onTap: () => _toggleMode(true),
            ),
          ],
        ),
        const SizedBox(height: 8),

        if (!_rawHtmlMode) ...[
          Container(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: _ToolbarDropdown<String>(
                        label: _selectedFont,
                        items: _fonts
                            .map((f) => PopupMenuItem<String>(
                                  value: f,
                                  child: Text(
                                    f,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: f == _selectedFont
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ))
                            .toList(),
                        onSelected: _applyFont,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 4,
                      child: _ToolbarDropdown<String>(
                        label: _headingLabel,
                        items: _headings
                            .map((h) => PopupMenuItem<String>(
                                  value: h.$1,
                                  child: Text(
                                    h.$2,
                                    style: TextStyle(
                                      fontSize: switch (h.$1) {
                                        'H1' => 18,
                                        'H2' => 16,
                                        'H3' => 14.5,
                                        'H4' => 13.5,
                                        _ => 13,
                                      },
                                      fontWeight: h.$1 == 'P'
                                          ? FontWeight.w500
                                          : FontWeight.w800,
                                    ),
                                  ),
                                ))
                            .toList(),
                        onSelected: _applyHeading,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: _ToolbarDropdown<String>(
                        label: _sizeLabel,
                        items: _sizes
                            .map((s) => PopupMenuItem<String>(
                                  value: s.$1,
                                  child: Text(
                                    s.$2,
                                    style: TextStyle(
                                      fontSize: switch (s.$1) {
                                        'small' => 11.5,
                                        'large' => 15.5,
                                        'huge' => 18,
                                        _ => 13.5,
                                      },
                                      fontWeight: s.$1 == _selectedSize
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ))
                            .toList(),
                        onSelected: _applySize,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                ),
                const SizedBox(height: 2),

                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _ToolIcon(Icons.format_bold_rounded, 'Bold',
                          () => _exec('bold')),
                      _ToolIcon(Icons.format_italic_rounded, 'Italic',
                          () => _exec('italic')),
                      _ToolIcon(Icons.format_underlined_rounded, 'Underline',
                          () => _exec('underline')),
                      _ToolIcon(Icons.format_strikethrough_rounded, 'Strike',
                          () => _exec('strikeThrough')),
                      _ToolIcon(Icons.format_align_right_rounded, 'Align Right',
                          () => _exec('justifyRight')),
                      _ToolIcon(Icons.format_align_center_rounded,
                          'Align Center', () => _exec('justifyCenter')),
                      _ToolIcon(Icons.format_align_left_rounded, 'Align Left',
                          () => _exec('justifyLeft')),
                      _ToolIcon(Icons.format_list_bulleted_rounded,
                          'Bullet List', () => _exec('insertUnorderedList')),
                      _ToolIcon(Icons.format_list_numbered_rounded,
                          'Numbered List', () => _exec('insertOrderedList')),
                      _ToolIcon(Icons.format_quote_rounded, 'Quote',
                          () => _exec('formatBlock', 'BLOCKQUOTE')),
                      _ToolIcon(Icons.code_rounded, 'Code',
                          () => _exec('formatBlock', 'PRE')),
                      _ToolIcon(Icons.link_rounded, 'Link', _insertLinkDialog),
                      if (widget.onPickImage != null)
                        _ToolIcon(Icons.image_outlined, 'Image', () async {
                          final url = await widget.onPickImage!();
                          if (url != null && url.isNotEmpty) {
                            await _insertHtml('<img src="$url" />');
                          }
                        }),
                      _ToolIcon(Icons.smart_display_outlined, 'YouTube',
                          _insertYouTubeDialog),
                      _ToolIcon(Icons.format_clear_rounded, 'Clear Formatting',
                          () => _exec('removeFormat')),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],

        if (_rawHtmlMode)
          TextField(
            controller: _rawCtrl,
            maxLines: 11,
            onChanged: (v) {
              _currentHtml = v;
              widget.onChanged(v);
            },
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12.5,
              height: 1.45,
            ),
            decoration: const InputDecoration(
              hintText: '<p>Write HTML...</p>',
              alignLabelWithHint: true,
            ),
          )
        else
          Container(
            height: 250,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
            clipBehavior: Clip.antiAlias,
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
    );
  }
}

class _ToolbarDropdown<T> extends StatelessWidget {
  final String label;
  final List<PopupMenuEntry<T>> items;
  final ValueChanged<T> onSelected;

  const _ToolbarDropdown({
    required this.label,
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopupMenuButton<T>(
      onSelected: onSelected,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      itemBuilder: (_) => items,
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ),
            Icon(
              Icons.unfold_more_rounded,
              size: 14,
              color: cs.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _ModeBtn({
    required this.icon,
    required this.label,
    required this.active,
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
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active
              ? color
              : cs.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon,
                size: 15, color: active ? Colors.white : cs.onSurfaceVariant),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: active ? Colors.white : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _ToolIcon(this.icon, this.tooltip, this.onTap);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(5),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
          child: Icon(
            icon,
            size: 18,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
