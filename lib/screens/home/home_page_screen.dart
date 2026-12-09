import 'package:flutter/material.dart';
import 'package:seba/screens/home/group_screens/groups_display_screen.dart';

class HomePageScreen extends StatefulWidget {
  const HomePageScreen({super.key});

  @override
  State<HomePageScreen> createState() => _HomePageScreenState();
}

class _HomePageScreenState extends State<HomePageScreen> {
  // فحص الاشتراك مش هنا. الشاشة دي ملفوفة في SubscriptionGuard
  // (lib/features/auth/auth_wrapper.dart) اللي بيستمع لاشتراك المدرس
  // ويعرض شاشة التجديد أول ما الاشتراك ينتهي.
  //
  // اللي كان هنا Timer.periodic كل 5 ثواني بيعمل قراءتين لـ Firestore
  // لكل مستخدم طالما الشاشة مفتوحة، والنتيجة نفسها اللي الـ guard بيعملها
  // من غير أي قراءات زيادة.

  @override
  Widget build(BuildContext context) {
    return const GroupsDisplayScreen();
  }
}

