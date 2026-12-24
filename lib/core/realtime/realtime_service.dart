import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../models/realtime_config_model.dart';

class RealtimeEvent {
  final String channel;
  final String event;
  final Map<String, dynamic> payload;

  RealtimeEvent({
    required this.channel,
    required this.event,
    required this.payload,
  });
}

class RealtimeService {
  static final RealtimeService _instance = RealtimeService._internal();
  factory RealtimeService() => _instance;
  RealtimeService._internal();

  io.Socket? _socket;
  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSub;

  final StreamController<RealtimeEvent> _eventsController =
      StreamController<RealtimeEvent>.broadcast();
  final StreamController<bool> _connectionController =
      StreamController<bool>.broadcast();

  bool _isConnected = false;
  String? _activeUserId;
  bool get isConnected => _isConnected;

  Stream<RealtimeEvent> get events => _eventsController.stream;
  Stream<bool> get connectionStream => _connectionController.stream;

  Stream<RealtimeEvent> get taskEvents => events.where((e) =>
      e.channel.toLowerCase().contains('task') ||
      e.event.toLowerCase().contains('task'));

  Stream<RealtimeEvent> get submissionEvents => events.where((e) =>
      e.channel.toLowerCase().contains('submission') ||
      e.channel.toLowerCase().contains('inquiry') ||
      e.event.toLowerCase().contains('submission') ||
      e.event.toLowerCase().contains('inquiry'));

  Stream<RealtimeEvent> get notificationEvents => events.where((e) =>
      e.channel.toLowerCase().contains('notif') ||
      e.event.toLowerCase().contains('notif'));

  Future<void> connect(
    RealtimeConfigModel config, {
    String? authToken,
    String? userId,
  }) async {
    disconnect();

    _activeUserId = config.userId ?? userId;

    debugPrint(
      'Realtime connecting: enabled=${config.enabled}, driver=${config.driver}, url=${config.url}, path=${config.path}, userId=$_activeUserId, channels=${config.channels}',
    );

    if (!config.enabled || config.driver.isEmpty || config.driver == 'none') {
      return;
    }

    final driver = config.driver.toLowerCase();
    if (driver == 'sgwa' || driver == 'socketio' || driver == 'socket.io') {
      _connectSocketIo(config, authToken: authToken);
    } else if (driver == 'pusher' || driver == 'reverb' || driver == 'soketi') {
      _connectPusherWs(config);
    } else if (config.url != null && config.url!.isNotEmpty) {
      if (config.url!.startsWith('http')) {
        _connectSocketIo(config, authToken: authToken);
      } else {
        _connectGenericWs(config);
      }
    }
  }

  void _connectSocketIo(RealtimeConfigModel config, {String? authToken}) {
    final url = config.url;
    if (url == null || url.isEmpty) {
      debugPrint('Realtime Socket.IO skipped: empty url');
      return;
    }

    try {
      final builder = io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .enableReconnection();

      if (config.path != null && config.path!.isNotEmpty) {
        final p = config.path!.startsWith('/')
            ? config.path!
            : '/${config.path!}';
        builder.setPath(p);
      }

      final authMap = <String, dynamic>{};
      if (config.appKey != null && config.appKey!.isNotEmpty) {
        authMap['appKey'] = config.appKey;
      }
      if (_activeUserId != null && _activeUserId!.isNotEmpty) {
        authMap['userId'] = _activeUserId;
      }
      if (authMap.isNotEmpty) {
        builder.setAuth(authMap);
      }

      _socket = io.io(url, builder.build());

      _socket!.onConnect((_) {
        debugPrint('Realtime Socket.IO connected: ${_socket?.id}');
        _setConnected(true);
        for (final channel in config.channels) {
          _socket!.emit('join_channel', channel);
        }
      });

      _socket!.onDisconnect((reason) {
        debugPrint('Realtime Socket.IO disconnected: $reason');
        _setConnected(false);
      });
      _socket!.onConnectError((err) {
        debugPrint('Realtime Socket.IO connect error: $err');
        _setConnected(false);
      });

      _socket!.on('task.changed', (data) {
        _emit('tasks', 'task.changed', _normalizePayload(data));
      });
      _socket!.on('submission.changed', (data) {
        _emit('submissions', 'submission.changed', _normalizePayload(data));
      });
      _socket!.on('notification.created', (data) {
        final payload = _normalizePayload(data);
        final targetUserId = payload['user_id']?.toString();
        if (targetUserId != null &&
            targetUserId.isNotEmpty &&
            _activeUserId != null &&
            _activeUserId!.isNotEmpty &&
            targetUserId != _activeUserId) {
          return;
        }
        _emit('notifications', 'notification.created', payload);
      });

      _socket!.onAny((event, data) {
        final ev = event.toString();
        debugPrint('Realtime Socket.IO event: $ev -> $data');
        if (ev == 'task.changed' ||
            ev == 'submission.changed' ||
            ev == 'notification.created') {
          return;
        }
        final payload = _normalizePayload(data);
        final lower = ev.toLowerCase();
        if (lower.contains('task')) {
          _emit('tasks', ev, payload);
        } else if (lower.contains('submission') || lower.contains('inquiry')) {
          _emit('submissions', ev, payload);
        } else if (lower.contains('notif')) {
          _emit('notifications', ev, payload);
        }
      });

      _socket!.connect();
    } catch (e) {
      debugPrint('Realtime Socket.IO error: $e');
    }
  }

  void _connectPusherWs(RealtimeConfigModel config) {
    final key = config.appKey;
    if (key == null || key.isEmpty) return;
    final cluster = config.cluster ?? 'mt1';
    final wsUrl = config.url != null && config.url!.startsWith('ws')
        ? config.url!
        : 'wss://ws-$cluster.pusher.com/app/$key?protocol=7&client=flutter&version=1.0';

    try {
      _wsChannel = WebSocketChannel.connect(Uri.parse(wsUrl));
      _setConnected(true);

      _wsSub = _wsChannel!.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw.toString());
            if (decoded is! Map<String, dynamic>) return;
            final event = decoded['event']?.toString() ?? '';
            final channel = decoded['channel']?.toString() ?? '';

            if (event == 'pusher:connection_established') {
              for (final ch in config.channels) {
                _wsChannel?.sink.add(jsonEncode({
                  'event': 'pusher:subscribe',
                  'data': {'channel': ch},
                }));
              }
              return;
            }

            if (event.startsWith('pusher:')) return;

            final rawData = decoded['data'];
            Map<String, dynamic> payload = {};
            if (rawData is String) {
              final parsed = jsonDecode(rawData);
              if (parsed is Map<String, dynamic>) payload = parsed;
            } else if (rawData is Map<String, dynamic>) {
              payload = rawData;
            }

            _emit(channel, event, payload);
          } catch (_) {}
        },
        onDone: () => _setConnected(false),
        onError: (_) => _setConnected(false),
      );
    } catch (e) {
      debugPrint('Realtime Pusher WS error: $e');
      _setConnected(false);
    }
  }

  void _connectGenericWs(RealtimeConfigModel config) {
    final url = config.url!;
    if (!url.startsWith('ws')) return;
    try {
      _wsChannel = WebSocketChannel.connect(Uri.parse(url));
      _setConnected(true);
      _wsSub = _wsChannel!.stream.listen(
        (raw) {
          try {
            final decoded = jsonDecode(raw.toString());
            if (decoded is Map<String, dynamic>) {
              final channel = decoded['channel']?.toString() ?? '';
              final event = decoded['event']?.toString() ?? '*';
              final payload = _normalizePayload(decoded['data'] ?? decoded);
              _emit(channel, event, payload);
            }
          } catch (_) {}
        },
        onDone: () => _setConnected(false),
        onError: (_) => _setConnected(false),
      );
    } catch (e) {
      debugPrint('Realtime generic WS error: $e');
      _setConnected(false);
    }
  }

  Map<String, dynamic> _normalizePayload(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) {
      return data.map((k, v) => MapEntry(k.toString(), v));
    }
    if (data is List && data.isNotEmpty && data.first is Map) {
      return (data.first as Map).map((k, v) => MapEntry(k.toString(), v));
    }
    if (data is String) {
      try {
        final parsed = jsonDecode(data);
        if (parsed is Map<String, dynamic>) return parsed;
      } catch (_) {}
    }
    return {'raw': data};
  }

  void _emit(String channel, String event, Map<String, dynamic> payload) {
    _eventsController.add(RealtimeEvent(
      channel: channel,
      event: event,
      payload: payload,
    ));
  }

  void _setConnected(bool value) {
    _isConnected = value;
    _connectionController.add(value);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
    _wsSub?.cancel();
    _wsSub = null;
    _wsChannel?.sink.close();
    _wsChannel = null;
    _setConnected(false);
  }
}
