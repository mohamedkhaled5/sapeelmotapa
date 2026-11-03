import 'package:flutter/material.dart';
import 'package:seba/features/subscription/domain/models/subscription_code_model.dart';
import 'package:seba/features/subscription/domain/models/subscription_user.dart';
import 'package:seba/features/subscription/subscription_dependencies.dart';

class AdminManageCodesScreen extends StatefulWidget {
  const AdminManageCodesScreen({super.key});

  @override
  State<AdminManageCodesScreen> createState() => _AdminManageCodesScreenState();
}

class _AdminManageCodesScreenState extends State<AdminManageCodesScreen> {
  final _subscriptionService = SubscriptionDependencies.createService();

  // 👈 دالة التعديل والتسميع التلقائي في حساب المدرس دون المساس بالـ UID
  Future<void> _updateCodeAndSyncTeacher({
    required String codeDocId,
    required String plan,
    required int durationDays,
    required int maxAssistants,
    required String? usedByUid,
  }) async {
    return _subscriptionService.updateSubscriptionCodeAndSyncTeacher(
      codeDocId: codeDocId,
      plan: plan,
      durationDays: durationDays,
      maxAssistants: maxAssistants,
      usedByUid: usedByUid,
    );
  }

  // 👈 نافذة التعديل الآمنة
  Future<void> _showEditCodeDialog(SubscriptionCodeModel codeModel) async {
    final String code = codeModel.code;
    final String? usedByUid = codeModel.usedBy;
    final bool isUsed = codeModel.used;

    final durationController = TextEditingController(
      text: codeModel.durationDays.toString(),
    );
    final assistantsController = TextEditingController(
      text: codeModel.maxAssistants.toString(),
    );

    String selectedPlan = codeModel.plan;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text(
              'تعديل اشتراك الكود: $code',
              style: const TextStyle(
                fontFamily: 'cairo',
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isUsed && usedByUid != null) ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.sync_alt, color: Colors.amber),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'هذا الكود مستخدم. أي تعديل في المدة أو الخطة سيسمع فوراً في حساب المدرس.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.amber.shade900,
                                fontFamily: 'cairo',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // 1. مدة الاشتراك (الأيام)
                  TextField(
                    controller: durationController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'مدة الاشتراك (بالأيام)',
                      hintText: 'مثال: 30 أو 25',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 2. نوع الباقة
                  DropdownButtonFormField<String>(
                    initialValue: selectedPlan,
                    decoration: const InputDecoration(
                      labelText: 'نوع الخطة (Plan)',
                      border: OutlineInputBorder(),
                    ),
                    items: ['Basic', 'Pro', 'VIP'].map((p) {
                      return DropdownMenuItem(value: p, child: Text(p));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => selectedPlan = val);
                    },
                  ),
                  const SizedBox(height: 14),

                  // 3. عدد المساعدين
                  TextField(
                    controller: assistantsController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'عدد المساعدين المسموح به',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF16213E),
                ),
                onPressed: () async {
                  try {
                    await _updateCodeAndSyncTeacher(
                      codeDocId: codeModel.id,
                      plan: selectedPlan,
                      durationDays: int.parse(durationController.text),
                      maxAssistants: int.parse(assistantsController.text),
                      usedByUid: usedByUid,
                    );

                    if (context.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'تم تعديل البيانات والتسميع عند المدرس بنجاح! 🎉',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('حدث خطأ: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
                child: const Text(
                  'حفظ التعديلات',
                  style: TextStyle(color: Colors.white, fontFamily: 'cairo'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // حذف الكود
  Future<void> _deleteCode(String docId, String code) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف الكود', style: TextStyle(fontFamily: 'cairo')),
        content: Text('هل أنت متأكد من حذف الكود "$code"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _subscriptionService.deleteSubscriptionCode(docId);
    }
  }

  String _formatTimestamp(DateTime? date) {
    if (date == null) return 'غير محدد';
    return '${date.year}-${date.month}-${date.day} (${date.hour}:${date.minute})';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        title: const Text(
          'سجل ومتابعة الأكواد',
          style: TextStyle(fontFamily: 'cairo'),
        ),
        backgroundColor: const Color(0xFF16213E),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<List<SubscriptionCodeModel>>(
        stream: _subscriptionService.watchSubscriptionCodes(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final codes = snapshot.data ?? [];

          if (codes.isEmpty) {
            return const Center(child: Text('لا توجد أكواد مسجلة حالياً'));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: codes.length,
            itemBuilder: (context, index) {
              final codeModel = codes[index];
              final code = codeModel.code.isEmpty
                  ? codeModel.id
                  : codeModel.code;
              final used = codeModel.used;
              final plan = codeModel.plan;
              final durationDays = codeModel.durationDays;
              final maxAssistants = codeModel.maxAssistants;
              final usedBy = codeModel.usedBy;
              final usedAt = codeModel.usedAt;

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: used ? Colors.amber.shade400 : Colors.green.shade400,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // رأس البطاقة
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: used
                                  ? Colors.amber.shade100
                                  : Colors.green.shade100,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              code,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: used
                                    ? Colors.amber.shade900
                                    : Colors.green.shade900,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Chip(
                                label: Text(used ? 'مستخدم 🔒' : 'متاح 🟢'),
                                backgroundColor: used
                                    ? Colors.amber.shade50
                                    : Colors.green.shade50,
                              ),
                              PopupMenuButton<String>(
                                onSelected: (val) {
                                  if (val == 'edit') {
                                    _showEditCodeDialog(codeModel);
                                  }
                                  if (val == 'delete') {
                                    _deleteCode(codeModel.id, code);
                                  }
                                },
                                itemBuilder: (ctx) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit, color: Colors.blue),
                                        SizedBox(width: 8),
                                        Text('تعديل مدة الاشتراك والخصائص'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text('حذف الكود'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Divider(height: 20),

                      // خصائص الكود
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'الباقة: $plan',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text('المدة: $durationDays يوم'),
                          Text('المساعدين: $maxAssistants'),
                        ],
                      ),

                      // 👈 عرض تفاصيل المدرس ومُعرّفه (UID) بشكل واضح وقابل للنسخ
                      if (usedBy != null && usedBy.isNotEmpty) ...[
                        const Divider(height: 20),
                        FutureBuilder<SubscriptionUser?>(
                          future: _subscriptionService.getUser(usedBy),
                          builder: (context, userSnap) {
                            if (userSnap.connectionState ==
                                ConnectionState.waiting) {
                              return const SizedBox(
                                height: 30,
                                child: Center(
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            }

                            final teacher = userSnap.data;
                            final subscriptionEndDate =
                                teacher?.subscriptionEndDate;

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'بيانات المدرس المستفيد من الكود:',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF16213E),
                                      fontFamily: 'cairo',
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '👤 الاسم: ${teacher?.name ?? 'غير معروف'}',
                                  ),
                                  Text(
                                    '📧 البريد: ${teacher?.email ?? 'غير معروف'}',
                                  ),

                                  // 👈 إظهار الـ UID هنا مع خاصية التحديد والنسخ
                                  SelectableText(
                                    '🔑 معرف المدرس (UID): $usedBy',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.blueGrey.shade800,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),

                                  Text(
                                    '⏱️ تاريخ التفعيل: ${_formatTimestamp(usedAt)}',
                                  ),
                                  if (subscriptionEndDate != null) ...[
                                    Text(
                                      '📅 تاريخ الانتهاء الحالي: ${_formatTimestamp(subscriptionEndDate)}',
                                      style: const TextStyle(
                                        color: Colors.deepOrange,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
