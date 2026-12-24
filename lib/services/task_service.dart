import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../models/paginated_response.dart';
import '../models/task_model.dart';

class TaskService {
  final ApiClient _api = ApiClient();

  Future<TaskMetaModel> getMeta() async {
    final res = await _api.get('/tasks/meta');
    final data = res['data'] is Map
        ? Map<String, dynamic>.from(res['data'] as Map)
        : <String, dynamic>{};
    return TaskMetaModel.fromJson(data);
  }

  Future<PaginatedResponse<TaskModel>> getTasks({
    String? status,
    String? priority,
    String? search,
    bool? mine,
    int page = 1,
    int perPage = 20,
  }) async {
    final res = await _api.get('/tasks', queryParameters: {
      if (status != null && status.isNotEmpty) 'status': status,
      if (priority != null && priority.isNotEmpty) 'priority': priority,
      if (search != null && search.isNotEmpty) 'search': search,
      if (mine == true) 'mine': 1,
      'page': page,
      'per_page': perPage,
    });
    return PaginatedResponse.fromJson(res, TaskModel.fromJson);
  }

  Future<TaskModel> getTask(String id) async {
    final res = await _api.get('/tasks/$id');
    return TaskModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<TaskModel> createTask({
    required String title,
    String? description,
    String? dueAt,
    double? estimatedHours,
    String priority = 'medium',
    String assignmentType = 'single',
    String? userId,
    List<String>? userIds,
    String? roleId,
    List<Map<String, String>>? externals,
    List<TaskMissionModel>? subtasks,
    List<File>? files,
  }) async {
    final formData = FormData();
    formData.fields.add(MapEntry('title', title));
    formData.fields.add(MapEntry('priority', priority));
    formData.fields.add(MapEntry('assignment_type', assignmentType));

    if (description != null && description.isNotEmpty) {
      formData.fields.add(MapEntry('description', description));
    }
    if (dueAt != null && dueAt.isNotEmpty) {
      formData.fields.add(MapEntry('due_at', dueAt));
    }
    if (estimatedHours != null) {
      formData.fields.add(MapEntry('estimated_hours', '$estimatedHours'));
    }
    if (assignmentType == 'single' && userId != null && userId.isNotEmpty) {
      formData.fields.add(MapEntry('user_id', userId));
    }
    if (assignmentType == 'group' && userIds != null && userIds.isNotEmpty) {
      for (final uid in userIds) {
        formData.fields.add(MapEntry('user_ids[]', uid));
      }
    }
    if (assignmentType == 'role' && roleId != null && roleId.isNotEmpty) {
      formData.fields.add(MapEntry('role_id', roleId));
    }
    if (externals != null && externals.isNotEmpty) {
      formData.fields.add(MapEntry('externals_json', jsonEncode(externals)));
    }
    if (subtasks != null && subtasks.isNotEmpty) {
      formData.fields.add(
        MapEntry(
          'subtasks_json',
          jsonEncode(subtasks.map((e) => e.toJson()).toList()),
        ),
      );
    }
    if (files != null && files.isNotEmpty) {
      for (final file in files) {
        formData.files.add(
          MapEntry(
            'files[]',
            await MultipartFile.fromFile(
              file.path,
              filename: file.path.split('/').last,
            ),
          ),
        );
      }
    }

    final res = await _api.post(
      '/tasks',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return TaskModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<TaskModel> updateTask(
    String id, {
    String? title,
    String? description,
    String? stage,
    String? priority,
    String? dueAt,
    double? estimatedHours,
    int? progress,
    List<TaskMissionModel>? subtasks,
    String? userId,
  }) async {
    final res = await _api.patch('/tasks/$id', data: {
      'title': ?title,
      'description': ?description,
      'stage': ?stage,
      'priority': ?priority,
      'due_at': ?dueAt,
      'estimated_hours': ?estimatedHours,
      'progress': ?progress,
      if (subtasks != null)
        'subtasks': subtasks.map((e) => e.toJson()).toList(),
      'user_id': ?userId,
    });
    return TaskModel.fromJson(Map<String, dynamic>.from(res['data'] as Map));
  }

  Future<void> deleteTask(String id) async {
    await _api.delete('/tasks/$id');
  }

  Future<List<TaskCommentModel>> getComments(String taskId) async {
    final res = await _api.get('/tasks/$taskId/comments');
    final data = res['data'];
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => TaskCommentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    if (data is Map && data['data'] is List) {
      return (data['data'] as List)
          .whereType<Map>()
          .map((e) => TaskCommentModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    return [];
  }

  Future<TaskCommentModel> sendComment(
    String taskId, {
    String? body,
    String? replyToId,
    File? file,
    File? voiceFile,
    int? voiceDuration,
  }) async {
    final map = <String, dynamic>{
      if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
      if (replyToId != null && replyToId.isNotEmpty) 'reply_to_id': replyToId,
      'voice_duration': ?voiceDuration,
    };

    if (file != null) {
      map['file'] = await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      );
    }

    if (voiceFile != null) {
      map['voice'] = await MultipartFile.fromFile(
        voiceFile.path,
        filename: voiceFile.path.split('/').last,
      );
    }

    final res = await _api.post(
      '/tasks/$taskId/comments',
      data: FormData.fromMap(map),
      options: Options(contentType: 'multipart/form-data'),
    );
    return TaskCommentModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  String voiceStreamUrl(String taskId, String commentId) {
    return '${_api.dio.options.baseUrl}/tasks/$taskId/comments/$commentId/voice';
  }

  String noteVoiceStreamUrl(String taskId, String noteId) {
    return '${_api.dio.options.baseUrl}/tasks/$taskId/notes/$noteId/voice';
  }

  Future<TaskNoteModel> addTaskNote(
    String taskId, {
    String? title,
    String? body,
    String category = 'info',
    bool isPinned = false,
    bool isInternal = true,
    File? voiceFile,
    int? voiceDuration,
  }) async {
    final map = <String, dynamic>{
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
      'category': category,
      'is_pinned': isPinned ? 1 : 0,
      'is_internal': isInternal ? 1 : 0,
      'voice_duration': ?voiceDuration,
    };

    if (voiceFile != null) {
      map['voice'] = await MultipartFile.fromFile(
        voiceFile.path,
        filename: voiceFile.path.split('/').last,
      );
    }

    final res = await _api.post(
      '/tasks/$taskId/notes',
      data: FormData.fromMap(map),
      options: Options(contentType: 'multipart/form-data'),
    );
    return TaskNoteModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<TaskNoteModel> updateTaskNote(
    String taskId,
    String noteId, {
    String? title,
    String? body,
    String? category,
    bool? isPinned,
    bool? isInternal,
  }) async {
    final res = await _api.patch(
      '/tasks/$taskId/notes/$noteId',
      data: {
        if (title != null) 'title': title.trim(),
        if (body != null) 'body': body.trim(),
        'category': ?category,
        'is_pinned': ?isPinned,
        'is_internal': ?isInternal,
      },
    );
    return TaskNoteModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> deleteTaskNote(String taskId, String noteId) async {
    await _api.delete('/tasks/$taskId/notes/$noteId');
  }

  Future<TaskAttachmentModel> uploadAttachment(
    String taskId,
    File file,
  ) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split('/').last,
      ),
    });
    final res = await _api.post(
      '/tasks/$taskId/attachments',
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
    return TaskAttachmentModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<TaskExternalModel> addExternal(
    String taskId, {
    required String name,
    String? email,
  }) async {
    final res = await _api.post(
      '/tasks/$taskId/externals',
      data: {
        'name': name,
        if (email != null && email.isNotEmpty) 'email': email,
      },
    );
    return TaskExternalModel.fromJson(
      Map<String, dynamic>.from(res['data'] as Map),
    );
  }

  Future<void> removeExternal(String taskId, String externalId) async {
    await _api.delete('/tasks/$taskId/externals/$externalId');
  }
}
