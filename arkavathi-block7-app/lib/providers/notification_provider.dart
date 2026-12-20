import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../services/api_service.dart';
import '../services/push_notification_service.dart';

class NotificationProvider extends ChangeNotifier {
  final ApiService _api = ApiService();

  List<AppNotification> _notifications = [];
  bool _loading = false;
  bool _backendPushEnabled = false;
  bool _loadedOnce = false;

  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  bool get loading => _loading;
  bool get backendPushEnabled => _backendPushEnabled;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  int get unreadBdaCount => _notifications
      .where((n) => !n.isRead && n.category.toLowerCase() == 'bda')
      .length;

  int get unreadComplaintCount => _notifications
      .where((n) => !n.isRead && n.category.toLowerCase() == 'complaint')
      .length;

  Future<void> loadNotifications({String? token}) async {
    if (token == null || token.isEmpty) {
      if (!_loadedOnce) {
        _notifications = _offlineDemoNotifications();
        _loadedOnce = true;
        notifyListeners();
      }
      return;
    }

    _loading = true;
    notifyListeners();
    try {
      final data = await _api.getJson('/notifications', token: token);
      final list = (data['notifications'] as List<dynamic>? ?? [])
          .map((e) => AppNotification.fromJson(e as Map<String, dynamic>))
          .toList();
      _notifications = list;
      _backendPushEnabled = data['pushEnabled'] == true;
      _loadedOnce = true;
    } catch (_) {
      if (!_loadedOnce) {
        _notifications = _offlineDemoNotifications();
        _loadedOnce = true;
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> onSignedIn({String? token}) async {
    await loadNotifications(token: token);
    if (token != null && token.isNotEmpty) {
      await PushNotificationService.instance.syncDeviceToken(authToken: token);
    }
  }

  Future<void> markRead(String id, {String? token}) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1 || _notifications[idx].isRead) return;

    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    notifyListeners();

    if (token != null && token.isNotEmpty) {
      try {
        await _api.patchJson('/notifications/$id/read', {}, token: token);
      } catch (_) {
        // Optimistic update remains in UI
      }
    }
  }

  Future<void> markAllRead({String? token}) async {
    if (unreadCount == 0) return;
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();

    if (token != null && token.isNotEmpty) {
      try {
        await _api.patchJson('/notifications/read-all', {}, token: token);
      } catch (_) {
        // Optimistic update remains in UI
      }
    }
  }

  Future<void> clearOnLogout({String? token}) async {
    await PushNotificationService.instance.unregisterOnLogout(authToken: token);
    _notifications = [];
    _loadedOnce = false;
    notifyListeners();
  }

  List<AppNotification> _offlineDemoNotifications() {
    final now = DateTime.now();
    return [
      AppNotification(
        id: 'demo-ntf-1',
        audience: 'ALL',
        category: 'bda',
        title: 'BDA & BBMP e-Khata Help Camp',
        body: 'Bring your BDA allotment letter & sale deed copy to the Sunday review camp at Civic Park.',
        route: 'bda',
        priority: 'high',
        createdAt: now.subtract(const Duration(hours: 2)),
      ),
      AppNotification(
        id: 'demo-ntf-2',
        audience: 'OWNERS',
        category: 'poll',
        title: 'Community Voting Open for Plot Owners',
        body: 'Cast your BDA site vote on the active civic petition in Polls & Events.',
        route: 'polls',
        priority: 'normal',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      AppNotification(
        id: 'demo-ntf-3',
        audience: 'ALL',
        category: 'complaint',
        title: 'Civic Issue In Progress: Corner street light flickering',
        body: 'Committee remark: Electrician scheduled for inspection tomorrow morning.',
        route: 'complaints',
        priority: 'normal',
        createdAt: now.subtract(const Duration(days: 1)),
      ),
    ];
  }
}
