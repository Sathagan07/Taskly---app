import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/task_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    try {
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );

    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.requestExactAlarmsPermission();

    _initialized = true;
  }

  Future<bool> areRemindersEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('remindersEnabled') ?? true;
  }

  Future<void> setRemindersEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remindersEnabled', enabled);
    if (!enabled) {
      await _plugin.cancelAll();
    }
  }

  Future<void> scheduleTaskReminder(TaskModel task) async {
    if (!_initialized) await init();
    if (!await areRemindersEnabled()) return;
    if (task.reminderAt == null || task.isCompleted) return;
    if (task.reminderAt!.isBefore(DateTime.now())) return;

    final notifId = task.id.hashCode & 0x7FFFFFFF;
    final scheduledDate = tz.TZDateTime.from(task.reminderAt!, tz.local);

    const androidDetails = AndroidNotificationDetails(
      'taskly_reminders',
      'Task Reminders',
      channelDescription: 'Scheduled task reminders and due-date alerts',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _plugin.zonedSchedule(
      notifId,
      'Task Reminder: ${task.title}',
      '${task.category} • Priority: ${task.priority.label}',
      scheduledDate,
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelTaskReminder(String taskId) async {
    if (!_initialized) await init();
    final notifId = taskId.hashCode & 0x7FFFFFFF;
    await _plugin.cancel(notifId);
  }

  Future<void> showInstantTestNotification() async {
    if (!_initialized) await init();
    const androidDetails = AndroidNotificationDetails(
      'taskly_reminders',
      'Task Reminders',
      channelDescription: 'Scheduled task reminders and due-date alerts',
      importance: Importance.max,
      priority: Priority.high,
    );

    await _plugin.show(
      999999,
      'Taskly Reminders Active',
      'You will receive scheduled alerts before your tasks are due!',
      const NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
