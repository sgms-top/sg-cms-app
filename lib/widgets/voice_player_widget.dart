import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';
import '../core/network/api_client.dart';
import '../core/utils/date_utils.dart';
import '../core/utils/url_helper.dart';

class VoicePlayerWidget extends StatefulWidget {
  final String url;
  final int? durationSeconds;
  final bool isMine;

  const VoicePlayerWidget({
    super.key,
    required this.url,
    this.durationSeconds,
    this.isMine = false,
  });

  @override
  State<VoicePlayerWidget> createState() => _VoicePlayerWidgetState();
}

class _VoicePlayerWidgetState extends State<VoicePlayerWidget> {
  static const MethodChannel _audioChannel =
      MethodChannel('net.sgwa.sg_cms/audio');

  late final String _playerId;
  Player? _player;
  String? _playablePath;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool _isPlaying = false;
  bool _isCompleted = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;

  Timer? _iosPollTimer;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<bool>? _playSub;
  StreamSubscription<bool>? _completeSub;
  StreamSubscription<String>? _errSub;

  @override
  void initState() {
    super.initState();
    _playerId = '${widget.url.hashCode.abs()}_${identityHashCode(this)}';
    if (widget.durationSeconds != null) {
      _duration = Duration(seconds: widget.durationSeconds!);
    }
  }

  Player _ensureMediaKitPlayer() {
    if (_player != null) return _player!;
    final p = Player();
    _player = p;

    _posSub = p.stream.position.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
    _durSub = p.stream.duration.listen((dur) {
      if (mounted && dur > Duration.zero) setState(() => _duration = dur);
    });
    _playSub = p.stream.playing.listen((playing) {
      if (mounted) {
        setState(() {
          _isPlaying = playing;
          if (playing) _isCompleted = false;
        });
      }
    });
    _completeSub = p.stream.completed.listen((completed) {
      if (completed && mounted) {
        setState(() {
          _isPlaying = false;
          _isCompleted = true;
          _position = Duration.zero;
        });
      }
    });
    _errSub = p.stream.error.listen((err) {
      debugPrint('VoicePlayer media_kit error: $err');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audio error: $err')),
        );
      }
    });
    return p;
  }

  String _detectExtension(List<int> bytes, String? contentType) {
    if (bytes.length >= 8) {
      if (bytes[0] == 0x1A &&
          bytes[1] == 0x45 &&
          bytes[2] == 0xDF &&
          bytes[3] == 0xA3) {
        return 'webm';
      }
      if (bytes[0] == 0x4F &&
          bytes[1] == 0x67 &&
          bytes[2] == 0x67 &&
          bytes[3] == 0x53) {
        return 'ogg';
      }
      if (bytes[4] == 0x66 &&
          bytes[5] == 0x74 &&
          bytes[6] == 0x79 &&
          bytes[7] == 0x70) {
        return 'm4a';
      }
      if (bytes[0] == 0x52 &&
          bytes[1] == 0x49 &&
          bytes[2] == 0x46 &&
          bytes[3] == 0x46) {
        return 'wav';
      }
      if ((bytes[0] == 0x49 && bytes[1] == 0x44 && bytes[2] == 0x33) ||
          (bytes[0] == 0xFF && (bytes[1] & 0xE0) == 0xE0)) {
        return 'mp3';
      }
    }

    final ct = (contentType ?? '').toLowerCase();
    if (ct.contains('mp4') || ct.contains('m4a') || ct.contains('aac')) {
      return 'm4a';
    }
    if (ct.contains('mpeg') || ct.contains('mp3')) return 'mp3';
    if (ct.contains('wav')) return 'wav';
    if (ct.contains('ogg') || ct.contains('opus')) return 'ogg';
    if (ct.contains('webm')) return 'webm';
    return 'm4a';
  }

  Future<String> _decodeToWavWithMpv(String inputPath) async {
    final wavPath = '$inputPath.wav';
    final wavFile = File(wavPath);
    if (await wavFile.exists() && await wavFile.length() > 44) {
      return wavPath;
    }

    final converter = Player();
    final completer = Completer<void>();
    StreamSubscription<bool>? sub;

    try {
      final native = converter.platform;
      if (native is NativePlayer) {
        await native.setProperty('vid', 'no');
        await native.setProperty('ao', 'pcm');
        await native.setProperty('ao-pcm-file', wavPath);
        await native.setProperty('ao-pcm-waveheader', 'yes');
        await native.setProperty('ao-pcm-append', 'no');
        await native.setProperty('untimed', 'yes');
      }

      sub = converter.stream.completed.listen((done) {
        if (done && !completer.isCompleted) completer.complete();
      });

      await converter.open(Media(Uri.file(inputPath).toString()), play: true);
      await completer.future.timeout(
        const Duration(seconds: 10),
        onTimeout: () {},
      );
    } finally {
      await sub?.cancel();
      await converter.dispose();
    }

    if (await wavFile.exists() && await wavFile.length() > 44) {
      return wavPath;
    }
    throw Exception('Failed to decode WebM/OGG audio to WAV');
  }

  Future<String> _preparePlayableFile(String resolvedUrl) async {
    final res = await ApiClient().dio.get<List<int>>(
      resolvedUrl,
      options: Options(
        responseType: ResponseType.bytes,
        headers: ApiClient().authHeaders,
      ),
    );

    final bytes = res.data;
    if (bytes == null || bytes.isEmpty) {
      throw Exception('Empty audio file');
    }

    final ext = _detectExtension(bytes, res.headers.value('content-type'));
    final dir = await getTemporaryDirectory();
    final hash = resolvedUrl.hashCode.abs();
    final file = File('${dir.path}/voice_$hash.$ext');
    await file.writeAsBytes(bytes, flush: true);

    if (Platform.isIOS && (ext == 'webm' || ext == 'ogg')) {
      return _decodeToWavWithMpv(file.path);
    }
    return file.path;
  }

  void _startIosPolling() {
    _iosPollTimer?.cancel();
    _iosPollTimer = Timer.periodic(const Duration(milliseconds: 200), (_) async {
      if (!mounted) return;
      try {
        final raw = await _audioChannel.invokeMethod('status', {
          'id': _playerId,
        });
        if (raw is Map && mounted) {
          final playing = raw['playing'] == true;
          final posMs = (raw['positionMs'] as num?)?.toInt() ?? 0;
          final durMs = (raw['durationMs'] as num?)?.toInt() ?? 0;
          setState(() {
            _isPlaying = playing;
            _position = Duration(milliseconds: posMs);
            if (durMs > 0) _duration = Duration(milliseconds: durMs);
            if (!playing && posMs == 0 && _isLoaded) {
              _isCompleted = true;
              _iosPollTimer?.cancel();
            }
          });
        }
      } catch (_) {}
    });
  }

  Future<void> _togglePlayIos() async {
    if (!_isLoaded || _playablePath == null || _isCompleted) {
      setState(() => _isLoading = true);
      if (_playablePath == null) {
        final resolvedUrl = UrlHelper.resolve(widget.url) ?? widget.url;
        _playablePath = await _preparePlayableFile(resolvedUrl);
      }
      final raw = await _audioChannel.invokeMethod('playFile', {
        'id': _playerId,
        'path': _playablePath,
      });
      final durMs = raw is Map ? (raw['durationMs'] as num?)?.toInt() ?? 0 : 0;
      _isLoaded = true;
      _isCompleted = false;
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = true;
          if (durMs > 0) _duration = Duration(milliseconds: durMs);
        });
      }
      _startIosPolling();
      return;
    }

    if (_isPlaying) {
      await _audioChannel.invokeMethod('pause', {'id': _playerId});
      _iosPollTimer?.cancel();
      if (mounted) setState(() => _isPlaying = false);
    } else {
      await _audioChannel.invokeMethod('resume', {'id': _playerId});
      if (mounted) setState(() => _isPlaying = true);
      _startIosPolling();
    }
  }

  Future<void> _togglePlayMediaKit() async {
    final player = _ensureMediaKitPlayer();
    if (!_isLoaded || _playablePath == null) {
      setState(() => _isLoading = true);
      final resolvedUrl = UrlHelper.resolve(widget.url) ?? widget.url;
      _playablePath = await _preparePlayableFile(resolvedUrl);
      await player.setVolume(100.0);
      await player.open(Media(Uri.file(_playablePath!).toString()), play: true);
      _isLoaded = true;
      if (mounted) setState(() => _isLoading = false);
      return;
    }
    if (_isCompleted) {
      await player.open(Media(Uri.file(_playablePath!).toString()), play: true);
      return;
    }
    if (_isPlaying) {
      await player.pause();
    } else {
      await player.play();
    }
  }

  Future<void> _togglePlay() async {
    if (_isLoading) return;
    try {
      if (Platform.isIOS) {
        await _togglePlayIos();
      } else {
        await _togglePlayMediaKit();
      }
    } catch (e) {
      debugPrint('VoicePlayer exception: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isPlaying = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Audio playback error: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _iosPollTimer?.cancel();
    if (Platform.isIOS) {
      _audioChannel.invokeMethod('stop', {'id': _playerId}).catchError((_) {});
    }
    _posSub?.cancel();
    _durSub?.cancel();
    _playSub?.cancel();
    _completeSub?.cancel();
    _errSub?.cancel();
    _player?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = widget.isMine ? cs.onPrimary : cs.onSurface;
    final totalMs = _duration.inMilliseconds > 0 ? _duration.inMilliseconds : 1;
    final progress = (_position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: _togglePlay,
          icon: _isLoading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: fg),
                )
              : Icon(
                  _isPlaying
                      ? Icons.pause_circle_filled_rounded
                      : Icons.play_circle_filled_rounded,
                  color: fg,
                  size: 32,
                ),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 120,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(
                value: progress,
                backgroundColor: fg.withValues(alpha: 0.25),
                valueColor: AlwaysStoppedAnimation(fg),
                minHeight: 4,
                borderRadius: BorderRadius.circular(4),
              ),
              const SizedBox(height: 4),
              Text(
                '${AppDateUtils.formatDuration(_position.inSeconds)} / ${AppDateUtils.formatDuration(_duration.inSeconds)}',
                style: TextStyle(
                  fontSize: 11,
                  color: fg.withValues(alpha: 0.8),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
