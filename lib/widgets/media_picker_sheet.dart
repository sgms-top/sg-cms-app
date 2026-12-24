import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';

class _PickerCrumb {
  final String? id;
  final String name;
  _PickerCrumb({required this.id, required this.name});
}

class MediaPickerSheet extends StatefulWidget {
  final bool imagesOnly;

  const MediaPickerSheet({super.key, this.imagesOnly = true});

  static Future<String?> show(
    BuildContext context, {
    bool imagesOnly = true,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
      ),
      builder: (_) => MediaPickerSheet(imagesOnly: imagesOnly),
    );
  }

  @override
  State<MediaPickerSheet> createState() => _MediaPickerSheetState();
}

class _MediaPickerSheetState extends State<MediaPickerSheet> {
  final MediaService _mediaService = MediaService();
  final AppController _app = Get.find<AppController>();
  final TextEditingController _searchCtrl = TextEditingController();

  final List<_PickerCrumb> _breadcrumbs = [];
  List<MediaFolderModel> _folders = [];
  List<MediaItemModel> _items = [];
  bool _loading = true;

  String? get _currentFolderId =>
      _breadcrumbs.isEmpty ? null : _breadcrumbs.last.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final folderId = _currentFolderId;
      final results = await Future.wait([
        _mediaService.getFolders(parentId: folderId ?? 'root'),
        _mediaService.getMedia(
          folderId: folderId,
          mime: widget.imagesOnly ? 'image' : null,
          search: _searchCtrl.text.trim(),
          perPage: 60,
        ),
      ]);
      if (!mounted) return;
      final folders = results[0] as List<MediaFolderModel>;
      final page = results[1] as PaginatedResponse<MediaItemModel>;
      setState(() {
        _folders = folders;
        _items = widget.imagesOnly
            ? page.items.where((m) => m.isImage).toList()
            : page.items;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openFolder(MediaFolderModel folder) {
    _breadcrumbs.add(_PickerCrumb(id: folder.id, name: folder.name));
    _load();
  }

  void _jumpToCrumb(int idx) {
    if (idx < 0) {
      _breadcrumbs.clear();
    } else if (idx < _breadcrumbs.length) {
      _breadcrumbs.removeRange(idx + 1, _breadcrumbs.length);
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final brand = AppTheme.of(context);
    final cs = Theme.of(context).colorScheme;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      maxChildSize: 0.94,
      builder: (_, scrollCtrl) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 6),
            child: Row(
              children: [
                Icon(Icons.perm_media_outlined,
                    size: 20, color: brand.primary),
                const SizedBox(width: 8),
                Text(
                  _app.tr('media'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: _searchCtrl,
                onSubmitted: (_) => _load(),
                textInputAction: TextInputAction.search,
                style: const TextStyle(fontSize: 13.5),
                decoration: InputDecoration(
                  hintText: _app.tr('search'),
                  prefixIcon: const Icon(Icons.search_rounded, size: 19),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 17),
                          onPressed: () {
                            _searchCtrl.clear();
                            _load();
                          },
                        )
                      : null,
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ),

          SizedBox(
            height: 34,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _crumbBtn(
                  label: _app.tr('root_folder'),
                  active: _breadcrumbs.isEmpty,
                  brand: brand,
                  cs: cs,
                  onTap: () => _jumpToCrumb(-1),
                ),
                ...List.generate(_breadcrumbs.length, (idx) {
                  final c = _breadcrumbs[idx];
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.chevron_right_rounded,
                          size: 17, color: cs.onSurfaceVariant),
                      _crumbBtn(
                        label: c.name,
                        active: idx == _breadcrumbs.length - 1,
                        brand: brand,
                        cs: cs,
                        onTap: () => _jumpToCrumb(idx),
                      ),
                    ],
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 6),
          const Divider(height: 1),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : (_folders.isEmpty && _items.isEmpty)
                    ? Center(child: Text(_app.tr('no_data')))
                    : ListView(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.all(14),
                        children: [
                          if (_folders.isNotEmpty) ...[
                            GridView.builder(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _folders.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                crossAxisSpacing: 10,
                                mainAxisSpacing: 10,
                                childAspectRatio: 2.5,
                              ),
                              itemBuilder: (_, i) {
                                final f = _folders[i];
                                return InkWell(
                                  onTap: () => _openFolder(f),
                                  borderRadius: BorderRadius.circular(8),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHighest
                                          .withValues(alpha: 0.45),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 34,
                                          height: 34,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFF59E0B)
                                                .withValues(alpha: 0.16),
                                            borderRadius:
                                                BorderRadius.circular(7),
                                          ),
                                          child: const Icon(
                                            Icons.folder_rounded,
                                            color: Color(0xFFF59E0B),
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                f.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              Text(
                                                '${f.mediaItemsCount + f.childrenCount}',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  color: cs.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                            if (_items.isNotEmpty) const SizedBox(height: 14),
                          ],
                          if (_items.isNotEmpty)
                            GridView.builder(
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _items.length,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                              itemBuilder: (_, i) {
                                final item = _items[i];
                                final resolved = UrlHelper.resolve(item.url);
                                final valid =
                                    UrlHelper.isValidNetworkUrl(resolved);
                                return GestureDetector(
                                  onTap: () => Navigator.pop(context, item.url),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: valid
                                        ? CachedNetworkImage(
                                            imageUrl: Uri.encodeFull(resolved!),
                                            fit: BoxFit.cover,
                                            placeholder: (_, _) => Container(
                                              color: cs.surfaceContainerHighest,
                                            ),
                                            errorWidget: (_, _, _) => Container(
                                              color: cs.surfaceContainerHighest,
                                              child: const Icon(
                                                Icons.broken_image_outlined,
                                              ),
                                            ),
                                          )
                                        : Container(
                                            color: cs.surfaceContainerHighest,
                                            child: const Icon(
                                              Icons
                                                  .image_not_supported_outlined,
                                            ),
                                          ),
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }

  Widget _crumbBtn({
    required String label,
    required bool active,
    required BrandColors brand,
    required ColorScheme cs,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: active
              ? brand.primary.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
            color: active ? brand.primary : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
