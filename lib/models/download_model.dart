import '../core/utils/localized_text.dart';
import '../core/utils/url_helper.dart';

class DownloadRefOption {
  final String id;
  final String slug;
  final String titleText;

  DownloadRefOption({
    required this.id,
    required this.slug,
    required this.titleText,
  });

  factory DownloadRefOption.fromJson(Map<String, dynamic> json) {
    return DownloadRefOption(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      titleText: json['title_text']?.toString() ??
          LocalizedText.resolve(json['title']) ??
          json['slug']?.toString() ??
          '',
    );
  }
}

class DownloadMetaModel {
  final List<DownloadRefOption> services;
  final List<DownloadRefOption> posts;
  final int trashedCount;
  final List<String> allowedExtensions;
  final int maxSizeKb;

  DownloadMetaModel({
    required this.services,
    required this.posts,
    required this.trashedCount,
    required this.allowedExtensions,
    required this.maxSizeKb,
  });

  static const defaultExtensions = [
    'pdf',
    'doc',
    'docx',
    'xls',
    'xlsx',
    'ppt',
    'pptx',
    'zip',
  ];

  factory DownloadMetaModel.fromJson(Map<String, dynamic> json) {
    final servicesRaw = json['services'];
    final postsRaw = json['posts'];
    final extRaw = json['allowed_extensions'];

    return DownloadMetaModel(
      services: servicesRaw is List
          ? servicesRaw
              .whereType<Map>()
              .map((e) =>
                  DownloadRefOption.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      posts: postsRaw is List
          ? postsRaw
              .whereType<Map>()
              .map((e) =>
                  DownloadRefOption.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      trashedCount: _toInt(json['trashed_count']),
      allowedExtensions: (extRaw is List && extRaw.isNotEmpty)
          ? extRaw.map((e) => e.toString().toLowerCase()).toList()
          : defaultExtensions,
      maxSizeKb: _toInt(json['max_size_kb'], fallback: 20480),
    );
  }

  static int _toInt(dynamic v, {int fallback = 0}) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? fallback;
    return fallback;
  }
}

class DownloadFolderModel {
  final String id;
  final String name;
  final String? parentId;
  final int downloadsCount;
  final int childrenCount;

  DownloadFolderModel({
    required this.id,
    required this.name,
    this.parentId,
    required this.downloadsCount,
    required this.childrenCount,
  });

  int get totalItems => downloadsCount + childrenCount;

  factory DownloadFolderModel.fromJson(Map<String, dynamic> json) {
    return DownloadFolderModel(
      id: json['id']?.toString() ?? '',
      name: LocalizedText.resolve(json['name']) ?? '',
      parentId: json['parent_id']?.toString(),
      downloadsCount: _toInt(json['downloads_count']),
      childrenCount: _toInt(json['children_count']),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
}

class DownloadItemModel {
  final String id;
  final String? folderId;
  final String slug;
  final Map<String, String> title;
  final Map<String, String> description;
  final String titleText;
  final String descriptionText;
  final String fileName;
  final String? mimeType;
  final int? size;
  final String url;
  final String? serviceId;
  final String? serviceTitle;
  final String? postId;
  final String? postTitle;
  final int downloadCount;
  final bool isActive;
  final String? deletedAt;

  DownloadItemModel({
    required this.id,
    this.folderId,
    required this.slug,
    required this.title,
    required this.description,
    required this.titleText,
    required this.descriptionText,
    required this.fileName,
    this.mimeType,
    this.size,
    required this.url,
    this.serviceId,
    this.serviceTitle,
    this.postId,
    this.postTitle,
    required this.downloadCount,
    required this.isActive,
    this.deletedAt,
  });

  String get fileExtension {
    final parts = fileName.split('.');
    if (parts.length > 1) return parts.last.toUpperCase();
    return 'FILE';
  }

  String get formattedSize {
    final s = size;
    if (s == null || s <= 0) return '';
    if (s < 1024) return '$s B';
    if (s < 1024 * 1024) return '${(s / 1024).toStringAsFixed(1)} KB';
    return '${(s / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  factory DownloadItemModel.fromJson(Map<String, dynamic> json) {
    Map<String, String> parseMap(dynamic raw) {
      final result = <String, String>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          if (v != null && v.toString().isNotEmpty) {
            result[k.toString()] = v.toString();
          }
        });
      }
      return result;
    }

    return DownloadItemModel(
      id: json['id']?.toString() ?? '',
      folderId: json['folder_id']?.toString(),
      slug: json['slug']?.toString() ?? '',
      title: parseMap(json['title']),
      description: parseMap(json['description']),
      titleText: json['title_text']?.toString() ??
          LocalizedText.resolve(json['title']) ??
          json['file_name']?.toString() ??
          '',
      descriptionText: json['description_text']?.toString() ??
          LocalizedText.resolve(json['description']) ??
          '',
      fileName: json['file_name']?.toString() ?? '',
      mimeType: json['mime_type']?.toString(),
      size: json['size'] is num
          ? (json['size'] as num).toInt()
          : int.tryParse(json['size']?.toString() ?? ''),
      url: UrlHelper.resolve(json['url']) ?? json['url']?.toString() ?? '',
      serviceId: json['service_id']?.toString(),
      serviceTitle: json['service_title']?.toString(),
      postId: json['post_id']?.toString(),
      postTitle: json['post_title']?.toString(),
      downloadCount: _toInt(json['download_count']),
      isActive: json['is_active'] == null
          ? true
          : (json['is_active'] == true || json['is_active'] == 1),
      deletedAt: json['deleted_at']?.toString(),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
}
