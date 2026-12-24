import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:sg_cms/controllers/controllers.dart';
import 'package:sg_cms/core/core.dart';
import 'package:sg_cms/models/models.dart';
import 'package:sg_cms/services/services.dart';
import 'package:sg_cms/widgets/widgets.dart';

class TaskChatScreen extends StatefulWidget {
  final String taskId;
  final String taskTitle;

  const TaskChatScreen({
    super.key,
    required this.taskId,
    required this.taskTitle,
  });

  @override
  State<TaskChatScreen> createState() => _TaskChatScreenState();
}

class _TaskChatScreenState extends State<TaskChatScreen> {
  final TaskService _service = TaskService();
  final TextEditingController _msgCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();
  final AudioRecorder _recorder = AudioRecorder();

  List<TaskCommentModel> _comments = [];
  bool _loading = true;
  bool _sending = false;
  String? _error;

  TaskCommentModel? _replyTo;
  File? _attachedFile;

  bool _isRecording = false;
  int _recordSeconds = 0;
  Timer? _recordTimer;
  Timer? _fallbackPollTimer;
  StreamSubscription? _rtSub;

  @override
  void initState() {
    super.initState();
    _loadComments();
    _rtSub = RealtimeService().taskEvents.listen((event) {
      final id = event.payload['id']?.toString() ??
          event.payload['task_id']?.toString();
      if (id == null || id.isEmpty || id == widget.taskId) {
        _loadComments(silent: true);
      }
    });
    _fallbackPollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted && !RealtimeService().isConnected && !_loading && !_sending) {
        _loadComments(silent: true);
      }
    });
  }

  Future<void> _loadComments({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final list = await _service.getComments(widget.taskId);
      if (!mounted) return;
      final hadNew = !silent || list.length > _comments.length;
      setState(() {
        _comments = list;
        _loading = false;
      });
      await StorageService().markTaskChatSeen(
        widget.taskId,
        latestMessageAt: list.isNotEmpty ? list.last.createdAt : null,
      );
      if (hadNew) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_scrollCtrl.hasClients) {
            _scrollCtrl.animateTo(
              _scrollCtrl.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _error = e.toString();
          _loading = false;
        });
      }
    }
  }

  Future<void> _pickFile() async {
    final res = await FilePicker.platform.pickFiles();
    if (res != null && res.files.single.path != null) {
      setState(() => _attachedFile = File(res.files.single.path!));
    }
  }

  Future<void> _startRecording(AppController app) async {
    try {
      final hasPerm = await _recorder.hasPermission();
      if (!hasPerm) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(app.tr('mic_permission_denied'))),
          );
        }
        return;
      }

      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: path,
      );

      setState(() {
        _isRecording = true;
        _recordSeconds = 0;
      });

      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds += 1);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    try {
      await _recorder.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
    }
  }

  Future<void> _stopAndSendRecording() async {
    _recordTimer?.cancel();
    final duration = _recordSeconds;
    try {
      final path = await _recorder.stop();
      setState(() {
        _isRecording = false;
        _recordSeconds = 0;
      });
      if (path != null && path.isNotEmpty) {
        await _sendMessage(voiceFile: File(path), voiceDuration: duration);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRecording = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _sendMessage({File? voiceFile, int? voiceDuration}) async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty && _attachedFile == null && voiceFile == null) return;

    setState(() => _sending = true);
    try {
      await _service.sendComment(
        widget.taskId,
        body: text,
        replyToId: _replyTo?.id,
        file: _attachedFile,
        voiceFile: voiceFile,
        voiceDuration: voiceDuration,
      );
      _msgCtrl.clear();
      setState(() {
        _replyTo = null;
        _attachedFile = null;
      });
      await _loadComments(silent: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  void dispose() {
    _fallbackPollTimer?.cancel();
    _rtSub?.cancel();
    _recordTimer?.cancel();
    _recorder.dispose();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = Get.find<AppController>();
    final currentUserId = Get.find<AuthController>().user.value?.id;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(app.tr('task_chat')),
            Text(
              widget.taskTitle,
              style: Theme.of(context).textTheme.bodySmall,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                    ? ErrorView(
                        message: _error!,
                        retryLabel: app.tr('retry'),
                        onRetry: _loadComments,
                      )
                    : _comments.isEmpty
                        ? EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            message: app.tr('no_data'),
                          )
                        : ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.all(14),
                            itemCount: _comments.length,
                            itemBuilder: (_, i) {
                              final c = _comments[i];
                              final isMine = c.authorId != null &&
                                  c.authorId == currentUserId;
                              final voiceUrl = (c.voiceUrl != null &&
                                      c.voiceUrl!.isNotEmpty)
                                  ? c.voiceUrl!
                                  : _service.voiceStreamUrl(
                                      widget.taskId, c.id);

                              return Align(
                                alignment: isMine
                                    ? AlignmentDirectional.centerEnd
                                    : AlignmentDirectional.centerStart,
                                child: GestureDetector(
                                  onLongPress: () =>
                                      setState(() => _replyTo = c),
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    padding: const EdgeInsets.all(12),
                                    constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.of(context).size.width *
                                              0.78,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMine
                                          ? cs.primary
                                          : cs.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        if (!isMine)
                                          Text(
                                            c.authorName,
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: Theme.of(context)
                                                          .brightness ==
                                                      Brightness.dark
                                                  ? Colors.white70
                                                  : cs.primary,
                                            ),
                                          ),
                                        if (c.replyTo != null)
                                          Container(
                                            margin: const EdgeInsets.only(
                                                top: 4, bottom: 6),
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${c.replyTo!.authorName}: ${c.replyTo!.body ?? app.tr('voice_message')}',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isMine
                                                    ? cs.onPrimary
                                                    : cs.onSurface,
                                              ),
                                            ),
                                          ),
                                        if (c.body != null &&
                                            c.body!.isNotEmpty)
                                          Text(
                                            c.body!,
                                            style: TextStyle(
                                              color: isMine
                                                  ? cs.onPrimary
                                                  : cs.onSurface,
                                            ),
                                          ),
                                        if (c.hasVoice) ...[
                                          const SizedBox(height: 6),
                                          VoicePlayerWidget(
                                            url: voiceUrl,
                                            durationSeconds: c.voiceDuration,
                                            isMine: isMine,
                                          ),
                                        ],
                                        if (c.attachment != null) ...[
                                          const SizedBox(height: 6),
                                          InkWell(
                                            onTap: () async {
                                              final att = c.attachment!;
                                              final resolved =
                                                  UrlHelper.resolve(att.url);
                                              if (!UrlHelper.isValidNetworkUrl(
                                                  resolved)) {
                                                return;
                                              }
                                              final encoded =
                                                  Uri.encodeFull(resolved!);
                                              final headers =
                                                  ApiClient().authHeaders;
                                              if (att.isImage) {
                                                showDialog(
                                                  context: context,
                                                  builder: (ctx) => Dialog(
                                                    child: CachedNetworkImage(
                                                      imageUrl: encoded,
                                                      httpHeaders: headers,
                                                      fit: BoxFit.contain,
                                                      errorWidget: (_, _, _) =>
                                                          const Padding(
                                                        padding:
                                                            EdgeInsets.all(32),
                                                        child: Icon(
                                                          Icons
                                                              .broken_image_outlined,
                                                          size: 54,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                                return;
                                              }
                                              try {
                                                final dir =
                                                    await getTemporaryDirectory();
                                                final savePath =
                                                    '${dir.path}/${att.name}';
                                                await ApiClient().dio.download(
                                                  encoded,
                                                  savePath,
                                                  options: Options(
                                                      headers: headers),
                                                );
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                          'Downloaded ${att.name}'),
                                                    ),
                                                  );
                                                }
                                              } catch (e) {
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                          'Download failed: $e'),
                                                    ),
                                                  );
                                                }
                                              }
                                            },
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.attach_file_rounded,
                                                  size: 16,
                                                  color: isMine
                                                      ? cs.onPrimary
                                                      : cs.primary,
                                                ),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    c.attachment!.name,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      decoration: TextDecoration
                                                          .underline,
                                                      color: isMine
                                                          ? cs.onPrimary
                                                          : cs.primary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              AppDateUtils.formatTime(
                                                  c.createdAt),
                                              style: TextStyle(
                                                fontSize: 10,
                                                color: (isMine
                                                        ? cs.onPrimary
                                                        : cs.onSurfaceVariant)
                                                    .withValues(alpha: 0.75),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            InkWell(
                                              onTap: () =>
                                                  setState(() => _replyTo = c),
                                              child: Icon(
                                                Icons.reply_rounded,
                                                size: 14,
                                                color: (isMine
                                                        ? cs.onPrimary
                                                        : cs.onSurfaceVariant)
                                                    .withValues(alpha: 0.75),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
          ),

          if (_replyTo != null)
            Container(
              color: cs.surfaceContainerHighest,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.reply_rounded, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${app.tr('replying_to')} ${_replyTo!.authorName}: ${_replyTo!.body ?? app.tr('voice_message')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _replyTo = null),
                  ),
                ],
              ),
            ),

          if (_attachedFile != null)
            Container(
              color: cs.primaryContainer,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  const Icon(Icons.attach_file_rounded, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _attachedFile!.path.split('/').last,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18),
                    onPressed: () => setState(() => _attachedFile = null),
                  ),
                ],
              ),
            ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _isRecording
                  ? Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: Colors.red),
                          onPressed: _cancelRecording,
                        ),
                        const Icon(Icons.fiber_manual_record,
                            color: Colors.red, size: 14),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${app.tr('recording')} ${AppDateUtils.formatDuration(_recordSeconds)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: _sending ? null : _stopAndSendRecording,
                          icon: const Icon(Icons.send_rounded, size: 18),
                          label: Text(app.tr('confirm')),
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.attach_file_rounded),
                          onPressed: _sending ? null : _pickFile,
                        ),
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            minLines: 1,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: app.tr('type_message'),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        IconButton(
                          icon: const Icon(Icons.mic_none_rounded),
                          onPressed:
                              _sending ? null : () => _startRecording(app),
                        ),
                        IconButton.filled(
                          onPressed: _sending ? null : () => _sendMessage(),
                          icon: _sending
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
