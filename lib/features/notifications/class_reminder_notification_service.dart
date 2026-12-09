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

  static const Map<String, String> soundOptions = {
    'default': 'نغمة الجهاز الافتراضية',
    'silent': 'بدون صوت',
  };

  static const String _channelIdPrefix = 'class_reminders_';
  static const String _channelName = 'تذكيرات الحصص';
  static const MethodChannel _soundChannel = MethodChannel(
    'com.example.seba/notification_sounds',
  );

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
  String _notificationSound = 'default';
  String _notificationSoundTitle = 'نغمة الجهاز الافتراضية';
  bool _initialized = false;
  bool _permissionGranted = false;
  Object? initializationError;
  int _sessionGeneration = 0;

  /// الإشعارات المحلية اللي الخدمة دي جدولتها. بنلغي دي بس بدل cancelAll
  /// اللي بيمسح أي إشعار محلي تاني في التطبيق.
  final Set<int> _scheduledNotificationIds = <int>{};
  static const String _scheduledIdsSuffix = '_scheduled_notification_ids';

  bool get enabled => _enabled;
  int get reminderMinutes => _reminderMinutes;
  String get notificationSound => _notificationSound;
  String get notificationSoundTitle => _notificationSoundTitle;
  bool get supportsDeviceSounds =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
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

    await _ensureInitialized();
    _preferences = await SharedPreferences.getInstance();
    _preferencePrefix = 'class_reminders_$userId';
    await _cancelOwnScheduledNotifications();
    _enabled = _preferences!.getBool('${_preferencePrefix}_enabled') ?? true;
    final storedReminderMinutes = _preferences!.getInt(
      '${_preferencePrefix}_minutes',
    );
    _reminderMinutes = reminderOptions.contains(storedReminderMinutes)
        ? storedReminderMinutes!
        : defaultReminderMinutes;
    final storedSound = _preferences!.getString('${_preferencePrefix}_sound');
    _notificationSound =
        storedSound != null &&
            (soundOptions.containsKey(storedSound) ||
                storedSound.startsWith('content://'))
        ? storedSound
        : 'default';
    _notificationSoundTitle =
        soundOptions[_notificationSound] ??
        _preferences!.getString('${_preferencePrefix}_sound_title') ??
        'نغمة من الجهاز';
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
    required String notificationSound,
    String? notificationSoundTitle,
  }) async {
    if (!reminderOptions.contains(reminderMinutes)) {
      throw ArgumentError.value(
        reminderMinutes,
        'reminderMinutes',
        'مدة التذكير غير مدعومة',
      );
    }
    if (!soundOptions.containsKey(notificationSound) &&
        !notificationSound.startsWith('content://')) {
      throw ArgumentError.value(
        notificationSound,
        'notificationSound',
        'نغمة الإشعار غير مدعومة',
      );
    }

    final preferences = _preferences;
    final prefix = _preferencePrefix;
    if (preferences == null || prefix == null) {
      throw StateError('خدمة تذكيرات الحصص غير مهيأة للحساب الحالي.');
    }

    _enabled = enabled;
    _reminderMinutes = reminderMinutes;
    _notificationSound = notificationSound;
    _notificationSoundTitle =
        notificationSoundTitle ??
        soundOptions[notificationSound] ??
        'نغمة من الجهاز';
    await preferences.setBool('${prefix}_enabled', enabled);
    await preferences.setInt('${prefix}_minutes', reminderMinutes);
    await preferences.setString('${prefix}_sound', notificationSound);
    await preferences.setString(
      '${prefix}_sound_title',
      _notificationSoundTitle,
    );

    if (enabled) _permissionGranted = await requestPermission();
    await _queueScheduleUpdate();
    return _permissionGranted;
  }

  Future<Map<String, String>?> pickDeviceSound() async {
    if (!supportsDeviceSounds) return null;
    final selected = await _soundChannel
        .invokeMapMethod<String, String>('pickNotificationSound', {
          if (_notificationSound.startsWith('content://'))
            'currentUri': _notificationSound,
        });
    if (selected == null) return null;

    final sound = selected['sound'];
    final title = selected['title'];
    if (sound == null || title == null) {
      throw StateError('اختيار نغمة الجهاز لم يُرجع بيانات صالحة.');
    }
    return {'sound': sound, 'title': title};
  }

  Future<void> stop() async {
    _sessionGeneration++;
    await _groupsSubscription?.cancel();
    _groupsSubscription = null;
    _activeSessionKey = null;
    _groups = [];
    if (_initialized) await _cancelOwnScheduledNotifications();
    _preferences = null;
    _preferencePrefix = null;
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
    await _cancelOwnScheduledNotifications();
    if (!_enabled || !_permissionGranted) return;

    final now = DateTime.now();
    final deviceSound = _notificationSound.startsWith('content://');
    final usesSound = _notificationSound != 'silent';
    final soundHash = _notificationSound.codeUnits.fold<int>(
      0x811c9dc5,
      (hash, unit) => ((hash ^ unit) * 0x01000193) & 0x7fffffff,
    );
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        '$_channelIdPrefix${soundHash.toRadixString(16)}',
        _channelName,
        channelDescription: 'تنبيهات قبل مواعيد حصص المجموعات',
        importance: Importance.high,
        priority: Priority.high,
        playSound: usesSound,
        sound: deviceSound
            ? UriAndroidNotificationSound(_notificationSound)
            : null,
      ),
      iOS: DarwinNotificationDetails(presentSound: usesSound),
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
        final notificationId = ClassReminderSchedule.notificationId(
          groupId,
          weekday,
        );
        await _notifications.zonedSchedule(
          id: notificationId,
          title: 'تذكير: $name',
          body: body,
          scheduledDate: timezone.TZDateTime.from(reminderDate, timezone.local),
          payload: groupId,
          matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
        _scheduledNotificationIds.add(notificationId);
      }
    }

    await _persistScheduledNotificationIds();
  }

  String get _scheduledIdsKey =>
      '${_preferencePrefix ?? 'class_reminders'}$_scheduledIdsSuffix';

  /// بتلغي إشعارات الخدمة دي بس (المحفوظة من الجلسات السابقة واللي في
  /// الذاكرة)، وتسيب أي إشعار محلي تاني في التطبيق في حاله.
  Future<void> _cancelOwnScheduledNotifications() async {
    final stored =
        _preferences?.getStringList(_scheduledIdsKey) ?? const <String>[];
    for (final raw in stored) {
      final id = int.tryParse(raw);
      if (id != null) await _notifications.cancel(id: id);
    }
    for (final id in _scheduledNotificationIds) {
      await _notifications.cancel(id: id);
    }
    _scheduledNotificationIds.clear();
    await _preferences?.remove(_scheduledIdsKey);
  }

  Future<void> _persistScheduledNotificationIds() async {
    final preferences = _preferences;
    if (preferences == null) return;
    await preferences.setStringList(
      _scheduledIdsKey,
      _scheduledNotificationIds.map((id) => id.toString()).toList(),
    );
  }
}
