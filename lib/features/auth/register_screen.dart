import 'package:awesome_dialog/awesome_dialog.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:seba/features/auth/auth_service.dart';
import 'package:seba/features/subscription/data/repositories/subscription_repository.dart';

enum _AccountRole { teacher, assistant }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key, this.registerAsAssistant = false});

  /// Opens the registration form with the assistant role already selected.
  final bool registerAsAssistant;

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();
  final _subscriptionRepository = SubscriptionRepository();

  late _AccountRole selectedRole;

  // Controllers
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final inviteCodeController = TextEditingController(); // كود المدرس للمساعد
  final subscriptionCodeController =
      TextEditingController(); // كود الاشتراك للمدرس

  bool isLoading = false;
  String? errorMessage;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  @override
  void initState() {
    super.initState();
    selectedRole = widget.registerAsAssistant
        ? _AccountRole.assistant
        : _AccountRole.teacher;
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    inviteCodeController.dispose();
    subscriptionCodeController.dispose();
    super.dispose();
  }

  /// إظهار مسحه "التسجيل كمساعد غير متاح حاليًا، سوف تفعيله قريباً" في حالة التسجيل كمساعد
  void _showComingSoonDialog() {
    AwesomeDialog(
      context: context,
      dialogType: DialogType.info,
      animType: AnimType.rightSlide,
      title: 'قريبًا',
      desc: 'التسجيل كمساعد غير متاح حاليًا، وسيتم تفعيله قريبًا.',
      btnOkText: 'حسنًا',
      btnOkOnPress: () {},
    ).show();
  }

  /// دالة التنفيذ الرئيسية للتسجيل
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    var registrationSucceeded = false;
    try {
      if (selectedRole == _AccountRole.teacher) {
        await _registerTeacher();
      } else {
        await _registerAssistant();
      }
      registrationSucceeded = true;
    } on FirebaseAuthException catch (e) {
      setState(() => errorMessage = _mapAuthError(e.code));
    } catch (e) {
      setState(
        () => errorMessage = e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
    if (registrationSucceeded && mounted) {
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'تم إنشاء الحساب وأرسلنا رابط التفعيل إلى بريدك. إذا لم يصلك، افحص مجلد الرسائل غير المرغوب فيها (Spam أو Junk).',
          ),
        ),
      );
    }
  }

  /// 1. تسجيل المدرس ومقاطعة العملية للتأكد من كود الاشتراك
  Future<void> _registerTeacher() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final inputCode = subscriptionCodeController.text.trim();

    UserCredential? userCredential;
    var accountDataCreated = false;

    try {
      // 1. إنشاء الحساب في Firebase Authentication
      userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);

      final uid = userCredential.user!.uid;

      // 2. الآن المستخدم authenticated
      // لذلك يستطيع قراءة subscription_codes/{code}
      final codeModel = await _subscriptionRepository.getSubscriptionCode(
        inputCode,
      );

      // 3. التحقق من الكود
      if (codeModel == null || codeModel.used) {
        throw Exception('كود الاشتراك غير صحيح أو تم استخدامه من قبل');
      }

      // 4. تفعيل الكود + إنشاء users/{uid}
      await _subscriptionRepository.registerWithSubscriptionCode(
        uid: uid,
        name: name,
        email: email,
        codeModel: codeModel,
      );
      accountDataCreated = true;
      await userCredential.user!.sendEmailVerification();
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      // لو فشلت العملية بعد إنشاء Auth
      // نحاول حذف حساب Auth حتى لا يبقى حساب ناقص
      if (accountDataCreated) {
        await FirebaseAuth.instance.signOut();
      } else if (userCredential?.user != null) {
        try {
          await userCredential!.user!.delete();
        } catch (_) {}
      }

      rethrow;
    }
  }

  /// 2. تسجيل المساعد عبر AuthService
  Future<void> _registerAssistant() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text;
    final inviteCode = inviteCodeController.text.trim();

    // استدعاء دالة التسجيل الخاصة بالمساعد من AuthService مباشرة
    await _authService.registerAssistant(
      name: name,
      email: email,
      password: password,
      inviteCode: inviteCode,
    );

  }

  String _mapAuthError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return "البريد الإلكتروني مستخدم بالفعل";
      case 'weak-password':
        return "كلمة المرور ضعيفة جدًا";
      case 'invalid-email':
        return "البريد الإلكتروني غير صحيح";
      default:
        return "حدث خطأ، حاول مرة أخرى";
    }
  }

  InputDecoration _inputDecoration({
    required String label,
    required IconData icon,
    String? hint,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, color: const Color(0xFF16213E)),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF16213E), width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F8FB),
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        foregroundColor: const Color(0xFF16213E),
        title: const Text(
          "إنشاء حساب",
          style: TextStyle(
            fontFamily: "cairo",
            fontWeight: FontWeight.bold,
            color: Color(0xFF16213E),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),

              // ================== Logo ==================
              Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Image.asset(
                      "assets/icon/sapeel.png",
                      width: 105,
                      height: 105,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 18),

              const Text(
                "إنشاء حساب جديد",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF16213E),
                  fontFamily: "cairo",
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                "أنشئ حسابًا كمدرس أو كمساعد (قريبًا) للبدء في استخدام التطبيق",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.black54, fontFamily: "cairo"),
              ),

              const SizedBox(height: 28),

              // ================== اختيار الدور ==================
              const Text(
                "نوع الحساب",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE6EAF0)),
                ),
                child: SegmentedButton<_AccountRole>(
                  style: ButtonStyle(
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return const Color(0xFF16213E);
                      }
                      return Colors.white;
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return Colors.white;
                      }
                      return const Color(0xFF16213E);
                    }),
                    side: WidgetStateProperty.all(BorderSide.none),
                    shape: WidgetStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  segments: const [
                    ButtonSegment(
                      value: _AccountRole.teacher,
                      icon: Icon(Icons.school),
                      label: Text("مدرس"),
                    ),
                    ButtonSegment(
                      value: _AccountRole.assistant,
                      icon: Icon(Icons.support_agent),
                      label: Text("مساعد"),
                    ),
                  ],
                  selected: {selectedRole},
                  onSelectionChanged: (selection) {
                    // if (selection.first == _AccountRole.assistant) {
                    //   _showComingSoonDialog();
                    //   return;
                    // }

                    setState(() {
                      selectedRole = selection.first;
                    });
                  },
                ),
              ),
              const SizedBox(height: 20),

              // الاسم
              TextFormField(
                controller: nameController,
                decoration: _inputDecoration(
                  label: "الاسم",
                  icon: Icons.person_outline,
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? "ادخل الاسم" : null,
              ),
              const SizedBox(height: 16),

              // البريد الإلكتروني
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: _inputDecoration(
                  label: "البريد الإلكتروني",
                  icon: Icons.email_outlined,
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return "ادخل البريد الإلكتروني";
                  }
                  if (!v.contains("@")) {
                    return "بريد إلكتروني غير صحيح";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // كلمة المرور
              TextFormField(
                controller: passwordController,
                obscureText: _obscurePassword,
                decoration:
                    _inputDecoration(
                      label: "كلمة المرور",
                      icon: Icons.lock_outline,
                    ).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                validator: (v) {
                  if (v == null || v.isEmpty) {
                    return "ادخل كلمة المرور";
                  }
                  if (v.length < 6) {
                    return "كلمة المرور يجب أن تكون 6 أحرف على الأقل";
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // تأكيد كلمة المرور
              TextFormField(
                controller: confirmPasswordController,
                obscureText: _obscureConfirmPassword,
                decoration:
                    _inputDecoration(
                      label: "تأكيد كلمة المرور",
                      icon: Icons.lock_reset_outlined,
                    ).copyWith(
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          });
                        },
                      ),
                    ),
                validator: (v) {
                  if (v != passwordController.text) {
                    return "كلمتا المرور غير متطابقتين";
                  }
                  return null;
                },
              ),

              // ================== كود الاشتراك (للمدرس فقط) ==================
              if (selectedRole == _AccountRole.teacher) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: subscriptionCodeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _inputDecoration(
                    label: "كود تفعيل الاشتراك",
                    hint: "مثال: SAPEEL-9X2K4P",
                    icon: Icons.card_membership_outlined,
                  ),
                  validator: (v) {
                    if (selectedRole == _AccountRole.teacher &&
                        (v == null || v.trim().isEmpty)) {
                      return "ادخل كود تفعيل الاشتراك الخاص بك";
                    }
                    return null;
                  },
                ),
              ],

              // ================== كود المدرس (للمساعد فقط) ==================
              if (selectedRole == _AccountRole.assistant) ...[
                const SizedBox(height: 16),
                TextFormField(
                  controller: inviteCodeController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _inputDecoration(
                    label: "كود المدرس",
                    hint: "مثال : SBL84K",
                    icon: Icons.vpn_key_outlined,
                  ),
                  validator: (v) {
                    if (selectedRole == _AccountRole.assistant &&
                        (v == null || v.trim().isEmpty)) {
                      return "ادخل كود المدرس";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade50,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.amber.shade200),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: Colors.orange),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "احصل على كود الدعوة من المدرس، وبعد التسجيل سيصل إليه طلب انضمام ليوافق عليه.",
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.black87,
                            fontFamily: "cairo",
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 20),

              if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center,
                  ),
                ),

              SizedBox(
                height: 56,
                child: ElevatedButton(
                  onPressed: isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16213E),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.person_add_alt_1_rounded, size: 22),
                            SizedBox(width: 10),
                            Text(
                              "إنشاء الحساب",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'cairo',
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 12),

              Center(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontFamily: 'cairo',
                        color: Colors.black54,
                        fontSize: 14,
                      ),
                      children: [
                        TextSpan(text: "لديك حساب بالفعل؟ "),
                        TextSpan(
                          text: "تسجيل الدخول",
                          style: TextStyle(
                            color: Color(0xFF16213E),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
