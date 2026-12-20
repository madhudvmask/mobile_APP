class AppNotification {
  final String id;
  final String audience;
  final String category;
  final String title;
  final String body;
  final String route;
  final String refId;
  final String priority;
  final bool isRead;
  final DateTime createdAt;

  const AppNotification({
    required this.id,
    required this.audience,
    required this.category,
    required this.title,
    required this.body,
    this.route = '',
    this.refId = '',
    this.priority = 'normal',
    this.isRead = false,
    required this.createdAt,
  });

  bool get isUrgent => priority.toLowerCase() == 'high';

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      audience: audience,
      category: category,
      title: title,
      body: body,
      route: route,
      refId: refId,
      priority: priority,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final rawDate = (json['createdAt'] ?? '').toString();
    final parsed = DateTime.tryParse(rawDate)?.toLocal() ?? DateTime.now();
    return AppNotification(
      id: (json['id'] ?? '').toString(),
      audience: (json['audience'] ?? 'ALL').toString(),
      category: (json['category'] ?? 'notice').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      route: (json['route'] ?? '').toString(),
      refId: (json['refId'] ?? '').toString(),
      priority: (json['priority'] ?? 'normal').toString(),
      isRead: json['isRead'] == true || json['isRead'] == 1,
      createdAt: parsed,
    );
  }

  String get relativeTime {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${createdAt.day.toString().padLeft(2, '0')} ${months[createdAt.month - 1]}';
  }
}
