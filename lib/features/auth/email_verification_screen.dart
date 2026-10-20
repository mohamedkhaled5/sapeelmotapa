import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await user.sendEmailVerification();
      _message('أرسلنا رابط التفعيل إلى ${user.email ?? 'بريدك الإلكتروني'}');
    } on FirebaseAuthException catch (error) {
      _message(error.code == 'too-many-requests'
          ? 'انتظر قليلًا قبل طلب رابط جديد.'
          : 'تعذر إرسال رابط التفعيل. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkVerification() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _busy = true);
    try {
      await user.reload();
      if (FirebaseAuth.instance.currentUser?.emailVerified == true) {
        final messenger = ScaffoldMessenger.of(context);
        await FirebaseAuth.instance.signOut();
        messenger.showSnackBar(
          const SnackBar(content: Text('تم تفعيل البريد. سجّل الدخول الآن.')),
        );
      } else {
        _message('لم يتم تفعيل البريد بعد. افتح الرابط المرسل إليك.');
      }
    } catch (_) {
      _message('تعذر التحقق الآن. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _signOut() async => FirebaseAuth.instance.signOut();

  @override
  Widget build(BuildContext context) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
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
