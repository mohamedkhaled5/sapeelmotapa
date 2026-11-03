import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/subscription/data/models/subscription_code_mapper.dart';
import 'package:seba/features/subscription/data/models/subscription_model_mapper.dart';
import 'package:seba/features/subscription/domain/exceptions/subscription_data_exception.dart';
import 'package:seba/features/subscription/domain/models/subscription_account.dart';
import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_user.dart';
import 'package:seba/features/subscription/domain/repositories/subscription_repository.dart'
    as domain;

class SubscriptionRepository implements domain.SubscriptionRepository {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  SubscriptionRepository({FirebaseFirestore? firestore, FirebaseAuth? auth})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;

  /// دالة توليد نص عشوائي قوي للأكواد (مثل: SB-9X2K4P)
  @override
  String generateRandomCode({int length = 6}) {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // بدون حروف متشابهة
    final rand = Random();
    final randomString = List.generate(
      length,
      (_) => chars[rand.nextInt(chars.length)],
    ).join();
    return 'SAPEEL-$randomString';
  }

  /// إنشاء كود اشتراك جديد في Firestore (خاص بالأدمن)
  @override
  Future<void> createSubscriptionCode({
    required String code,
    required int durationDays,
    required String plan,
    required int maxAssistants,
  }) async {
    final cleanCode = code.trim().toUpperCase();

    await _firestore.collection('subscription_codes').doc(cleanCode).set({
      'code': cleanCode,
      'durationDays': durationDays,
      'plan': plan,
      'maxAssistants': maxAssistants,
      'used': false,
      'usedAt': null,
      'usedBy': null,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// تفعيل الكود وحفظ بيانات الاشتراك والمساعدين المسموح بهم على حساب
  /// المدرس عند التسجيل لأول مرة.
  ///
  /// ⚠️ لازم تبقى Transaction وليس batch: الـ batch بيكتب من غير أي
  /// فحص شرطي وقت الكتابة، فلو اتنين مستخدمين حاولوا يسجّلوا بنفس
  /// الكود في نفس اللحظة، الاتنين كانوا هينجحوا ويتفعّلهم اشتراك كامل
  /// رغم إن الكود المفروض يتستخدم مرة واحدة بس. الـ Transaction بتقرا
  /// حالة الكود *جوه* نفس العملية اللي بتكتب بيها، وFirestore بيرفض/
  /// يعيد أي Transaction بيتعارض مع واحدة تانية خلصت قبله (Optimistic
  /// Concurrency)، فمستخدم واحد بس هو اللي ينجح مهما كان التوقيت متقارب.
  ///
  /// 🛠️ تم إصلاح هذه المشاكل:
  /// 1. إزالة `SetOptions(merge: true)` عند إنشاء المستخدم — الـ merge
  ///    على مستند جديد كان بيجعل Firestore يصنفه كـ update وليس create،
  ///    وده بيعمل Permission Denied لأن قاعدة update بتسمح بحقول أقل بكثير.
  /// 2. توليد كود الدعوة (inviteCode) خارج الـ Transaction مع Retry Loop
  ///    عشان يضمن إنو فريد من النوع الأول — لأن لو ضفناه جوه الـ Transaction
  ///    واتصادف كود مكوّن قبل كده، الـ set كان بيتصنيف كـ update
  ///    و inviteCodes update قاعدتها بتاعته isAdmin بس → Permission Denied
  ///    وكل الـ Transaction بتفشل والـ users/uid ما بيتكتبش أصلاً.
  /// 3. إضافة inviteCode لمستند users/{uid} زي ما بيتعمل في registerTeacher العادي.
  @override
  Future<void> registerWithSubscriptionCode({
    required String uid,
    required String name,
    required String email,
    required SubscriptionCodeModel codeModel,
  }) async {
    final inviteCode = await _reserveUniqueInviteCode(uid);
    print('🎫 تم حجز كود الدعوة الفريد: $inviteCode للمستخدم $uid');

    final codeRef = _firestore
        .collection('subscription_codes')
        .doc(codeModel.id.isNotEmpty ? codeModel.id : codeModel.code);
    final userRef = _firestore.collection('users').doc(uid);

    final now = DateTime.now();

    await _firestore.runTransaction((transaction) async {
      print('🔒 بدء Transaction: التأكد من حالة الكود وكتابة المستخدم');

      final codeSnap = await transaction.get(codeRef);

      if (!codeSnap.exists) {
        throw Exception('كود الاشتراك غير موجود');
      }

      final codeData = codeSnap.data()!;

      if (codeData['used'] == true) {
        throw Exception(
          'عذراً، هذا الكود تم استخدامه بالفعل من قِبل مستخدم آخر',
        );
      }

      final int durationDays = (codeData['durationDays'] as num?)?.toInt() ?? 0;
      if (durationDays <= 0) {
        throw Exception('مدة الاشتراك الخاصة بهذا الكود غير صالحة');
      }

      final endDate = now.add(Duration(days: durationDays));
      final plan = codeData['plan'] as String? ?? codeModel.plan;
      final maxAssistants =
          (codeData['maxAssistants'] as num?)?.toInt() ??
          codeModel.maxAssistants;

      print(
        '📝 كتابة مستند users/$uid مع role=teacher و inviteCode=$inviteCode',
      );
      transaction.set(userRef, {
        'uid': uid,
        'name': name,
        'email': email,
        'role': 'teacher',
        'inviteCode': inviteCode,
        'redeemedCode': codeModel.id.isNotEmpty
            ? codeModel.id
            : codeModel.code.toUpperCase(),
        'maxAssistants': maxAssistants,
        'subscription': {
          'active': true,
          'plan': plan,
          'startDate': Timestamp.fromDate(now),
          'endDate': Timestamp.fromDate(endDate),
          'maxAssistants': maxAssistants,
        },
        'createdAt': FieldValue.serverTimestamp(),
      });

      print('✅ تحديث subscription_codes/${codeModel.code} إلى used=true');
      transaction.update(codeRef, {
        'used': true,
        'usedAt': FieldValue.serverTimestamp(),
        'usedBy': uid,
      });
    });

    print('🎉 نجحت عملية التسجيل بالاشتراك للمستخدم $uid');
  }

  /// يُولّد كود دعوة مكوّن من 6 حروف/أرقام ويحجزه في collection
  /// `inviteCodes` قبل ما نبدأ الـ Transaction الأساسية.
  ///
  /// مبدأ الشغل (نفس منطق AuthService): نحاول نكتب doc جديد بأكواد مختلفة
  /// لحد ما نجد كود ما لقى غيره استخدمه قبل كده. أول ما الكتابة تنجح،
  /// يبقى الكود ده محجوز خالصًا لـ teacherId ده.
  Future<String> _reserveUniqueInviteCode(String teacherId) async {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    final inviteCodesRef = _firestore.collection('inviteCodes');

    int attempts = 0;
    while (attempts < 20) {
      attempts++;
      final candidate = List.generate(
        6,
        (_) => chars[random.nextInt(chars.length)],
      ).join();

      try {
        await inviteCodesRef.doc(candidate).set({'teacherId': teacherId});
        return candidate;
      } on FirebaseException catch (e) {
        // 6 في الحالة الوحيدة اللي بنعتبرها "تكرار كود" هي Permission Denied
        // لما Rules تبيعه في inviteCodes/{code} موجود فالـ set هنا بيبقى
        // update والـ update فقط للـ admin. أي حاجة تانية نرجع إرورها.
        if (e.code == 'permission-denied') {
          print(
            '⚠️ كود الدعوة $candidate موجود بالفعل أو مرفوض من Rules – '
            'محاولة $attempts/20',
          );
          continue;
        }
        rethrow;
      }
    }

    throw Exception(
      'تعذر توليد كود دعوة فريد بعد 20 محاولة – '
      'من فضلك أعد المحاولة مرة أخرى.',
    );
  }

  /// جلب كود الاشتراك والتحقق منه
  // في subscription_repository.dart
  @override
  Future<SubscriptionCodeModel?> getSubscriptionCode(String code) async {
    final cleanCode = code.trim().toUpperCase();

    try {
      final snapshot = await _firestore
          .collection('subscription_codes')
          .doc(cleanCode)
          .get();

      if (!snapshot.exists) {
        return null;
      }

      return SubscriptionCodeMapper.fromFirestore(snapshot);
    } on FirebaseException catch (error) {
      print('❌ خطأ في getSubscriptionCode: $error');
      throw SubscriptionDataException(code: error.code, message: error.message);
    } catch (error) {
      print('❌ خطأ في getSubscriptionCode: $error');
      rethrow;
    }
  }

  @override
  Future<SubscriptionAccount?> getCurrentAccount() async {
    final user = _auth.currentUser;
    if (user == null) return null;

    try {
      final snapshot = await _firestore.collection('users').doc(user.uid).get();
      return SubscriptionAccount(
        uid: user.uid,
        profileExists: snapshot.exists,
        role: snapshot.data()?['role'] as String? ?? '',
      );
    } on FirebaseException catch (error) {
      throw SubscriptionDataException(code: error.code, message: error.message);
    }
  }

  @override
  Stream<List<SubscriptionUser>> watchUsers() {
    return _firestore
        .collection('users')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_mapUser).toList());
  }

  @override
  Future<SubscriptionUser?> getUser(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists) return null;
    return _mapUser(snapshot);
  }

  SubscriptionUser _mapUser(DocumentSnapshot<Map<String, dynamic>> snapshot) {
    final data = snapshot.data() ?? const <String, dynamic>{};
    final subscription = data['subscription'];
    final subscriptionData = subscription is Map<String, dynamic>
        ? subscription
        : const <String, dynamic>{};
    final endDate = subscriptionData['endDate'];

    return SubscriptionUser(
      id: snapshot.id,
      name: data['name'] as String? ?? 'بدون اسم',
      email: data['email'] as String? ?? '',
      role: data['role'] as String? ?? 'user',
      subscriptionEndDate: endDate is Timestamp ? endDate.toDate() : null,
    );
  }

  @override
  Future<void> updateUserEmail(String uid, String email) {
    return _firestore.collection('users').doc(uid).update({'email': email});
  }

  @override
  Future<void> updateUserName(String uid, String name) {
    return _firestore.collection('users').doc(uid).update({'name': name});
  }

  @override
  Future<void> deleteUser(String uid) {
    return _firestore.collection('users').doc(uid).delete();
  }

  @override
  Stream<List<SubscriptionCodeModel>> watchSubscriptionCodes() {
    return _firestore
        .collection('subscription_codes')
        .snapshots()
        .map(
          (snapshot) =>
              snapshot.docs.map(SubscriptionCodeMapper.fromFirestore).toList(),
        );
  }

  @override
  Future<void> updateSubscriptionCodeAndSyncTeacher({
    required String codeDocId,
    required String plan,
    required int durationDays,
    required int maxAssistants,
    required String? usedByUid,
  }) async {
    final batch = _firestore.batch();
    final codeRef = _firestore.collection('subscription_codes').doc(codeDocId);
    batch.update(codeRef, {
      'plan': plan,
      'durationDays': durationDays,
      'maxAssistants': maxAssistants,
    });

    if (usedByUid != null && usedByUid.trim().isNotEmpty) {
      final userRef = _firestore.collection('users').doc(usedByUid.trim());
      final userSnapshot = await userRef.get();

      if (userSnapshot.exists) {
        final userData = userSnapshot.data();
        var startDate = DateTime.now();

        final subscription = userData?['subscription'];
        if (subscription is Map<String, dynamic>) {
          final storedStartDate = subscription['startDate'];
          if (storedStartDate is Timestamp) {
            startDate = storedStartDate.toDate();
          }
        }

        final newEndDate = startDate.add(Duration(days: durationDays));
        batch.update(userRef, {
          'maxAssistants': maxAssistants,
          'subscription.plan': plan,
          'subscription.maxAssistants': maxAssistants,
          'subscription.endDate': Timestamp.fromDate(newEndDate),
        });
      }
    }

    await batch.commit();
  }

  @override
  Future<void> deleteSubscriptionCode(String codeDocId) {
    return _firestore.collection('subscription_codes').doc(codeDocId).delete();
  }

  @override
  Future<SubscriptionModel?> getUserSubscription(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists) return null;

    final data = snapshot.data();
    if (data == null || data['subscription'] == null) return null;

    return SubscriptionModelMapper.fromMap(
      Map<String, dynamic>.from(data['subscription']),
    );
  }

  /// تفعيل كود جديد لمستخدم مسجل بالفعل (Renewal / Upgrade Flow)
  // في subscription_repository.dart
  @override
  Future<void> redeemCodeForExistingUser({
    required String uid,
    required SubscriptionCodeModel codeModel,
  }) async {
    await _firestore.runTransaction((transaction) async {
      final codeRef = _firestore
          .collection('subscription_codes')
          .doc(codeModel.id.isNotEmpty ? codeModel.id : codeModel.code);
      final userRef = _firestore.collection('users').doc(uid);

      // 1. قراءة الكود داخل Transaction
      final codeSnap = await transaction.get(codeRef);
      if (!codeSnap.exists) {
        throw Exception("كود الاشتراك غير موجود.");
      }

      final codeData = codeSnap.data()!;

      if (codeData['used'] == true) {
        throw Exception("هذا الكود تم استخدامه من قبل بالفعل.");
      }

      // 2. قراءة بيانات المستخدم
      final userSnap = await transaction.get(userRef);
      if (!userSnap.exists) {
        throw Exception("المستخدم غير موجود.");
      }

      // 3. حساب التواريخ
      final now = DateTime.now();
      final int daysToAdd = codeModel.durationDays;
      print('📅 عدد أيام الاشتراك: $daysToAdd');

      DateTime startDate = now;
      DateTime endDate = now.add(Duration(days: daysToAdd));

      final userData = userSnap.data();
      if (userData != null && userData['subscription'] != null) {
        final currentSub = SubscriptionModelMapper.fromMap(
          Map<String, dynamic>.from(userData['subscription']),
        );

        if (currentSub.endDate.isAfter(now)) {
          endDate = currentSub.endDate.add(Duration(days: daysToAdd));
          startDate = currentSub.startDate;
        }
      }

      // 4. تحديث بيانات الاشتراك
      final updatedSubscription = SubscriptionModel(
        active: true,
        plan: codeModel.plan,
        startDate: startDate,
        endDate: endDate,
        maxAssistants: codeModel.maxAssistants,
      );

      transaction.update(userRef, {
        'maxAssistants': codeModel.maxAssistants,
        'redeemedCode': codeModel.id.isNotEmpty
            ? codeModel.id
            : codeModel.code.toUpperCase(),
        'subscription': SubscriptionModelMapper.toMap(updatedSubscription),
      });

      transaction.update(codeRef, {
        'used': true,
        'usedBy': uid,
        'usedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// قراءة بيانات اشتراك المستخدم الحالي بشكل حي (Stream)
  @override
  Stream<SubscriptionModel?> streamUserSubscription(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data();
      if (data == null || data['subscription'] == null) return null;
      return SubscriptionModelMapper.fromMap(
        Map<String, dynamic>.from(data['subscription']),
      );
    });
  }
}
