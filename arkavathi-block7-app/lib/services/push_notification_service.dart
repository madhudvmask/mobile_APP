import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_service.dart';

/// Top-level background handler required by Firebase Messaging on Android/iOS.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {
    // Firebase config not present yet — ignore gracefully
  }
}

/// Manages Firebase Cloud Messaging (FCM) + local foreground alert banners.
/// Degrades gracefully to in-app notifications on Web or when google-services.json
/// has not yet been placed in android/app/.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static const String _channelId = 'arkavathi_alerts';
  static const String _channelName = 'Arkavathi Connect Alerts';
  static const String _channelDesc =
      'Association notices, BDA circulars, civic issue updates, polls & tenant alerts';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ApiService _api = ApiService();

  bool _initialized = false;
  bool _firebaseReady = false;
  String? _currentDeviceToken;
  String? _activeAuthToken;
  VoidCallback? _onForegroundMessage;
  void Function(String route)? _onNotificationTap;
  StreamSubscription<String>? _tokenRefreshSub;

  bool get isFirebaseReady => _firebaseReady;

  Future<void> initialize({
    VoidCallback? onForegroundMessage,
    void Function(String route)? onNotificationTap,
  }) async {
    _onForegroundMessage = onForegroundMessage ?? _onForegroundMessage;
    _onNotificationTap = onNotificationTap ?? _onNotificationTap;
    if (_initialized) return;
    _initialized = true;

    // Push notifications via native FCM are enabled on Android/iOS.
    // Web uses the in-app Bell Notification Center without needing VAPID setup.
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;
    } catch (e) {
      debugPrint('[FCM] Skipping native push init (config missing): $e');
      _firebaseReady = false;
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _initLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // Show a crisp heads-up banner when a push arrives while app is open
      FirebaseMessaging.onMessage.listen((RemoteMessage msg) {
        final notif = msg.notification;
        final title = notif?.title ?? (msg.data['title']?.toString() ?? 'Arkavathi Connect');
        final body = notif?.body ?? (msg.data['body']?.toString() ?? '');
        final route = msg.data['route']?.toString() ?? '';
        if (title.isNotEmpty || body.isNotEmpty) {
          _showLocalBanner(title: title, body: body, route: route);
        }
        _onForegroundMessage?.call();
      });

      // Handle taps when user opens app from background push notification
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage msg) {
        final route = msg.data['route']?.toString() ?? '';
        if (route.isNotEmpty) {
          _onNotificationTap?.call(route);
        }
      });

      // Handle cold-start tap
      final initialMsg = await messaging.getInitialMessage();
      if (initialMsg != null) {
        final route = initialMsg.data['route']?.toString() ?? '';
        if (route.isNotEmpty) {
          Future.delayed(const Duration(milliseconds: 600), () {
            _onNotificationTap?.call(route);
          });
        }
      }

      _tokenRefreshSub = messaging.onRegistered.listen((newToken) {
        _currentDeviceToken = newToken;
        if (_activeAuthToken != null && _activeAuthToken!.isNotEmpty) {
          _uploadTokenToBackend(newToken, _activeAuthToken!);
        }
      });
    } catch (e) {
      debugPrint('[FCM] Setup warning: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const settings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        final route = response.payload ?? '';
        if (route.isNotEmpty) {
          _onNotificationTap?.call(route);
        }
      },
    );

    const channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high,
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();
  }

  Future<void> _showLocalBanner({
    required String title,
    required String body,
    String route = '',
  }) async {
    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(100000),
        title: title,
        body: body,
        notificationDetails: details,
        payload: route,
      );
    } catch (e) {
      debugPrint('[FCM] Local notification display failed: $e');
    }
  }

  /// Registers this device's FCM token with the Node backend after login.
  Future<void> syncDeviceToken({required String authToken}) async {
    _activeAuthToken = authToken;
    if (!_firebaseReady || authToken.isEmpty) return;
    try {
      if (_currentDeviceToken != null && _currentDeviceToken!.isNotEmpty) {
        await _uploadTokenToBackend(_currentDeviceToken!, authToken);
      } else {
        await FirebaseMessaging.instance.register();
      }
    } catch (e) {
      debugPrint('[FCM] Token sync failed: $e');
    }
  }

  Future<void> _uploadTokenToBackend(String deviceToken, String authToken) async {
    try {
      final platform =
          defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';
      await _api.postJson(
        '/notifications/token',
        {'token': deviceToken, 'platform': platform},
        token: authToken,
      );
    } catch (_) {
      // Backend offline — ignore silently
    }
  }

  /// Removes this device's FCM token on logout so the next user doesn't get stale alerts.
  Future<void> unregisterOnLogout({String? authToken}) async {
    final tokenToDelete = _currentDeviceToken;
    _activeAuthToken = null;
    if (tokenToDelete == null || tokenToDelete.isEmpty) return;
    if (authToken == null || authToken.isEmpty) return;
    try {
      await _api.deleteJson(
        '/notifications/token?token=${Uri.encodeQueryComponent(tokenToDelete)}',
        token: authToken,
      );
    } catch (_) {
      // Ignore offline logout cleanup error
    }
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
  }
}
