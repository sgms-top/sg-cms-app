import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/download_model.dart';
import '../models/paginated_response.dart';

class DownloadService {
  final ApiClient _api = ApiClient();

  Future<DownloadMetaModel> getMeta() async {
    final res = await _api.get('/downloads/meta');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return DownloadMetaModel.fromJson(data);
  }

  Future<List<DownloadFolderModel>> getFolders({
    String parentId = 'root',
  }) async {
    final res = await _api.get('/downloads/folders', queryParameters: {
      'parent_id': parentId,
    });
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => DownloadFolderModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<DownloadFolderModel> createFolder({
    required String name,
    String? parentId,
  }) async {
    final res = await _api.post('/downloads/folders', data: {
      'name': name,
      'parent_id': parentId,
    });
    return DownloadFolderModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<DownloadFolderModel> renameFolder(String folderId, String name) async {
    final res = await _api.patch('/downloads/folders/$folderId', data: {
      'name': name,
    });
    return DownloadFolderModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> deleteFolder(String folderId) async {
    await _api.delete('/downloads/folders/$folderId');
  }

  Future<PaginatedResponse<DownloadItemModel>> getDownloads({
    String? folderId,
    bool trash = false,
    String? serviceId,
    String? postId,
    String? search,
    int page = 1,
    int perPage = 24,
  }) async {
    final res = await _api.get('/downloads', queryParameters: {
      if (!trash)
        'folder_id':
            (folderId != null && folderId.isNotEmpty) ? folderId : 'root',
      'trash': trash ? 1 : 0,
      if (serviceId != null && serviceId.isNotEmpty) 'service_id': serviceId,
      if (postId != null && postId.isNotEmpty) 'post_id': postId,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, DownloadItemModel.fromJson);
  }

  Future<DownloadItemModel> createDownload({
    required File file,
    required Map<String, String> title,
    Map<String, String>? description,
    String? serviceId,
    String? postId,
    String? folderId,
    bool isActive = true,
  }) async {
    final formData = FormData();
    formData.files.add(
      MapEntry(
        'file',
        await MultipartFile.fromFile(
          file.path,
          filename: file.path.split('/').last,
        ),
      ),
    );
    formData.fields.add(MapEntry('title', jsonEncode(title)));
    if (description != null && description.isNotEmpty) {
      formData.fields.add(MapEntry('description', jsonEncode(description)));
    }
    if (serviceId != null && serviceId.isNotEmpty) {
      formData.fields.add(MapEntry('service_id', serviceId));
    }
    if (postId != null && postId.isNotEmpty) {
      formData.fields.add(MapEntry('post_id', postId));
    }
    if (folderId != null && folderId.isNotEmpty) {
      formData.fields.add(MapEntry('folder_id', folderId));
    }
    formData.fields.add(MapEntry('is_active', isActive ? '1' : '0'));

    final res = await _api.post(
      '/downloads',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return DownloadItemModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<DownloadItemModel> updateDownload(
    String id, {
    required Map<String, String> title,
    Map<String, String>? description,
    String? serviceId,
    String? postId,
    String? folderId,
    bool isActive = true,
    File? replacementFile,
  }) async {
    if (replacementFile != null) {
      final formData = FormData();
      formData.fields.add(const MapEntry('_method', 'PATCH'));
      formData.fields.add(MapEntry('title', jsonEncode(title)));
      formData.fields
          .add(MapEntry('description', jsonEncode(description ?? {})));
      formData.fields.add(MapEntry('service_id', serviceId ?? ''));
      formData.fields.add(MapEntry('post_id', postId ?? ''));
      if (folderId != null && folderId.isNotEmpty) {
        formData.fields.add(MapEntry('folder_id', folderId));
      }
      formData.fields.add(MapEntry('is_active', isActive ? '1' : '0'));
      formData.files.add(
        MapEntry(
          'file',
          await MultipartFile.fromFile(
            replacementFile.path,
            filename: replacementFile.path.split('/').last,
          ),
        ),
      );
      final res = await _api.post(
        '/downloads/$id',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );
      return DownloadItemModel.fromJson(
        Map<String, dynamic>.from(res['data'] as Map),
      );
    }

    final res = await _api.patch('/downloads/$id', data: {
      'title': title,
      'description': description ?? {},
      'service_id': (serviceId != null && serviceId.isNotEmpty)
          ? serviceId
          : null,
      'post_id': (postId != null && postId.isNotEmpty) ? postId : null,
      'folder_id': ?folderId,
      'is_active': isActive,
    });
    return DownloadItemModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> moveDownload(String id, {String? folderId}) async {
    await _api.post('/downloads/$id/move', data: {
      'folder_id': folderId,
    });
  }

  Future<void> deleteDownload(String id) async {
    await _api.delete('/downloads/$id');
  }

  Future<void> restoreDownload(String id) async {
    await _api.post('/downloads/$id/restore');
  }

  Future<void> forceDeleteDownload(String id) async {
    await _api.delete('/downloads/$id/force');
  }

  Future<void> emptyTrash() async {
    await _api.delete('/downloads-trash/empty');
  }
}
