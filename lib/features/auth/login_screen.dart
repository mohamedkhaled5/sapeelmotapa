// lib/features/auth/login_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:seba/features/auth/auth_dependencies.dart';
import 'package:seba/features/auth/auth_service.dart';
import 'package:seba/features/auth/register_screen.dart';
import 'package:seba/features/auth/forgot_password_screen.dart';
import 'package:seba/features/parent/screens/parent_register_screen.dart';

const _kNavy = Color(0xFF16213E);
const _kNavyLight = Color(0xFF24365C);
const _kPageBg = Color(0xFFF6F8FB);
const _kCardBorder = Color(0xFFEBEEF3);
const _kIconBg = Color(0xFFEAF8EF);
const _kHint = Color(0xFF9AA3B2);
const _kDanger = Color(0xFFD1483F);
const _kDangerBg = Color(0xFFFBE9E7);

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  // late عشان الشاشة تتفتح من غير ما تعمل AuthService قبل ما تحتاجه،
  // وده اللي بيسمح باختبار الشاشة والنوافذ من غير Firebase.
  late final _authService = AuthService();

  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  String? errorMessage;
  bool _showResendVerification = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
      _showResendVerification = false;
    });

    try {
      await AuthDependencies.login(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      // AuthWrapper هو اللي هيوديك للـ Home تلقائيًا.
    } on EmailVerificationRequiredException {
      if (mounted) {
        setState(() {
          errorMessage = 'يجب تفعيل البريد الإلكتروني قبل تسجيل الدخول.';
          _showResendVerification = true;
        });
      }
    } on FirebaseAuthException catch (e) {
      // ✅ التأكد من أن الشاشة لا تزال موجودة قبل تحديثها
      if (mounted) {
        // رسالة واحدة للحالتين: التفريق بينهم بيسمح بمعرفة الإيميلات
        // المسجلة عندنا.
        if (e.code == 'user-not-found' ||
            e.code == 'wrong-password' ||
            e.code == 'invalid-credential') {
          setState(
            () => errorMessage = "البريد الإلكتروني أو كلمة المرور غير صحيحة",
          );
        } else if (e.code == 'invalid-email') {
          setState(() => errorMessage = "البريد الإلكتروني غير صحيح");
        } else {
          setState(() => errorMessage = "حدث خطأ، حاول مرة أخرى");
        }
      }
    } catch (e) {
      // ✅ التأكد من أن الشاشة لا تزال موجودة قبل تحديثها
      if (mounted) {
        setState(
          () => errorMessage = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      // ✅ التأكد من أن الشاشة لا تزال موجودة قبل تحديثها
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _resendVerification() async {
    if (emailController.text.trim().isEmpty || passwordController.text.isEmpty) {
      setState(() => errorMessage = 'اكتب البريد وكلمة المرور أولًا.');
      return;
    }
    setState(() => isLoading = true);
    try {
      await AuthDependencies.resendVerificationEmail(
        email: emailController.text.trim(),
        password: passwordController.text,
      );
      if (mounted) {
        setState(() => _showResendVerification = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم إرسال رابط التفعيل إلى بريدك.')),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        setState(() => errorMessage = e.code == 'wrong-password' ||
                e.code == 'invalid-credential'
            ? 'كلمة المرور غير صحيحة.'
            : 'تعذر إرسال رابط التفعيل. حاول مرة أخرى.');
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _loginWithGoogle() async {
    final role = await _pickGoogleRole();
    if (role == null || !mounted) return;
    final confirmed = await _confirmGoogleRole(role);
    if (!confirmed || !mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      await _authService.signInWithGoogle(role: role);
    } catch (e) {
      if (mounted) {
        setState(() => errorMessage = "تعذر تسجيل الدخول عبر Google");
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  /// اختيار الدور صريح قبل ما حساب Google يتعمل.
  Future<String?> _pickGoogleRole() {
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'انت مين في التطبيق؟',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
            const Text(
              'الاختيار ده بيتحدد مرة واحدة وقت إنشاء الحساب ومش بيتغير بعد كده.',
              style: TextStyle(fontFamily: 'cairo', fontSize: 12, height: 1.6),
            ),
            const SizedBox(height: 14),
            _roleOption(
              context,
              icon: Icons.school_rounded,
              title: 'مدرس',
              subtitle: 'بتابع مجموعات وطلاب وحضور ودرجات',
              value: 'teacher',
            ),
            const SizedBox(height: 10),
            _roleOption(
              context,
              icon: Icons.family_restroom_rounded,
              title: 'ولي أمر',
              subtitle: 'بتابع سجلات ابني عند المدرس',
              value: 'parent',
            ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'cairo')),
          ),
        ],
      ),
    );
  }

  Widget _roleOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String value,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => Navigator.pop(context, value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF4F46E5)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontFamily: 'cairo',
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontFamily: 'cairo',
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// خطوة تأكيد: المستخدم بيكتب اسم الدور بنفسه، عشان الاختيار الغلط
  /// يتوقف هنا بدل ما يتحول لحساب بالدور الغلط.
  Future<bool> _confirmGoogleRole(String role) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => _RoleConfirmDialog(role: role),
    );
    return confirmed == true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        elevation: 0,
        centerTitle: true,
        foregroundColor: _kNavy,
        title: const Text(
          "تسجيل الدخول",
          style: TextStyle(fontWeight: FontWeight.bold, color: _kNavy),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 15),

                //=================== Logo ===================
                Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    color: _kIconBg,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 110,
                      height: 110,
                      child: Image.asset("assets/icon/sapeel.png"),
                    ),
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  "مرحبًا بك",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: _kNavy,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  "سجل الدخول للوصول إلى حسابك",
                  style: TextStyle(color: _kHint),
                ),

                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: _kCardBorder),
                  ),
                  child: Column(
                    children: [
                      TextFormField(
                        controller: emailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: "البريد الإلكتروني",
                          prefixIcon: const Icon(Icons.email_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? "ادخل البريد الإلكتروني"
                            : null,
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: passwordController,
                        obscureText: true,
                        decoration: InputDecoration(
                          labelText: "كلمة المرور",
                          prefixIcon: const Icon(Icons.lock_outline),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? "ادخل كلمة المرور"
                            : null,
                      ),

                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ForgotPasswordScreen(),
                              ),
                            );
                          },
                          child: const Text("نسيت كلمة المرور؟"),
                        ),
                      ),

                      if (errorMessage != null) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _kDangerBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: _kDanger),
                          ),
                          child: Text(
                            errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: _kDanger,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        if (_showResendVerification)
                          TextButton(
                            onPressed: isLoading ? null : _resendVerification,
                            child: const Text('إعادة إرسال رابط التفعيل'),
                          ),
                        const SizedBox(height: 16),
                      ],

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _kNavy,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: isLoading ? null : _login,
                          child: isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  "تسجيل الدخول",
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),

                      const SizedBox(height: 14),

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: _kCardBorder),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          onPressed: isLoading ? null : _loginWithGoogle,
                          icon: const Icon(Icons.g_mobiledata, size: 32),
                          label: const Text("الدخول بواسطة Google"),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Text(
                        "الدخول بواسطة Google للمدرسين وأولياء الأمور.\nإذا كنت مساعدًا فاستخدم البريد الإلكتروني.",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _kHint, fontSize: 12),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                const SizedBox(height: 8),
                const Text(
                  'إنشاء حساب جديد',
                  style: TextStyle(
                    color: _kNavy,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'اختر نوع الحساب الذي تريد إنشاءه',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _kHint),
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 700;
                    final optionWidth = isWide
                        ? (constraints.maxWidth - 16) / 3
                        : constraints.maxWidth;
                    return Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SizedBox(
                          width: optionWidth,
                          child: _registrationOption(
                            icon: Icons.school_outlined,
                            title: 'التسجيل كمدرس',
                            subtitle: 'إنشاء حساب مدرس جديد',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: optionWidth,
                          child: _registrationOption(
                            icon: Icons.support_agent_outlined,
                            title: 'التسجيل كمساعد',
                            subtitle: 'ستحتاج إلى كود دعوة من المدرس',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RegisterScreen(
                                  registerAsAssistant: true,
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: optionWidth,
                          child: _registrationOption(
                            icon: Icons.family_restroom_outlined,
                            title: 'التسجيل كولي أمر',
                            subtitle: 'تابع سجلات أبنائك باستخدام كود الطالب',
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const ParentRegisterScreen(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _registrationOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Card(
    margin: EdgeInsets.zero,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(22),
      side: const BorderSide(color: _kCardBorder),
    ),
    child: ListTile(
      onTap: isLoading ? null : onTap,
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _kIconBg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: _kNavy),
      ),
      title: Text(
        title,
        style: const TextStyle(color: _kNavy, fontWeight: FontWeight.bold),
      ),
      subtitle: Text(subtitle, style: const TextStyle(color: _kHint)),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: _kHint),
    ),
  );
}

/// نافذة تأكيد الدور. الـ controller هنا، جوه الـ State، عشان يتعمل مع
/// الـ initState ويتقفل مع الـ dispose وما يتستخدمش بعد ما يتمسح.
class _RoleConfirmDialog extends StatefulWidget {
  const _RoleConfirmDialog({required this.role});

  final String role;

  @override
  State<_RoleConfirmDialog> createState() => _RoleConfirmDialogState();
}

class _RoleConfirmDialogState extends State<_RoleConfirmDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  String get _word => widget.role == 'parent' ? 'ولي أمر' : 'مدرس';

  String get _meaning => widget.role == 'parent'
      ? 'ولي الأمر بيمتابع سجلات ابنه عند المدرس، ومش بيدير مجموعات ولا طلاب.'
      : 'المدرس بيدير مجموعات وطلاب وحضور ودرجات، وبيدّي أكواد للطلاب.';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// مقارنة الكلمة بعد توحيد المسافات وأشكال الألف والياء، عشان اختلاف
  /// الكتابة البسيط ما يمنعش التسجيل.
  String _normalize(String value) {
    return value
        .trim()
        .replaceAll(RegExp(r'\s+'), ' ')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ى', 'ي');
  }

  void _submit() {
    if (_normalize(_controller.text) == _normalize(_word)) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() => _error = 'الكلمة مش مطابقة، جرّب تاني');
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text(
        'تأكيد الاختيار',
        style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _meaning,
              style: const TextStyle(fontFamily: 'cairo', height: 1.7),
            ),
            const SizedBox(height: 8),
            const Text(
              'الدور بيتحدد مرة واحدة ومش بيتغير من التطبيق بعد كده.',
              style: TextStyle(
                fontFamily: 'cairo',
                height: 1.7,
                color: Color(0xFFB91C1C),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'لو متأكد، اكتب الكلمة دي بالظبط في الخانة: $_word',
              style: const TextStyle(fontFamily: 'cairo', height: 1.6),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              autofocus: true,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              style: const TextStyle(fontFamily: 'cairo'),
              decoration: const InputDecoration(
                hintText: 'اكتب الكلمة هنا',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: const TextStyle(
                  fontFamily: 'cairo',
                  color: Color(0xFFB91C1C),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('رجوع', style: TextStyle(fontFamily: 'cairo')),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('تأكيد', style: TextStyle(fontFamily: 'cairo')),
        ),
      ],
    );
  }
}
