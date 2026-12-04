import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'notification_buzzer_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();

    final FlutterLocalNotificationsPlugin localPlugin = FlutterLocalNotificationsPlugin();

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await localPlugin.initialize(
      const InitializationSettings(android: initializationSettingsAndroid),
    );

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'orders_channel_v3',
      'Order & Kitchen Alerts',
      channelDescription: 'High priority channel for order notifications and kitchen alerts',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      color: Color(0xFFE23744),
    );

    final title = message.notification?.title ?? message.data['title'] ?? '🍽️ New Order Update';
    final body = message.notification?.body ?? message.data['message'] ?? message.data['body'] ?? 'Your kitchen order status has updated.';

    await localPlugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  } catch (_) {}
}

class FirebaseMessagingService {
  static final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  static final FlutterLocalNotificationsPlugin _localNotificationsPlugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static String? _currentFcmToken;

  static String? get currentFcmToken => _currentFcmToken;

  /// Initialize Firebase App, Request Permissions & Create Notification Channels
  static Future<void> init({Function(Map<String, dynamic>)? onForegroundMessage, Function(String)? onNotificationTap}) async {
    if (_initialized) return;

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      // Request Notification Permissions
      final settings = await _firebaseMessaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized ||
          settings.authorizationStatus == AuthorizationStatus.provisional) {
        
        // Create Android High Priority Notification Channel
        const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
          'orders_channel_v3',
          'Order & Kitchen Alerts',
          description: 'High priority channel for order notifications and kitchen alerts',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        );

        final androidImplementation = _localNotificationsPlugin
            .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
        if (androidImplementation != null) {
          await androidImplementation.createNotificationChannel(ordersChannel);
        }

        // Get FCM Token
        _currentFcmToken = await _firebaseMessaging.getToken();

        // Listen for Token Refresh
        _firebaseMessaging.onTokenRefresh.listen((newToken) {
          _currentFcmToken = newToken;
        });

        // Handle Foreground Notifications
        FirebaseMessaging.onMessage.listen((RemoteMessage message) {
          final data = message.data;
          final notification = message.notification;

          final title = notification?.title ?? data['title'] ?? '🍽️ New Order Update';
          final body = notification?.body ?? data['message'] ?? data['body'] ?? 'Your kitchen order status has updated.';

          // Trigger Local Heads-Up Banner
          NotificationBuzzerService.showHeadsUpNotification(
            title: title,
            body: body,
            notificationId: DateTime.now().millisecondsSinceEpoch ~/ 1000,
          );

          if (data['status']?.toString().toUpperCase() == 'PLACED' || data['status']?.toString().toUpperCase() == 'NEW') {
            NotificationBuzzerService.startOrderBuzzer();
          }

          if (onForegroundMessage != null) {
            onForegroundMessage(data);
          }
        });

        // Handle Notification Tap when app is in background
        FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
          final orderId = message.data['orderId']?.toString();
          if (orderId != null && orderId.isNotEmpty && onNotificationTap != null) {
            onNotificationTap(orderId);
          }
        });

        // Handle Notification Tap when app was completely closed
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
    if (_currentFcmToken == null || _currentFcmToken!.isEmpty || restaurantId.isEmpty) {
      _currentFcmToken = await _firebaseMessaging.getToken();
    }
    if (_currentFcmToken == null || _currentFcmToken!.isEmpty) return;

    final endpoints = [
      'https://parindey-production.up.railway.app/api/v1/notifications/fcm-token',
      'https://parindey-92zk.onrender.com/api/v1/notifications/fcm-token',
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
  }

  /// Unregister FCM Token on Logout
  static Future<void> unregisterFcmToken({String? token}) async {
    if (_currentFcmToken == null || _currentFcmToken!.isEmpty) {
      _currentFcmToken = await _firebaseMessaging.getToken();
    }
    if (_currentFcmToken == null || _currentFcmToken!.isEmpty) return;

    final url = 'https://parindey-production.up.railway.app/api/v1/notifications/fcm-token?fcmToken=$_currentFcmToken';

    try {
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
