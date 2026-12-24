import 'package:flutter/foundation.dart';
import '../core/utils/localized_text.dart';
import '../core/utils/url_helper.dart';

class TaskUserOption {
  final String id;
  final String name;
  final String? email;

  TaskUserOption({required this.id, required this.name, this.email});

  factory TaskUserOption.fromJson(Map<String, dynamic> json) {
    return TaskUserOption(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
    );
  }
}

class TaskRoleOption {
  final String id;
  final String name;

  TaskRoleOption({required this.id, required this.name});

  factory TaskRoleOption.fromJson(Map<String, dynamic> json) {
    return TaskRoleOption(
      id: json['id']?.toString() ?? '',
      name: LocalizedText.resolve(json['name']) ??
          LocalizedText.resolve(json['title']) ??
          'Role',
    );
  }
}

class TaskMetaModel {
  final List<TaskUserOption> users;
  final List<TaskRoleOption> roles;
  final List<String> priorities;
  final List<String> statuses;
  final List<String> manualStages;
  final List<String> allStages;
  final List<String> assignmentTypes;

  TaskMetaModel({
    required this.users,
    required this.roles,
    required this.priorities,
    required this.statuses,
    required this.manualStages,
    required this.allStages,
    required this.assignmentTypes,
  });

  factory TaskMetaModel.fromJson(Map<String, dynamic> json) {
    final usersRaw = json['users'];
    final rolesRaw = json['roles'];

    List<String> strList(dynamic raw, List<String> fallback) {
      if (raw is List && raw.isNotEmpty) {
        return raw.map((e) => e.toString()).toList();
      }
      return fallback;
    }

    return TaskMetaModel(
      users: usersRaw is List
          ? usersRaw
              .whereType<Map>()
              .map((e) => TaskUserOption.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      roles: rolesRaw is List
          ? rolesRaw
              .whereType<Map>()
              .map((e) => TaskRoleOption.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
      priorities: strList(json['priorities'], ['low', 'medium', 'high']),
      statuses:
          strList(json['statuses'], ['pending', 'in_progress', 'completed']),
      manualStages: strList(
        json['manual_stages'],
        ['in_review', 'revision', 'completed'],
      ),
      allStages: strList(
        json['all_stages'],
        [
          'new',
          'in_progress',
          'awaiting_review',
          'in_review',
          'revision',
          'completed',
        ],
      ),
      assignmentTypes: strList(
        json['assignment_types'],
        ['single', 'group', 'role', 'external'],
      ),
    );
  }
}

class TaskMissionItem {
  String text;
  bool done;

  TaskMissionItem({required this.text, this.done = false});

  Map<String, dynamic> toJson() => {'text': text, 'done': done};

  factory TaskMissionItem.fromJson(Map<String, dynamic> json) {
    return TaskMissionItem(
      text: json['text']?.toString() ?? '',
      done: json['done'] == true || json['done'] == 1,
    );
  }
}

class TaskMissionModel {
  String text;
  bool done;
  List<TaskMissionItem> items;

  TaskMissionModel({
    required this.text,
    this.done = false,
    List<TaskMissionItem>? items,
  }) : items = items ?? [];

  Map<String, dynamic> toJson() => {
        'text': text,
        'done': done,
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory TaskMissionModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return TaskMissionModel(
      text: json['text']?.toString() ?? '',
      done: json['done'] == true || json['done'] == 1,
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map(
                  (e) => TaskMissionItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : [],
    );
  }
}

class TaskExternalModel {
  final String id;
  final String? taskId;
  final String name;
  final String? email;
  final String? accessToken;
  final String? accessUrl;
  final String? shareUrl;

  TaskExternalModel({
    required this.id,
    this.taskId,
    required this.name,
    this.email,
    this.accessToken,
    this.accessUrl,
    this.shareUrl,
  });

  bool get hasShareLink =>
      (accessUrl != null && accessUrl!.isNotEmpty) ||
      (shareUrl != null && shareUrl!.isNotEmpty) ||
      (accessToken != null && accessToken!.isNotEmpty);

  String? resolveShareLink({
    required String baseOrigin,
    required String taskIdentifier,
  }) {
    if (accessUrl != null && accessUrl!.isNotEmpty) {
      return UrlHelper.resolve(accessUrl) ?? accessUrl;
    }
    if (shareUrl != null && shareUrl!.isNotEmpty) {
      return UrlHelper.resolve(shareUrl) ?? shareUrl;
    }
    if (accessToken == null || accessToken!.isEmpty) return null;
    final cleanOrigin = baseOrigin.endsWith('/')
        ? baseOrigin.substring(0, baseOrigin.length - 1)
        : baseOrigin;
    return '$cleanOrigin/SGtask/$taskIdentifier?token=$accessToken';
  }

  factory TaskExternalModel.fromJson(Map<String, dynamic> json) {
    return TaskExternalModel(
      id: json['id']?.toString() ?? '',
      taskId: json['task_id']?.toString(),
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString(),
      accessToken: json['access_token']?.toString(),
      accessUrl: json['access_url']?.toString(),
      shareUrl: (json['share_url'] ?? json['url'] ?? json['link'])?.toString(),
    );
  }
}

class TaskAttachmentModel {
  final String id;
  final String name;
  final String url;
  final String? mimeType;
  final int? size;

  TaskAttachmentModel({
    required this.id,
    required this.name,
    required this.url,
    this.mimeType,
    this.size,
  });

  bool get isImage {
    final mime = (mimeType ?? '').toLowerCase();
    if (mime.startsWith('image/')) return true;
    final lower = '${name.toLowerCase()} ${url.toLowerCase()}';
    return lower.contains('.png') ||
        lower.contains('.jpg') ||
        lower.contains('.jpeg') ||
        lower.contains('.webp') ||
        lower.contains('.gif');
  }

  factory TaskAttachmentModel.fromJson(Map<String, dynamic> json) {
    final media = json['media'] is Map ? json['media'] as Map : null;
    final resolvedUrl = UrlHelper.resolve(
          json['url'] ??
              json['file_url'] ??
              json['download_url'] ??
              json['attachment_url'] ??
              json['full_url'] ??
              json['public_url'] ??
              json['link'] ??
              media?['url'],
        ) ??
        UrlHelper.resolve(
          json['path'] ??
              json['file_path'] ??
              json['filepath'] ??
              json['stored_path'] ??
              json['storage_path'] ??
              json['attachment_path'] ??
              json['file'] ??
              media?['path'],
          assumeStorage: true,
        ) ??
        '';
    if (resolvedUrl.isEmpty) {
      debugPrint('TaskAttachment missing URL keys: ${json.keys.toList()} -> $json');
    }
    return TaskAttachmentModel(
      id: json['id']?.toString() ?? '',
      name: json['original_name']?.toString() ??
          json['name']?.toString() ??
          json['file_name']?.toString() ??
          json['filename']?.toString() ??
          'File',
      url: resolvedUrl,
      mimeType: json['mime_type']?.toString() ??
          json['mime']?.toString() ??
          json['type']?.toString(),
      size: json['size'] is num
          ? (json['size'] as num).toInt()
          : int.tryParse(json['size']?.toString() ?? ''),
    );
  }
}

class TaskNoteModel {
  static const List<String> allowedCategories = [
    'info',
    'warning',
    'decision',
    'action',
  ];

  static int colorHexForCategory(String category) {
    switch (category.toLowerCase()) {
      case 'warning':
        return 0xFFF59E0B;
      case 'decision':
        return 0xFF10B981;
      case 'action':
        return 0xFFF43F5E;
      case 'info':
      default:
        return 0xFF3B82F6;
    }
  }

  static int? parseHexColor(String? hex) {
    if (hex == null || hex.trim().isEmpty) return null;
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      return int.tryParse('FF$clean', radix: 16);
    }
    if (clean.length == 8) {
      return int.tryParse(clean, radix: 16);
    }
    return null;
  }

  final String id;
  final String? taskId;
  final String? title;
  final String? body;
  final String category;
  final String? categoryLabel;
  final String? categoryColor;
  final bool isPinned;
  final bool isInternal;
  final bool hasVoice;
  final int? voiceDuration;
  final String? voiceUrl;
  final String? authorName;
  final String? authorAvatar;
  final String? authorJobTitle;
  final String? authorRole;
  final String? createdAt;

  TaskNoteModel({
    required this.id,
    this.taskId,
    this.title,
    this.body,
    this.category = 'info',
    this.categoryLabel,
    this.categoryColor,
    this.isPinned = false,
    this.isInternal = true,
    required this.hasVoice,
    this.voiceDuration,
    this.voiceUrl,
    this.authorName,
    this.authorAvatar,
    this.authorJobTitle,
    this.authorRole,
    this.createdAt,
  });

  int get resolvedCategoryColorHex =>
      parseHexColor(categoryColor) ?? colorHexForCategory(category);

  String? get authorSubtitle {
    if (authorJobTitle != null && authorJobTitle!.trim().isNotEmpty) {
      return authorJobTitle!.trim();
    }
    if (authorRole != null && authorRole!.trim().isNotEmpty) {
      return authorRole!.trim();
    }
    return null;
  }

  factory TaskNoteModel.fromJson(Map<String, dynamic> json) {
    final rawAuthorObj = json['author'] ??
        json['user'] ??
        json['creator'] ??
        json['created_by'] ??
        json['sender'] ??
        json['external'];
    final authorMap = rawAuthorObj is Map ? rawAuthorObj : null;

    final author = json['author_name']?.toString() ??
        authorMap?['name']?.toString() ??
        (json['author'] is String ? json['author'].toString() : null) ??
        json['user_name']?.toString() ??
        json['creator_name']?.toString() ??
        json['sender_name']?.toString() ??
        json['name']?.toString();

    final avatar = UrlHelper.resolve(
      json['author_avatar'] ??
          authorMap?['avatar'] ??
          authorMap?['avatar_url'],
    );

    final jobTitle = json['author_job_title']?.toString() ??
        authorMap?['job_title']?.toString();
    final role = json['author_role']?.toString() ??
        authorMap?['role_name']?.toString();

    final title = LocalizedText.resolve(json['title']);
    final body = LocalizedText.resolve(json['body']) ??
        LocalizedText.resolve(json['content']) ??
        LocalizedText.resolve(json['note']) ??
        LocalizedText.resolve(json['text']) ??
        LocalizedText.resolve(json['message']) ??
        LocalizedText.resolve(json['description']);

    final rawVoiceUrl = json['voice_url']?.toString();
    final resolvedVoice = UrlHelper.resolve(rawVoiceUrl);

    return TaskNoteModel(
      id: json['id']?.toString() ?? '',
      taskId: json['task_id']?.toString(),
      title: title,
      body: body,
      category: (json['category']?.toString().trim().isNotEmpty ?? false)
          ? json['category'].toString().trim().toLowerCase()
          : 'info',
      categoryLabel: LocalizedText.resolve(json['category_label']),
      categoryColor: json['category_color']?.toString(),
      isPinned: json['is_pinned'] == true || json['is_pinned'] == 1,
      isInternal: json['is_internal'] == null
          ? true
          : (json['is_internal'] == true || json['is_internal'] == 1),
      hasVoice: json['has_voice'] == true ||
          (resolvedVoice != null && resolvedVoice.isNotEmpty),
      voiceDuration: json['voice_duration'] is num
          ? (json['voice_duration'] as num).toInt()
          : int.tryParse(json['voice_duration']?.toString() ?? ''),
      voiceUrl: resolvedVoice ?? rawVoiceUrl,
      authorName: author,
      authorAvatar: avatar,
      authorJobTitle: jobTitle,
      authorRole: role,
      createdAt: json['created_at']?.toString() ?? json['updated_at']?.toString(),
    );
  }
}

class TaskCommentModel {
  final String id;
  final String? body;
  final String? authorId;
  final String authorName;
  final String? authorAvatar;
  final bool hasVoice;
  final int? voiceDuration;
  final String? voiceUrl;
  final TaskCommentModel? replyTo;
  final TaskAttachmentModel? attachment;
  final String? createdAt;

  TaskCommentModel({
    required this.id,
    this.body,
    this.authorId,
    required this.authorName,
    this.authorAvatar,
    required this.hasVoice,
    this.voiceDuration,
    this.voiceUrl,
    this.replyTo,
    this.attachment,
    this.createdAt,
  });

  factory TaskCommentModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : null;
    final replyRaw = json['reply_to'] ?? json['replyTo'];
    final attRaw = json['attachment'];

    return TaskCommentModel(
      id: json['id']?.toString() ?? '',
      body: json['body']?.toString(),
      authorId: user?['id']?.toString() ?? json['user_id']?.toString(),
      authorName: user?['name']?.toString() ??
          json['author_name']?.toString() ??
          'User',
      authorAvatar:
          user?['avatar_url']?.toString() ?? user?['avatar']?.toString(),
      hasVoice: json['has_voice'] == true ||
          (json['voice_url'] != null && json['voice_url'].toString().isNotEmpty),
      voiceDuration: json['voice_duration'] is num
          ? (json['voice_duration'] as num).toInt()
          : int.tryParse(json['voice_duration']?.toString() ?? ''),
      voiceUrl: json['voice_url']?.toString(),
      replyTo: replyRaw is Map
          ? TaskCommentModel.fromJson(Map<String, dynamic>.from(replyRaw))
          : null,
      attachment: attRaw is Map
          ? TaskAttachmentModel.fromJson(Map<String, dynamic>.from(attRaw))
          : null,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class TaskActivityModel {
  final String id;
  final String description;
  final String? actorName;
  final String? createdAt;

  TaskActivityModel({
    required this.id,
    required this.description,
    this.actorName,
    this.createdAt,
  });

  factory TaskActivityModel.fromJson(Map<String, dynamic> json) {
    final actorMap = (json['user'] ??
            json['actor'] ??
            json['causer'] ??
            json['author'] ??
            json['creator'])
        as Map?;

    final actor = actorMap?['name']?.toString() ??
        json['actor_name']?.toString() ??
        json['user_name']?.toString() ??
        json['causer_name']?.toString();

    String desc = LocalizedText.resolve(json['description']) ??
        LocalizedText.resolve(json['message']) ??
        LocalizedText.resolve(json['summary']) ??
        LocalizedText.resolve(json['title']) ??
        LocalizedText.resolve(json['label']) ??
        LocalizedText.resolve(json['details']) ??
        LocalizedText.resolve(json['body']) ??
        LocalizedText.resolve(json['text']) ??
        LocalizedText.resolve(json['action']) ??
        LocalizedText.resolve(json['event']) ??
        LocalizedText.resolve(json['type']) ??
        '';

    if (desc.contains('_') && !desc.contains(' ')) {
      final words = desc.split('_').where((w) => w.isNotEmpty).toList();
      if (words.isNotEmpty) {
        desc = words
            .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
            .join(' ');
      }
    }

    if (desc.isEmpty) {
      debugPrint('TaskActivity empty desc keys: ${json.keys.toList()} -> $json');
      desc = 'Activity';
    }

    return TaskActivityModel(
      id: json['id']?.toString() ?? '',
      description: desc,
      actorName: actor,
      createdAt: json['created_at']?.toString(),
    );
  }
}

class TaskModel {
  final String id;
  final String? code;
  final String title;
  final String? description;
  final String status;
  final String? stage;
  final String priority;
  final String? dueAt;
  final double? estimatedHours;
  final int? progress;
  final String? assigneeId;
  final String? assigneeName;
  final int commentsCount;
  final int attachmentsCount;
  final List<TaskMissionModel> subtasks;
  final List<TaskExternalModel> externals;
  final List<TaskAttachmentModel> attachments;
  final List<TaskNoteModel> notes;
  final List<TaskCommentModel> comments;
  final List<TaskActivityModel> activities;
  final String? createdAt;

  TaskModel({
    required this.id,
    this.code,
    required this.title,
    this.description,
    required this.status,
    this.stage,
    required this.priority,
    this.dueAt,
    this.estimatedHours,
    this.progress,
    this.assigneeId,
    this.assigneeName,
    required this.commentsCount,
    required this.attachmentsCount,
    required this.subtasks,
    required this.externals,
    required this.attachments,
    required this.notes,
    required this.comments,
    required this.activities,
    this.createdAt,
  });

  String get displayStage =>
      (stage != null && stage!.isNotEmpty) ? stage! : status;

  bool get canChangeStageManually {
    final s = displayStage.toLowerCase();
    return s == 'awaiting_review' ||
        s == 'in_review' ||
        s == 'revision' ||
        s == 'completed';
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    final assignee = json['assignee'] is Map
        ? json['assignee'] as Map
        : (json['user'] is Map ? json['user'] as Map : null);

    List<T> parseList<T>(
      dynamic raw,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      if (raw is! List) return [];
      return raw
          .whereType<Map>()
          .map((e) => fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }

    final parsedAttachments =
        parseList(json['attachments'], TaskAttachmentModel.fromJson);
    final parsedComments =
        parseList(json['comments'], TaskCommentModel.fromJson);
    final rawCommentsCount = _toInt(json['comments_count']);
    final rawAttachmentsCount = _toInt(json['attachments_count']);

    return TaskModel(
      id: json['id']?.toString() ?? '',
      code: (json['code'] ??
              json['task_code'] ??
              json['public_code'] ??
              json['reference'] ??
              json['uid'])
          ?.toString(),
      title: LocalizedText.resolve(json['title']) ?? '',
      description: LocalizedText.resolve(json['description']),
      status: json['status']?.toString() ?? 'pending',
      stage: json['stage']?.toString(),
      priority: json['priority']?.toString() ?? 'medium',
      dueAt: json['due_at']?.toString(),
      estimatedHours: json['estimated_hours'] is num
          ? (json['estimated_hours'] as num).toDouble()
          : double.tryParse(json['estimated_hours']?.toString() ?? ''),
      progress: json['progress'] is num
          ? (json['progress'] as num).toInt()
          : int.tryParse(json['progress']?.toString() ?? ''),
      assigneeId: assignee?['id']?.toString() ?? json['user_id']?.toString(),
      assigneeName: assignee?['name']?.toString(),
      commentsCount: rawCommentsCount > parsedComments.length
          ? rawCommentsCount
          : parsedComments.length,
      attachmentsCount: rawAttachmentsCount > parsedAttachments.length
          ? rawAttachmentsCount
          : parsedAttachments.length,
      subtasks: parseList(json['subtasks'], TaskMissionModel.fromJson),
      externals: parseList(json['externals'], TaskExternalModel.fromJson),
      attachments: parsedAttachments,
      notes: parseList(json['notes'], TaskNoteModel.fromJson),
      comments: parsedComments,
      activities: parseList(
        json['activities'] ?? json['latest_activities'],
        TaskActivityModel.fromJson,
      ),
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
