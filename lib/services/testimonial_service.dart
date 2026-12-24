import '../core/network/api_client.dart';
import '../models/paginated_response.dart';
import '../models/testimonial_model.dart';

class TestimonialService {
  final ApiClient _api = ApiClient();

  Future<PaginatedResponse<TestimonialModel>> getTestimonials({
    bool? isVisible,
    bool? isLegalApproved,
    bool? needsAction,
    String? search,
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _api.get('/testimonials', queryParameters: {
      if (isVisible != null) 'is_visible': isVisible ? 1 : 0,
      if (isLegalApproved != null)
        'is_legal_approved': isLegalApproved ? 1 : 0,
      if (needsAction == true) 'needs_action': 1,
      if (search != null && search.isNotEmpty) 'search': search,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, TestimonialModel.fromJson);
  }

  Future<TestimonialModel> getTestimonial(String id) async {
    final res = await _api.get('/testimonials/$id');
    return TestimonialModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<TestimonialModel> updateTestimonial(
    String id, {
    bool? isVisible,
    bool? isLegalApproved,
    int? rating,
    int? sortOrder,
  }) async {
    final res = await _api.patch('/testimonials/$id', data: {
      'is_visible': ?isVisible,
      'is_legal_approved': ?isLegalApproved,
      'rating': ?rating,
      'sort_order': ?sortOrder,
    });
    return TestimonialModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> deleteTestimonial(String id) async {
    await _api.delete('/testimonials/$id');
  }
}
