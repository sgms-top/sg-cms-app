import '../core/utils/localized_text.dart';
import '../core/utils/url_helper.dart';

class MediaFolderModel {
  final String id;
  final String? parentId;
  final String name;
  final int mediaItemsCount;
  final int childrenCount;

  MediaFolderModel({
    required this.id,
    this.parentId,
    required this.name,
    required this.mediaItemsCount,
    required this.childrenCount,
  });

  int get totalCount => mediaItemsCount + childrenCount;

  factory MediaFolderModel.fromJson(Map<String, dynamic> json) {
    int parseInt(dynamic v) {
      if (v is int) return v;
      if (v is num) return v.toInt();
      if (v is String) return int.tryParse(v) ?? 0;
      return 0;
    }

    return MediaFolderModel(
      id: json['id']?.toString() ?? '',
      parentId: json['parent_id']?.toString(),
      name: LocalizedText.resolve(json['name']) ?? 'Folder',
      mediaItemsCount: parseInt(
        json['media_items_count'] ??
            json['media_count'] ??
            json['files_count'] ??
            json['count'],
      ),
      childrenCount: parseInt(
        json['children_count'] ?? json['subfolders_count'],
      ),
    );
  }
}

class MediaItemModel {
  final String id;
  final String? folderId;
  final String originalName;
  final String fileName;
  final String url;
  final String? thumbnailUrl;
  final String? mimeType;
  final int size;
  final String? createdAt;

  MediaItemModel({
    required this.id,
    this.folderId,
    required this.originalName,
    required this.fileName,
    required this.url,
    this.thumbnailUrl,
    this.mimeType,
    required this.size,
    this.createdAt,
  });

  bool get isImage => (mimeType ?? '').toLowerCase().startsWith('image/');
  bool get isVideo => (mimeType ?? '').toLowerCase().startsWith('video/');

  String get extensionLabel {
    final source = originalName.isNotEmpty ? originalName : fileName;
    final parts = source.split('.');
    if (parts.length > 1 && parts.last.length <= 5) {
      return parts.last.toUpperCase();
    }
    if (mimeType != null && mimeType!.contains('/')) {
      return mimeType!.split('/').last.toUpperCase();
    }
    return 'FILE';
  }

  String get formattedSize {
    if (size <= 0) return '0 B';
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) {
      return '${(size / 1024).toStringAsFixed(1)} KB';
    }
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  factory MediaItemModel.fromJson(Map<String, dynamic> json) {
    final resolvedUrl = UrlHelper.resolve(
          json['url'] ?? json['file_url'] ?? json['full_url'],
        ) ??
        UrlHelper.resolve(
          json['path'] ?? json['file_path'],
          assumeStorage: true,
        ) ??
        '';

    final resolvedThumb = UrlHelper.resolve(
          json['thumbnail_url'] ?? json['thumb_url'] ?? json['preview_url'],
        ) ??
        resolvedUrl;

    final orig = json['original_name']?.toString() ??
        json['name']?.toString() ??
        json['file_name']?.toString() ??
        'Media';

    return MediaItemModel(
      id: json['id']?.toString() ?? '',
      folderId: json['folder_id']?.toString(),
      originalName: orig,
      fileName: json['file_name']?.toString() ?? orig,
      url: resolvedUrl,
      thumbnailUrl: resolvedThumb,
      mimeType: json['mime_type']?.toString() ?? json['mime']?.toString(),
      size: json['size'] is num
          ? (json['size'] as num).toInt()
          : int.tryParse(json['size']?.toString() ?? '') ?? 0,
      createdAt: json['created_at']?.toString(),
    );
  }
}
