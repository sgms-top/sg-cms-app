class PasskeyItem {
  final String id;
  final String name;
  final String credentialId;
  final List<String> transports;
  final DateTime? lastUsedAt;
  final DateTime? createdAt;

  PasskeyItem({
    required this.id,
    required this.name,
    required this.credentialId,
    this.transports = const [],
    this.lastUsedAt,
    this.createdAt,
  });

  factory PasskeyItem.fromJson(Map<String, dynamic> json) {
    final rawTransports = json['transports'];
    final transports = rawTransports is List
        ? rawTransports.map((e) => e.toString()).toList()
        : <String>[];

    return PasskeyItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Passkey',
      credentialId: json['credential_id']?.toString() ?? '',
      transports: transports,
      lastUsedAt: json['last_used_at'] != null
          ? DateTime.tryParse(json['last_used_at'].toString())
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }
}
