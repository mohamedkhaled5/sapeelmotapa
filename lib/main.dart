import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:seba/firebase_options.dart';
import 'package:seba/features/auth/auth_wrapper.dart';
import 'package:seba/features/notifications/push_notification_service.dart';
import 'package:intl/date_symbol_data_local.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await PushNotificationService.instance.saveReceivedMessage(message);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  await initializeDateFormatting('ar');

  // await NotificationService.init();
  runApp(const SebaApp());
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
