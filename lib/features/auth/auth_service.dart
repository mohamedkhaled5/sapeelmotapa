import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/features/auth/auth_dependencies.dart';
import 'package:seba/features/auth/domain/entities/registered_user.dart';
import 'package:seba/model/user_model.dart';
import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';

export 'package:seba/features/auth/domain/exceptions/email_verification_required_exception.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // uploadProfileImage=====================
  /// رفع صورة شخصية جديدة للمستخدم وتحديث رابطها في Firestore و FirebaseAuth
  /// رفع صورة شخصية جديدة للمستخدم وتحديث رابطها في Firestore و FirebaseAuth
  /// ضغط الصورة وتحويلها إلى Base64 ثم حفظها في Firestore مباشرة
  /// ضغط الصورة وتحويلها إلى Base64 ثم حفظها في Firestore مباشرة
  Future<String> updateProfileImage(File imageFile) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('المستخدم غير مسجل دخول');

    try {
      // 1. ضغط الصورة
      final compressedBytes = await FlutterImageCompress.compressWithFile(
        imageFile.absolute.path,
        minWidth: 200,
        minHeight: 200,
        quality: 50,
      );

      if (compressedBytes == null) {
        throw Exception('فشل في ضغط الصورة');
      }

      // 2. تحويل الـ Bytes إلى Base64 String
      final String base64Image =
          'data:image/jpeg;base64,${base64Encode(compressedBytes)}';

      // 3. التحديث في Firestore فقط (وهو المرجع الأساسي للتطبيق)
      await _usersCollection.doc(uid).update({'photoUrl': base64Image});

      // ❌ تم إلغاء updatePhotoURL لتجنب تجاوز حد الأحرف في FirebaseAuth

      return base64Image;
    } catch (e) {
      print('خطأ في تحويل وحفظ الصورة: $e');
      rethrow;
    }
  }

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  bool get isLoggedIn => _auth.currentUser != null;

  CollectionReference<Map<String, dynamic>> get _usersCollection =>
      _firestore.collection('users');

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
    final user = await AuthDependencies.registerAssistant(
      name: name,
      email: email,
      password: password,
      inviteCode: inviteCode,
    );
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

  Future<void> logout() async {
    await _auth.signOut();
    AppSession.clear();

    try {
      await AuthDependencies.signOutGoogle();
    } catch (_) {
      // تجاهل: المستخدم أصلاً خرج من Firebase بنجاح، وده الأهم.
    }
  }

  Future<UserModel?> fetchUserData(String uid) async {
    final doc = await _usersCollection.doc(uid).get();
    if (!doc.exists) return null;

    final user = UserModel.fromFirestore(doc);

    // 🔹 إذا كان المستخدم مساعداً، نتحقق من اشتراك المدرس المرتبط به
    if (user.role == 'assistant' && user.teacherId != null) {
      final teacherDoc = await _usersCollection.doc(user.teacherId).get();

      if (teacherDoc.exists) {
        final teacherData = teacherDoc.data();
        final subscriptionEnd = (teacherData?['subscriptionEnd'] as Timestamp?)
            ?.toDate();

        // إذا كان اشتراك المدرس منتهياً
        if (subscriptionEnd != null &&
            subscriptionEnd.isBefore(DateTime.now())) {
          throw Exception(
            'اشتراك المدرس المرتبط بك قد انتهى. يُرجى التواصل مع المدرس لتجديد الاشتراك.',
          );
        }
      }
    }

    return user;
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
