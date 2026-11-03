import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/subscription/presentation/screens/subscription_expired_screen.dart';
import 'package:seba/features/subscription/subscription_dependencies.dart';
import 'package:seba/screens/home/group_screens/groups_display_screen.dart';

class HomePageScreen extends StatefulWidget {
  const HomePageScreen({super.key});

  @override
  State<HomePageScreen> createState() => _HomePageScreenState();
}

class _HomePageScreenState extends State<HomePageScreen> {
  Timer? _subscriptionTimer;
  final _subscriptionService = SubscriptionDependencies.createService();

  @override
  void initState() {
    super.initState();
    _startSubscriptionCheck();
  }

  void _startSubscriptionCheck() {
    // يفحص حالة الاشتراك كل 5 ثواني
    _subscriptionTimer = Timer.periodic(const Duration(seconds: 5), (
      timer,
    ) async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      try {
        final subscription = await _subscriptionService.getSubscription(
          user.uid,
        );
        if (subscription != null && !subscription.isValid) {
          timer.cancel();

          if (mounted) {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (context) => const SubscriptionExpiredScreen(),
              ),
              (route) => false,
            );
          }
        }
      } catch (e) {
        debugPrint("Error checking subscription: $e");
      }
    });
  }

  @override
  void dispose() {
    // ⚠️ مهم جداً إلغاء الـ Timer عند الخروج من الصفحة
    _subscriptionTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const GroupsDisplayScreen();
  }
}
// import 'package:flutter/material.dart';
// import 'package:seba/screens/home/group_screens/groups_display_screen.dart';

// /// الصفحة الرئيسية للتطبيق. لا تحتوي على Scaffold خاص بها لتفادي ظهور
// /// AppBar مزدوج، لأن GroupsDisplayScreen تحتها لها Scaffold وAppBar
// /// وأزرار (FAB) خاصة بها بالفعل، بما فيها زرار "إضافة طالب" العام.
// class HomePageScreen extends StatelessWidget {
//   const HomePageScreen({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return const GroupsDisplayScreen();
//   }
// }
