import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:hive/hive.dart';
import 'package:risala/Notifications/saved_notification.dart';
import 'package:risala/main.dart';
import 'package:risala/models/translation.dart';
import 'package:risala/translation/translation.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationPermissionDeniedException implements Exception {
  const NotificationPermissionDeniedException();
}

class NotificationScheduleLimitException implements Exception {
  const NotificationScheduleLimitException();
}

class NotificationService {
  NotificationService._privateConstructor();

  static final NotificationService instance =
      NotificationService._privateConstructor();

  final FlutterLocalNotificationsPlugin notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String channelId = 'weekly_channel_id';
  static const int _firstManagedNotificationId = 1000000;
  static const int _maxNotificationId = 2147483647;
  static const int _iosPendingNotificationLimit = 64;

  bool _initialized = false;

  /// ================= INIT =================
  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));
    } catch (error) {
      debugPrint(
          'Could not read device timezone; using Africa/Tripoli: $error');
      tz.setLocalLocation(tz.getLocation('Africa/Tripoli'));
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestSoundPermission: false,
      requestBadgePermission: false,
      requestAlertPermission: false,
    );

    await notificationsPlugin.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      ),
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidPlugin != null) {
        const channel = AndroidNotificationChannel(
          channelId,
          'Weekly Notifications',
          description: 'Weekly scheduled notifications',
          importance: Importance.max,
        );
        await androidPlugin.createNotificationChannel(channel);
      }
    }

    _initialized = true;
  }

  /// Ask only when the user creates their first reminder, not at app startup.
  Future<bool> _requestRequiredPermissions() async {
    if (Platform.isIOS) {
      final iosPlugin =
          notificationsPlugin.resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin>();
      final granted = await iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return granted != false;
    }

    if (Platform.isAndroid) {
      final androidPlugin =
          notificationsPlugin.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      if (androidPlugin == null) return false;

      final notificationsGranted =
          await androidPlugin.requestNotificationsPermission();
      if (notificationsGranted == false) return false;

      final exactAlarmsGranted =
          await androidPlugin.requestExactAlarmsPermission();
      if (exactAlarmsGranted == false) return false;
    }

    return true;
  }

  int _allocateReminderId(Box box) {
    var largestExistingId = 0;
    for (final key in box.keys) {
      if (key is int && key > largestExistingId) {
        largestExistingId = key;
      }
    }

    final candidate = largestExistingId < _firstManagedNotificationId
        ? _firstManagedNotificationId
        : largestExistingId + 8;

    if (candidate < 0 || candidate + 7 > _maxNotificationId) {
      throw StateError('No notification identifiers are available.');
    }
    return candidate;
  }

  /// ================= SCHEDULE =================
  Future<void> scheduledNotification({
    required List<int> daysOfWeek,
    required int hour,
    required int minute,
    required String title,
    required String body,
  }) async {
    if (!_initialized) await init();

    final validDays = daysOfWeek
        .toSet()
        .where((day) => day >= 1 && day <= 7)
        .toList()
      ..sort();
    if (validDays.isEmpty) {
      throw ArgumentError('At least one valid weekday is required.');
    }
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw ArgumentError('Invalid reminder time.');
    }

    final permissionsGranted = await _requestRequiredPermissions();
    if (!permissionsGranted) {
      throw const NotificationPermissionDeniedException();
    }

    final box = await Hive.openBox('saved_notifications');
    final pending = await notificationsPlugin.pendingNotificationRequests();

    // iOS accepts at most 64 pending local notification requests per app.
    // Do not silently drop or partially schedule a user's weekly reminder.
    if (Platform.isIOS &&
        pending.length + validDays.length > _iosPendingNotificationLimit) {
      throw const NotificationScheduleLimitException();
    }

    final now = tz.TZDateTime.now(tz.local);
    final mainId = _allocateReminderId(box);
    final scheduledIds = <int>[];

    try {
      for (final day in validDays) {
        var scheduledDate = tz.TZDateTime(
          tz.local,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        );

        while (scheduledDate.weekday != day || !scheduledDate.isAfter(now)) {
          scheduledDate = scheduledDate.add(const Duration(days: 1));
        }

        final systemId = mainId + day;
        await notificationsPlugin.zonedSchedule(
          id: systemId,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              channelId,
              'Weekly Notifications',
              channelDescription: 'Weekly scheduled notifications',
              importance: Importance.max,
              priority: Priority.high,
              playSound: true,
              enableVibration: true,
              category: AndroidNotificationCategory.alarm,
              visibility: NotificationVisibility.public,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
        scheduledIds.add(systemId);
      }

      final daysNames = validDays.map(_dayName).toList();
      await box.put(
        mainId,
        SavedNotification(
          id: mainId,
          title: title,
          body: body,
          hour: hour,
          minute: minute,
          days: daysNames,
        ).toMap(),
      );
    } catch (_) {
      // Roll back any partial schedule so the saved reminder stays all-or-none.
      for (final id in scheduledIds) {
        await notificationsPlugin.cancel(id: id);
      }
      rethrow;
    }
  }

  /// ================= CANCEL =================
  Future<void> cancelAllNotifications() async {
    await notificationsPlugin.cancelAll();
    final box = await Hive.openBox('saved_notifications');
    await box.clear();
  }

  Future<void> cancelNotification(int id) async {
    for (var day = 1; day <= 7; day++) {
      await notificationsPlugin.cancel(id: id + day);
    }
    final box = await Hive.openBox('saved_notifications');
    await box.delete(id);
  }

  /// ================= GET =================
  Future<List<SavedNotification>> getSavedNotifications() async {
    final box = await Hive.openBox('saved_notifications');
    return box.values
        .map((value) => SavedNotification.fromMap(value as Map))
        .toList();
  }

  /// ================= TRANSLATION =================
  Translation? translation;
  bool _isTranslationLoaded = false;

  Future<void> loadAllTranslations() async {
    final list =
        await loadTranslation(sharedPref.getString('selectedValue') ?? 'ar');
    if (list.isNotEmpty) {
      translation = list.first;
      _isTranslationLoaded = true;
    }
  }

  /// ================= UTILS =================
  String _dayName(int day) {
    const fallback = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];

    if (!_isTranslationLoaded || translation == null) {
      return fallback[day - 1];
    }

    switch (day) {
      case 1:
        return translation!.monday;
      case 2:
        return translation!.tuesday;
      case 3:
        return translation!.wednesday;
      case 4:
        return translation!.thursday;
      case 5:
        return translation!.friday;
      case 6:
        return translation!.saturday;
      case 7:
        return translation!.sunday;
      default:
        return '';
    }
  }
}
