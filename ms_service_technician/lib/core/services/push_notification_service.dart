import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../app/routes/app_router.dart';
import '../../app/routes/route_names.dart';
import '../../firebase_options.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

/// Top-level background message handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    final title = message.notification?.title ?? message.data['title'] ?? 'M.S. Technician Alert';
    final body = message.notification?.body ?? message.data['body'] ?? message.data['message'] ?? '';
    debugPrint('[PushNotificationService] 🔔 Background Push: $title - $body');
  } catch (e) {
    debugPrint('[PushNotificationService] Background handler error: $e');
  }
}

class PushNotificationService {
  PushNotificationService._();

  static final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();

  static String? _fcmToken;
  static String? get fcmToken => _fcmToken;
  static bool isTokenStoredInDb = false;
  static String? dbStatusMessage;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'ms_technician_high_importance_channel',
    'MS Technician Priority Alerts',
    description: 'Alerts for new job assignments, customer updates, and duty status.',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  /// Initialize Firebase, FCM, Local Notifications & MySQL Token Registration
  static Future<void> initialize({void Function(RemoteMessage message)? onMessageReceived}) async {
    final isMobile = !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
    final isWindows = !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

    try {
      // 1. Initialize Firebase App
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      }
      debugPrint('[PushNotificationService] Firebase App initialized successfully for Technician App');

      // 2. Initialize Local Notifications Plugin (for foreground alert banner)
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse response) {
          _handleNotificationTap(response.payload);
        },
      );

      // Create Android Notification Channel
      if (isMobile) {
        await _localNotifications
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(_channel);
      }

      // 3. Platform specific FCM setup
      if (isMobile) {
        final messaging = FirebaseMessaging.instance;

        // Background handler
        FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

        // Permissions
        final settings = await messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
          provisional: false,
        );
        debugPrint('[PushNotificationService] Notification permission status: ${settings.authorizationStatus}');

        await messaging.setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );

        // Foreground Message Listener
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final title = message.notification?.title ?? message.data['title'] ?? 'M.S. Technician Alert';
          final body = message.notification?.body ?? message.data['body'] ?? message.data['message'] ?? '';
          final route = message.data['route']?.toString() ?? RouteNames.notifications;

          debugPrint('[PushNotificationService] 📩 Foreground Push: "$title" - "$body"');

          if (onMessageReceived != null) {
            onMessageReceived(message);
          }

          _localNotifications.show(
            message.hashCode,
            title,
            body,
            NotificationDetails(
              android: AndroidNotificationDetails(
                _channel.id,
                _channel.name,
                channelDescription: _channel.description,
                importance: Importance.max,
                priority: Priority.high,
                icon: '@mipmap/ic_launcher',
                playSound: true,
                enableVibration: true,
              ),
              iOS: const DarwinNotificationDetails(
                presentAlert: true,
                presentBadge: true,
                presentSound: true,
              ),
            ),
            payload: route,
          );
        });

        // Background Tap Listener
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          final route = message.data['route']?.toString() ?? RouteNames.notifications;
          _handleNotificationTap(route);
        });

        // Terminated state tap
        final initialMessage = await messaging.getInitialMessage();
        if (initialMessage != null) {
          final route = initialMessage.data['route']?.toString() ?? RouteNames.notifications;
          Future.delayed(const Duration(milliseconds: 600), () {
            _handleNotificationTap(route);
          });
        }

        // Token refresh listener
        messaging.onTokenRefresh.listen((token) async {
          _fcmToken = token;
          debugPrint('[PushNotificationService] 🔄 FCM Token Refreshed: $token');
          await syncTokenWithBackend(token);
        });

        // Fetch mobile token with retry
        await _fetchMobileToken(messaging);
      } else if (isWindows) {
        // Windows Desktop mode:
        // Firebase Cloud Messaging does not have a native C++ client for Windows Desktop.
        // We generate a persistent desktop test token and register it directly into the MySQL database!
        debugPrint('[PushNotificationService] Running on Windows Desktop platform.');
        final devToken = 'WIN_TECH_DEVICE_${DateTime.now().year}_SECURE_DEV_TOKEN';
        _fcmToken = devToken;

        debugPrint('================================================================');
        debugPrint('🔥 [FCM TOKEN - WINDOWS DESKTOP] MS SERVICE TECHNICIAN:');
        debugPrint('$_fcmToken');
        debugPrint('================================================================');

        await syncTokenWithBackend(devToken);
      } else {
        // Web mode
        try {
          final token = await FirebaseMessaging.instance.getToken();
          if (token != null) {
            _fcmToken = token;
            await syncTokenWithBackend(token);
          }
        } catch (_) {}
      }
    } catch (e, stack) {
      debugPrint('[PushNotificationService] Initialization error: $e');
      debugPrint(stack.toString());
    }
  }

  /// Retries fetching mobile FCM token up to 3 times
  static Future<String?> _fetchMobileToken(FirebaseMessaging messaging) async {
    for (int attempt = 1; attempt <= 3; attempt++) {
      try {
        final token = await messaging.getToken();
        if (token != null && token.isNotEmpty) {
          _fcmToken = token;
          debugPrint('================================================================');
          debugPrint('🔥 [FCM TOKEN] MS SERVICE TECHNICIAN DEVICE TOKEN:');
          debugPrint('$_fcmToken');
          debugPrint('================================================================');

          // Immediately store token in MySQL Database
          await syncTokenWithBackend(_fcmToken!);
          return _fcmToken;
        }
      } catch (e) {
        debugPrint('[PushNotificationService] Fetch token attempt $attempt: $e');
        if (attempt < 3) {
          await Future.delayed(const Duration(milliseconds: 1500));
        }
      }
    }

    // Fallback if Google Play Services is missing or not responding
    if (_fcmToken == null) {
      _fcmToken = 'ANDROID_EMULATOR_TECH_TOKEN_${DateTime.now().millisecondsSinceEpoch % 100000}';
      debugPrint('[PushNotificationService] Generated fallback token for emulator: $_fcmToken');
      await syncTokenWithBackend(_fcmToken!);
    }
    return _fcmToken;
  }

  /// Synchronizes and persists the FCM Device Token into MySQL Database via Django API
  static Future<bool> syncTokenWithBackend(String token, {int? userId, String? technicianName}) async {
    try {
      String deviceType = 'Android';
      if (kIsWeb) {
        deviceType = 'Web';
      } else if (defaultTargetPlatform == TargetPlatform.windows) {
        deviceType = 'Windows';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        deviceType = 'iOS';
      }

      final payload = <String, dynamic>{
        'fcm_token': token,
        'device_type': deviceType,
        'app_role': 'Technician',
      };
      if (userId != null) {
        payload['user_id'] = userId;
      }

      final res = await ApiClient.instance.post(ApiEndpoints.fcmRegister, payload);
      if (res != null && res is Map<String, dynamic> && res['status'] == 'success') {
        isTokenStoredInDb = true;
        dbStatusMessage = 'Stored in MySQL (ID #${res['token_id']})';
        debugPrint('✅ [PushNotificationService] FCM Token successfully stored in MySQL Database: ${res['fcm_token']}');
        return true;
      }
    } catch (e) {
      dbStatusMessage = 'Pending backend sync ($e)';
      debugPrint('[PushNotificationService] Failed to store FCM token in MySQL: $e');
    }
    return false;
  }

  /// Manually trigger a local test notification to verify channel & banner
  static Future<void> showTestNotification({
    String title = 'M.S. Service Technician Alert',
    String body = 'New service job allocated: Split AC Repair - Anna Nagar',
    String? payload,
  }) async {
    await _localNotifications.show(
      DateTime.now().millisecond,
      title,
      body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
          playSound: true,
          enableVibration: true,
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: payload ?? RouteNames.notifications,
    );
  }

  static void _handleNotificationTap(String? route) {
    final targetRoute = (route != null && route.isNotEmpty) ? route : RouteNames.notifications;
    debugPrint('[PushNotificationService] Navigating to: $targetRoute');
    final nav = AppRouter.navigatorKey.currentState;
    if (nav != null) {
      nav.pushNamed(targetRoute);
    }
  }
}
