import 'package:flutter/material.dart';
import 'package:seba/features/parent/domain/exceptions/parent_registration_exception.dart';
import 'package:seba/features/parent/parent_auth_dependencies.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kHint = Color(0xFF64748B);

/// Registration form dedicated to parent accounts.
class ParentRegisterScreen extends StatefulWidget {
  const ParentRegisterScreen({super.key});

  @override
  State<ParentRegisterScreen> createState() => _ParentRegisterScreenState();
}

class _ParentRegisterScreenState extends State<ParentRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final name = _nameController.text.trim();
      await ParentAuthDependencies.registerParent(
        name: name,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text(
            'فعّل بريدك الأول',
            style: TextStyle(fontFamily: 'cairo'),
          ),
          content: const Text(
            'بعتنا رسالة تفعيل على بريدك. لازم تفتحها وتأكد الحساب قبل ما تقدر تسجل الدخول.',
            style: TextStyle(fontFamily: 'cairo'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('تمام'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on ParentRegistrationException catch (error) {
      if (mounted) {
        setState(
          () => _error = switch (error.failure) {
            ParentRegistrationFailure.emailAlreadyInUse =>
              'هذا البريد مسجل بالفعل',
            ParentRegistrationFailure.weakPassword => 'كلمة المرور ضعيفة',
            ParentRegistrationFailure.invalidEmail =>
              'البريد الإلكتروني غير صحيح',
            ParentRegistrationFailure.unknown =>
              'تعذر إنشاء الحساب، حاول مرة أخرى',
          },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تسجيل ولي أمر')),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const SizedBox(height: 12),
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
                        'assets/icon/sapeel.png',
                        width: 105,
                        height: 105,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'إنشاء حساب جديد',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF16213E),
                    fontFamily: 'cairo',
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'أنشئ حساب ولي أمر لمتابعة سجلات أبنائك',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.black54, fontFamily: 'cairo'),
                ),
                const SizedBox(height: 28),
                _field(
                  _nameController,
                  'الاسم',
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 14),
                _field(
                  _emailController,
                  'البريد الإلكتروني',
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 14),
                _field(_passwordController, 'كلمة المرور', obscure: true),
                const SizedBox(height: 14),
                _field(
                  _confirmController,
                  'تأكيد كلمة المرور',
                  obscure: true,
                  validator: (value) => value != _passwordController.text
                      ? 'كلمتا المرور غير متطابقتين'
                      : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Text(_error!, style: const TextStyle(color: Colors.red)),
                ],
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kPrimary,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _busy ? null : _register,
                    child: _busy
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'إنشاء الحساب',
                            style: TextStyle(
                              fontFamily: 'cairo',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'سيتم استخدام الكود الذي يرسله المدرس لربط أبنائك بحسابك.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontFamily: 'cairo', color: _kHint),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool obscure = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    String? Function(String?)? validator,
  }) => TextFormField(
    controller: controller,
    obscureText: obscure,
    keyboardType: keyboardType,
    textCapitalization: textCapitalization,
    decoration: InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    ),
    validator:
        validator ??
        (value) =>
            value == null || value.trim().isEmpty ? 'هذا الحقل مطلوب' : null,
  );
}
