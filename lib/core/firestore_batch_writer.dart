import 'package:cloud_firestore/cloud_firestore.dart';

/// بيجمّع عمليات الحذف والتعديل في WriteBatch ويحفظها على دفعات.
///
/// Firestore بيرفض أي WriteBatch فيه أكتر من 500 عملية، والرفض بييجي على
/// الكوميت كله مرة واحدة: يعني ولا عملية بتتنفذ خالص. الحذف الجماعي هنا
/// (طالب + كل أنشطته + كود الطالب، أو كل طلاب مجموعة) بيعدّي الرقم ده
/// بسهولة، فبدل دفعة واحدة كبيرة بنحفظ كل ما نوصل للسقف ونبدأ دفعة جديدة.
class FirestoreBatchWriter {
  FirestoreBatchWriter({FirebaseFirestore? firestore, this.maxOperations = 450})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  /// الحد الرسمي في Firestore هو 500 عملية للدفعة. بنسيب 50 عملية هامش
  /// أمان عشان أي إضافة صغيرة بعد كده ما ترجّعش المشكلة تاني.
  static const int firestoreLimit = 500;

  final FirebaseFirestore _firestore;

  /// أقصى عدد عمليات في الدفعة الواحدة قبل ما تتحفظ.
  final int maxOperations;

  WriteBatch? _batch;
  int _pending = 0;

  /// عدد العمليات المتجمّعة اللي لسه ما اتحفظتش.
  int get pendingOperations => _pending;

  Future<void> delete(DocumentReference<Object?> reference) async {
    (_batch ??= _firestore.batch()).delete(reference);
    await _countAndMaybeFlush();
  }

  Future<void> update(
    DocumentReference<Object?> reference,
    Map<String, dynamic> data,
  ) async {
    (_batch ??= _firestore.batch()).update(reference, data);
    await _countAndMaybeFlush();
  }

  /// كتابة بدمج: بتعمل المستند لو مش موجود، وبتحدّث الحقول اللي في
  /// [data] بس لو موجود.
  Future<void> set(
    DocumentReference<Object?> reference,
    Map<String, dynamic> data, {
    bool merge = false,
  }) async {
    (_batch ??= _firestore.batch()).set(
      reference,
      data,
      SetOptions(merge: merge),
    );
    await _countAndMaybeFlush();
  }

  Future<void> _countAndMaybeFlush() async {
    _pending++;
    if (_pending >= maxOperations) await commit();
  }

  /// بتحفظ اللي متجمّع. آمنة تتنادي أكتر من مرة، وبتتنادي تلقائيًا كل ما
  /// الدفعة توصل للسقف.
  Future<void> commit() async {
    final batch = _batch;
    if (batch == null || _pending == 0) return;
    _batch = null;
    _pending = 0;
    await batch.commit();
  }
}
