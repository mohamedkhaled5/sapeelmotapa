import 'package:flutter/material.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/features/child_follow/child_follow_service.dart';

const _kPrimary = Color(0xFF0EA5E9);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);
const _kBorder = Color(0xFFE2E8F0);
const _kPageBg = Color(0xFFF8FAFC);

/// صفحة مستقلة في تطبيق المدرس: متابعة أبناء المدرس عند مدرسين تانيين.
/// ملهاش علاقة بشاشات ولي الأمر ولا بدور الحساب.
class ChildFollowScreen extends StatefulWidget {
  const ChildFollowScreen({super.key});

  @override
  State<ChildFollowScreen> createState() => _ChildFollowScreenState();
}

class _ChildFollowScreenState extends State<ChildFollowScreen> {
  late final ChildFollowService _service;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _service = ChildFollowService(ownerUid: AppSession.effectiveTeacherId);
    _enable();
  }

  Future<void> _enable() async {
    try {
      await _service.ensureEnabled();
    } catch (_) {
      // لو التفعيل فشل، القواعد هترفض الربط وهنقول الخطأ وقتها.
    }
    if (mounted) setState(() => _ready = true);
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'cairo')),
      ),
    );

  Future<void> _addByCode() async {
    final controller = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'إضافة ابن بكود الطالب',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(
            hintText: 'كود الطالب',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء', style: TextStyle(fontFamily: 'cairo')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('إضافة', style: TextStyle(fontFamily: 'cairo')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (code == null || !mounted) return;
    try {
      await _service.linkWithCode(code);
      if (mounted) _showMessage('تم ربط الطالب');
    } on ChildFollowException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('تعذر ربط الطالب، تأكد من الكود وحاول تاني');
    }
  }

  Future<void> _unlink(ChildFollowLink link) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'إلغاء الربط',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
        content: const Text(
          'هيبطل يظهر لك سجلات الطالب ده.',
          style: TextStyle(fontFamily: 'cairo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('رجوع', style: TextStyle(fontFamily: 'cairo')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('إلغاء الربط', style: TextStyle(fontFamily: 'cairo')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _service.unlink(link);
      if (mounted) _showMessage('تم إلغاء الربط');
    } catch (_) {
      if (mounted) _showMessage('تعذر إلغاء الربط');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        foregroundColor: _kNavy,
        title: const Text(
          'متابعة أبنائي',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addByCode,
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'إضافة كود طالب',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      body: !_ready
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<List<ChildFollowLink>>(
              stream: _service.watchLinks(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _centered(
                    'تعذر تحميل القائمة. تأكد إن الحساب مفعّل عليه متابعة الأبناء.',
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final links = snapshot.data!;
                if (links.isEmpty) {
                  return _centered(
                    'مفيش أبناء مربوطين. اضغط "إضافة كود طالب" وحط الكود اللي '
                    'المدرس التاني بعتهولك.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: links.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final link = links[index];
                    return _ChildCard(
                      link: link,
                      service: _service,
                      onUnlink: () => _unlink(link),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _centered(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(fontFamily: 'cairo', color: _kHint, height: 1.6),
      ),
    ),
  );
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.link,
    required this.service,
    required this.onUnlink,
  });

  final ChildFollowLink link;
  final ChildFollowService service;
  final VoidCallback onUnlink;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _kBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _kPrimary.withValues(alpha: 0.12),
          child: const Icon(Icons.child_care_rounded, color: _kPrimary),
        ),
        title: FutureBuilder<Map<String, dynamic>?>(
          future: service.loadFollowerView(link),
          builder: (context, snapshot) {
            final name = snapshot.data?['name'] as String?;
            return Text(
              name ?? 'طالب',
              style: const TextStyle(
                fontFamily: 'cairo',
                fontWeight: FontWeight.bold,
                color: _kNavy,
              ),
            );
          },
        ),
        subtitle: FutureBuilder<Map<String, dynamic>?>(
          future: service.loadFollowerView(link),
          builder: (context, snapshot) {
            final teacherName =
                snapshot.data?['teacherName'] as String? ?? 'مدرس';
            return Text(
              'عند: $teacherName',
              style: const TextStyle(fontFamily: 'cairo', color: _kHint),
            );
          },
        ),
        trailing: IconButton(
          tooltip: 'إلغاء الربط',
          onPressed: onUnlink,
          icon: const Icon(Icons.link_off_rounded, color: _kHint),
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => ChildFollowDetailsScreen(link: link, service: service),
          ),
        ),
      ),
    );
  }
}

/// سجلات الطالب: الحضور والدرجات، للقراءة بس.
class ChildFollowDetailsScreen extends StatefulWidget {
  const ChildFollowDetailsScreen({
    super.key,
    required this.link,
    required this.service,
  });

  final ChildFollowLink link;
  final ChildFollowService service;

  @override
  State<ChildFollowDetailsScreen> createState() =>
      _ChildFollowDetailsScreenState();
}

class _ChildFollowDetailsScreenState extends State<ChildFollowDetailsScreen> {
  late Future<List<Map<String, dynamic>>> _activities;
  late Future<List<String>> _groups;

  @override
  void initState() {
    super.initState();
    _activities = widget.service.loadActivities(widget.link);
    _groups = widget.service.loadGroupNames(widget.link);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        foregroundColor: _kNavy,
        title: const Text(
          'سجلات الطالب',
          style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _activities,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'تعذر تحميل السجلات',
                  style: TextStyle(fontFamily: 'cairo', color: _kHint),
                ),
              ),
            );
          }
          final activities = snapshot.data ?? const <Map<String, dynamic>>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FutureBuilder<List<String>>(
                future: _groups,
                builder: (context, groupSnapshot) {
                  final groups = groupSnapshot.data ?? const <String>[];
                  if (groups.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: groups
                          .map(
                            (group) => Chip(
                              label: Text(
                                group,
                                style: const TextStyle(fontFamily: 'cairo'),
                              ),
                            ),
                          )
                          .toList(growable: false),
                    ),
                  );
                },
              ),
              if (activities.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 24),
                  child: Text(
                    'مفيش سجلات لحد الآن',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontFamily: 'cairo', color: _kHint),
                  ),
                ),
              ...activities.map(_activityTile),
            ],
          );
        },
      ),
    );
  }

  Widget _activityTile(Map<String, dynamic> activity) {
    final type = activity['type'] as String? ?? '';
    final isExam = type == 'exam';
    final date = activity['date'] as String? ?? '';
    final title = isExam
        ? (activity['examName'] as String? ?? 'امتحان')
        : 'حضور';
    final present = activity['attendancePresent'] == true;
    final currentDegree = activity['currentDegree']?.toString();
    final maxDegree = activity['maxDegree']?.toString();
    final subtitle = isExam
        ? (currentDegree != null && maxDegree != null
              ? 'الدرجة: $currentDegree من $maxDegree'
              : '')
        : (present ? 'حاضر' : 'غائب');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorder),
      ),
      child: ListTile(
        leading: Icon(
          isExam ? Icons.assignment_rounded : Icons.event_available_rounded,
          color: isExam ? _kPrimary : const Color(0xFF10B981),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'cairo',
            fontWeight: FontWeight.bold,
            color: _kNavy,
          ),
        ),
        subtitle: Text(
          '$subtitle${date.isEmpty ? '' : ' • ${date.split('T').first}'}',
          style: const TextStyle(fontFamily: 'cairo', color: _kHint),
        ),
      ),
    );
  }
}
