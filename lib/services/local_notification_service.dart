import 'dart:developer';
import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows local (on-device) notifications, e.g. when the user reaches a
/// treasure while an external maps app (Apple Maps, Google Maps, Waze) is in
/// front.
class LocalNotificationService {
  LocalNotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int arrivalNotificationId = 1001;

  static const AndroidNotificationChannel _arrivalChannel =
      AndroidNotificationChannel(
    'treasure_arrival',
    'Treasure arrival',
    description: 'Alerts you when you reach a treasure you are navigating to.',
    importance: Importance.max,
  );

  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      const settings = InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Permission is asked when navigation starts, not on app launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      );

      // Tapping the notification simply brings the app to the front; the
      // navigation screen then shows the arrival / collection dialogs.
      await _plugin.initialize(settings: settings);

      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(_arrivalChannel);

      _initialized = true;
    } catch (e) {
      log('🔔 [NOTIF] initialize() ERROR: $e');
    }
  }

  /// Asks for notification permission (Android 13+ and iOS). Safe to call
  /// repeatedly: the OS only shows the prompt once.
  static Future<bool> requestPermission() async {
    await initialize();
    try {
      if (Platform.isAndroid) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                    AndroidFlutterLocalNotificationsPlugin>()
                ?.requestNotificationsPermission() ??
            false;
      }
      if (Platform.isIOS) {
        return await _plugin
                .resolvePlatformSpecificImplementation<
                    IOSFlutterLocalNotificationsPlugin>()
                ?.requestPermissions(alert: true, badge: true, sound: true) ??
            false;
      }
    } catch (e) {
      log('🔔 [NOTIF] requestPermission() ERROR: $e');
    }
    return false;
  }

  static Future<void> showArrivalNotification({String? treasureTitle}) async {
    await initialize();
    final hasTitle = treasureTitle != null && treasureTitle.trim().isNotEmpty;
    try {
      await _plugin.show(
        id: arrivalNotificationId,
        title: 'You have arrived!',
        body: hasTitle
            ? 'You reached "${treasureTitle.trim()}". Open Tesoro to collect it.'
            : 'You reached the treasure. Open Tesoro to collect it.',
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _arrivalChannel.id,
            _arrivalChannel.name,
            channelDescription: _arrivalChannel.description,
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.navigation,
            ticker: 'You have arrived at the treasure',
          ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBanner: true,
            presentList: true,
            presentSound: true,
          ),
        ),
      );
    } catch (e) {
      log('🔔 [NOTIF] showArrivalNotification() ERROR: $e');
    }
  }

  static Future<void> cancelArrivalNotification() async {
    try {
      await _plugin.cancel(id: arrivalNotificationId);
    } catch (e) {
      log('🔔 [NOTIF] cancelArrivalNotification() ERROR: $e');
    }
  }
}
