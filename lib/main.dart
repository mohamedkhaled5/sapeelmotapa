import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:seba/core/sign_out_teardown.dart';
import 'package:seba/firebase_options.dart';
import 'package:seba/features/auth/auth_wrapper.dart';
import 'package:seba/features/notifications/push_notification_service.dart';
import 'package:intl/date_symbol_data_local.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await PushNotificationService.instance.saveReceivedMessage(message);
}

void main() {
  // الـ zone بيمسك الأخطاء اللي ملهاش مستمع، زي ستريم Firestore اللي
  // بيتقفل بعد تسجيل الخروج. غير كده الخطأ بيطبع كـ Unhandled Exception
  // كل مرة المستخدم يسجّل خروج.
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await initializeDateFormatting('ar');

      // await NotificationService.init();
      runApp(const SebaApp());
    },
    (error, stackTrace) {
      var sessionAlive = true;
      try {
        sessionAlive = FirebaseAuth.instance.currentUser != null;
      } catch (_) {
        // Firebase لسه ما اتهيأش: نعتبر الجلسة قايمة عشان الخطأ ما يتخفيش.
      }
      if (isSignOutTeardownError(error, sessionAlive: sessionAlive)) {
        debugPrint('اتجاهل خطأ صلاحية بعد تسجيل الخروج: $error');
        return;
      }
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'seba',
        ),
      );
    },
  );
}

class SebaApp extends StatelessWidget {
  const SebaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'سبيل',
      scaffoldMessengerKey: pushNotificationScaffoldMessengerKey,
      theme: ThemeData(
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
        fontFamily: 'cairo',
      ),
      // AuthWrapper هي من تقرر وجهة المستخدم (Login أم Home)
      home: const AuthWrapper(),
    );
  }
}
