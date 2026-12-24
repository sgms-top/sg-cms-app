import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'post_form_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final String postId;
  const PostDetailScreen({super.key, required this.postId});

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  final PostService _service = PostService();
  final AppController _app = Get.find<AppController>();
  final AuthController _auth = Get.find<AuthController>();

  PostModel? _post;
  PostMetaModel? _meta;
  bool _loading = true;
  String? _error;
  bool _changed = false;
  late String _selectedLang;

  @override
  void initState() {
    super.initState();
    _selectedLang = _app.langCode;
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait([
        _service.getPost(widget.postId),
        _service.getMeta().catchError(
              (_) => PostMetaModel(
                categories: [],
                tags: [],
                statuses: PostMetaModel.defaultStatuses,
                permissions: PostPermissions(),
              ),
            ),
      ]);
      if (!mounted) return;
      final post = results[0] as PostModel;
      final meta = results[1] as PostMetaModel;

      String lang = _selectedLang;
      if ((post.title[lang]?.isEmpty ?? true) && post.title.isNotEmpty) {
        lang = post.title.keys.first;
      }

      setState(() {
        _post = post;
        _meta = meta;
        _selectedLang = lang;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (!silent) _error = e.toString();
        _loading = false;
      });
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
      await _service.deletePost(widget.postId);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final user = _auth.user.value;
    final canEdit = PermissionHelper.hasAny(user, Permissions.blogEditAny);
    final canDelete = PermissionHelper.hasAny(user, Permissions.blogDeleteAny);

    final post = _post;
    final title = post != null
        ? (post.title[_selectedLang] ?? post.titleText)
        : _app.tr('blog');

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(_changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            title.isNotEmpty ? title : _app.tr('blog'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (post != null && canEdit)
              IconButton(
                tooltip: _app.tr('edit'),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () async {
                  final updated = await Get.to<bool>(
                    () => PostFormScreen(postId: post.id),
                    transition: Transition.cupertino,
                  );
                  if (updated == true) {
                    _changed = true;
                    _load(silent: true);
                  }
                },
              ),
            if (post != null && canDelete)
              IconButton(
                tooltip: _app.tr('delete'),
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: _confirmDelete,
              ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorView(
                    message: _error!,
                    retryLabel: _app.tr('retry'),
                    onRetry: _load,
                  )
                : RefreshIndicator(
                    onRefresh: () => _load(silent: true),
                    child: _buildBody(context, post!, brand, cs),
                  ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PostModel post,
    BrandColors brand,
    ColorScheme cs,
  ) {
    final availableLangs = _app.languages.isNotEmpty
        ? _app.languages
            .where((l) =>
                (post.title[l.code]?.isNotEmpty ?? false) ||
                (post.body[l.code]?.isNotEmpty ?? false))
            .toList()
        : <LanguageModel>[];

    final imgRaw = post.featuredImages[_selectedLang] ?? post.featuredImage;
    final imgUrl = UrlHelper.resolve(imgRaw);
    final hasImage = UrlHelper.isValidNetworkUrl(imgUrl);

    final title = (post.title[_selectedLang]?.isNotEmpty ?? false)
        ? post.title[_selectedLang]!
        : post.titleText;
    final excerpt = (post.excerpt[_selectedLang]?.isNotEmpty ?? false)
        ? post.excerpt[_selectedLang]!
        : post.excerptText;
    final rawBody = (post.body[_selectedLang]?.isNotEmpty ?? false)
        ? post.body[_selectedLang]!
        : post.bodyText;
    final seo = post.seo[_selectedLang];

    final tagNames = (_meta?.tags ?? const <PostTagOption>[])
        .where((t) => post.tagIds.contains(t.id))
        .map((t) => t.nameText)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
      children: [
        if (hasImage) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: CachedNetworkImage(
                imageUrl: Uri.encodeFull(imgUrl!),
                fit: BoxFit.cover,
                placeholder: (_, _) => Container(
                  color: cs.surfaceContainerHighest,
                  child: const Center(child: CircularProgressIndicator()),
                ),
                errorWidget: (_, _, _) => Container(
                  color: cs.surfaceContainerHighest,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined, size: 40),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],

        if (availableLangs.length > 1) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: availableLangs.map((lang) {
              final active = lang.code == _selectedLang;
              return ChoiceChip(
                label: Text('${lang.nativeName} (${lang.code.toUpperCase()})'),
                selected: active,
                onSelected: (_) => setState(() => _selectedLang = lang.code),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
        ],

        PressableCard(
          borderRadius: 10,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  StatusBadge(label: post.status),
                  if (post.categoryNameText != null &&
                      post.categoryNameText!.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: brand.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        post.categoryNameText!,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: brand.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),

              Text(
                title.isNotEmpty ? title : post.slug,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
              ),
              const SizedBox(height: 10),

              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  if (post.creatorName != null && post.creatorName!.isNotEmpty)
                    _metaItem(
                      Icons.person_outline_rounded,
                      post.creatorName!,
                      cs.onSurfaceVariant,
                    ),
                  _metaItem(
                    Icons.calendar_today_rounded,
                    AppDateUtils.formatDate(post.publishedAt ?? post.createdAt),
                    cs.onSurfaceVariant,
                  ),
                  _metaItem(
                    Icons.chat_bubble_outline_rounded,
                    '${post.commentsCount}',
                    cs.onSurfaceVariant,
                  ),
                ],
              ),

              if (excerpt.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: brand.primary.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    excerpt,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ],

              if (rawBody.trim().isNotEmpty) ...[
                const SizedBox(height: 16),
                Divider(
                  height: 1,
                  color: brand.borderSubtle.withValues(alpha: 0.6),
                ),
                const SizedBox(height: 16),
                RichHtmlView(html: rawBody),
              ],

              if (tagNames.isNotEmpty) ...[
                const SizedBox(height: 18),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tagNames
                      .map(
                        (t) => Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest
                                .withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#$t',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: cs.onSurfaceVariant,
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

        if (seo != null && !seo.isEmpty) ...[
          const SizedBox(height: 14),
          PressableCard(
            borderRadius: 10,
            child: Theme(
              data:
                  Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: Icon(Icons.search_rounded,
                    size: 20, color: brand.accent),
                title: Text(
                  _app.tr('seo_settings'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (seo.title.isNotEmpty) ...[
                    Text(
                      _app.tr('seo_title'),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    Text(seo.title, style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 10),
                  ],
                  if (seo.description.isNotEmpty) ...[
                    Text(
                      _app.tr('seo_description'),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    Text(seo.description, style: const TextStyle(fontSize: 13)),
                    const SizedBox(height: 10),
                  ],
                  if (seo.keywords.isNotEmpty) ...[
                    Text(
                      _app.tr('seo_keywords'),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 2),
                    Text(seo.keywords, style: const TextStyle(fontSize: 13)),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _metaItem(IconData icon, String text, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13.5, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
