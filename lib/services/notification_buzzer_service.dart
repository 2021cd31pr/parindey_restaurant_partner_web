import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:audioplayers/audioplayers.dart';
import '../theme/app_theme.dart';

class NotificationBuzzerService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static final AudioPlayer _audioPlayer = AudioPlayer();
  static bool _initialized = false;
  static bool _isPlayingAudio = false;
  static Timer? _buzzerTimer;
  static int? _activeNotificationId;

  /// Initialize local notification channels and ask system permission
  static Future<void> init() async {
    if (_initialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _notificationsPlugin.initialize(
      initializationSettings,
    );

    // Create High Priority Channel with Alarm Audio Attributes for loud sound
    const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
      'orders_channel_v3',
      'Order & Kitchen Alerts',
      description: 'High priority channel for order notifications and kitchen alerts',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidImplementation = _notificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.createNotificationChannel(ordersChannel);
      await androidImplementation.requestNotificationsPermission();
    }

    _initialized = true;
  }

  /// Show Persistent Ongoing New Order System Notification
  static Future<void> showPersistentOrderNotification({
    required String title,
    required String body,
    int notificationId = 9999,
  }) async {
    if (!_initialized) await init();
    _activeNotificationId = notificationId;

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'orders_channel_v3',
      'Order & Kitchen Alerts',
      channelDescription: 'High priority channel for order notifications and kitchen alerts',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'New Order Received',
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      ongoing: true,
      autoCancel: false,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.call,
      color: Color(0xFFE23744),
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notificationsPlugin.show(
      notificationId,
      title,
      body,
      platformDetails,
    );
  }

  /// Show standard notification banner
  static Future<void> showHeadsUpNotification({
    required String title,
    required String body,
    int notificationId = 1001,
  }) async {
    if (!_initialized) await init();

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'orders_channel_v3',
      'Order & Kitchen Alerts',
      channelDescription: 'High priority channel for order notifications and kitchen alerts',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Parindey Alert',
      playSound: true,
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      color: Color(0xFFE23744),
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    await _notificationsPlugin.show(
      notificationId,
      title,
      body,
      platformDetails,
    );
  }

  /// Start playing continuous high-priority order buzzer ringtone audio & vibration until Accepted/Rejected
  static void startOrderBuzzer() async {
    stopOrderBuzzer();

    // 1. Immediate Haptic Vibration & Alert Sound
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);

    // 2. Play Loud Ringtone Sound via AudioPlayer
    try {
      _isPlayingAudio = true;
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(
        UrlSource('https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3'),
      );
    } catch (_) {}

    // 3. Repeat Haptic Vibration continuously
    _buzzerTimer = Timer.periodic(const Duration(milliseconds: 1200), (timer) {
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
    });
  }

  /// Stop continuous buzzer sound and clear ongoing notification banner
  static void stopOrderBuzzer() async {
    _buzzerTimer?.cancel();
    _buzzerTimer = null;

    if (_isPlayingAudio) {
      try {
        await _audioPlayer.stop();
        _isPlayingAudio = false;
      } catch (_) {}
    }

    if (_activeNotificationId != null) {
      try {
        await _notificationsPlugin.cancel(_activeNotificationId!);
      } catch (_) {}
      _activeNotificationId = null;
    }
  }

  /// Show prominent Incoming Order Banner / Popup Overlay & Persistent Notification
  static void showIncomingOrderDialog(
    BuildContext context, {
    required String orderId,
    required String customerName,
    VoidCallback? onAccept,
    VoidCallback? onReject,
  }) {
    startOrderBuzzer();

    final notifId = orderId.hashCode;
    showPersistentOrderNotification(
      title: '🍽️ NEW ORDER RECEIVED!',
      body: 'Order #$orderId from $customerName. Tap to accept or reject.',
      notificationId: notifId,
    );

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.darkCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.primaryOrange.withValues(alpha: 0.8), width: 2),
        ),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryOrange.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                size: 48,
                color: AppColors.primaryOrange,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '🍽️ NEW ORDER RECEIVED!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Order #$orderId from $customerName',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Colors.white70),
            ),
            const SizedBox(height: 8),
            const Text(
              'Loud ringtone & alert will continue until order is accepted or rejected.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.primaryAmber),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              stopOrderBuzzer();
              Navigator.pop(ctx);
              if (onReject != null) onReject();
            },
            child: const Text('Reject', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.soup_kitchen_rounded),
            label: const Text('Accept Order', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            onPressed: () {
              stopOrderBuzzer();
              Navigator.pop(ctx);
              if (onAccept != null) onAccept();
            },
          ),
        ],
      ),
    );
  }
}
