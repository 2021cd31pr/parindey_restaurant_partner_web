import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../theme/app_theme.dart';

class NotificationBuzzerService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static Timer? _buzzerTimer;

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

    // Request Android 13+ Notification Permission
    final androidImplementation = _notificationsPlugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImplementation != null) {
      await androidImplementation.requestNotificationsPermission();
    }

    _initialized = true;
  }

  /// Show WhatsApp / Teams style Heads-Up System Dropdown Notification
  static Future<void> showHeadsUpNotification({
    required String title,
    required String body,
    int notificationId = 1001,
  }) async {
    if (!_initialized) await init();

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'parindey_high_importance_channel',
      'Order & System Alerts',
      channelDescription: 'High priority notifications for incoming orders and system updates',
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Parindey Alert',
      playSound: true,
      enableVibration: true,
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

  /// Start playing high-priority order buzzer chime sound and vibration
  static void startOrderBuzzer() {
    stopOrderBuzzer();

    // Trigger immediate heavy haptic vibration & system alert sound
    HapticFeedback.heavyImpact();
    SystemSound.play(SystemSoundType.alert);

    // Repeat alert sound and vibration every 1.5 seconds for 15 seconds max
    int count = 0;
    _buzzerTimer = Timer.periodic(const Duration(milliseconds: 1500), (timer) {
      count++;
      HapticFeedback.heavyImpact();
      SystemSound.play(SystemSoundType.alert);
      if (count >= 10) {
        timer.cancel();
      }
    });
  }

  /// Stop buzzer sound
  static void stopOrderBuzzer() {
    _buzzerTimer?.cancel();
    _buzzerTimer = null;
  }

  /// Show prominent Incoming Order Banner / Popup Overlay & System Notification
  static void showIncomingOrderDialog(
    BuildContext context, {
    required String orderId,
    required String customerName,
    VoidCallback? onAccept,
  }) {
    startOrderBuzzer();

    // Trigger WhatsApp / Teams style system heads-up notification
    showHeadsUpNotification(
      title: '🍽️ NEW ORDER RECEIVED!',
      body: 'Order #$orderId from $customerName. Tap to view and accept.',
      notificationId: DateTime.now().millisecondsSinceEpoch ~/ 1000,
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
              'Tap below to accept and start kitchen preparation.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              stopOrderBuzzer();
              Navigator.pop(ctx);
            },
            child: const Text('Dismiss', style: TextStyle(color: Colors.grey)),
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
