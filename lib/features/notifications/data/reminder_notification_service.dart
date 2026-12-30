import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Result of attempting to schedule the daily review notification.
enum ReminderScheduleStatus {
  scheduled,
  permissionDenied,
}

abstract class ReminderNotificationService {
  Future<ReminderScheduleStatus> scheduleDailyReviewReminder({
    required String time,
    required int dueCount,
    DateTime? now,
  });

  Future<void> cancelDailyReminder();
}

final reminderNotificationServiceProvider =
    Provider<ReminderNotificationService>((ref) {
      return FlutterReminderNotificationService();
    });

/// Formats the daily reminder body text for a given [dueCount].
String formatDueReminderBody(int dueCount) {
  if (dueCount <= 0) {
    return 'Keep your coding streak alive with a quick recall!';
  }
  if (dueCount == 1) {
    return '1 review due';
  }
  return '$dueCount reviews due';
}

/// Parses an `HH:mm` string into `(hour, minute)`, defaulting to `19:00`.
({int hour, int minute}) parseReminderTime(String time) {
  final parts = time.split(':');
  if (parts.length == 2) {
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour != null &&
        minute != null &&
        hour >= 0 &&
        hour <= 23 &&
        minute >= 0 &&
        minute <= 59) {
      return (hour: hour, minute: minute);
    }
  }
  return (hour: 19, minute: 0);
}

class FlutterReminderNotificationService
    implements ReminderNotificationService {
  FlutterReminderNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 1001;
  static const String _channelId = 'daily_recall_reminders';
  static const String _channelName = 'Daily Recall Reminders';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      macOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
      linux: LinuxInitializationSettings(
        defaultActionName: 'Open notification',
      ),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<bool> _requestPermission() async {
    try {
      await _ensureInitialized();
      if (kIsWeb) return false;
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        final granted = await androidPlugin?.requestNotificationsPermission();
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        final granted = await iosPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      if (defaultTargetPlatform == TargetPlatform.macOS) {
        final macPlugin = _plugin
            .resolvePlatformSpecificImplementation<
              MacOSFlutterLocalNotificationsPlugin
            >();
        final granted = await macPlugin?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
        return granted ?? true;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ReminderScheduleStatus> scheduleDailyReviewReminder({
    required String time,
    required int dueCount,
    DateTime? now,
  }) async {
    final granted = await _requestPermission();
    if (!granted) {
      await cancelDailyReminder();
      return ReminderScheduleStatus.permissionDenied;
    }

    final parsed = parseReminderTime(time);
    final refNow = tz.TZDateTime.from(now ?? DateTime.now(), tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      refNow.year,
      refNow.month,
      refNow.day,
      parsed.hour,
      parsed.minute,
    );
    if (!scheduled.isAfter(refNow)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'Daily reminders for due CodeRecall reviews',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(),
      macOS: DarwinNotificationDetails(),
    );

    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: 'CodeRecall Daily Review',
      body: formatDueReminderBody(dueCount),
      scheduledDate: scheduled,
      notificationDetails: details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );

    return ReminderScheduleStatus.scheduled;
  }

  @override
  Future<void> cancelDailyReminder() async {
    try {
      await _ensureInitialized();
      await _plugin.cancel(id: _dailyReminderId);
    } catch (_) {
      // Ignore cancellation errors on unsupported platforms/tests.
    }
  }
}
