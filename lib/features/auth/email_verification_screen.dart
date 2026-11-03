import 'package:flutter/material.dart';
import 'package:seba/features/auth/auth_dependencies.dart';
import 'package:seba/features/auth/domain/exceptions/email_verification_exception.dart';

class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({super.key});

  @override
  State<EmailVerificationScreen> createState() =>
      _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _busy = false;

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _resend() async {
    final email = AuthDependencies.currentUserEmail();
    if (email == null) return;

    setState(() => _busy = true);
    try {
      await AuthDependencies.resendCurrentUserVerificationEmail();
      _message('أرسلنا رابط التفعيل إلى $email');
    } on EmailVerificationException catch (error) {
      _message(
        error.failure == EmailVerificationFailure.tooManyRequests
            ? 'انتظر قليلًا قبل طلب رابط جديد.'
            : 'تعذر إرسال رابط التفعيل. حاول مرة أخرى.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkVerification() async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final isVerified =
          await AuthDependencies.checkCurrentUserEmailVerification();
      if (isVerified == null) return;

      if (isVerified) {
        await AuthDependencies.signOutCurrentUser();
        if (!mounted) return;
        messenger.showSnackBar(
          const SnackBar(content: Text('تم تفعيل البريد. سجّل الدخول الآن.')),
        );
      } else {
        if (!mounted) return;
        _message('لم يتم تفعيل البريد بعد. افتح الرابط المرسل إليك.');
      }
    } catch (_) {
      _message('تعذر التحقق الآن. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() => AuthDependencies.signOutCurrentUser();

  @override
  Widget build(BuildContext context) {
    final email = AuthDependencies.currentUserEmail() ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('تفعيل البريد الإلكتروني')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.mark_email_unread_outlined, size: 72),
              const SizedBox(height: 20),
              const Text(
                'أرسلنا رابط تفعيل حسابك إلى بريدك الإلكتروني. افتح الرابط ثم ارجع واضغط «تم التفعيل».'
                '\n\nإذا لم تجد الرسالة، افحص مجلد الرسائل غير المرغوب فيها (Spam أو Junk).',
                textAlign: TextAlign.center,
              ),
              if (email.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(email, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _checkVerification,
                child: const Text('تم التفعيل، تحقق الآن'),
              ),
              TextButton(
                onPressed: _busy ? null : _resend,
                child: const Text('إعادة إرسال رابط التفعيل'),
              ),
              TextButton(
                onPressed: _busy ? null : _signOut,
                child: const Text('تسجيل الخروج'),
              ),
              if (_busy) const CircularProgressIndicator(),
            ],
          ),
        ),
      ),
    );
  }
}
