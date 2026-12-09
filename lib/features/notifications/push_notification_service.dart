import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:seba/features/assistant/app_session.dart';

final GlobalKey<ScaffoldMessengerState> pushNotificationScaffoldMessengerKey =
    GlobalKey<ScaffoldMessengerState>();

class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  String? _initializedUid;
  Future<void>? _initialization;
  bool _listenersRegistered = false;

  Future<void> init() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || _initializedUid == uid) return;

    final pendingInitialization = _initialization;
    if (pendingInitialization != null) {
      await pendingInitialization;
      if (_initializedUid == uid) return;
    }

    final initialization = _initialize(uid);
    _initialization = initialization;
    try {
      await initialization;
      if (FirebaseAuth.instance.currentUser?.uid == uid) {
        _initializedUid = uid;
      }
    } finally {
      if (identical(_initialization, initialization)) {
        _initialization = null;
      }
    }
  }

  Future<String?> getToken() async {
    final token = await _messaging.getToken();
    if (token != null) return token;
    return _messaging.getToken();
  }

  Future<void> saveReceivedMessage(RemoteMessage message) async {
    final data = message.data;
    // في معالج الخلفية (التطبيق مقفول) مفيش مستخدم مسجل في الـ isolate،
    // فالإشعار كان بيتجاهل ومش بيتسجل في قائمة إشعارات التطبيق. بقى
    // بياخد uid من بيانات الرسالة نفسها لما مفيش مستخدم مسجل.
    final uid =
        FirebaseAuth.instance.currentUser?.uid ??
        (data['uid']?.toString().trim().isNotEmpty == true
            ? data['uid'].toString().trim()
            : null);
    if (uid == null) {
      debugPrint('تعذر حفظ الإشعار لعدم وجود مستخدم مسجل الدخول.');
      return;
    }

    final notification = message.notification;
    final title = notification?.title?.trim().isNotEmpty == true
        ? notification!.title!.trim()
        : (data['title']?.toString().trim().isNotEmpty == true
              ? data['title'].toString().trim()
              : 'إشعار جديد');
    final body = notification?.body?.trim().isNotEmpty == true
        ? notification!.body!.trim()
        : data['body']?.toString().trim() ?? '';
    final messageId = message.messageId;
    final notificationId = messageId == null || messageId.isEmpty
        ? null
        : messageId.replaceAll('/', '_');

    try {
      final notifications = FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('notifications');
      final document = notificationId == null
          ? notifications.doc()
          : notifications.doc(notificationId);

      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final existingNotification = await transaction.get(document);
        if (existingNotification.exists) return;

        transaction.set(document, {
          'title': title,
          'body': body,
          'data': data,
          'messageId': messageId,
          'receivedAt': FieldValue.serverTimestamp(),
          'sentAt': message.sentTime == null
              ? null
              : Timestamp.fromDate(message.sentTime!),
          'read': false,
        });
      });
    } on FirebaseException catch (error) {
      debugPrint('تعذر حفظ الإشعار في Firestore: ${error.message}');
    }
  }

  Future<void> _initialize(String uid) async {
    try {
      await _messaging.requestPermission();
    } on FirebaseException catch (error) {
      debugPrint('تعذر طلب إذن الإشعارات: ${error.message}');
    } on PlatformException catch (error) {
      debugPrint('تعذر طلب إذن الإشعارات: ${error.message}');
    }

    _registerListeners();

    try {
      final token = await getToken();
      if (token != null) {
        await _saveToken(uid, token);
      } else {
        debugPrint('لم يتمكن Firebase Messaging من توفير رمز للجهاز.');
      }
    } on FirebaseException catch (error) {
      debugPrint('تعذر الحصول على رمز FCM: ${error.message}');
    } on PlatformException catch (error) {
      debugPrint('تعذر الحصول على رمز FCM: ${error.message}');
    }

    try {
      final initialMessage = await _messaging.getInitialMessage();
      if (initialMessage != null) {
        debugPrint('Notification tapped (terminated): ${initialMessage.data}');
        await saveReceivedMessage(initialMessage);
        // TODO: Navigate based on initialMessage.data['screen'] later.
      }
    } on FirebaseException catch (error) {
      debugPrint('تعذرت معالجة الإشعار الأولي: ${error.message}');
    } on PlatformException catch (error) {
      debugPrint('تعذرت معالجة الإشعار الأولي: ${error.message}');
    }
  }

  void _registerListeners() {
    if (_listenersRegistered) return;
    _listenersRegistered = true;

    FirebaseAuth.instance.authStateChanges().listen(
      (user) {
        if (user == null) _initializedUid = null;
      },
      onError: (Object error) {
        debugPrint('حدث خطأ أثناء متابعة حالة تسجيل الدخول: $error');
      },
    );

    _messaging.onTokenRefresh.listen(
      (token) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) unawaited(_saveToken(uid, token));
      },
      onError: (Object error) {
        debugPrint('حدث خطأ أثناء تحديث رمز FCM: $error');
      },
    );

    FirebaseMessaging.onMessage.listen(
      (message) {
        unawaited(saveReceivedMessage(message));
        _showForegroundNotification(message);
      },
      onError: (Object error) {
        debugPrint('حدث خطأ أثناء استقبال إشعار في المقدمة: $error');
      },
    );

    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) {
        debugPrint('Notification tapped (background): ${message.data}');
        unawaited(saveReceivedMessage(message));
        // TODO: Navigate based on message.data['screen'] later.
      },
      onError: (Object error) {
        debugPrint('حدث خطأ أثناء فتح الإشعار: $error');
      },
    );
  }

  Future<void> _saveToken(String uid, String token) async {
    if (FirebaseAuth.instance.currentUser?.uid != uid) return;
    final role = AppSession.role;
    const allowedRoles = {'teacher', 'assistant', 'admin'};

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('fcmTokens')
          .doc(token)
          .set({
            'token': token,
            'platform': 'android',
            'role': role != null && allowedRoles.contains(role)
                ? role
                : 'unknown',
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } on FirebaseException catch (error) {
      debugPrint('تعذر حفظ رمز FCM في Firestore: ${error.message}');
    }
  }

  void _showForegroundNotification(RemoteMessage message) {
    final title = message.notification?.title?.trim() ?? '';
    final body = message.notification?.body?.trim() ?? '';
    final text = [title, body].where((part) => part.isNotEmpty).join('\n');
    if (text.isEmpty) return;

    pushNotificationScaffoldMessengerKey.currentState?.showSnackBar(
      SnackBar(
        content: Text(text, style: const TextStyle(fontFamily: 'cairo')),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(
          label: 'إغلاق',
          textColor: Colors.white,
          onPressed: () {},
        ),
      ),
    );
  }
}
