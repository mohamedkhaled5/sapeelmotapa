import 'package:flutter/material.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kPrimaryLight = Color(0xFFEEF2FF);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);
const _kBorder = Color(0xFFE2E8F0);
const _kDanger = Color(0xFFB91C1C);

/// اسم الدور بالعربي زي ما بيتكتب في خانة التأكيد.
String roleWord(String role) => role == 'parent' ? 'ولي أمر' : 'مدرس';

/// توحيد المسافات وأشكال الألف والياء، عشان اختلاف الكتابة البسيط ما
/// يمنعش التسجيل.
String _normalizeRoleWord(String value) {
  return value
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ى', 'ي');
}

/// هل الكلمة اللي المستخدم كتبها مطابقة لاسم الدور؟
bool roleWordMatches({required String typed, required String role}) {
  return _normalizeRoleWord(typed) == _normalizeRoleWord(roleWord(role));
}

/// شاشة اختيار الدور لحساب جديد.
///
/// بتظهر بعد ما حساب Google يتأكد إنه مسجل دخول، بس لو مفيش مستند حساب
/// ليه. الحساب الموجود مش بيشوف الشاشة دي خالص.
class RoleSetupScreen extends StatefulWidget {
  const RoleSetupScreen({
    super.key,
    required this.onCreateProfile,
    required this.onCancel,
  });

  /// بتنشئ مستند الحساب بالدور المختار بعد التأكيد.
  final Future<void> Function(String role) onCreateProfile;

  /// بتسجل خروج الحساب اللي لسه مالوش مستند، وترجعه لشاشة الدخول.
  final VoidCallback onCancel;

  @override
  State<RoleSetupScreen> createState() => _RoleSetupScreenState();
}

class _RoleSetupScreenState extends State<RoleSetupScreen> {
  final TextEditingController _controller = TextEditingController();

  String? _role;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pick(String role) {
    setState(() {
      _role = role;
      _error = null;
      _controller.clear();
    });
  }

  void _back() {
    setState(() {
      _role = null;
      _error = null;
      _controller.clear();
    });
  }

  Future<void> _submit() async {
    final role = _role;
    if (role == null || _saving) return;

    if (!roleWordMatches(typed: _controller.text, role: role)) {
      setState(() => _error = 'الكلمة مش مطابقة، جرّب تاني');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      await widget.onCreateProfile(role);
      // الشاشة بتتبدل لوحدها لما مستند الحساب يوصل، فمفيش setState هنا.
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = 'تعذر إنشاء الحساب، جرّب تاني';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.person_pin_circle_rounded,
                size: 56,
                color: _kPrimary,
              ),
              const SizedBox(height: 12),
              const Text(
                'انت مين في التطبيق؟',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'cairo',
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                  color: _kNavy,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'حسابك جديد، والاختيار ده بيتحدد مرة واحدة وقت إنشاء الحساب '
                'ومش بيتغير بعد كده.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'cairo',
                  fontSize: 12,
                  height: 1.7,
                  color: _kHint,
                ),
              ),
              const SizedBox(height: 20),
              if (_role == null) ...[
                _roleOption(
                  icon: Icons.school_rounded,
                  title: 'مدرس',
                  subtitle: 'بتابع مجموعات وطلاب وحضور ودرجات',
                  value: 'teacher',
                ),
                const SizedBox(height: 10),
                _roleOption(
                  icon: Icons.family_restroom_rounded,
                  title: 'ولي أمر',
                  subtitle: 'بتابع سجلات ابني عند المدرس',
                  value: 'parent',
                ),
              ] else
                _confirmSection(),
              const SizedBox(height: 20),
              TextButton(
                onPressed: _saving ? null : widget.onCancel,
                child: const Text(
                  'إلغاء وتسجيل الخروج',
                  style: TextStyle(fontFamily: 'cairo', color: _kHint),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _confirmSection() {
    final word = roleWord(_role!);
    final meaning = _role == 'parent'
        ? 'ولي الأمر بيمتابع سجلات ابنه عند المدرس، ومش بيدير مجموعات ولا طلاب.'
        : 'المدرس بيدير مجموعات وطلاب وحضور ودرجات، وبيدّي أكواد للطلاب.';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _kPrimaryLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'تأكيد الاختيار',
            style: TextStyle(
              fontFamily: 'cairo',
              fontWeight: FontWeight.bold,
              color: _kNavy,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            meaning,
            style: const TextStyle(fontFamily: 'cairo', height: 1.7),
          ),
          const SizedBox(height: 8),
          const Text(
            'الدور بيتحدد مرة واحدة ومش بيتغير من التطبيق بعد كده.',
            style: TextStyle(fontFamily: 'cairo', height: 1.7, color: _kDanger),
          ),
          const SizedBox(height: 8),
          Text(
            'لو متأكد، اكتب الكلمة دي بالظبط في الخانة: $word',
            style: const TextStyle(fontFamily: 'cairo', height: 1.6),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_saving,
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
                color: _kDanger,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              TextButton(
                onPressed: _saving ? null : _back,
                child: const Text(
                  'رجوع',
                  style: TextStyle(fontFamily: 'cairo'),
                ),
              ),
              const Spacer(),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'تأكيد',
                        style: TextStyle(fontFamily: 'cairo'),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _roleOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required String value,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _pick(value),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            Icon(icon, color: _kPrimary),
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
                      color: _kHint,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: _kHint),
          ],
        ),
      ),
    );
  }
}
