import 'package:flutter/foundation.dart';

class RealtimeConfigModel {
  final bool enabled;
  final String driver;
  final String? url;
  final String? path;
  final String? appKey;
  final String? cluster;
  final String? userId;
  final List<String> channels;
  final Map<String, dynamic> raw;

  RealtimeConfigModel({
    required this.enabled,
    required this.driver,
    this.url,
    this.path,
    this.appKey,
    this.cluster,
    this.userId,
    required this.channels,
    this.raw = const {},
  });

  factory RealtimeConfigModel.fromJson(Map<String, dynamic> json) {
    debugPrint('REALTIME RAW CONFIG: $json');

    final driver = (json['driver'] ?? json['provider'] ?? 'none')
        .toString()
        .trim();
    final driverLower = driver.toLowerCase();

    Map<String, dynamic> nested = {};
    for (final k in ['config', driverLower, driver, 'settings', 'sgwa', 'pusher']) {
      if (json[k] is Map) {
        nested = Map<String, dynamic>.from(json[k] as Map);
        break;
      }
    }

    String? pickStr(List<String> keys) {
      for (final k in keys) {
        final v = json[k] ?? nested[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      return null;
    }

    final List<String> channelList = [];
    final rawChannels = json['channels'] ?? nested['channels'];
    if (rawChannels is List) {
      channelList.addAll(rawChannels.map((e) => e.toString()));
    } else if (rawChannels is Map) {
      channelList.addAll(rawChannels.values.map((e) => e.toString()));
    } else {
      channelList.addAll(['tasks', 'submissions', 'notifications']);
    }

    final enabledVal = json['enabled'] ?? nested['enabled'];
    final enabled = enabledVal == null
        ? (driverLower.isNotEmpty && driverLower != 'none')
        : (enabledVal == true || enabledVal == 1 || enabledVal == '1');

    return RealtimeConfigModel(
      enabled: enabled,
      driver: driver,
      url: pickStr(['url', 'ws_url', 'socket_url', 'endpoint', 'host']),
      path: pickStr(['path', 'socket_path']),
      appKey: pickStr(['app_key', 'key', 'public_key']),
      cluster: pickStr(['cluster']),
      userId: pickStr(['user_id']),
      channels: channelList,
      raw: json,
    );
  }
}
