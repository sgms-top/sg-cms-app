import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class PostFormScreen extends StatefulWidget {
  final String? postId;
  const PostFormScreen({super.key, this.postId});

  @override
  State<PostFormScreen> createState() => _PostFormScreenState();
}

class _PostFormScreenState extends State<PostFormScreen>
    with SingleTickerProviderStateMixin {
  final PostService _postService = PostService();
  final TranslateService _translateService = TranslateService();
  final ImagePicker _imagePicker = ImagePicker();
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();

  late final TabController _tabCtrl;

  bool _loading = true;
  bool _saving = false;
  bool _translating = false;
  String? _error;

  PostMetaModel? _meta;
  PostModel? _existingPost;

  late List<LanguageModel> _languages;
  late String _selectedLang;

  final GlobalKey<WysiwygHtmlEditorState> _editorKey =
      GlobalKey<WysiwygHtmlEditorState>();

  bool get _selectedLangIsRtl {
    final lang = _languages.where((l) => l.code == _selectedLang).firstOrNull;
    if (lang != null) return lang.isRtl;
    return ['ar', 'he', 'fa', 'ur'].contains(_selectedLang.toLowerCase());
  }

  final Map<String, String> _titles = {};
  final Map<String, String> _excerpts = {};
  final Map<String, String> _bodies = {};
  final Map<String, String> _featuredImages = {};
  final Map<String, File> _featuredImageFiles = {};
  final Map<String, PostSeoLang> _seo = {};

  final TextEditingController _titleCtrl = TextEditingController();
  final TextEditingController _excerptCtrl = TextEditingController();
  final TextEditingController _bodyCtrl = TextEditingController();
  final TextEditingController _seoTitleCtrl = TextEditingController();
  final TextEditingController _seoDescCtrl = TextEditingController();
  final TextEditingController _seoKeywordsCtrl = TextEditingController();

  final TextEditingController _slugCtrl = TextEditingController();
  String? _categoryId;
  final Set<String> _selectedTagIds = {};
  bool _allowComments = true;

  String _status = 'draft';
  DateTime? _publishedAt;

  bool get _isEdit => widget.postId != null;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _isEdit ? 3 : 2, vsync: this);
    _languages = _app.languages.isNotEmpty
        ? List<LanguageModel>.from(_app.languages)
        : [
            LanguageModel(
              code: _app.langCode,
              name: _app.langCode.toUpperCase(),
              nativeName: _app.langCode.toUpperCase(),
              direction: _app.textDirection == TextDirection.rtl ? 'rtl' : 'ltr',
              isDefault: true,
            ),
          ];
    _selectedLang = _languages
        .firstWhere(
          (l) => l.code == _app.langCode,
          orElse: () => _languages.first,
        )
        .code;
    _initLoad();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    _titleCtrl.dispose();
    _excerptCtrl.dispose();
    _bodyCtrl.dispose();
    _seoTitleCtrl.dispose();
    _seoDescCtrl.dispose();
    _seoKeywordsCtrl.dispose();
    _slugCtrl.dispose();
    super.dispose();
  }

  Future<void> _initLoad() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _postService.getMeta(),
        if (_isEdit) _postService.getPost(widget.postId!),
      ]);
      if (!mounted) return;

      _meta = results[0] as PostMetaModel;
      if (_isEdit && results.length > 1) {
        _existingPost = results[1] as PostModel;
        _hydrateFromPost(_existingPost!);
      } else {
        _loadLangIntoControllers(_selectedLang);
      }

      setState(() => _loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  void _hydrateFromPost(PostModel post) {
    _titles
      ..clear()
      ..addAll(post.title);
    _excerpts
      ..clear()
      ..addAll(post.excerpt);
    _bodies
      ..clear()
      ..addAll(post.body);
    _featuredImages
      ..clear()
      ..addAll(post.featuredImages);
    _seo
      ..clear()
      ..addAll(post.seo);

    _slugCtrl.text = post.slug;
    _categoryId = post.categoryId;
    _selectedTagIds
      ..clear()
      ..addAll(post.tagIds);
    _allowComments = post.allowComments;
    _status = post.status;
    if (post.publishedAt != null && post.publishedAt!.isNotEmpty) {
      _publishedAt = DateTime.tryParse(post.publishedAt!);
    }

    _loadLangIntoControllers(_selectedLang);
  }

  void _saveCurrentLangFromControllers() {
    _titles[_selectedLang] = _titleCtrl.text;
    _excerpts[_selectedLang] = _excerptCtrl.text;
    _bodies[_selectedLang] = _bodyCtrl.text;
    _seo[_selectedLang] = PostSeoLang(
      title: _seoTitleCtrl.text,
      description: _seoDescCtrl.text,
      keywords: _seoKeywordsCtrl.text,
    );
  }

  void _loadLangIntoControllers(String lang) {
    _titleCtrl.text = _titles[lang] ?? '';
    _excerptCtrl.text = _excerpts[lang] ?? '';
    _bodyCtrl.text = _bodies[lang] ?? '';
    final seoLang = _seo[lang] ?? PostSeoLang();
    _seoTitleCtrl.text = seoLang.title;
    _seoDescCtrl.text = seoLang.description;
    _seoKeywordsCtrl.text = seoLang.keywords;
    _editorKey.currentState?.setHtml(
      _bodyCtrl.text,
      isRtl: _selectedLangIsRtl,
    );
  }

  void _switchLanguage(String newLang) {
    if (newLang == _selectedLang) return;
    _saveCurrentLangFromControllers();
    setState(() {
      _selectedLang = newLang;
      _loadLangIntoControllers(newLang);
    });
  }

  Future<String?> _pickBodyImageFromMedia() async {
    final selectedUrl = await MediaPickerSheet.show(context);
    if (selectedUrl != null && selectedUrl.isNotEmpty) {
      return UrlHelper.resolve(selectedUrl) ?? selectedUrl;
    }
    return null;
  }

  Future<void> _autoTranslate() async {
    if (_translating) return;
    _saveCurrentLangFromControllers();

    final items = <TranslateItem>[];
    final title = _titleCtrl.text.trim();
    final excerpt = _excerptCtrl.text.trim();
    final body = _bodyCtrl.text.trim();
    final seoTitle = _seoTitleCtrl.text.trim();
    final seoDesc = _seoDescCtrl.text.trim();
    final seoKeywords = _seoKeywordsCtrl.text.trim();

    if (title.isNotEmpty) {
      items.add(TranslateItem(key: 'title', text: title, html: false));
    }
    if (excerpt.isNotEmpty) {
      items.add(TranslateItem(key: 'excerpt', text: excerpt, html: false));
    }
    if (body.isNotEmpty) {
      items.add(TranslateItem(key: 'body', text: body, html: true));
    }
    if (seoTitle.isNotEmpty) {
      items.add(TranslateItem(key: 'seo_title', text: seoTitle, html: false));
    }
    if (seoDesc.isNotEmpty) {
      items.add(
          TranslateItem(key: 'seo_description', text: seoDesc, html: false));
    }
    if (seoKeywords.isNotEmpty) {
      items.add(
          TranslateItem(key: 'seo_keywords', text: seoKeywords, html: false));
    }

    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('nothing_to_translate'))),
      );
      return;
    }

    setState(() => _translating = true);
    try {
      final translations = await _translateService.translate(
        source: _selectedLang,
        items: items,
      );
      if (!mounted) return;

      setState(() {
        translations.forEach((lang, fields) {
          if (fields['title'] != null && fields['title']!.isNotEmpty) {
            _titles[lang] = fields['title']!;
          }
          if (fields['excerpt'] != null && fields['excerpt']!.isNotEmpty) {
            _excerpts[lang] = fields['excerpt']!;
          }
          if (fields['body'] != null && fields['body']!.isNotEmpty) {
            _bodies[lang] = fields['body']!;
          }
          final existingSeo = _seo[lang] ?? PostSeoLang();
          if (fields['seo_title'] != null && fields['seo_title']!.isNotEmpty) {
            existingSeo.title = fields['seo_title']!;
          }
          if (fields['seo_description'] != null &&
              fields['seo_description']!.isNotEmpty) {
            existingSeo.description = fields['seo_description']!;
          }
          if (fields['seo_keywords'] != null &&
              fields['seo_keywords']!.isNotEmpty) {
            existingSeo.keywords = fields['seo_keywords']!;
          }
          _seo[lang] = existingSeo;
        });
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('translated_successfully'))),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _translating = false);
    }
  }

  Future<void> _pickImageFromDevice() async {
    final choice = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(_app.tr('camera')),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(_app.tr('gallery')),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    final picked = await _imagePicker.pickImage(source: choice);
    if (picked == null || !mounted) return;
    setState(() {
      _featuredImageFiles[_selectedLang] = File(picked.path);
    });
  }

  Future<void> _pickImageFromMediaLibrary() async {
    final selectedUrl = await MediaPickerSheet.show(context);
    if (selectedUrl != null && selectedUrl.isNotEmpty && mounted) {
      setState(() {
        _featuredImageFiles.remove(_selectedLang);
        _featuredImages[_selectedLang] = selectedUrl;
      });
    }
  }

  Future<void> _pickPublishedAt() async {
    final now = DateTime.now();
    final initial = _publishedAt ?? now;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted) return;
    setState(() {
      _publishedAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? initial.hour,
        time?.minute ?? initial.minute,
      );
    });
  }

  List<String> _allowedStatuses() {
    final perms = _meta?.permissions ?? PostPermissions();
    final allowed = <String>['draft', 'in_review'];
    if (perms.canApprove) allowed.add('approved');
    if (perms.canPublish) {
      allowed.add('published');
      allowed.add('scheduled');
    }
    if (!allowed.contains(_status)) {
      allowed.add(_status);
    }
    return allowed;
  }

  Future<void> _save() async {
    if (_saving) return;
    _saveCurrentLangFromControllers();

    final cleanTitles = <String, String>{};
    _titles.forEach((k, v) {
      if (v.trim().isNotEmpty) cleanTitles[k] = v.trim();
    });

    if (cleanTitles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('title_required_one_lang'))),
      );
      _tabCtrl.animateTo(0);
      return;
    }

    final cleanExcerpts = <String, String>{};
    _excerpts.forEach((k, v) {
      if (v.trim().isNotEmpty) cleanExcerpts[k] = v.trim();
    });

    final cleanBodies = <String, String>{};
    _bodies.forEach((k, v) {
      if (v.trim().isNotEmpty) cleanBodies[k] = v.trim();
    });

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _postService.updatePost(
          widget.postId!,
          title: cleanTitles,
          excerpt: cleanExcerpts,
          body: cleanBodies,
          seo: _seo,
          featuredImages: _featuredImages,
          featuredImageFiles: _featuredImageFiles,
          slug: _slugCtrl.text.trim(),
          categoryId: _categoryId,
          tags: _selectedTagIds.toList(),
          allowComments: _allowComments,
          status: _status,
          publishedAt: (_status == 'scheduled' || _status == 'published') &&
                  _publishedAt != null
              ? _publishedAt!.toIso8601String()
              : null,
        );
      } else {
        await _postService.createPost(
          title: cleanTitles,
          excerpt: cleanExcerpts,
          body: cleanBodies,
          seo: _seo,
          featuredImages: _featuredImages,
          featuredImageFiles: _featuredImageFiles,
          slug: _slugCtrl.text.trim(),
          categoryId: _categoryId,
          tags: _selectedTagIds.toList(),
          allowComments: _allowComments,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_app.tr('saved_successfully'))),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _confirmDelete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_app.tr('delete')),
        content: Text(_app.tr('delete_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(_app.tr('cancel')),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(_app.tr('delete')),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await _postService.deletePost(widget.postId!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Widget _buildLanguageHeader(BrandColors brand) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: DropdownButtonFormField<String>(
            initialValue: _selectedLang,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: _app.tr('language'),
              prefixIcon: const Icon(Icons.language_rounded, size: 20),
            ),
            items: _languages.map((lang) {
              final filled = (_titles[lang.code]?.trim().isNotEmpty ?? false) ||
                  (lang.code == _selectedLang &&
                      _titleCtrl.text.trim().isNotEmpty);
              return DropdownMenuItem<String>(
                value: lang.code,
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        '${lang.nativeName} (${lang.code.toUpperCase()})',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (filled) ...[
                      const SizedBox(width: 8),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) _switchLanguage(val);
            },
          ),
        ),
        if ((_app.config.value?.autoTranslateEnabled ?? false) &&
            _languages.length > 1) ...[
          const SizedBox(width: 8),
          Builder(builder: (context) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final fg = isDark ? Colors.white : brand.primary;
            return Tooltip(
              message: _app.tr('auto_translate'),
              child: FilledButton.tonalIcon(
                onPressed: _translating ? null : _autoTranslate,
                style: FilledButton.styleFrom(
                  backgroundColor: isDark
                      ? brand.accent.withValues(alpha: 0.22)
                      : brand.primary.withValues(alpha: 0.12),
                  foregroundColor: fg,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                icon: _translating
                    ? SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: fg,
                        ),
                      )
                    : Icon(
                        Icons.auto_awesome_rounded,
                        size: 18,
                        color: fg,
                      ),
                label: Text(
                  _app.tr('auto_translate'),
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;
    final user = _auth.user.value;
    final canDelete =
        _isEdit && PermissionHelper.hasAny(user, Permissions.blogDeleteAny);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEdit ? _app.tr('edit_article') : _app.tr('new_article'),
        ),
        actions: [
          if (canDelete)
            IconButton(
              tooltip: _app.tr('delete'),
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      bottomNavigationBar: (!_loading && _error == null)
          ? SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SizedBox(
                  height: 46,
                  child: FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.check_rounded),
                    label: Text(_app.tr('save')),
                  ),
                ),
              ),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorView(
                  message: _error!,
                  retryLabel: _app.tr('retry'),
                  onRetry: _initLoad,
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                      child: Container(
                        height: 40,
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: cardColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: TabBar(
                          controller: _tabCtrl,
                          dividerColor: Colors.transparent,
                          indicatorSize: TabBarIndicatorSize.tab,
                          indicator: BoxDecoration(
                            color: brand.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          labelColor: Colors.white,
                          unselectedLabelColor: cs.onSurfaceVariant,
                          labelStyle: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                          unselectedLabelStyle: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                          tabs: [
                            Tab(text: _app.tr('body_content')),
                            if (_isEdit) Tab(text: _app.tr('seo')),
                            Tab(text: _app.tr('settings')),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: TabBarView(
                        controller: _tabCtrl,
                        children: [
                          _buildContentTab(brand, cs),
                          if (_isEdit) _buildSeoTab(brand),
                          _buildSettingsTab(brand, cs),
                        ],
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildContentTab(BrandColors brand, ColorScheme cs) {
    final currentFile = _featuredImageFiles[_selectedLang];
    final currentUrl = UrlHelper.resolve(_featuredImages[_selectedLang]);
    final hasRemoteImg =
        currentFile == null && UrlHelper.isValidNetworkUrl(currentUrl);
    final hasAnyImg = currentFile != null || hasRemoteImg;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PressableCard(
          borderRadius: 8,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLanguageHeader(brand),
              const SizedBox(height: 14),
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText:
                      '${_app.tr('title')} (${_selectedLang.toUpperCase()})',
                ),
              ),
              const SizedBox(height: 14),

              Text(
                '${_app.tr('body_content')} (${_selectedLang.toUpperCase()})',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              WysiwygHtmlEditor(
                key: _editorKey,
                initialHtml: _bodyCtrl.text,
                isRtl: _selectedLangIsRtl,
                editorLabel: _app.tr('editor'),
                htmlLabel: _app.tr('html_code'),
                onChanged: (html) {
                  _bodyCtrl.text = html;
                  _bodies[_selectedLang] = html;
                },
                onPickImage: _pickBodyImageFromMedia,
              ),

              const SizedBox(height: 16),

              Text(
                '${_app.tr('featured_image')} (${_selectedLang.toUpperCase()})',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              if (hasAnyImg) ...[
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: double.infinity,
                        height: 165,
                        child: currentFile != null
                            ? Image.file(currentFile, fit: BoxFit.cover)
                            : CachedNetworkImage(
                                imageUrl: Uri.encodeFull(currentUrl!),
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: CircleAvatar(
                        radius: 16,
                        backgroundColor: Colors.black.withValues(alpha: 0.65),
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 16,
                          color: Colors.white,
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            setState(() {
                              _featuredImageFiles.remove(_selectedLang);
                              _featuredImages.remove(_selectedLang);
                            });
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickImageFromMediaLibrary,
                      icon: const Icon(Icons.perm_media_outlined, size: 17),
                      label: Text(
                        _app.tr('media'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _pickImageFromDevice,
                      icon: const Icon(Icons.upload_rounded, size: 17),
                      label: Text(
                        _app.tr('upload_image'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              TextField(
                controller: _excerptCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText:
                      '${_app.tr('excerpt')} (${_selectedLang.toUpperCase()})',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSeoTab(BrandColors brand) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PressableCard(
          borderRadius: 8,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildLanguageHeader(brand),
              const SizedBox(height: 14),
              TextField(
                controller: _seoTitleCtrl,
                decoration: InputDecoration(
                  labelText:
                      '${_app.tr('seo_title')} (${_selectedLang.toUpperCase()})',
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _seoDescCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText:
                      '${_app.tr('seo_description')} (${_selectedLang.toUpperCase()})',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _seoKeywordsCtrl,
                decoration: InputDecoration(
                  labelText:
                      '${_app.tr('seo_keywords')} (${_selectedLang.toUpperCase()})',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsTab(BrandColors brand, ColorScheme cs) {
    final categories = _meta?.categories ?? const <PostCategoryOption>[];
    final tags = _meta?.tags ?? const <PostTagOption>[];
    final allowedStatuses = _allowedStatuses();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        PressableCard(
          borderRadius: 8,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _slugCtrl,
                decoration: InputDecoration(
                  labelText: _app.tr('slug'),
                  hintText: _isEdit ? null : _app.tr('slug_auto_hint'),
                ),
              ),
              const SizedBox(height: 14),
              if (categories.isNotEmpty) ...[
                DropdownButtonFormField<String>(
                  initialValue: categories.any((c) => c.id == _categoryId)
                      ? _categoryId
                      : '',
                  decoration: InputDecoration(
                    labelText: _app.tr('category'),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: '',
                      child: Text('—'),
                    ),
                    ...categories.map(
                      (c) => DropdownMenuItem<String>(
                        value: c.id,
                        child: Text(c.nameText),
                      ),
                    ),
                  ],
                  onChanged: (val) => setState(() =>
                      _categoryId = (val == null || val.isEmpty) ? null : val),
                ),
                const SizedBox(height: 14),
              ],
              if (tags.isNotEmpty) ...[
                Text(
                  _app.tr('tags'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: tags.map((tag) {
                    final selected = _selectedTagIds.contains(tag.id);
                    return FilterChip(
                      label: Text(tag.nameText),
                      selected: selected,
                      onSelected: (v) {
                        setState(() {
                          if (v) {
                            _selectedTagIds.add(tag.id);
                          } else {
                            _selectedTagIds.remove(tag.id);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
              ],
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  _app.tr('allow_comments'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                value: _allowComments,
                onChanged: (v) => setState(() => _allowComments = v),
              ),
            ],
          ),
        ),
        if (_isEdit) ...[
          const SizedBox(height: 16),
          PressableCard(
            borderRadius: 8,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_outlined,
                        size: 18, color: Color(0xFF8B5CF6)),
                    const SizedBox(width: 7),
                    Text(
                      _app.tr('editorial_workflow'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: InputDecoration(
                    labelText: _app.tr('status'),
                  ),
                  items: allowedStatuses.map((s) {
                    final color = StatusBadge.colorForStatus(s);
                    return DropdownMenuItem<String>(
                      value: s,
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(StatusBadge.translate(s, _app)),
                        ],
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _status = val);
                  },
                ),
                if (_status == 'scheduled' || _status == 'published') ...[
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.schedule_rounded,
                      color: brand.primary,
                    ),
                    title: Text(
                      _app.tr('published_at'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      _publishedAt != null
                          ? AppDateUtils.formatDateTime(
                              _publishedAt!.toIso8601String())
                          : _app.tr('select_date_time'),
                    ),
                    trailing: Icon(
                      Icons.edit_calendar_rounded,
                      color: brand.primary,
                    ),
                    onTap: _pickPublishedAt,
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
