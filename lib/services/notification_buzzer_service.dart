import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/order.dart';
import '../theme/app_theme.dart';

class NotificationBuzzerService {
  static const String alarmChannelId = 'orders_alarm_channel_v4';
  static const String alarmChannelName = 'Order Alarm Alerts';
  static const String alarmChannelDesc = 'Loud insistent alarm channel for incoming kitchen orders';
  static const int _persistentOrderNotifId = 9999;
  static const MethodChannel _alarmChannel = MethodChannel('com.example.untitled/order_alarm');

  static final FlutterLocalNotificationsPlugin _notificationsPlugin = FlutterLocalNotificationsPlugin();
  static final AudioPlayer _audioPlayer = AudioPlayer();
  static bool _initialized = false;
  static bool _isBuzzerActive = false;
  static Timer? _buzzerTimer;
  static int? _activeNotificationId;
  static String? _activeDialogOrderId;

  static bool get isBuzzerActive => _isBuzzerActive;
  static bool get _isNativeAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Initialize local notification channels and ask system permission
  static Future<void> init() async {
    if (kIsWeb || _initialized) {
      _initialized = true;
      return;
    }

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

    await _notificationsPlugin.initialize(initializationSettings);

    const AndroidNotificationChannel ordersChannel = AndroidNotificationChannel(
      alarmChannelId,
      alarmChannelName,
      description: alarmChannelDesc,
      importance: Importance.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound('order_ring'),
      audioAttributesUsage: AudioAttributesUsage.alarm,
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

  /// Show Persistent Ongoing New Order System Notification with Insistent Alarm Ringtone
  static Future<void> showPersistentOrderNotification({
    required String title,
    required String body,
    int notificationId = _persistentOrderNotifId,
  }) async {
    if (kIsWeb) return;
    if (!_initialized) await init();
    _activeNotificationId = notificationId;

    final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      alarmChannelId,
      alarmChannelName,
      channelDescription: alarmChannelDesc,
      importance: Importance.max,
      priority: Priority.max,
      ticker: 'New Order Received',
      playSound: true,
      sound: const RawResourceAndroidNotificationSound('order_ring'),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      additionalFlags: Int32List.fromList([4]), // FLAG_INSISTENT: loops sound until answered/cleared
      ongoing: true,
      autoCancel: false,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      color: const Color(0xFF09090B),
    );

    final NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        sound: 'order_ring.wav',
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
    if (kIsWeb) return;
    if (!_initialized) await init();

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      alarmChannelId,
      alarmChannelName,
      channelDescription: alarmChannelDesc,
      importance: Importance.max,
      priority: Priority.high,
      ticker: 'Parindey Alert',
      playSound: true,
      sound: RawResourceAndroidNotificationSound('order_ring'),
      enableVibration: true,
      audioAttributesUsage: AudioAttributesUsage.alarm,
      color: Color(0xFF09090B),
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

  /// Start playing continuous alarm audio & vibration (via native Android ForegroundService on Android)
  /// so it continues ringing loudly in the background until Accepted or Rejected.
  static Future<void> startOrderBuzzer({
    String? orderId,
    String? customerName,
    String? title,
    String? body,
  }) async {
    if (!_initialized) {
      await init();
    }

    final resolvedTitle = (title != null && title.trim().isNotEmpty)
        ? title.trim()
        : 'NEW ORDER RECEIVED!';
    final resolvedBody = (body != null && body.trim().isNotEmpty)
        ? body.trim()
        : 'Order #${orderId ?? 'Incoming'}${customerName != null && customerName.isNotEmpty ? " from $customerName" : ""}. Accept or Reject to stop alarm.';

    if (_isNativeAndroid) {
      try {
        await _alarmChannel.invokeMethod('startAlarm', {
          'orderId': orderId ?? '',
          'title': resolvedTitle,
          'body': resolvedBody,
        });
        _isBuzzerActive = true;
        return;
      } catch (_) {
        // Fallback to Dart player + persistent local notification below if channel unavailable
      }
    }

    if (!_isBuzzerActive) {
      _isBuzzerActive = true;
      if (!kIsWeb) {
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
        try {
          await _audioPlayer.setAudioContext(
            AudioContext(
              android: AudioContextAndroid(
                isSpeakerphoneOn: true,
                stayAwake: true,
                contentType: AndroidContentType.sonification,
                usageType: AndroidUsageType.alarm,
                audioFocus: AndroidAudioFocus.gainTransient,
              ),
            ),
          );
        } catch (_) {}
      }

      try {
        await _audioPlayer.setReleaseMode(ReleaseMode.loop);
        await _audioPlayer.setVolume(1.0);
        await _audioPlayer.play(AssetSource('audio/order_ring.wav'));
      } catch (_) {}

      if (!kIsWeb) {
        _buzzerTimer?.cancel();
        _buzzerTimer = Timer.periodic(const Duration(milliseconds: 1400), (_) {
          if (_isBuzzerActive) {
            HapticFeedback.heavyImpact();
          }
        });
      }
    }

    if (!kIsWeb && orderId != null && _activeNotificationId == null) {
      await showPersistentOrderNotification(
        title: resolvedTitle,
        body: resolvedBody,
      );
    }
  }

  /// Synchronize continuous alarm state with live pending orders list.
  /// Alarm plays continuously while ANY order is still PLACED or NEW, and stops ONLY when 0 remain.
  static Future<void> syncPendingOrdersBuzzer(List<OrderModel> orders) async {
    final pendingOrders = orders.where((o) {
      final s = o.status.toUpperCase();
      return s == 'PLACED' || s == 'NEW';
    }).toList();

    if (_isNativeAndroid) {
      final pendingIds = pendingOrders
          .map((o) => o.orderId)
          .where((id) => id.isNotEmpty)
          .toList();
      final first = pendingOrders.isNotEmpty ? pendingOrders.first : null;
      final title = first != null ? 'NEW ORDER RECEIVED!' : '';
      final body = first != null
          ? (pendingOrders.length > 1
              ? '${pendingOrders.length} orders waiting! Accept or Reject to stop alarm.'
              : 'Order #${first.orderId}${first.customerName.isNotEmpty ? " from ${first.customerName}" : ""}. Accept or Reject to stop alarm.')
          : '';
      try {
        await _alarmChannel.invokeMethod('syncPendingOrders', {
          'orderIds': pendingIds,
          'title': title,
          'body': body,
        });
        _isBuzzerActive = pendingOrders.isNotEmpty;
        if (pendingOrders.isEmpty) {
          _buzzerTimer?.cancel();
          _buzzerTimer = null;
          try {
            await _audioPlayer.stop();
          } catch (_) {}
          _activeNotificationId = null;
        }
        return;
      } catch (_) {}
    }

    if (pendingOrders.isNotEmpty) {
      final first = pendingOrders.first;
      await startOrderBuzzer(
        orderId: first.orderId,
        customerName: first.customerName,
      );
    } else if (_isBuzzerActive || _activeNotificationId != null) {
      await stopOrderBuzzer();
    }
  }

  /// Stop continuous buzzer sound and clear ongoing notification banner
  static Future<void> stopOrderBuzzer() async {
    _isBuzzerActive = false;
    _buzzerTimer?.cancel();
    _buzzerTimer = null;

    if (_isNativeAndroid) {
      try {
        await _alarmChannel.invokeMethod('stopAlarm');
      } catch (_) {}
    }

    try {
      await _audioPlayer.stop();
    } catch (_) {}

    if (!kIsWeb) {
      if (_activeNotificationId != null) {
        try {
          await _notificationsPlugin.cancel(_activeNotificationId!);
        } catch (_) {}
        _activeNotificationId = null;
      }
      try {
        await _notificationsPlugin.cancel(_persistentOrderNotifId);
      } catch (_) {}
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
    startOrderBuzzer(orderId: orderId, customerName: customerName);

    if (!_isNativeAndroid && !kIsWeb) {
      showPersistentOrderNotification(
        title: 'NEW ORDER RECEIVED!',
        body: 'Order #$orderId from $customerName. Tap to accept or reject.',
        notificationId: _persistentOrderNotifId,
      );
    }

    if (_activeDialogOrderId == orderId) {
      return;
    }
    _activeDialogOrderId = orderId;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.pureWhite,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.pureBlack, width: 2),
        ),
        title: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: AppColors.pureBlack,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_active_rounded,
                size: 40,
                color: AppColors.pureWhite,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'NEW ORDER RECEIVED',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.pureBlack,
                letterSpacing: 0.4,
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
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.pureBlack,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Alert ringtone will continue until the order is accepted or rejected.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: AppColors.secondaryText),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.errorRedDark,
              backgroundColor: AppColors.errorRedBg,
              side: const BorderSide(color: AppColors.errorRedBorder, width: 1.2),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () {
              if (_activeDialogOrderId == orderId) _activeDialogOrderId = null;
              Navigator.pop(ctx);
              if (onReject != null) onReject();
            },
            child: const Text('Reject', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.successGreen,
              foregroundColor: AppColors.pureWhite,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            icon: const Icon(Icons.soup_kitchen_rounded, size: 18),
            label: const Text('Accept Order', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
            onPressed: () {
              if (_activeDialogOrderId == orderId) _activeDialogOrderId = null;
              Navigator.pop(ctx);
              if (onAccept != null) onAccept();
            },
          ),
        ],
      ),
    ).whenComplete(() {
      if (_activeDialogOrderId == orderId) {
        _activeDialogOrderId = null;
      }
    });
  }
}