import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/paginated_response.dart';
import '../models/post_model.dart';

class PostService {
  final ApiClient _api = ApiClient();

  Future<PostMetaModel> getMeta() async {
    final res = await _api.get('/posts/meta');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return PostMetaModel.fromJson(data);
  }

  Future<PaginatedResponse<PostModel>> getPosts({
    String? status,
    String? categoryId,
    String? search,
    int page = 1,
    int perPage = 18,
  }) async {
    final res = await _api.get('/posts', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (categoryId != null && categoryId.isNotEmpty)
        'category_id': categoryId,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, PostModel.fromJson);
  }

  Future<PostModel> getPost(String id) async {
    final res = await _api.get('/posts/$id');
    return PostModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<PostModel> createPost({
    required Map<String, String> title,
    required Map<String, String> excerpt,
    required Map<String, String> body,
    required Map<String, PostSeoLang> seo,
    required Map<String, String> featuredImages,
    required Map<String, File> featuredImageFiles,
    String? slug,
    String? categoryId,
    List<String> tags = const [],
    bool allowComments = true,
  }) async {
    final seoJson = <String, dynamic>{};
    seo.forEach((lang, val) {
      if (!val.isEmpty) seoJson[lang] = val.toJson();
    });

    if (featuredImageFiles.isNotEmpty) {
      final formData = FormData();
      formData.fields.add(MapEntry('title', jsonEncode(title)));
      formData.fields.add(MapEntry('excerpt', jsonEncode(excerpt)));
      formData.fields.add(MapEntry('body', jsonEncode(body)));
      formData.fields.add(MapEntry('seo', jsonEncode(seoJson)));
      formData.fields
          .add(MapEntry('featured_images', jsonEncode(featuredImages)));
      formData.fields.add(MapEntry('tags', jsonEncode(tags)));
      formData.fields
          .add(MapEntry('allow_comments', allowComments ? '1' : '0'));
      if (slug != null && slug.trim().isNotEmpty) {
        formData.fields.add(MapEntry('slug', slug.trim()));
      }
      if (categoryId != null && categoryId.isNotEmpty) {
        formData.fields.add(MapEntry('category_id', categoryId));
      }

      for (final entry in featuredImageFiles.entries) {
        formData.files.add(
          MapEntry(
            'featured_image_files[${entry.key}]',
            await MultipartFile.fromFile(
              entry.value.path,
              filename: entry.value.path.split('/').last,
            ),
          ),
        );
      }

      final res = await _api.post(
        '/posts',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return PostModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
    }

    final res = await _api.post('/posts', data: {
      'title': title,
      'excerpt': excerpt,
      'body': body,
      'seo': seoJson,
      'featured_images': featuredImages,
      'tags': tags,
      'allow_comments': allowComments,
      if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
      if (categoryId != null && categoryId.isNotEmpty)
        'category_id': categoryId,
    });
    return PostModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<PostModel> updatePost(
    String id, {
    required Map<String, String> title,
    required Map<String, String> excerpt,
    required Map<String, String> body,
    required Map<String, PostSeoLang> seo,
    required Map<String, String> featuredImages,
    required Map<String, File> featuredImageFiles,
    String? slug,
    String? categoryId,
    List<String> tags = const [],
    bool allowComments = true,
    String? status,
    String? publishedAt,
  }) async {
    final seoJson = <String, dynamic>{};
    seo.forEach((lang, val) {
      if (!val.isEmpty) seoJson[lang] = val.toJson();
    });

    if (featuredImageFiles.isNotEmpty) {
      final formData = FormData();
      formData.fields.add(const MapEntry('_method', 'PATCH'));
      formData.fields.add(MapEntry('title', jsonEncode(title)));
      formData.fields.add(MapEntry('excerpt', jsonEncode(excerpt)));
      formData.fields.add(MapEntry('body', jsonEncode(body)));
      formData.fields.add(MapEntry('seo', jsonEncode(seoJson)));
      formData.fields
          .add(MapEntry('featured_images', jsonEncode(featuredImages)));
      formData.fields.add(MapEntry('tags', jsonEncode(tags)));
      formData.fields
          .add(MapEntry('allow_comments', allowComments ? '1' : '0'));
      if (slug != null && slug.trim().isNotEmpty) {
        formData.fields.add(MapEntry('slug', slug.trim()));
      }
      if (categoryId != null && categoryId.isNotEmpty) {
        formData.fields.add(MapEntry('category_id', categoryId));
      } else {
        formData.fields.add(const MapEntry('category_id', ''));
      }
      if (status != null && status.isNotEmpty) {
        formData.fields.add(MapEntry('status', status));
      }
      if (publishedAt != null && publishedAt.isNotEmpty) {
        formData.fields.add(MapEntry('published_at', publishedAt));
      }

      for (final entry in featuredImageFiles.entries) {
        formData.files.add(
          MapEntry(
            'featured_image_files[${entry.key}]',
            await MultipartFile.fromFile(
              entry.value.path,
              filename: entry.value.path.split('/').last,
            ),
          ),
        );
      }

      final res = await _api.post(
        '/posts/$id',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return PostModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
    }

    final res = await _api.patch('/posts/$id', data: {
      'title': title,
      'excerpt': excerpt,
      'body': body,
      'seo': seoJson,
      'featured_images': featuredImages,
      'tags': tags,
      'allow_comments': allowComments,
      if (slug != null && slug.trim().isNotEmpty) 'slug': slug.trim(),
      'category_id': (categoryId != null && categoryId.isNotEmpty)
          ? categoryId
          : null,
      if (status != null && status.isNotEmpty) 'status': status,
      if (publishedAt != null && publishedAt.isNotEmpty)
        'published_at': publishedAt,
    });
    return PostModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<void> deletePost(String id) async {
    await _api.delete('/posts/$id');
  }
}
