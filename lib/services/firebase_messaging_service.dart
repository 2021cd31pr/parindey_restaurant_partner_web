import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'notification_buzzer_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (kIsWeb) return;
  try {
    await Firebase.initializeApp();

    final status = message.data['status']?.toString().toUpperCase() ?? '';
    final isNewOrder = status == 'PLACED' || status == 'NEW';

    // Native Android FCM orders carry data-only payloads so MyFirebaseMessagingService
    // owns the native foreground alarm service. If a notification/data payload reaches
    // Dart anyway on another platform or fallback path, wake up cleanly.
    if (isNewOrder && defaultTargetPlatform == TargetPlatform.android) {
      return;
    }

    final FlutterLocalNotificationsPlugin localPlugin = FlutterLocalNotificationsPlugin();
    const AndroidInitializationSettings initAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    await localPlugin.initialize(
      const InitializationSettings(android: initAndroid),
    );

    const AndroidNotificationChannel alarmChannel = AndroidNotificationChannel(
      NotificationBuzzerService.alarmChannelId,
      NotificationBuzzerService.alarmChannelName,
      description: NotificationBuzzerService.alarmChannelDesc,
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('order_ring'),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
    );

    final androidImpl = localPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.createNotificationChannel(alarmChannel);
    }

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      NotificationBuzzerService.alarmChannelId,
      NotificationBuzzerService.alarmChannelName,
      channelDescription: NotificationBuzzerService.alarmChannelDesc,
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('order_ring'),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      additionalFlags: isNewOrder ? Int32List.fromList([4]) : null,
      ongoing: isNewOrder,
      autoCancel: !isNewOrder,
      fullScreenIntent: isNewOrder,
      category: isNewOrder ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.status,
      color: const Color(0xFF09090B),
    );

    final title = message.notification?.title ?? message.data['title'] ?? 'New Order Update';
    final body = message.notification?.body ?? message.data['message'] ?? message.data['body'] ?? 'Your kitchen order status has updated.';

    await localPlugin.show(
      isNewOrder ? 9999 : DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      NotificationDetails(android: androidDetails),
    );
  } catch (_) {}
}

class FirebaseMessagingService {
  static FirebaseMessaging get _firebaseMessaging => FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static String? _currentFcmToken;

  static String? get currentFcmToken => _currentFcmToken;

  /// Initialize Firebase App, Request Permissions & Create Notification Channels
  static Future<void> init({Function(Map<String, dynamic>)? onForegroundMessage, Function(String)? onNotificationTap}) async {
    if (kIsWeb || _initialized) {
      _initialized = true;
      return;
    }

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
          NotificationBuzzerService.alarmChannelId,
          NotificationBuzzerService.alarmChannelName,
          description: NotificationBuzzerService.alarmChannelDesc,
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound('order_ring'),
          audioAttributesUsage: AudioAttributesUsage.alarm,
          enableVibration: true,
        );

        final androidImplementation = _localNotificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        if (androidImplementation != null) {
          await androidImplementation.createNotificationChannel(ordersChannel);
        }

        _currentFcmToken = await _firebaseMessaging.getToken();

        _firebaseMessaging.onTokenRefresh.listen((newToken) {
          _currentFcmToken = newToken;
        });

        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final data = message.data;
          final notification = message.notification;

          final title = notification?.title ?? data['title'] ?? 'New Order Update';
          final body = notification?.body ?? data['message'] ?? data['body'] ?? 'Your kitchen order status has updated.';
          final status = data['status']?.toString().toUpperCase() ?? '';
          final orderId = data['orderId']?.toString();
          final customerName = data['customerName']?.toString();

          if (status == 'PLACED' || status == 'NEW') {
            NotificationBuzzerService.startOrderBuzzer(
              orderId: orderId,
              customerName: customerName,
              title: title,
              body: body,
            );
          } else {
            NotificationBuzzerService.showHeadsUpNotification(
              title: title,
              body: body,
              notificationId: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            );
          }

          if (onForegroundMessage != null) {
            onForegroundMessage(data);
          }
        });

        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          final orderId = message.data['orderId']?.toString();
          if (orderId != null && orderId.isNotEmpty && onNotificationTap != null) {
            onNotificationTap(orderId);
          }
        });

        final initialMessage = await _firebaseMessaging.getInitialMessage();
        if (initialMessage != null) {
          final orderId = initialMessage.data['orderId']?.toString();
          if (orderId != null && orderId.isNotEmpty && onNotificationTap != null) {
            onNotificationTap(orderId);
          }
        }
      }
    } catch (_) {}

    _initialized = true;
  }

  /// Register FCM Token with Railway Backend
  static Future<void> registerFcmToken(String restaurantId, {String? token}) async {
    if (kIsWeb || restaurantId.isEmpty) return;

    try {
      if (_currentFcmToken == null || _currentFcmToken!.isEmpty) {
        _currentFcmToken = await _firebaseMessaging.getToken();
      }
      if (_currentFcmToken == null || _currentFcmToken!.isEmpty) return;

      final endpoints = [
        'https://parindey-production.up.railway.app/api/v1/notifications/fcm-token',
      ];

      final body = jsonEncode({
        'userId': restaurantId,
        'userType': 'RESTAURANT',
        'fcmToken': _currentFcmToken,
        'deviceType': 'ANDROID',
      });

      final headers = {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      for (final url in endpoints) {
        try {
          final res = await http.post(Uri.parse(url), headers: headers, body: body);
          if (res.statusCode >= 200 && res.statusCode < 300) {
            break;
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  /// Unregister FCM Token on Logout
  static Future<void> unregisterFcmToken({String? token}) async {
    if (kIsWeb) return;

    try {
      if (_currentFcmToken == null || _currentFcmToken!.isEmpty) {
        _currentFcmToken = await _firebaseMessaging.getToken();
      }
      if (_currentFcmToken == null || _currentFcmToken!.isEmpty) return;

      final url = 'https://parindey-production.up.railway.app/api/v1/notifications/fcm-token?fcmToken=$_currentFcmToken';

      await http.delete(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
        },
      );
    } catch (_) {}
  }
}