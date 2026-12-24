import '../core/network/api_client.dart';
import '../models/note_model.dart';
import '../models/paginated_response.dart';

class NoteService {
  final ApiClient _api = ApiClient();

  Future<PaginatedResponse<NoteModel>> getNotes({
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _api.get('/notes', queryParameters: {
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, NoteModel.fromJson);
  }

  Future<NoteModel> createNote({
    required String content,
    String color = 'amber',
    bool isPinned = false,
  }) async {
    final res = await _api.post('/notes', data: {
      'content': content,
      'color': color,
      'is_pinned': isPinned,
    });
    return NoteModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<NoteModel> updateNote(
    String id, {
    String? content,
    String? color,
    bool? isPinned,
  }) async {
    final res = await _api.patch('/notes/$id', data: {
      'content': ?content,
      'color': ?color,
      'is_pinned': ?isPinned,
    });
    return NoteModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<void> deleteNote(String id) async {
    await _api.delete('/notes/$id');
  }
}
