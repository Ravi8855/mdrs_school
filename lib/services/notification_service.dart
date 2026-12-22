import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../screens/farewell_shirt/farewell_shirt_screen.dart';
import '../screens/features/day_at_mdrs_screen.dart';
import '../screens/features/iconic_moments_screen.dart';
import '../screens/features/teacher_zone_screen.dart';
import '../screens/features/celebrations_screen.dart';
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

  // Render Insta/WhatsApp-style rich notification for high-priority data payloads
  // (when `notification` block is omitted, Android delegates display to us even when closed).
  if (message.notification == null &&
      (message.data['title'] != null || message.data['body'] != null)) {
    await NotificationService.showRichNotification(message);
  }
}

class NotificationService {
  static const String channelId = 'mdrs_daily_memories_v1';
  static const String channelName = 'MDRS Daily Memories';
  static const String channelDesc =
      'Daily funny and emotional MDRS Dorigudda campus memories.';
  static const String dailyTopic = 'mdrs_daily_all';
  static const String richDailyTopic = 'mdrs_daily_rich_v2';
  static const String appVersion = '1.0.0+10';

  // Embedded circular MDRS app logo so OTA patches across 1.0.0+8/9/10 render
  // rich notifications reliably without requiring native drawable rebuilds.
  static const String _mdrsRoundLogoBase64 = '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';
  static final ByteArrayAndroidBitmap _mdrsLogoBitmap =
      ByteArrayAndroidBitmap.fromBase64String(_mdrsRoundLogoBase64);

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static GlobalKey<NavigatorState>? _navigatorKey;
  static Future<void>? _initFuture;
  static bool _localInitialized = false;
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

  static Future<void> _ensureLocalNotificationsReady({
    bool checkLaunchDetails = false,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (_localInitialized) return;
    _localInitialized = true;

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

      if (checkLaunchDetails) {
        final launchDetails =
            await _localNotifications.getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp == true) {
          final payload = launchDetails?.notificationResponse?.payload?.trim();
          if (payload != null && payload.isNotEmpty) {
            _pendingRoute = payload;
          }
        }
      }
    } catch (e) {
      _localInitialized = false;
      debugPrint('[MDRS] Local notifications init skipped: $e');
    }
  }

  /// Initializes notification channels and Firebase Cloud Messaging listeners.
  /// Safe to run even in test/web/unconfigured environments without throwing.
  static Future<void> initialize({
    GlobalKey<NavigatorState>? navigatorKey,
  }) {
    if (navigatorKey != null) {
      _navigatorKey = navigatorKey;
    }
    return _initFuture ??= _initializeInternal();
  }

  static Future<void> _initializeInternal() async {
    await _ensureLocalNotificationsReady(checkLaunchDetails: true);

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

      FirebaseMessaging.onMessage.listen(showRichNotification);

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
    await _initFuture;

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
        await FirebaseMessaging.instance.subscribeToTopic(richDailyTopic);
        unawaited(FirebaseMessaging.instance.unsubscribeFromTopic(dailyTopic));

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

  static Future<void> showRichNotification(RemoteMessage message) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _ensureLocalNotificationsReady();

    final notification = message.notification;
    final title = notification?.title ??
        message.data['title']?.toString() ??
        'MDRS Daily Memories ✨';
    final body = notification?.body ??
        message.data['body']?.toString() ??
        'Open MDRS to check today\'s iconic student memories!';
    final route = message.data['route']?.toString() ?? 'day_at_mdrs';
    final subText = message.data['subText']?.toString().trim();

    final notifId = DateTime.now().millisecondsSinceEpoch.remainder(100000);
    final resolvedSubText =
        (subText != null && subText.isNotEmpty) ? subText : 'MDRS';

    try {
      await _localNotifications.show(
        id: notifId,
        title: title,
        body: body,
        payload: route,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDesc,
            icon: 'ic_notification',
            largeIcon: _mdrsLogoBitmap,
            subText: resolvedSubText,
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
            color: const Color(0xFFF68CB8),
            category: AndroidNotificationCategory.social,
            styleInformation: BigTextStyleInformation(
              body,
              contentTitle: title,
            ),
          ),
        ),
      );
    } catch (e) {
      debugPrint('[MDRS] Rich heads-up notification fallback: $e');
      try {
        await _localNotifications.show(
          id: notifId,
          title: title,
          body: body,
          payload: route,
          notificationDetails: NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              channelName,
              channelDescription: channelDesc,
              importance: Importance.max,
              priority: Priority.max,
              playSound: true,
              enableVibration: true,
              color: const Color(0xFFF68CB8),
              styleInformation: BigTextStyleInformation(
                body,
                contentTitle: title,
              ),
            ),
          ),
        );
      } catch (fallbackErr) {
        debugPrint('[MDRS] Fallback notification error: $fallbackErr');
      }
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
          'app_version': appVersion,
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
      case 'teacher_zone':
        target = const TeacherZoneScreen();
        break;
      case 'celebrations':
        target = const CelebrationsScreen();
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
