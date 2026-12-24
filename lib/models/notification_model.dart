import '../core/utils/localized_text.dart';

class NotificationModel {
  final String id;
  final String title;
  final String body;
  final String? type;
  final bool isRead;
  final String? readAt;
  final String? createdAt;
  final Map<String, dynamic> data;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    this.type,
    required this.isRead,
    this.readAt,
    this.createdAt,
    required this.data,
  });

  NotificationModel copyWith({bool? isRead, String? readAt}) {
    return NotificationModel(
      id: id,
      title: title,
      body: body,
      type: type,
      isRead: isRead ?? this.isRead,
      readAt: readAt ?? this.readAt,
      createdAt: createdAt,
      data: data,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final dataMap = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : (json['data'] is Map
            ? (json['data'] as Map)
                .map((k, v) => MapEntry(k.toString(), v))
            : <String, dynamic>{});

    final readAt = json['read_at']?.toString();
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      title: LocalizedText.resolve(json['title']) ??
          LocalizedText.resolve(dataMap['title']) ??
          'Notification',
      body: LocalizedText.resolve(json['body']) ??
          LocalizedText.resolve(json['message']) ??
          LocalizedText.resolve(dataMap['body']) ??
          LocalizedText.resolve(dataMap['message']) ??
          '',
      type: json['type']?.toString(),
      isRead: json['is_read'] == true || (readAt != null && readAt.isNotEmpty),
      readAt: readAt,
      createdAt: json['created_at']?.toString(),
      data: dataMap,
    );
  }
}
