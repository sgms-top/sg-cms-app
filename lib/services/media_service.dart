import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/media_model.dart';
import '../models/paginated_response.dart';

class MediaService {
  final ApiClient _api = ApiClient();

  Future<List<MediaFolderModel>> getFolders({String parentId = 'root'}) async {
    final res = await _api.get('/media/folders', queryParameters: {
      'parent_id': parentId,
    });
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => MediaFolderModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<MediaFolderModel> createFolder({
    required String name,
    String? parentId,
  }) async {
    final res = await _api.post('/media/folders', data: {
      'name': name,
      'parent_id': parentId,
    });
    return MediaFolderModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<MediaFolderModel> renameFolder(String folderId, String name) async {
    final res = await _api.patch('/media/folders/$folderId', data: {
      'name': name,
    });
    return MediaFolderModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> deleteFolder(String folderId) async {
    await _api.delete('/media/folders/$folderId');
  }

  Future<PaginatedResponse<MediaItemModel>> getMedia({
    String? folderId,
    String? search,
    String? mime,
    int page = 1,
    int perPage = 40,
  }) async {
    final res = await _api.get('/media', queryParameters: {
      'folder_id':
          (folderId != null && folderId.isNotEmpty) ? folderId : 'root',
      if (search != null && search.isNotEmpty) 'search': search,
      if (mime != null && mime.isNotEmpty) 'mime': mime,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, MediaItemModel.fromJson);
  }

  Future<MediaItemModel> uploadMedia({
    required File file,
    String? folderId,
  }) async {
    final map = <String, dynamic>{
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
      if (folderId != null && folderId.isNotEmpty) 'folder_id': folderId,
    };

    final res = await _api.post(
      '/media',
      data: FormData.fromMap(map),
      options: Options(contentType: 'multipart/form-data'),
    );
    return MediaItemModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> moveMedia(String mediaId, {String? folderId}) async {
    await _api.post('/media/$mediaId/move', data: {
      'folder_id': folderId,
    });
  }

  Future<void> deleteMedia(String id) async {
    await _api.delete('/media/$id');
  }
}
