import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/features/assistant/assistant_status_screen.dart';
import 'package:seba/features/auth/auth_destination.dart';
import 'package:seba/features/auth/auth_service.dart';
import 'package:seba/features/auth/role_setup_screen.dart';
import 'package:seba/features/auth/email_verification_screen.dart';
import 'package:seba/features/auth/login_screen.dart';
import 'package:seba/features/notifications/class_reminder_notification_service.dart';
import 'package:seba/features/notifications/push_notification_service.dart';
import 'package:seba/features/subscription/presentation/guards/subscription_guard.dart';
import 'package:seba/model/user_model.dart';
import 'package:seba/screens/home/home_page_screen.dart';
import 'package:seba/features/parent/screens/parent_home_screen.dart';

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  static const _userDocTimeoutSeconds = 10;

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
          unawaited(
            ClassReminderNotificationService.instance.stop().catchError((
              Object error,
              StackTrace stackTrace,
            ) {
              debugPrint('تعذر إيقاف تذكيرات الحصص: $error');
            }),
          );
          return const LoginScreen();
        }

        if (user.providerData.any((provider) => provider.providerId == 'password') &&
            !user.emailVerified) {
          return _UnverifiedAccountRouter(
            userId: user.uid,
            authService: authService,
          );
        }

        return _UserDocWatcher(
          userId: user.uid,
          authService: authService,
          isGoogleUser: user.providerData.any(
            (provider) => provider.providerId == 'google.com',
          ),
        );
      },
    );
  }
}

/// Keeps the existing email-verification gate while allowing parent accounts
/// to use the app's parent role flow.
class _UnverifiedAccountRouter extends StatelessWidget {
  const _UnverifiedAccountRouter({required this.userId, required this.authService});

  final String userId;
  final AuthService authService;

  @override
  Widget build(BuildContext context) => StreamBuilder<UserModel?>(
    stream: authService.watchUserData(userId),
    builder: (context, snapshot) {
      if (snapshot.hasData && snapshot.data?.role == 'parent') {
        return _UserDocWatcher(
          userId: userId,
          authService: authService,
          isGoogleUser: false,
        );
      }
      return const EmailVerificationScreen();
    },
  );
}

/// Watches `users/{uid}` and gracefully handles the case when the
/// document doesn't exist (e.g. Auth account was created but the
/// Firestore write failed due to permissions / transaction abort).
/// Instead of showing an infinite spinner, it waits a few seconds
/// then asks the user to logout and retry.
class _UserDocWatcher extends StatefulWidget {
  final String userId;
  final AuthService authService;

  /// هل الحساب داخل بجوجل؟ الحساب الجديد بجوجل هو الوحيد اللي بيختار
  /// دوره من شاشة الاختيار، لأن مستنده بيبقى لسه مش موجود.
  final bool isGoogleUser;

  const _UserDocWatcher({
    required this.userId,
    required this.authService,
    required this.isGoogleUser,
  });

  @override
  State<_UserDocWatcher> createState() => _UserDocWatcherState();
}

class _UserDocWatcherState extends State<_UserDocWatcher> {
  bool _timedOut = false;
  Timer? _timer;

  /// مفتاح الجلسة اللي اتشغّلت لها الإشعارات وتذكيرات الحصص.
  String? _preparedSessionKey;

  void _prepareSession({
    required String effectiveTeacherId,
    required String role,
    dynamic permissions = const {},
  }) {
    AppSession.setSession(
      effectiveTeacherId: effectiveTeacherId,
      role: role,
      permissions: permissions,
    );

    // تشغيل الإشعارات وبدء تذكيرات الحصص كان بيتنفذ جوه build مع كل إعادة
    // بناء للشاشة. بقى مرة واحدة لكل جلسة.
    final key = '$role:$effectiveTeacherId';
    if (_preparedSessionKey == key) return;
    _preparedSessionKey = key;
    unawaited(PushNotificationService.instance.init());
    _startClassReminderNotifications();
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      const Duration(seconds: _AuthWrapperState._userDocTimeoutSeconds),
      () {
        if (mounted) setState(() => _timedOut = true);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: widget.authService.watchUserData(widget.userId),
      builder: (context, docSnapshot) {
        if (docSnapshot.hasError) {
          return _buildErrorScreen(
            title: 'حدث خطأ أثناء تحميل بيانات الحساب',
            message: 'التفاصيل: ${docSnapshot.error}',
          );
        }

        if (docSnapshot.connectionState == ConnectionState.waiting &&
            !_timedOut) {
          return _buildLoadingScreen();
        }

        final userModel = docSnapshot.data;
        final exists = docSnapshot.hasData && userModel != null;

        final destination = accountDocDestination(
          profileExists: exists,
          isGoogleUser: widget.isGoogleUser,
        );

        // حساب Google جديد لسه مالوش مستند: يختار دوره ويأكده الأول،
        // وبعدها بس يتعمل المستند. الحساب الموجود مش بيشوف الشاشة دي.
        if (destination == AccountDocDestination.roleSetup) {
          _timer?.cancel();
          return RoleSetupScreen(
            onCreateProfile: (role) =>
                widget.authService.createProfileForRole(role),
            onCancel: () => widget.authService.logout(),
          );
        }

        if (!exists) {
          return _buildNoUserDocScreen();
        }

        _timer?.cancel();
        final user = userModel;

        if (user.role == 'parent') {
          AppSession.clear();
          return const ParentHomeScreen();
        }

        // ================== Admin ==================
        if (user.role == 'admin') {
          _prepareSession(effectiveTeacherId: widget.userId, role: 'admin');
          return const HomePageScreen();
        }

        // ================== Teacher ==================
        if (user.role == 'teacher') {
          _prepareSession(effectiveTeacherId: widget.userId, role: 'teacher');
          return const SubscriptionGuard(child: HomePageScreen());
        }

        // ================== Assistant ==================
        switch (user.status) {
          case 'approved':
            if (user.teacherId == null) {
              return const AssistantStatusScreen(
                kind: AssistantStatusKind.removed,
              );
            }

            _prepareSession(
              effectiveTeacherId: user.teacherId!,
              role: 'assistant',
              permissions: user.permissions,
            );

            return StreamBuilder<bool>(
              stream: widget.authService.watchUserExists(user.teacherId!),
              builder: (context, teacherDocSnapshot) {
                if (teacherDocSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return _buildLoadingScreen();
                }

                if (!teacherDocSnapshot.hasData ||
                    !teacherDocSnapshot.data!) {
                  return const AssistantStatusScreen(
                    kind: AssistantStatusKind.removed,
                  );
                }

                _prepareSession(
                  effectiveTeacherId: user.teacherId!,
                  role: 'assistant',
                  permissions: user.permissions,
                );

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
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Center(child: CircularProgressIndicator()),
          const SizedBox(height: 16),
          Text(
            'جاري تحميل بيانات الحساب...',
            style: TextStyle(color: Colors.grey[600]),
          ),
          if (_timedOut) ...[
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'يستغرق التحميل وقتًا أطول من المتوقع...',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.orange, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorScreen({required String title, String? message}) {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 80, color: Colors.redAccent),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            if (message != null) ...[
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ],
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: () => widget.authService.logout(),
              icon: const Icon(Icons.logout),
              label: const Text('تسجيل الخروج وإعادة المحاولة'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoUserDocScreen() {
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 90,
              color: Colors.orangeAccent,
            ),
            const SizedBox(height: 22),
            const Text(
              'لم يتم إنشاء بيانات الحساب بالكامل',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            const Text(
              'يبدو أن عملية التسجيل انقطعت في منتصفها، أو أن هناك مشكلة في صلاحيات قاعدة البيانات.\n\n'
              'يرجى تسجيل الخروج ثم إعادة إنشاء الحساب من البداية.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14, height: 1.6),
            ),
            const SizedBox(height: 8),
            Text(
              'معرف الحساب: ${widget.userId}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.grey,
                fontSize: 12,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () => widget.authService.logout(),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 14,
                ),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('تسجيل الخروج'),
            ),
            const SizedBox(height: 12),
            TextButton.icon(
              onPressed: () {
                setState(() => _timedOut = false);
                _timer = Timer(
                  const Duration(
                    seconds: _AuthWrapperState._userDocTimeoutSeconds,
                  ),
                  () {
                    if (mounted) setState(() => _timedOut = true);
                  },
                );
              },
              icon: const Icon(Icons.refresh),
              label: const Text('الانتظار قليلاً آخر'),
            ),
          ],
        ),
      ),
    );
  }
}

void _startClassReminderNotifications() {
  unawaited(
    ClassReminderNotificationService.instance.start().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      debugPrint('تعذر بدء تذكيرات الحصص: $error');
    }),
  );
}
