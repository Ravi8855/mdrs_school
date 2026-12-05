import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../screens/farewell_shirt/farewell_shirt_screen.dart';
import '../screens/features/day_at_mdrs_screen.dart';
import '../screens/features/iconic_moments_screen.dart';
import '../screens/gallery/gallery_screen.dart';
import '../screens/students_zone/students_zone_screen.dart';
import '../screens/teachers_soundboard/teachers_soundboard_screen.dart';
import '../screens/voting/voting_screen.dart';
import 'supabase_service.dart';

/// Top-level background FCM handler required by Firebase Messaging.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (e) {
    debugPrint('[MDRS] Background Firebase init skipped: $e');
  }
}

class NotificationService {
  static const String channelId = 'mdrs_daily_memories_v1';
  static const String channelName = 'MDRS Morning Memories';
  static const String channelDesc =
      'Daily 11:00 AM campus memories and student Iconic Moments alerts.';
  static const String dailyTopic = 'mdrs_daily_all';

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static bool _initialized = false;
  static bool _firebaseReady = false;
  static bool _appReady = false;
  static String? _pendingRoute;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    channelId,
    channelName,
    description: channelDesc,
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
    enableLights: true,
  );

  /// Initializes notification channels and Firebase Cloud Messaging listeners.
  /// Safe to run even in test/web/unconfigured environments without throwing.
  static Future<void> initialize({
    GlobalKey<NavigatorState>? navigatorKey,
  }) async {
    if (navigatorKey != null) {
      _navigatorKey = navigatorKey;
    }
    if (_initialized) return;
    _initialized = true;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        const initSettings = InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
        );
        await _localNotifications.initialize(
          settings: initSettings,
          onDidReceiveNotificationResponse: (response) {
            final route = response.payload?.trim();
            if (route != null && route.isNotEmpty) {
              _handleRouteNavigation(route);
            }
          },
        );

        await _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(_androidChannel);

        final launchDetails =
            await _localNotifications.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp == true) {
          final payload = launchDetails?.notificationResponse?.payload?.trim();
          if (payload != null && payload.isNotEmpty) {
            _pendingRoute = payload;
          }
        }
      } catch (e) {
        debugPrint('[MDRS] Local notifications init skipped: $e');
      }
    }

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      _firebaseReady = true;

      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      FirebaseMessaging.onMessage.listen(_showForegroundNotification);

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        final route = message.data['route']?.toString().trim();
        if (route != null && route.isNotEmpty) {
          _handleRouteNavigation(route);
        }
      });

      final initialMsg = await FirebaseMessaging.instance.getInitialMessage();
      if (initialMsg != null) {
        final route = initialMsg.data['route']?.toString().trim();
        if (route != null && route.isNotEmpty) {
          _pendingRoute = route;
        }
      }

      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        _syncTokenToSupabase(token);
      });
    } catch (e) {
      _firebaseReady = false;
      debugPrint('[MDRS] Firebase Messaging not yet configured: $e');
    }
  }

  /// Called once the intro screen finishes so Android 13+ permission prompts
  /// and notification navigation happen cleanly on MainShell.
  static Future<void> onAppReady() async {
    _appReady = true;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _localNotifications
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      } catch (e) {
        debugPrint('[MDRS] Android notification permission request skipped: $e');
      }
    }

    if (_firebaseReady) {
      try {
        await FirebaseMessaging.instance.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        await FirebaseMessaging.instance.subscribeToTopic(dailyTopic);

        // ignore: deprecated_member_use
        final token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) {
          unawaited(_syncTokenToSupabase(token));
        }
      } catch (e) {
        debugPrint('[MDRS] FCM topic/token registration error: $e');
      }
    }

    if (_pendingRoute != null) {
      final route = _pendingRoute!;
      _pendingRoute = null;
      _navigateToRoute(route);
    }
  }

  static Future<void> _showForegroundNotification(RemoteMessage message) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    final notification = message.notification;
    final title = notification?.title ??
        message.data['title']?.toString() ??
        'MDRS Morning Memories ✨';
    final body = notification?.body ??
        message.data['body']?.toString() ??
        'Open MDRS to check today\'s iconic student memories!';
    final route = message.data['route']?.toString() ?? 'iconic_moments';

    try {
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title: title,
        body: body,
        payload: route,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDesc,
            icon: 'ic_notification',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            color: const Color(0xFFF68CB8),
            styleInformation: BigTextStyleInformation(body),
          ),
        ),
      );
    } catch (e) {
      debugPrint('[MDRS] Foreground heads-up notification error: $e');
    }
  }

  static Future<void> _syncTokenToSupabase(String token) async {
    try {
      await SupabaseService.initialize();
      final client = SupabaseService.client;
      if (client == null) return;

      await client.from('device_push_tokens').upsert(
        {
          'fcm_token': token,
          'school_id': SupabaseService.currentSchoolId,
          'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'fcm_token',
      );
    } catch (e) {
      debugPrint('[MDRS] Sync FCM token to Supabase skipped: $e');
    }
  }

  static void _handleRouteNavigation(String route) {
    if (!_appReady) {
      _pendingRoute = route;
      return;
    }
    _navigateToRoute(route);
  }

  static void _navigateToRoute(String route) {
    final nav = _navigatorKey?.currentState;
    if (nav == null) return;

    Widget? target;
    switch (route) {
      case 'iconic_moments':
        target = const IconicMomentsScreen();
        break;
      case 'day_at_mdrs':
        target = const DayAtMdrsScreen();
        break;
      case 'gallery':
        target = const GalleryScreen();
        break;
      case 'students_zone':
        target = const StudentsZoneScreen();
        break;
      case 'farewell_shirt':
        target = const FarewellShirtScreen();
        break;
      case 'teachers':
        target = const TeachersSoundboardScreen();
        break;
      case 'voting':
        target = const VotingScreen();
        break;
    }

    if (target != null) {
      nav.push(MaterialPageRoute(builder: (_) => target!));
    }
  }
}
