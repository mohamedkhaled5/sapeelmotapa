import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/core/session_teardown.dart';
import 'package:seba/features/auth/logout_sequence.dart';
import 'package:seba/features/notifications/class_reminder_notification_service.dart';
import 'package:seba/features/auth/auth_dependencies.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/features/auth/domain/exceptions/authentication_exception.dart';
import 'package:seba/model/user_model.dart';
import 'dart:io';

import 'package:flutter/widgets.dart';

export 'package:seba/features/auth/domain/exceptions/email_verification_required_exception.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // uploadProfileImage=====================
  /// رفع صورة شخصية جديدة للمستخدم وتحديث رابطها في Firestore و FirebaseAuth
  /// رفع صورة شخصية جديدة للمستخدم وتحديث رابطها في Firestore و FirebaseAuth
  /// ضغط الصورة وتحويلها إلى Base64 ثم حفظها في Firestore مباشرة
  /// ضغط الصورة وتحويلها إلى Base64 ثم حفظها في Firestore مباشرة
  Future<String> updateProfileImage(File imageFile) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('المستخدم غير مسجل دخول');
    return AuthDependencies.updateProfileImage(uid: uid, imageFile: imageFile);
  }

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  bool get isLoggedIn => _auth.currentUser != null;

  // ================== تسجيل حساب مدرس (إيميل/باسورد) ==================
  Future<UserModel> registerTeacher({
    required String name,
    required String email,
    required String password,
  }) async {
    final user = await AuthDependencies.registerTeacher(
      name: name,
      email: email,
      password: password,
    );
    return UserModel(
      uid: user.uid,
      name: user.name,
      email: user.email,
      role: user.role,
      inviteCode: user.inviteCode,
    );
  }

  // ================== تسجيل حساب مساعد (إيميل/باسورد) ==================
  Future<UserModel> registerAssistant({
    required String name,
    required String email,
    required String password,
    required String inviteCode,
  }) async {
    final RegisteredUser user;
    try {
      user = await AuthDependencies.registerAssistant(
        name: name,
        email: email,
        password: password,
        inviteCode: inviteCode,
      );
    } on FirebaseAuthException catch (error) {
      throw AuthenticationException.fromAuthCode(error.code);
    }
    return UserModel(
      uid: user.uid,
      name: user.name,
      email: user.email,
      role: user.role,
      teacherId: user.teacherId,
      status: user.status,
      permissions: user.permissions,
    );
  }

  Future<void> login({required String email, required String password}) async {
    return AuthDependencies.login(email: email, password: password);
  }

  Future<void> resendVerificationEmail({
    required String email,
    required String password,
  }) async {
    return AuthDependencies.resendVerificationEmail(
      email: email,
      password: password,
    );
  }

  /// تسجيل الدخول عبر جوجل - متاح للمدرسين فقط. أي مستخدم جوجل جديد
  /// بينشئله التطبيق تلقائيًا حساب "مدرس" (بكود دعوة خاص بيه)، لأن
  /// المساعد لازم يسجل بالإيميل وكلمة المرور فقط عشان يقدر يدخل كود
  /// المدرس أثناء التسجيل - جوجل مفيهوش خطوة زي دي.
  Future<void> signInWithGoogle() async {
    return AuthDependencies.signInWithGoogle();
  }

  Future<void> resetPassword(String email) async {
    return AuthDependencies.resetPassword(email);
  }

  /// الخروج بالترتيب الصح: الشجرة اللي فيها ستريمات Firestore بتتشال
  /// وستريم التذكيرات بيتقفل، وبعدها بس بيانات الاعتماد بتتمسح. من غير
  /// الترتيب ده، الستريمات بتفضل مفتوحة وقت مسح الاعتماد، والسيرفر
  /// بيرفضها بـ permission-denied.
  Future<void> logout() async {
    await LogoutSequence(
      unmountUi: _unmountAuthenticatedUi,
      stopListeners: () async {
        try {
          await ClassReminderNotificationService.instance.stop();
        } catch (_) {
          // إيقاف التذكيرات مش شرط لنجاح الخروج.
        }
      },
      signOut: () => _auth.signOut(),
      clearSession: AppSession.clear,
      signOutGoogle: () => AuthDependencies.signOutGoogle(),
    ).run();
  }

  /// بتعرض شاشة الخروج بدل الشجرة، وبتستنى إطار واحد عشان الشجرة تتشال
  /// فعلاً (وكل ستريم بيتقفل مع الـ dispose) قبل ما نمسح الاعتماد.
  Future<void> _unmountAuthenticatedUi() async {
    SessionTeardown.begin();
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<UserModel?> fetchUserData(String uid) async {
    final user = await AuthDependencies.fetchUserProfile(uid);
    return user == null ? null : _toUserModel(user);
  }

  Stream<UserModel?> watchUserData(String uid) {
    return AuthDependencies.watchUserProfile(
      uid,
    ).map((user) => user == null ? null : _toUserModel(user));
  }

  Stream<bool> watchUserExists(String uid) {
    return AuthDependencies.watchUserExists(uid);
  }

  UserModel _toUserModel(RegisteredUser user) {
    return UserModel(
      uid: user.uid,
      name: user.name,
      email: user.email,
      role: user.role,
      createdAt: user.createdAt,
      inviteCode: user.inviteCode,
      teacherId: user.teacherId,
      status: user.status,
      permissions: user.permissions,
    );
  }

  /// بترجع كود الدعوة الخاص بمدرس معين. بتغطي 3 حالات:
  /// 1) حساب قديم مفيهوش كود خالص -> تولّد كود جديد كامل.
  /// 2) حساب عنده كود في users لكن مفيش مستند مطابق في inviteCodes
  ///    (حسابات اتعملت قبل إضافة مجموعة inviteCodes) -> تكمّل المستند
  ///    الناقص بدل ما تولّد كود جديد بالغلط (Migration ذاتي).
  /// 3) حساب متظبط بالكامل -> ترجع الكود زي ما هو.
  Future<String> ensureInviteCode(String teacherUid) async {
    return AuthDependencies.ensureInviteCode(teacherUid);
  }

  // ================== إدارة المساعدين (المدرس فقط) ==================
  Stream<List<RegisteredUser>> pendingAssistantsStream(String teacherId) {
    return AuthDependencies.watchPendingAssistants(teacherId);
  }

  Stream<List<RegisteredUser>> approvedAssistantsStream(String teacherId) {
    return AuthDependencies.watchApprovedAssistants(teacherId);
  }

  /// عند القبول، بنعيد ضبط الصلاحيات للقيم الافتراضية الآمنة صراحة -
  /// حتى لو المساعد حاول (بتلاعب مباشر في الطلب مش عبر الواجهة) يسجّل
  /// نفسه بصلاحيات مرفوعة، القبول بيصفّرها تلقائيًا. المدرس بعد كده
  /// يقدر يرفعها يدويًا من شاشة تعديل الصلاحيات لو حابب.
  // في auth_service.dart عند موافقة المدرس على طلب المساعد
  Future<void> approveAssistant(String assistantUid, String teacherUid) async {
    await AuthDependencies.approveAssistant(
      assistantUid: assistantUid,
      teacherUid: teacherUid,
      bypassAssistantLimit: AppSession.isAdmin,
    );
  }

  Future<void> rejectAssistant(String assistantUid) async {
    return AuthDependencies.rejectAssistant(assistantUid);
  }

  /// إزالة مساعد من فريق المدرس. بنحط status = 'removed' بوضوح (مش
  /// بنمسحها خالص)، عشان المساعد يوصله واضح إنه اتشال ومحتاج يبعت طلب
  /// جديد، بدل ما تفضل الحالة null وتتفسر غلط كـ "لسه في الانتظار".
  Future<void> removeAssistant(String assistantUid) async {
    return AuthDependencies.removeAssistant(assistantUid);
  }

  /// يُستخدم لما مساعد مرفوض أو مُزال يحب يبعت طلب انضمام جديد بكود
  /// (لنفس المدرس أو لمدرس تاني) من غير ما يحتاج يعمل حساب جديد.
  Future<void> resubmitJoinRequest({required String inviteCode}) async {
    final uid = _auth.currentUser!.uid;
    return AuthDependencies.resubmitJoinRequest(
      uid: uid,
      inviteCode: inviteCode,
    );
  }

  Future<void> updateAssistantPermissions(
    String assistantUid,
    Map<String, bool> permissions,
  ) async {
    return AuthDependencies.updateAssistantPermissions(
      assistantUid,
      permissions,
    );
  }

  /// إلغاء ارتباط المساعد بالمدرس الحالي وتحويل حالته إلى removed ليتمكن من إدخال كود جديد
  Future<void> unlinkFromTeacher() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    return AuthDependencies.unlinkFromTeacher(uid);
  }
}
