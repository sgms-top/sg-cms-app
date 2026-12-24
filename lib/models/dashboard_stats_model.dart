class DashboardStatsModel {
  final int unreadNotifications;
  final int todayVisits;
  final Map<String, dynamic> tasks;
  final Map<String, dynamic> submissions;
  final Map<String, dynamic> inquiries;
  final Map<String, dynamic> testimonials;
  final Map<String, dynamic> raw;

  DashboardStatsModel({
    required this.unreadNotifications,
    required this.todayVisits,
    required this.tasks,
    required this.submissions,
    required this.inquiries,
    required this.testimonials,
    required this.raw,
  });

  int get tasksTotal => _extractCount(tasks, raw['tasks_count']);
  int get submissionsTotal =>
      _extractCount(submissions, raw['submissions_count']);
  int get inquiriesTotal => _extractCount(inquiries, raw['inquiries_count']);
  int get testimonialsTotal =>
      _extractCount(testimonials, raw['testimonials_count']);

  static int _extractCount(Map<String, dynamic> map, dynamic fallback) {
    if (map['total'] != null) return _toInt(map['total']);
    if (map['count'] != null) return _toInt(map['count']);
    if (map['open'] != null) return _toInt(map['open']);
    return _toInt(fallback);
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((k, v) => MapEntry(k.toString(), v));
    }
    if (value is int || value is num) return {'total': value};
    return {};
  }

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      unreadNotifications: _toInt(
        json['unread_notifications'] ??
            json['unread_notifications_count'] ??
            (json['notifications'] is Map
                ? (json['notifications'] as Map)['unread']
                : null),
      ),
      todayVisits: _toInt(
        json['today_visits'] ??
            json['site_visits_today'] ??
            json['visits_today'],
      ),
      tasks: _asMap(json['tasks']),
      submissions: _asMap(json['submissions']),
      inquiries: _asMap(json['inquiries']),
      testimonials: _asMap(json['testimonials']),
      raw: json,
    );
  }
}
