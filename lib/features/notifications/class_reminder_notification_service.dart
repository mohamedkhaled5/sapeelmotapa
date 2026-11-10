import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/features/auth/firestore_path.dart';
import 'package:seba/features/notifications/class_reminder_schedule.dart';
import 'package:seba/model/group_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as timezone_data;
import 'package:timezone/timezone.dart' as timezone;

class ClassReminderNotificationService {
  ClassReminderNotificationService._();

  static final ClassReminderNotificationService instance =
      ClassReminderNotificationService._();

  static const int defaultReminderMinutes = 30;
  static const List<int> reminderOptions = [5, 10, 15, 30, 45, 60, 90, 120];

  static const String _channelId = 'class_reminders';
  static const String _channelName = 'تذكيرات الحصص';

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _groupsSubscription;
  Future<void>? _starting;
  Future<void> _scheduleQueue = Future<void>.value();
  SharedPreferences? _preferences;
  String? _preferencePrefix;
  String? _activeSessionKey;
  List<GroupModel> _groups = [];
  bool _enabled = true;
  int _reminderMinutes = defaultReminderMinutes;
  bool _initialized = false;
  bool _permissionGranted = false;
  Object? initializationError;
  int _sessionGeneration = 0;

  bool get enabled => _enabled;
  int get reminderMinutes => _reminderMinutes;
  bool get permissionGranted => _permissionGranted;

  Future<void> start() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    final teacherId = AppSession.effectiveTeacherId;
    if (userId == null || teacherId.isEmpty || kIsWeb) return;

    final sessionKey = '$userId:$teacherId';
    if (_activeSessionKey == sessionKey && _groupsSubscription != null) return;

    final pendingStart = _starting;
    if (pendingStart != null) {
      await pendingStart;
      if (_activeSessionKey == sessionKey && _groupsSubscription != null) {
        return;
      }
    }

    final generation = ++_sessionGeneration;
    final operation = _startForSession(
      userId,
      teacherId,
      sessionKey,
      generation,
    );
    _starting = operation;
    try {
      await operation;
    } finally {
      if (identical(_starting, operation)) _starting = null;
    }
  }

  Future<void> _startForSession(
    String userId,
    String teacherId,
    String sessionKey,
    int generation,
  ) async {
    await _groupsSubscription?.cancel();
    _groupsSubscription = null;
    _activeSessionKey = null;
    await _notifications.cancelAll();

    await _ensureInitialized();
    _preferences = await SharedPreferences.getInstance();
    _preferencePrefix = 'class_reminders_$userId';
    _enabled = _preferences!.getBool('${_preferencePrefix}_enabled') ?? true;
    final storedReminderMinutes = _preferences!.getInt(
      '${_preferencePrefix}_minutes',
    );
    _reminderMinutes = reminderOptions.contains(storedReminderMinutes)
        ? storedReminderMinutes!
        : defaultReminderMinutes;
    _permissionGranted = await requestPermission();

    if (generation != _sessionGeneration ||
        FirebaseAuth.instance.currentUser?.uid != userId ||
        AppSession.effectiveTeacherId != teacherId) {
      return;
    }

    _groupsSubscription = FirestorePaths.groups.snapshots().listen(
      (snapshot) {
        _groups = snapshot.docs
            .map((document) => GroupModel.fromFirestore(document))
            .toList();
        _queueScheduleUpdate();
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('تعذر متابعة مجموعات تذكيرات الحصص: $error');
      },
    );
    _activeSessionKey = sessionKey;
    debugPrint('بدأت تذكيرات الحصص لحساب المدرس $teacherId.');
  }

  Future<void> _ensureInitialized() async {
    if (_initialized) return;

    try {
      timezone_data.initializeTimeZones();
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      timezone.setLocalLocation(timezone.getLocation(timeZoneName));
      await _notifications.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _initialized = true;
      initializationError = null;
    } on PlatformException catch (error) {
      initializationError = error;
      debugPrint('تعذر تهيئة إشعارات الحصص: ${error.message}');
      rethrow;
    } on Exception catch (error) {
      initializationError = error;
      debugPrint('تعذر تهيئة إشعارات الحصص: $error');
      rethrow;
    }
  }

  Future<bool> requestPermission() async {
    if (!_initialized) await _ensureInitialized();
    try {
      final android = _notifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return await android.requestNotificationsPermission() ?? false;
      }

      final ios = _notifications
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      if (ios != null) {
        return await ios.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ) ??
            false;
      }
      return false;
    } on PlatformException catch (error) {
      debugPrint('تعذر طلب إذن إشعارات الحصص: ${error.message}');
      return false;
    }
  }

  Future<bool> updatePreferences({
    required bool enabled,
    required int reminderMinutes,
  }) async {
    if (!reminderOptions.contains(reminderMinutes)) {
      throw ArgumentError.value(
        reminderMinutes,
        'reminderMinutes',
        'مدة التذكير غير مدعومة',
      );
    }

    final preferences = _preferences;
    final prefix = _preferencePrefix;
    if (preferences == null || prefix == null) {
      throw StateError('خدمة تذكيرات الحصص غير مهيأة للحساب الحالي.');
    }

    _enabled = enabled;
    _reminderMinutes = reminderMinutes;
    await preferences.setBool('${prefix}_enabled', enabled);
    await preferences.setInt('${prefix}_minutes', reminderMinutes);

    if (enabled) _permissionGranted = await requestPermission();
    await _queueScheduleUpdate();
    return _permissionGranted;
  }

  Future<void> stop() async {
    _sessionGeneration++;
    await _groupsSubscription?.cancel();
    _groupsSubscription = null;
    _activeSessionKey = null;
    _groups = [];
    _preferences = null;
    _preferencePrefix = null;
    if (_initialized) await _notifications.cancelAll();
  }

  Future<void> _queueScheduleUpdate() {
    final update = _scheduleQueue.then((_) => _updateScheduledNotifications());
    _scheduleQueue = update.catchError((Object error, StackTrace stackTrace) {
      debugPrint('تعذر تحديث تذكيرات الحصص: $error');
    });
    return _scheduleQueue;
  }

  Future<void> _updateScheduledNotifications() async {
    if (!_initialized) return;
    await _notifications.cancelAll();
    if (!_enabled || !_permissionGranted) return;

    final now = DateTime.now();
    final details = NotificationDetails(
      android: const AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: 'تنبيهات قبل مواعيد حصص المجموعات',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
    );

    for (final group in _groups) {
      final groupId = group.id;
      final name = group.name?.trim();
      if (groupId == null || groupId.isEmpty || name == null || name.isEmpty) {
        continue;
      }

      for (final day in group.daysName ?? const <String>[]) {
        final weekday = ClassReminderSchedule.weekdays[day];
        if (weekday == null) continue;

        final reminderDate = ClassReminderSchedule.nextReminderDate(
          now: now,
          classWeekday: weekday,
          startTime: group.startTime,
          reminderMinutes: _reminderMinutes,
        );
        if (reminderDate == null) continue;

        final subject = group.subject?.trim();
        final body = subject == null || subject.isEmpty
            ? 'موعد حصتك بعد $_reminderMinutes دقيقة'
            : 'موعد حصتك في مادة $subject بعد $_reminderMinutes دقيقة';
        await _notifications.zonedSchedule(
          id: ClassReminderSchedule.notificationId(groupId, weekday),
          title: 'تذكير: $name',
          body: body,
          scheduledDate: timezone.TZDateTime.from(reminderDate, timezone.local),
          payload: groupId,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }
}
