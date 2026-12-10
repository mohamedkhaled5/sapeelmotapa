// lib/features/subscription/presentation/screens/admin/admin_manage_users_screen.dart

import 'package:flutter/material.dart';
import 'package:seba/features/subscription/domain/models/subscription_user.dart';
import 'package:seba/features/subscription/subscription_dependencies.dart';

const _kNavy = Color(0xFF16213E);
const _kPrimary = Color(0xFF4F46E5);
const _kPrimaryLight = Color(0xFFEEF2FF);
const _kPageBg = Color(0xFFF6F8FB);
const _kCardBorder = Color(0xFFEBEEF3);
const _kDanger = Color(0xFFEF4444);
const _kDangerBg = Color(0xFFFEF2F2);
const _kSuccess = Color(0xFF10B981);
const _kHint = Color(0xFF64748B);

class AdminManageUsersScreen extends StatefulWidget {
  const AdminManageUsersScreen({super.key});

  @override
  State<AdminManageUsersScreen> createState() => _AdminManageUsersScreenState();
}

class _AdminManageUsersScreenState extends State<AdminManageUsersScreen> {
  final _subscriptionService = SubscriptionDependencies.createService();

  String? _message;
  bool _isError = false;

  // المستخدمين بيتحمّلوا على دفعات: 40 في المرة، و"تحميل المزيد" بيوسّع
  // الحد. قبل كده كانت الشاشة بتنزّل كل حسابات التطبيق وتفضل سامعة عليهم
  // كلهم.
  static const _usersPageSize = 40;
  int _usersLimit = _usersPageSize;

  // متغيرات التعديل
  String? _selectedUserId;
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  /// تغيير البريد الإلكتروني للمستخدم
  Future<void> _updateUserEmail(String userId, String newEmail) async {
    if (newEmail.trim().isEmpty) {
      _showMessage('يرجى إدخال بريد إلكتروني صحيح', isError: true);
      return;
    }

    setState(() {
      _message = null;
    });

    try {
      // 1. تحديث البريد في Firebase Auth
      // ملاحظة: هذا يتطلب أن يكون المستخدم مسجلاً دخولاً حالياً
      // أو استخدام Admin SDK (غير متاح من العميل)

      // 2. تحديث البريد في Firestore
      await _subscriptionService.updateUserEmail(userId, newEmail.trim());

      _showMessage('✅ تم تحديث البريد الإلكتروني بنجاح!');

      // تنظيف الحقول
      _emailController.clear();
      _nameController.clear();
      setState(() {
        _selectedUserId = null;
      });
    } catch (e) {
      _showMessage('❌ حدث خطأ: $e', isError: true);
    } finally {
    }
  }

  /// تغيير اسم المستخدم
  Future<void> _updateUserName(String userId, String newName) async {
    if (newName.trim().isEmpty) {
      _showMessage('يرجى إدخال اسم صحيح', isError: true);
      return;
    }

    setState(() {
      _message = null;
    });

    try {
      await _subscriptionService.updateUserName(userId, newName.trim());

      _showMessage('✅ تم تحديث الاسم بنجاح!');

      _nameController.clear();
      setState(() {
        _selectedUserId = null;
      });
    } catch (e) {
      _showMessage('❌ حدث خطأ: $e', isError: true);
    } finally {
    }
  }

  /// حذف مستخدم
  Future<void> _deleteUser(String userId, String userName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف المستخدم'),
        content: Text(
          'هل أنت متأكد من حذف المستخدم "$userName"؟\nلا يمكن التراجع عن هذا الإجراء.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kDanger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() {
      _message = null;
    });

    try {
      // حذف من Firestore
      await _subscriptionService.deleteUser(userId);

      // ملاحظة: حذف من Firebase Auth يحتاج Admin SDK
      // يمكن حذفه يدوياً من Console

      _showMessage('✅ تم حذف المستخدم بنجاح!');
    } catch (e) {
      _showMessage('❌ حدث خطأ: $e', isError: true);
    } finally {
    }
  }

  void _showMessage(String msg, {bool isError = false}) {
    setState(() {
      _message = msg;
      _isError = isError;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  /// عرض نموذج التعديل
  void _showEditDialog(SubscriptionUser user) {
    final userId = user.id;
    final currentEmail = user.email;
    final currentName = user.name;

    _emailController.text = currentEmail;
    _nameController.text = currentName;
    _selectedUserId = userId;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // مقبض
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    'تعديل بيانات المستخدم',
                    style: TextStyle(
                      fontFamily: 'cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),

                  const SizedBox(height: 20),

                  // الاسم
                  TextField(
                    controller: _nameController,
                    textAlign: TextAlign.right,
                    decoration: const InputDecoration(
                      labelText: 'الاسم',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // البريد الإلكتروني
                  TextField(
                    controller: _emailController,
                    textAlign: TextAlign.right,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'البريد الإلكتروني',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(12)),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kPrimary,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            await _updateUserName(
                              _selectedUserId!,
                              _nameController.text,
                            );
                            if (mounted) Navigator.pop(context);
                          },
                          child: const Text('تحديث الاسم'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0EA5E9),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () async {
                            await _updateUserEmail(
                              _selectedUserId!,
                              _emailController.text,
                            );
                            if (mounted) Navigator.pop(context);
                          },
                          child: const Text('تحديث البريد'),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('إلغاء'),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        elevation: 0,
        foregroundColor: _kNavy,
        title: const Text(
          'إدارة المستخدمين',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => setState(() {}),
            tooltip: 'تحديث',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_message != null)
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _isError ? _kDangerBg : const Color(0xFFE4F5EC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _isError ? _kDanger : _kSuccess),
              ),
              child: Text(
                _message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: _isError ? _kDanger : _kSuccess,
                  fontFamily: 'cairo',
                ),
              ),
            ),

          Expanded(
            child: StreamBuilder<List<SubscriptionUser>>(
              stream: _subscriptionService.watchUsers(limit: _usersLimit),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('حدث خطأ: ${snapshot.error}'));
                }

                final users = snapshot.data ?? [];

                if (users.isEmpty) {
                  return const Center(child: Text('لا يوجد مستخدمين'));
                }

                final hasMore = users.length >= _usersLimit;

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length + (hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= users.length) {
                      return Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 12),
                        child: Center(
                          child: TextButton.icon(
                            onPressed: () => setState(
                              () => _usersLimit += _usersPageSize,
                            ),
                            icon: const Icon(
                              Icons.expand_more_rounded,
                              color: _kPrimary,
                            ),
                            label: const Text(
                              'تحميل المزيد من المستخدمين',
                              style: TextStyle(
                                fontFamily: 'cairo',
                                color: _kPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    final user = users[index];
                    final userId = user.id;
                    final name = user.name;
                    final email = user.email;
                    final role = user.role;

                    // تحديد لون الدور
                    Color roleColor;
                    String roleLabel;
                    if (role == 'admin') {
                      roleColor = Colors.purple;
                      roleLabel = 'أدمن';
                    } else if (role == 'teacher') {
                      roleColor = _kPrimary;
                      roleLabel = 'مدرس';
                    } else if (role == 'assistant') {
                      roleColor = Colors.orange;
                      roleLabel = 'مساعد';
                    } else {
                      roleColor = Colors.grey;
                      roleLabel = role;
                    }

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: _kCardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            children: [
                              // أزرار الإجراءات
                              Column(
                                children: [
                                  // زر التعديل
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _showEditDialog(user),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: _kPrimaryLight,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.edit_rounded,
                                        color: _kPrimary,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  // زر الحذف
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _deleteUser(userId, name),
                                    child: Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(
                                        color: _kDangerBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Icon(
                                        Icons.delete_rounded,
                                        color: _kDanger,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontFamily: 'cairo',
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      email,
                                      style: const TextStyle(
                                        fontFamily: 'cairo',
                                        fontSize: 13,
                                        color: _kHint,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: roleColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: roleColor.withValues(
                                            alpha: 0.3,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        roleLabel,
                                        style: TextStyle(
                                          fontFamily: 'cairo',
                                          fontSize: 11,
                                          color: roleColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: _kPrimaryLight,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.person_rounded,
                                  color: _kPrimary,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
