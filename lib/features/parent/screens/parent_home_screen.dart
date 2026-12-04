import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:seba/features/parent/parent_children_service.dart';
import 'package:seba/features/parent/screens/parent_settings_screen.dart';
import 'package:seba/features/parent/screens/parent_student_records_screen.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';
import 'package:seba/features/parent/parent_auth_dependencies.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);
const _kCardBorder = Color(0xFFE2E8F0);
const _kSuccess = Color(0xFF10B981);

/// Parent landing page. Each linked student appears once, with group tabs inside.
class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});

  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  late final String _parentUid;
  late final ParentChildrenService _childrenService;

  @override
  void initState() {
    super.initState();
    _parentUid = ParentAuthDependencies.currentSession()?.uid ?? '';
    _childrenService = ParentChildrenService(parentUid: _parentUid);
  }

  Future<void> _showAddCodeDialog() async {
    final code = await showDialog<String>(
      context: context,
      builder: (_) => const _AddStudentCodeDialog(),
    );
    if (code == null || !mounted) return;
    try {
      await _childrenService.addChild(studentCode: code);
      if (mounted) _showMessage('تمت إضافة الطالب بنجاح');
    } on InvalidStudentCodeException {
      if (mounted) _showMessage('كود غير صحيح');
    } catch (_) {
      if (mounted) _showMessage('تعذر إضافة الطالب، حاول مرة أخرى');
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'cairo')),
      ),
    );

  Future<void> _confirmRemove(ChildLink link) async {
    final docId = '${link.teacherId}_${link.studentId}';
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(
          'حذف الطالب من القائمة؟',
          style: TextStyle(fontFamily: 'cairo'),
        ),
        content: const Text(
          'لن يؤدي ذلك إلى حذف بيانات الطالب أو سجلاته.',
          style: TextStyle(fontFamily: 'cairo'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirm == true) await _childrenService.removeChild(docId);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF8FAFC),
    appBar: AppBar(
      backgroundColor: const Color(0xFFF8FAFC),
      foregroundColor: _kNavy,
      title: const Text(
        'أبنائي',
        style: TextStyle(fontFamily: 'cairo', fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          tooltip: 'الإعدادات',
          icon: const Icon(Icons.settings_outlined),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => const ParentSettingsScreen(),
            ),
          ),
        ),
      ],
    ),
    body: StreamBuilder<List<ChildLink>>(
      stream: _childrenService.childrenStream(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل قائمة الأبناء',
              style: TextStyle(fontFamily: 'cairo'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _kPrimary),
          );
        }
        final links = snapshot.data ?? const <ChildLink>[];
        if (links.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.people_alt_outlined,
                    size: 58,
                    color: _kHint,
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'لم تضف أي طالب بعد',
                    style: TextStyle(
                      fontFamily: 'cairo',
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: _kNavy,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _showAddCodeDialog,
                    icon: const Icon(Icons.add),
                    label: const Text(
                      'إضافة كود طالب',
                      style: TextStyle(fontFamily: 'cairo'),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
          itemCount: links.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) => _ParentChildCard(
            link: links[index],
            childrenService: _childrenService,
            onRemove: () => _confirmRemove(links[index]),
          ),
        );
      },
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _showAddCodeDialog,
      backgroundColor: _kPrimary,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add),
      label: const Text(
        'إضافة كود طالب',
        style: TextStyle(fontFamily: 'cairo'),
      ),
    ),
  );
}

/// Owns the input controller for the full lifetime of the dialog route.
class _AddStudentCodeDialog extends StatefulWidget {
  const _AddStudentCodeDialog();

  @override
  State<_AddStudentCodeDialog> createState() => _AddStudentCodeDialogState();
}

class _AddStudentCodeDialogState extends State<_AddStudentCodeDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text(
      'إضافة كود طالب',
      style: TextStyle(fontFamily: 'cairo', color: _kNavy),
    ),
    content: TextField(
      controller: _controller,
      textCapitalization: TextCapitalization.characters,
      decoration: const InputDecoration(hintText: 'SBL-XXXX-XXXX'),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('إلغاء'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, _controller.text),
        child: const Text('إضافة'),
      ),
    ],
  );
}

class _ParentChildCard extends StatelessWidget {
  const _ParentChildCard({
    required this.link,
    required this.childrenService,
    required this.onRemove,
  });
  final ChildLink link;
  final ParentChildrenService childrenService;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => FutureBuilder<ParentChildDetails>(
    future: childrenService.getChildDetails(
      teacherId: link.teacherId,
      studentId: link.studentId,
    ),
    builder: (context, presentationSnapshot) {
      if (presentationSnapshot.connectionState == ConnectionState.waiting) {
        return const Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: _kPrimary)),
          ),
        );
      }
      if (!presentationSnapshot.hasData) {
        return Card(
          child: ListTile(
            title: const Text('تعذر تحميل بيانات الطالب'),
            trailing: IconButton(
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline),
            ),
          ),
        );
      }
      final data = presentationSnapshot.data!;
      return StreamBuilder<List<ParentActivity>>(
        stream: childrenService.activitiesStream(
          teacherId: link.teacherId,
          studentId: link.studentId,
        ),
        builder: (context, activitySnapshot) {
          final activities =
              (activitySnapshot.data ?? const <ParentActivity>[])
                  .where((activity) => data.groupIds.contains(activity.groupId))
                  .toList()
                ..sort((a, b) => (b.date ?? '').compareTo(a.date ?? ''));
          final todayCount = activities
              .where((activity) => _isToday(activity.date))
              .length;
          final latest = activities.isEmpty ? null : activities.first;
          return Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: _kCardBorder),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ParentStudentRecordsScreen(
                    studentName: data.studentName ?? 'طالب',
                    teacherId: link.teacherId,
                    studentId: link.studentId,
                    groups: data.groups,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            data.studentName ?? 'طالب',
                            style: const TextStyle(
                              fontFamily: 'cairo',
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                              color: _kNavy,
                            ),
                          ),
                        ),
                        if (todayCount > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              'سجل اليوم · $todayCount',
                              style: const TextStyle(
                                fontFamily: 'cairo',
                                color: _kSuccess,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        IconButton(
                          tooltip: 'إزالة من أبنائي',
                          onPressed: onRemove,
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: _kHint,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'المدرس: ${data.teacherName}',
                      style: const TextStyle(
                        fontFamily: 'cairo',
                        color: _kHint,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (data.groups.isEmpty)
                      const Text(
                        'لا توجد مجموعات مرتبطة بهذا الطالب',
                        style: TextStyle(fontFamily: 'cairo', color: _kHint),
                      )
                    else
                      ...data.groups.map(
                        (group) => Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            '${group.subject ?? group.name ?? 'مجموعة'}${group.grade == null ? '' : ' · ${group.grade}'}',
                            style: const TextStyle(
                              fontFamily: 'cairo',
                              color: _kNavy,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      latest == null
                          ? 'لا توجد سجلات بعد'
                          : 'آخر سجل: ${_formatDate(latest.date)} · ${_activityLabel(latest)}',
                      style: const TextStyle(
                        fontFamily: 'cairo',
                        color: _kHint,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

bool _isToday(String? value) {
  if (value == null) return false;
  final date = DateTime.tryParse(value)?.toLocal();
  final now = DateTime.now();
  return date != null &&
      date.year == now.year &&
      date.month == now.month &&
      date.day == now.day;
}

String _formatDate(String? value) {
  final date = value == null ? null : DateTime.tryParse(value);
  return date == null
      ? 'تاريخ غير معروف'
      : DateFormat('d MMMM yyyy', 'ar').format(date.toLocal());
}

String _activityLabel(ParentActivity activity) {
  if (activity.type == 'exam') {
    final examName = activity.examName == null ? '' : ' ${activity.examName}';
    return 'امتحان$examName (${activity.currentDegree ?? '—'}/${activity.maxDegree ?? '—'})';
  }
  return activity.attendancePresent == true ? 'حضور' : 'غياب';
}
