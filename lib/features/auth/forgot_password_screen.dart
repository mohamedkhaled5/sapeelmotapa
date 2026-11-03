import 'package:flutter/material.dart';
import 'package:seba/features/auth/auth_dependencies.dart';
import 'package:seba/features/auth/domain/exceptions/authentication_exception.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();

  bool isLoading = false;
  String? message;
  bool isError = false;

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      isLoading = true;
      message = null;
    });

    try {
      await AuthDependencies.resetPassword(emailController.text.trim());
      if (!mounted) return;
      setState(() {
        isError = false;
        message = "تم إرسال رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني";
      });
    } on AuthenticationException catch (error) {
      if (!mounted) return;
      setState(() {
        isError = true;
        message = error.failure == AuthenticationFailure.userNotFound
            ? 'لا يوجد حساب بهذا البريد الإلكتروني'
            : 'حدث خطأ، حاول مرة أخرى';
      });
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("نسيت كلمة المرور")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: "البريد الإلكتروني",
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? "ادخل البريد الإلكتروني"
                    : null,
              ),
              const SizedBox(height: 20),

              if (message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    message!,
                    style: TextStyle(
                      color: isError ? Colors.red : Colors.green,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              ElevatedButton(
                onPressed: isLoading ? null : _sendResetLink,
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text("إرسال رابط إعادة تعيين كلمة المرور"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
