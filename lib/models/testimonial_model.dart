import '../core/utils/localized_text.dart';

class TestimonialModel {
  final String id;
  final String clientName;
  final String? clientTitle;
  final String? clientEmail;
  final String? clientPhone;
  final String? serviceId;
  final String quote;
  final int rating;
  final bool isLegalApproved;
  final bool isVisible;
  final int sortOrder;
  final String? createdAt;

  TestimonialModel({
    required this.id,
    required this.clientName,
    this.clientTitle,
    this.clientEmail,
    this.clientPhone,
    this.serviceId,
    required this.quote,
    required this.rating,
    required this.isLegalApproved,
    required this.isVisible,
    required this.sortOrder,
    this.createdAt,
  });

  bool get isPublic => isLegalApproved && isVisible;

  factory TestimonialModel.fromJson(Map<String, dynamic> json) {
    return TestimonialModel(
      id: json['id']?.toString() ?? '',
      clientName: json['client_name_text']?.toString().trim().isNotEmpty == true
          ? json['client_name_text'].toString().trim()
          : (LocalizedText.resolve(json['client_name']) ??
              LocalizedText.resolve(json['author_name']) ??
              LocalizedText.resolve(json['name']) ??
              'Anonymous'),
      clientTitle:
          json['client_title_text']?.toString().trim().isNotEmpty == true
              ? json['client_title_text'].toString().trim()
              : LocalizedText.resolve(
                  json['client_title'] ?? json['author_title'] ?? json['role'],
                ),
      clientEmail: json['client_email']?.toString(),
      clientPhone: json['client_phone']?.toString(),
      serviceId: json['service_id']?.toString(),
      quote: json['quote_text']?.toString().trim().isNotEmpty == true
          ? json['quote_text'].toString().trim()
          : (LocalizedText.resolve(json['quote']) ??
              LocalizedText.resolve(json['content']) ??
              LocalizedText.resolve(json['message']) ??
              ''),
      rating: json['rating'] is num
          ? (json['rating'] as num).toInt()
          : int.tryParse(json['rating']?.toString() ?? '') ?? 5,
      isLegalApproved:
          json['is_legal_approved'] == true || json['is_legal_approved'] == 1,
      isVisible: json['is_visible'] == true || json['is_visible'] == 1,
      sortOrder: json['sort_order'] is num
          ? (json['sort_order'] as num).toInt()
          : int.tryParse(json['sort_order']?.toString() ?? '') ?? 0,
      createdAt: json['created_at']?.toString(),
    );
  }
}
