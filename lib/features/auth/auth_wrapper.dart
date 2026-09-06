import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/features/assistant/assistant_status_screen.dart';
import 'package:seba/features/auth/auth_service.dart';
import 'package:seba/features/auth/login_screen.dart';
import 'package:seba/features/subscription/presentation/guards/subscription_guard.dart';
import 'package:seba/model/user_model.dart';
import 'package:seba/screens/home/home_page_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();

    return StreamBuilder<User?>(
      stream: authService.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final user = authSnapshot.data;
        if (user == null) {
          AppSession.clear();
          return const LoginScreen();
        }

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, docSnapshot) {
            if (docSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (docSnapshot.hasError) {
              return Scaffold(
                body: Center(
                  child: Text(
                    "حدث خطأ في تحميل بيانات الحساب: ${docSnapshot.error}",
                  ),
                ),
              );
            }

            if (!docSnapshot.hasData || !docSnapshot.data!.exists) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            final userModel = UserModel.fromFirestore(docSnapshot.data!);

            // ================== Admin ==================
            if (userModel.role == 'admin') {
              AppSession.setSession(
                effectiveTeacherId: user.uid,
                role: 'admin',
              );

              return const HomePageScreen();
            }

            // ================== Teacher ==================
            if (userModel.role == 'teacher') {
              AppSession.setSession(
                effectiveTeacherId: user.uid,
                role: 'teacher',
              );

              return const SubscriptionGuard(child: HomePageScreen());
            }

            // ================== Assistant ==================
            switch (userModel.status) {
              case 'approved':
                if (userModel.teacherId == null) {
                  return const AssistantStatusScreen(
                    kind: AssistantStatusKind.removed,
                  );
                }

                // ✅ تحديث الجلسة بالبيانات الجديدة
                AppSession.setSession(
                  effectiveTeacherId: userModel.teacherId!,
                  role: 'assistant',
                  permissions: userModel.permissions,
                );

                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(userModel.teacherId)
                      .snapshots(),
                  builder: (context, teacherDocSnapshot) {
                    if (teacherDocSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Scaffold(
                        body: Center(child: CircularProgressIndicator()),
                      );
                    }

                    // إذا كان حساب المدرس غير موجود أصلاً
                    if (!teacherDocSnapshot.hasData ||
                        !teacherDocSnapshot.data!.exists) {
                      return const AssistantStatusScreen(
                        kind: AssistantStatusKind.removed,
                      );
                    }

                    // 🟢 ضبط الجلسة للمساعد
                    AppSession.setSession(
                      effectiveTeacherId: userModel.teacherId!,
                      role: 'assistant',
                      permissions: userModel.permissions,
                    );

                    // تغليف HomePageScreen بـ SubscriptionGuard ليتولى فحص اشتراك المدرس تلقائياً
                    return const SubscriptionGuard(child: HomePageScreen());
                  },
                );

              case 'pending':
                return const AssistantStatusScreen(
                  kind: AssistantStatusKind.pending,
                );

              case 'rejected':
                return const AssistantStatusScreen(
                  kind: AssistantStatusKind.rejected,
                );

              default:
                return const AssistantStatusScreen(
                  kind: AssistantStatusKind.removed,
                );
            }
          },
        );
      },
    );
  }
}
