// lib/features/auth/login_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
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
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      // اختيار حساب Google والتحقق منه الأول. لو الحساب موجود بيدخل
      // على طول بدوره المتخزن، ولو جديد بيظهرله اختيار الدور في شاشة
      // مستقلة بعد كده.
      await _authService.signInWithGoogle();
    } on GoogleSignInException catch (e) {
      if (mounted && e.code != GoogleSignInExceptionCode.canceled) {
        setState(() => errorMessage = 'تعذر تسجيل الدخول عبر Google');
      }
    } catch (_) {
      if (mounted) {
        setState(() => errorMessage = 'تعذر تسجيل الدخول عبر Google');
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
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
