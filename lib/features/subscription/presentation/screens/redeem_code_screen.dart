import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:seba/features/subscription/domain/exceptions/subscription_data_exception.dart';
import 'package:seba/features/subscription/subscription_dependencies.dart';

class RedeemCodeScreen extends StatefulWidget {
  const RedeemCodeScreen({super.key});

  @override
  State<RedeemCodeScreen> createState() => _RedeemCodeScreenState();
}

class _RedeemCodeScreenState extends State<RedeemCodeScreen> {
  final _codeController = TextEditingController();
  final _subscriptionService = SubscriptionDependencies.createService();

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  // ✅ دالة تحديث بيانات المستخدم (مرة واحدة فقط)
  Future<void> _refreshUserData(String uid) async {
    try {
      final subscription = await _subscriptionService.getSubscription(uid);
      if (subscription != null) {
        print('✅ تم تحديث بيانات الاشتراك: $subscription');
      }
    } catch (e) {
      print('❌ خطأ في تحديث البيانات: $e');
    }
  }

  Future<void> _handleRedeem() async {
    final code = _codeController.text.trim();
    var operation = 'قراءة بيانات حساب المدرس';

    setState(() {
      _errorMessage = null;
      _successMessage = null;
    });

    if (code.isEmpty) {
      setState(() {
        _errorMessage = 'برجاء إدخال الكود أولاً';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final account = await _subscriptionService.getCurrentAccount();
      if (account == null) {
        throw Exception('يجب تسجيل الدخول أولاً');
      }

      if (!account.profileExists) {
        print('❌ مستند حساب المدرس غير موجود في Firestore.');
        throw Exception(
          'بيانات المستخدم غير موجودة في Firestore. '
          'لو هذا الحساب قديم، ممكن يكون متكاملش. تواصل مع الإدارة.',
        );
      }

      final role = account.role;

      print('👤 دور المستخدم: $role');

      if (role != 'teacher' && role != 'admin') {
        throw Exception(
          '❌ فقط المدرسون يمكنهم تفعيل كود الاشتراك. إذا كنت مساعداً، تواصل مع المدرس.',
        );
      }

      operation = 'قراءة كود الاشتراك وتفعيله';
      print('🚀 بدء قراءة كود الاشتراك وتفعيله.');
      await _subscriptionService.redeemCode(uid: account.uid, inputCode: code);
      print('✅ بعد استدعاء redeemCode — كل حاجة سليمة');

      if (!mounted) return;

      setState(() {
        _successMessage = '✅ تم تفعيل الاشتراك بنجاح! 🎉';
        _isLoading = false;
        _codeController.clear();
      });

      await _refreshUserData(account.uid);

      Future.delayed(const Duration(seconds: 2), () {
        if (mounted) {
          Navigator.of(context).pop(true);
        }
      });
    } catch (e, stackTrace) {
      // 🔴 طباعة تفاصيل الخطأ كاملة عشان نعرف الإكسابشن من جاه بالظبط
      print('═════════ 🚫 إكسابشن في _handleRedeem ═════════');
      print('النوع: ${e.runtimeType}');
      print('الرسالة الأصلية: $e');
      print('Stack trace:\n$stackTrace');
      print('═══════════════════════════════════════════════');

      if (!mounted) return;

      String rawMsg = e.toString();
      String errorMsg = rawMsg.replaceAll('Exception: ', '');

      final String? firestoreCode;
      final String? firestoreMessage;
      if (e is SubscriptionDataException) {
        firestoreCode = e.code;
        firestoreMessage = e.message;
      } else if (e is FirebaseException) {
        firestoreCode = e.code;
        firestoreMessage = e.message;
      } else {
        firestoreCode = null;
        firestoreMessage = null;
      }

      if (firestoreCode != null) {
        errorMsg = 'فشل $operation (Firestore: $firestoreCode).';
        if (firestoreMessage != null && firestoreMessage.isNotEmpty) {
          errorMsg = '$errorMsg\n$firestoreMessage';
        }
      } else if (rawMsg.toLowerCase().contains('permission-denied') ||
          rawMsg.toLowerCase().contains('firestore: permission') ||
          rawMsg.contains('PERMISSION_DENIED')) {
        errorMsg = 'فشل $operation بسبب صلاحيات Firestore.\n$rawMsg';
      } else if (errorMsg.contains('غير موجود') ||
          errorMsg.contains('not found')) {
        errorMsg = '❌ الكود غير صحيح، تأكد من كتابته بشكل صحيح';
      } else if (errorMsg.contains('تم استخدامه') ||
          errorMsg.contains('already used')) {
        errorMsg = '❌ هذا الكود تم استخدامه من قبل بالفعل';
      } else if (errorMsg.contains('غير صالحة') ||
          errorMsg.contains('invalid')) {
        errorMsg = '❌ مدة الاشتراك غير صالحة لهذا الكود';
      } else if (errorMsg.contains('فقط المدرسون')) {
        errorMsg = '❌ فقط المدرسون يمكنهم تفعيل كود الاشتراك';
      }

      setState(() {
        _errorMessage = errorMsg;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('تفعيل كود الاشتراك'),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.05),
                const Icon(
                  Icons.card_membership_rounded,
                  size: 80,
                  color: Colors.blueAccent,
                ),
                const SizedBox(height: 24),
                const Text(
                  'أدخل كود الاشتراك لتفعيل أو تمديد حسابك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 32),

                // ✅ حقل إدخال الكود
                TextField(
                  controller: _codeController,
                  textAlign: TextAlign.center,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                  decoration: InputDecoration(
                    hintText: 'مثال: SAPEEL_MM',
                    helperText: 'يكتب الكود بأحرف كبيرة تلقائياً',
                    helperStyle: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    prefixIcon: const Icon(Icons.vpn_key_rounded),
                    errorText: _errorMessage,
                    errorMaxLines: 6,
                    errorStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      height: 1.4,
                    ),
                  ),
                  onChanged: (_) {
                    // ✅ إخفاء الأخطاء عند الكتابة
                    if (_errorMessage != null || _successMessage != null) {
                      setState(() {
                        _errorMessage = null;
                        _successMessage = null;
                      });
                    }
                  },
                ),

                const SizedBox(height: 12),

                // ✅ رسالة النجاح
                if (_successMessage != null)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: Text(
                      _successMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),

                const SizedBox(height: 24),

                // ✅ زر التفعيل
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleRedeem,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    backgroundColor: _successMessage != null
                        ? Colors.green
                        : null,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          _successMessage != null
                              ? '✅ تم التفعيل'
                              : 'تفعيل الكود',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),

                const SizedBox(height: 12),

                // ✅ زر العودة
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('العودة'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
