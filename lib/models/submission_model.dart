import '../core/utils/localized_text.dart';

class SubmissionNoteModel {
  final String id;
  final String note;
  final String? authorName;
  final String? createdAt;

  SubmissionNoteModel({
    required this.id,
    required this.note,
    this.authorName,
    this.createdAt,
  });

  factory SubmissionNoteModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map ? json['user'] as Map : null;
    return SubmissionNoteModel(
      id: json['id']?.toString() ?? '',
      note: json['note']?.toString() ?? json['body']?.toString() ?? '',
      authorName: user?['name']?.toString() ?? json['author_name']?.toString(),
      createdAt: json['created_at']?.toString(),
    );
  }
}

class SubmissionModel {
  final String id;
  final String status;
  final String? name;
  final String? email;
  final String? phone;
  final String? subject;
  final String? message;
  final String? formName;
  final String? formType;
  final String? serviceName;
  final String? landingPageTitle;
  final Map<String, dynamic> payload;
  final List<SubmissionNoteModel> notes;
  final String? createdAt;

  SubmissionModel({
    required this.id,
    required this.status,
    this.name,
    this.email,
    this.phone,
    this.subject,
    this.message,
    this.formName,
    this.formType,
    this.serviceName,
    this.landingPageTitle,
    required this.payload,
    required this.notes,
    this.createdAt,
  });

  factory SubmissionModel.fromJson(Map<String, dynamic> json) {
    final form = json['form'] is Map ? json['form'] as Map : null;
    final service = json['service'] is Map ? json['service'] as Map : null;
    final lp = (json['landing_page'] ?? json['landingPage']) is Map
        ? (json['landing_page'] ?? json['landingPage']) as Map
        : null;

    final rawPayload = json['data'] ?? json['payload'] ?? json['fields'];
    final payloadMap = rawPayload is Map
        ? rawPayload.map((k, v) => MapEntry(k.toString(), v))
        : <String, dynamic>{};

    final rawNotes = json['notes'];
    final notesList = rawNotes is List
        ? rawNotes
            .whereType<Map>()
            .map((e) =>
                SubmissionNoteModel.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : <SubmissionNoteModel>[];

    return SubmissionModel(
      id: json['id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'new',
      name: LocalizedText.resolve(json['name']) ??
          LocalizedText.resolve(payloadMap['name']) ??
          LocalizedText.resolve(payloadMap['full_name']),
      email: json['email']?.toString() ?? payloadMap['email']?.toString(),
      phone: json['phone']?.toString() ?? payloadMap['phone']?.toString(),
      subject: LocalizedText.resolve(json['subject']) ??
          LocalizedText.resolve(payloadMap['subject']),
      message: LocalizedText.resolve(json['message']) ??
          LocalizedText.resolve(payloadMap['message']),
      formName: LocalizedText.resolve(form?['name']) ??
          LocalizedText.resolve(form?['title']),
      formType: form?['type']?.toString(),
      serviceName: LocalizedText.resolve(service?['name']) ??
          LocalizedText.resolve(service?['title']),
      landingPageTitle: LocalizedText.resolve(lp?['title']) ??
          LocalizedText.resolve(lp?['name']),
      payload: payloadMap,
      notes: notesList,
      createdAt: json['created_at']?.toString(),
    );
  }
}
