import '../core/utils/localized_text.dart';

class PostCategoryOption {
  final String id;
  final String slug;
  final String nameText;

  PostCategoryOption({
    required this.id,
    required this.slug,
    required this.nameText,
  });

  factory PostCategoryOption.fromJson(Map<String, dynamic> json) {
    return PostCategoryOption(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameText: json['name_text']?.toString() ??
          LocalizedText.resolve(json['name']) ??
          json['slug']?.toString() ??
          '',
    );
  }
}

class PostTagOption {
  final String id;
  final String slug;
  final String nameText;

  PostTagOption({
    required this.id,
    required this.slug,
    required this.nameText,
  });

  factory PostTagOption.fromJson(Map<String, dynamic> json) {
    return PostTagOption(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      nameText: json['name_text']?.toString() ??
          LocalizedText.resolve(json['name']) ??
          json['slug']?.toString() ??
          '',
    );
  }
}

class PostPermissions {
  final bool canPublish;
  final bool canApprove;

  PostPermissions({
    this.canPublish = false,
    this.canApprove = false,
  });

  factory PostPermissions.fromJson(Map<String, dynamic>? json) {
    if (json == null) return PostPermissions();
    return PostPermissions(
      canPublish: json['can_publish'] == true || json['can_publish'] == 1,
      canApprove: json['can_approve'] == true || json['can_approve'] == 1,
    );
  }
}

class PostMetaModel {
  final List<PostCategoryOption> categories;
  final List<PostTagOption> tags;
  final List<String> statuses;
  final PostPermissions permissions;

  PostMetaModel({
    required this.categories,
    required this.tags,
    required this.statuses,
    required this.permissions,
  });

  static const defaultStatuses = [
    'draft',
    'in_review',
    'approved',
    'published',
    'scheduled',
  ];

  factory PostMetaModel.fromJson(Map<String, dynamic> json) {
    final catsRaw = json['categories'];
    final tagsRaw = json['tags'];
    final statusesRaw = json['statuses'];
    final permsRaw = json['permissions'];

    return PostMetaModel(
      categories: catsRaw is List
          ? catsRaw
              .whereType<Map>()
              .map((e) =>
                  PostCategoryOption.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      tags: tagsRaw is List
          ? tagsRaw
              .whereType<Map>()
              .map((e) => PostTagOption.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      statuses: (statusesRaw is List && statusesRaw.isNotEmpty)
          ? statusesRaw.map((e) => e.toString()).toList()
          : defaultStatuses,
      permissions: PostPermissions.fromJson(
        permsRaw is Map ? Map<String, dynamic>.from(permsRaw) : null,
      ),
    );
  }
}

class PostSeoLang {
  String title;
  String description;
  String keywords;

  PostSeoLang({
    this.title = '',
    this.description = '',
    this.keywords = '',
  });

  bool get isEmpty =>
      title.trim().isEmpty &&
      description.trim().isEmpty &&
      keywords.trim().isEmpty;

  Map<String, dynamic> toJson() => {
        'title': title.trim(),
        'description': description.trim(),
        'keywords': keywords.trim(),
      };

  factory PostSeoLang.fromJson(Map<String, dynamic>? json) {
    if (json == null) return PostSeoLang();
    return PostSeoLang(
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      keywords: json['keywords']?.toString() ?? '',
    );
  }
}

class PostModel {
  final String id;
  final String slug;
  final String status;
  final String? categoryId;
  final String? categoryNameText;
  final List<String> tagIds;
  final Map<String, String> title;
  final Map<String, String> excerpt;
  final Map<String, String> body;
  final Map<String, PostSeoLang> seo;
  final String titleText;
  final String excerptText;
  final String bodyText;
  final String? featuredImage;
  final Map<String, String> featuredImages;
  final bool allowComments;
  final String? publishedAt;
  final int commentsCount;
  final String? creatorName;
  final String? createdAt;

  PostModel({
    required this.id,
    required this.slug,
    required this.status,
    this.categoryId,
    this.categoryNameText,
    required this.tagIds,
    required this.title,
    required this.excerpt,
    required this.body,
    required this.seo,
    required this.titleText,
    required this.excerptText,
    required this.bodyText,
    this.featuredImage,
    required this.featuredImages,
    required this.allowComments,
    this.publishedAt,
    required this.commentsCount,
    this.creatorName,
    this.createdAt,
  });

  factory PostModel.fromJson(Map<String, dynamic> json) {
    Map<String, String> parseLangMap(dynamic raw) {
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

    Map<String, PostSeoLang> parseSeoMap(dynamic raw) {
      final result = <String, PostSeoLang>{};
      if (raw is Map) {
        raw.forEach((k, v) {
          if (v is Map) {
            result[k.toString()] =
                PostSeoLang.fromJson(Map<String, dynamic>.from(v));
          }
        });
      }
      return result;
    }

    final tagIds = <String>[];
    final rawTagIds = json['tag_ids'] ?? json['tags'];
    if (rawTagIds is List) {
      for (final item in rawTagIds) {
        if (item is Map && item['id'] != null) {
          tagIds.add(item['id'].toString());
        } else if (item != null) {
          tagIds.add(item.toString());
        }
      }
    }

    final creator = json['creator'] is Map
        ? Map<String, dynamic>.from(json['creator'] as Map)
        : null;

    final titleMap = parseLangMap(json['title']);
    final excerptMap = parseLangMap(json['excerpt']);
    final bodyMap = parseLangMap(json['body']);
    final featuredImagesMap = parseLangMap(json['featured_images']);

    return PostModel(
      id: json['id']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      status: json['status']?.toString() ?? 'draft',
      categoryId: json['category_id']?.toString(),
      categoryNameText: json['category_name_text']?.toString() ??
          (json['category'] is Map
              ? LocalizedText.resolve((json['category'] as Map)['name'])
              : null),
      tagIds: tagIds,
      title: titleMap,
      excerpt: excerptMap,
      body: bodyMap,
      seo: parseSeoMap(json['seo']),
      titleText: json['title_text']?.toString() ??
          LocalizedText.resolve(json['title']) ??
          '',
      excerptText: json['excerpt_text']?.toString() ??
          LocalizedText.resolve(json['excerpt']) ??
          '',
      bodyText: json['body_text']?.toString() ??
          LocalizedText.resolve(json['body']) ??
          '',
      featuredImage: json['featured_image']?.toString(),
      featuredImages: featuredImagesMap,
      allowComments: json['allow_comments'] == null
          ? true
          : (json['allow_comments'] == true || json['allow_comments'] == 1),
      publishedAt: json['published_at']?.toString(),
      commentsCount: _toInt(json['comments_count']),
      creatorName: creator?['name']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }

  static int _toInt(dynamic v) {
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }
}
