
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance =
  NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications =
  FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  // INITIALIZE NOTIFICATIONS

  Future<void> initialize() async {
    if (kIsWeb || _initialized) return;

    try {
      tz.initializeTimeZones();

      final timezone =
      await FlutterTimezone.getLocalTimezone();

      tz.setLocalLocation(
        tz.getLocation(timezone.identifier),
      );

      const androidSettings =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      const settings = InitializationSettings(
        android: androidSettings,
      );

      await _notifications.initialize(
        settings: settings,
      );

      _initialized = true;

      await requestPermissions();

      debugPrint('Notification service initialized');
    } catch (e) {
      debugPrint('Notification initialization failed: $e');
      rethrow;
    }
  }

  // REQUEST PERMISSIONS

  Future<bool> requestPermissions() async {
    if (kIsWeb) return true;

    final android = _notifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) return false;

    try {
      final granted =
      await android.requestNotificationsPermission();

      await android.requestExactAlarmsPermission();

      return granted ?? false;
    } catch (e) {
      debugPrint('Permission error: $e');
      return false;
    }
  }

  // NOTIFICATION DETAILS

  constPlaceholder() {}

  NotificationDetails get notificationDetails =>
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'daily_diary_reminders',
          'Daily Diary Reminders',
          channelDescription:
          'Reminders for your daily diary tasks',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
      );

  // SCHEDULE ONE-TIME REMINDER

  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String category,
    required DateTime dateTime,
  }) async {
    if (kIsWeb || !_initialized) {
      debugPrint('Notification service not initialized');
      return;
    }

    final scheduledDate =
    tz.TZDateTime.from(dateTime, tz.local);

    if (scheduledDate.isBefore(
      tz.TZDateTime.now(tz.local),
    )) {
      debugPrint('Reminder time has already passed');
      return;
    }

    try {
      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: 'Time for your $category reminder ✨',
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
        payload: id.toString(),
      );
    } catch (e) {
      debugPrint('Exact alarm failed: $e');

      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: 'Time for your $category reminder ✨',
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode:
        AndroidScheduleMode.inexactAllowWhileIdle,
        payload: id.toString(),
      );
    }

    debugPrint('Reminder scheduled: $title');
  }

  // SCHEDULE DAILY REMINDER

  Future<void> scheduleDailyReminder({
    required int id,
    required String title,
    required String category,
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb || !_initialized) return;

    final now = tz.TZDateTime.now(tz.local);

    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(
        const Duration(days: 1),
      );
    }

    try {
      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: 'Time for your $category routine ✨',
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode:
        AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents:
        DateTimeComponents.time,
        payload: id.toString(),
      );
    } catch (e) {
      debugPrint('Daily exact alarm failed: $e');

      await _notifications.zonedSchedule(
        id: id,
        title: title,
        body: 'Time for your $category routine ✨',
        scheduledDate: scheduledDate,
        notificationDetails: notificationDetails,
        androidScheduleMode:
        AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents:
        DateTimeComponents.time,
        payload: id.toString(),
      );
    }

    debugPrint('Daily reminder scheduled: $title');
  }

  // CANCEL SINGLE REMINDER

  Future<void> cancelReminder(int id) async {
    if (kIsWeb) return;

    await _notifications.cancel(id: id);
  }

  // CANCEL ALL REMINDERS

  Future<void> cancelAllReminders() async {
    if (kIsWeb) return;

    await _notifications.cancelAll();
  }

  // SHOW INSTANT TEST NOTIFICATION

  Future<void> showTestNotification() async {
    if (kIsWeb || !_initialized) return;

    await _notifications.show(
      id: 9999,
      title: 'Daily Buddy 🔔',
      body: 'Your notifications are working!',
      notificationDetails: notificationDetails,
    );
  }
}
