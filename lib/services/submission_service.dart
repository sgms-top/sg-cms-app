import '../core/network/api_client.dart';
import '../models/paginated_response.dart';
import '../models/submission_model.dart';

class SubmissionService {
  final ApiClient _api = ApiClient();

  Future<PaginatedResponse<SubmissionModel>> getSubmissions({
    bool isInquiry = false,
    String? status,
    String? formId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final path = isInquiry ? '/inquiries' : '/submissions';
    final res = await _api.get(path, queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (formId != null && formId.isNotEmpty) 'form_id': formId,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, SubmissionModel.fromJson);
  }

  Future<SubmissionModel> getSubmission(String id) async {
    final res = await _api.get('/submissions/$id');
    return SubmissionModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<SubmissionModel> updateStatus(String id, String status) async {
    final res = await _api.patch('/submissions/$id/status', data: {
      'status': status,
    });
    return SubmissionModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<SubmissionNoteModel> addNote(String id, String note) async {
    final res = await _api.post('/submissions/$id/notes', data: {
      'note': note,
    });
    return SubmissionNoteModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }
}
