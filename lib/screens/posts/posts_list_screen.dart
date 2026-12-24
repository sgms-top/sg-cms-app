import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/widgets/widgets.dart';
import 'post_detail_screen.dart';
import 'post_form_screen.dart';

class PostsListScreen extends StatelessWidget {
  const PostsListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final auth = Get.find<AuthController>();
    final ctrl = Get.isRegistered<PostsController>()
        ? Get.find<PostsController>()
        : Get.put(PostsController());
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = Theme.of(context).cardTheme.color ?? cs.surface;

    return Obx(() {
      final user = auth.user.value;
      final canEdit = PermissionHelper.hasAny(user, Permissions.blogEditAny);
      final meta = ctrl.meta.value;
      final statuses = meta?.statuses ?? PostMetaModel.defaultStatuses;
      final categories = meta?.categories ?? const <PostCategoryOption>[];
      final currentStatus = ctrl.statusFilter.value;
      final currentCategory = ctrl.categoryFilter.value;

      return Scaffold(
        appBar: AppBar(
          title: Text(app.tr('blog')),
        ),
        floatingActionButton: canEdit
            ? FloatingActionButton.extended(
                heroTag: 'fab_posts_list',
                backgroundColor: brand.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                onPressed: () async {
                  final created = await Get.to<bool>(
                    () => const PostFormScreen(),
                    transition: Transition.cupertino,
                  );
                  if (created == true) ctrl.load(refresh: true);
                },
                icon: const Icon(Icons.add_rounded, size: 20),
                label: Text(
                  app.tr('new_article'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              )
            : null,
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.22 : 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: TextField(
                        controller: ctrl.searchCtrl,
                        onChanged: ctrl.onSearchChanged,
                        onSubmitted: (_) => ctrl.load(refresh: true),
                        textInputAction: TextInputAction.search,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: app.tr('search'),
                          hintStyle: TextStyle(
                            fontSize: 13.5,
                            color: cs.onSurfaceVariant,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: cs.onSurfaceVariant,
                          ),
                          suffixIcon: ctrl.searchQuery.value.isNotEmpty
                              ? IconButton(
                                  icon:
                                      const Icon(Icons.close_rounded, size: 18),
                                  onPressed: ctrl.clearSearch,
                                )
                              : null,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),
                  if (categories.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: currentCategory != null
                            ? brand.primary.withValues(alpha: 0.13)
                            : cardColor,
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black
                                .withValues(alpha: isDark ? 0.22 : 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: categories.any((c) => c.id == currentCategory)
                              ? currentCategory
                              : '',
                          icon: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: currentCategory != null
                                ? brand.primary
                                : cs.onSurfaceVariant,
                          ),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: currentCategory != null
                                ? brand.primary
                                : cs.onSurface,
                          ),
                          items: [
                            DropdownMenuItem<String>(
                              value: '',
                              child: Text(app.tr('category')),
                            ),
                            ...categories.map(
                              (c) => DropdownMenuItem<String>(
                                value: c.id,
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 120),
                                  child: Text(
                                    c.nameText,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          onChanged: (val) => ctrl.setCategoryFilter(val),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _PostStatusPill(
                    label: app.tr('all'),
                    selected: currentStatus == null,
                    activeColor: brand.primary,
                    inactiveColor: cardColor,
                    onTap: () => ctrl.setStatusFilter(''),
                  ),
                  ...statuses.map((s) {
                    final color = StatusBadge.colorForStatus(s);
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(start: 8),
                      child: _PostStatusPill(
                        label: StatusBadge.translate(s, app),
                        selected: currentStatus == s,
                        activeColor: color,
                        inactiveColor: cardColor,
                        dotColor: color,
                        onTap: () => ctrl.setStatusFilter(s),
                      ),
                    );
                  }),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              child: Row(
                children: [
                  Text(
                    '${ctrl.totalCount.value} ${app.tr('blog_posts')}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  if (ctrl.hasActiveFilters)
                    GestureDetector(
                      onTap: ctrl.clearAllFilters,
                      child: Text(
                        app.tr('all'),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: brand.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),

            Expanded(
              child: ctrl.isLoading.value
                  ? const Center(child: CircularProgressIndicator())
                  : ctrl.error.value != null
                      ? ErrorView(
                          message: ctrl.error.value!,
                          retryLabel: app.tr('retry'),
                          onRetry: () => ctrl.load(refresh: true),
                        )
                      : ctrl.posts.isEmpty
                          ? EmptyState(
                              icon: Icons.article_outlined,
                              message: app.tr('no_data'),
                            )
                          : RefreshIndicator(
                              onRefresh: () => ctrl.load(refresh: true),
                              child: ListView.separated(
                                controller: ctrl.scrollCtrl,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 6, 16, 96),
                                itemCount: ctrl.posts.length +
                                    (ctrl.isLoadingMore.value ? 1 : 0),
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (_, i) {
                                  if (i >= ctrl.posts.length) {
                                    return const Center(
                                      child: Padding(
                                        padding: EdgeInsets.all(16),
                                        child: CircularProgressIndicator(),
                                      ),
                                    );
                                  }
                                  final post = ctrl.posts[i];
                                  return AnimatedEntrance(
                                    index: i,
                                    child: _PostCard(
                                      post: post,
                                      onTap: () async {
                                        final changed = await Get.to<bool>(
                                          () =>
                                              PostDetailScreen(postId: post.id),
                                          transition: Transition.cupertino,
                                        );
                                        if (changed == true) {
                                          ctrl.load(
                                              refresh: true, silent: true);
                                        }
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
            ),
          ],
        ),
      );
    });
  }
}

class _PostCard extends StatelessWidget {
  final PostModel post;
  final VoidCallback onTap;

  const _PostCard({required this.post, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final imgUrl = UrlHelper.resolve(post.featuredImage);
    final hasImage = UrlHelper.isValidNetworkUrl(imgUrl);

    return PressableCard(
      onTap: onTap,
      borderRadius: 8,
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(7),
                child: SizedBox(
                  width: 78,
                  height: 78,
                  child: hasImage
                      ? CachedNetworkImage(
                          imageUrl: Uri.encodeFull(imgUrl!),
                          fit: BoxFit.cover,
                          placeholder: (_, _) => Container(
                            color: cs.surfaceContainerHighest,
                            child: const Center(
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          ),
                          errorWidget: (_, _, _) => _thumbFallback(cs),
                        )
                      : _thumbFallback(cs),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(label: post.status),
                        if (post.categoryNameText != null &&
                            post.categoryNameText!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 3.5),
                            decoration: BoxDecoration(
                              color: brand.primary.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              post.categoryNameText!,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: brand.primary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      post.titleText.isNotEmpty ? post.titleText : post.slug,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            height: 1.28,
                          ),
                    ),
                    if (post.excerptText.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        post.excerptText,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(
            height: 1,
            color: brand.borderSubtle.withValues(alpha: 0.55),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (post.creatorName != null && post.creatorName!.isNotEmpty) ...[
                Icon(Icons.person_outline_rounded,
                    size: 13.5, color: cs.onSurfaceVariant),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    post.creatorName!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Icon(Icons.calendar_today_rounded,
                  size: 12, color: cs.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                AppDateUtils.formatDate(post.publishedAt ?? post.createdAt),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const Spacer(),
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 13.5, color: cs.onSurfaceVariant),
              const SizedBox(width: 3),
              Text(
                '${post.commentsCount}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _thumbFallback(ColorScheme cs) {
    return Container(
      color: cs.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.article_outlined,
        size: 28,
        color: cs.onSurfaceVariant.withValues(alpha: 0.6),
      ),
    );
  }
}

class _PostStatusPill extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final Color inactiveColor;
  final Color? dotColor;
  final VoidCallback onTap;

  const _PostStatusPill({
    required this.label,
    required this.selected,
    required this.activeColor,
    required this.inactiveColor,
    this.dotColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeColor : inactiveColor,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: selected ? Colors.white : dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : cs.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
