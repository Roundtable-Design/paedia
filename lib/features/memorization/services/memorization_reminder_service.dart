import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:paedia/features/memorization/data/memorization_reminder_settings.dart';
import 'package:paedia/features/memorization/services/memorization_reminder_web_export.dart'
    as web_notify;

/// Schedules local memorization reminders on mobile; web uses browser notifications.
class MemorizationReminderService {
  MemorizationReminderService._();

  static final MemorizationReminderService instance =
      MemorizationReminderService._();

  final _notifications = FlutterLocalNotificationsPlugin();
  var _initialized = false;

  static const _channelId = 'paedia_memorization';
  static const _primaryId = 7001;
  static const _secondaryId = 7002;

  Future<void> initialize() async {
    if (_initialized) return;

    if (!kIsWeb) {
      tz_data.initializeTimeZones();
      try {
        final timeZone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(timeZone));
      } catch (_) {
        tz.setLocalLocation(tz.getLocation('UTC'));
      }

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const ios = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _notifications.initialize(
        const InitializationSettings(android: android, iOS: ios),
      );
    }

    _initialized = true;
  }

  Future<bool> requestPermissions() async {
    if (kIsWeb) return _requestWebPermission();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _notifications.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _notifications.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? true;
    }
    return true;
  }

  Future<void> applySettings(MemorizationReminderSettings settings) async {
    await initialize();
    await cancelAll();

    if (!settings.enabled) return;

    if (kIsWeb) {
      await _requestWebPermission();
      return;
    }

    final details = _notificationDetails();
    for (final weekday in settings.weekdays) {
      await _scheduleWeekly(
        id: _primaryId + weekday,
        weekday: weekday,
        hour: settings.hour,
        minute: settings.minute,
        details: details,
      );
      if (settings.secondReminderEnabled) {
        await _scheduleWeekly(
          id: _secondaryId + weekday,
          weekday: weekday,
          hour: settings.secondHour,
          minute: settings.secondMinute,
          details: details,
          body: 'Evening memorization check-in — keep your streak alive.',
        );
      }
    }
  }

  /// Call on app resume (especially web) to fire due reminders.
  Future<void> checkDueReminders(MemorizationReminderSettings settings) async {
    if (!settings.enabled) return;
    await initialize();

    final now = DateTime.now();
    final weekday = now.weekday;
    if (!settings.weekdays.contains(weekday)) return;

    final slots = <DateTime>[
      DateTime(now.year, now.month, now.day, settings.hour, settings.minute),
    ];
    if (settings.secondReminderEnabled) {
      slots.add(
        DateTime(
          now.year,
          now.month,
          now.day,
          settings.secondHour,
          settings.secondMinute,
        ),
      );
    }

    for (final slot in slots) {
      final diff = now.difference(slot).inMinutes;
      if (diff >= 0 && diff <= 10) {
        await _showNow(
          title: 'Time to memorize',
          body: 'Your daily scripture session is ready.',
        );
        break;
      }
    }
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;
    await _notifications.cancelAll();
  }

  NotificationDetails _notificationDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        'Memorization reminders',
        channelDescription: 'Daily scripture memorization reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
  }

  Future<void> _scheduleWeekly({
    required int id,
    required int weekday,
    required int hour,
    required int minute,
    required NotificationDetails details,
    String title = 'Time to memorize',
    String body = 'Your daily scripture session is ready.',
  }) async {
    await _notifications.zonedSchedule(
      id,
      title,
      body,
      _nextInstanceOfWeekday(weekday, hour, minute),
      details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  tz.TZDateTime _nextInstanceOfWeekday(int weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    while (scheduled.weekday != weekday || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  Future<bool> _requestWebPermission() async {
    if (!kIsWeb) return true;
    return web_notify.requestWebNotificationPermission();
  }

  Future<void> _showNow({
    required String title,
    required String body,
  }) async {
    if (kIsWeb) {
      await web_notify.showWebNotification(title: title, body: body);
      return;
    }
    await _notifications.show(
      7099,
      title,
      body,
      _notificationDetails(),
    );
  }
}
