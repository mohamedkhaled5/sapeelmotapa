import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:seba/features/parent/domain/entities/parent_activity.dart';
import 'package:seba/features/parent/domain/entities/parent_child_details.dart';
import 'package:seba/features/parent/parent_children_dependencies.dart';

const _kPrimary = Color(0xFF4F46E5);
const _kPrimaryLight = Color(0xFFEEF2FF);
const _kNavy = Color(0xFF0F172A);
const _kHint = Color(0xFF64748B);
const _kCardBorder = Color(0xFFE2E8F0);
const _kSuccess = Color(0xFF10B981);

/// Read-only activity history for every group linked to this student.
class ParentStudentRecordsScreen extends StatelessWidget {
  const ParentStudentRecordsScreen({
    super.key,
    required this.studentName,
    required this.teacherId,
    required this.studentId,
    required this.groups,
  });

  final String studentName;
  final String teacherId;
  final String studentId;
  final List<ParentGroup> groups;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          title: Text(studentName, style: const TextStyle(fontFamily: 'cairo')),
        ),
        body: const Center(
          child: Text(
            'لا توجد مجموعات لعرض سجلاتها',
            style: TextStyle(fontFamily: 'cairo', color: _kHint),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: groups.length,
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF8FAFC),
          foregroundColor: _kNavy,
          title: Text(
            studentName,
            style: const TextStyle(
              fontFamily: 'cairo',
              fontWeight: FontWeight.bold,
            ),
          ),
          bottom: TabBar(
            isScrollable: groups.length > 2,
            indicatorColor: _kPrimary,
            labelColor: _kPrimary,
            unselectedLabelColor: _kHint,
            labelStyle: const TextStyle(
              fontFamily: 'cairo',
              fontWeight: FontWeight.bold,
            ),
            tabs: groups
                .map(
                  (group) => Tab(
                    text:
                        group.subject ??
                        group.name ??
                        group.grade ??
                        'المجموعة',
                  ),
                )
                .toList(),
          ),
        ),
        body: TabBarView(
          children: groups
              .map(
                (group) => _GroupRecordsList(
                  teacherId: teacherId,
                  studentId: studentId,
                  group: group,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

class _GroupRecordsList extends StatelessWidget {
  const _GroupRecordsList({
    required this.teacherId,
    required this.studentId,
    required this.group,
  });
  final String teacherId;
  final String studentId;
  final ParentGroup group;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ParentActivity>>(
      stream: ParentChildrenDependencies.watchActivities(
        teacherId: teacherId,
        studentId: studentId,
      ),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text(
              'تعذر تحميل السجلات',
              style: TextStyle(fontFamily: 'cairo'),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: _kPrimary),
          );
        }
        final records =
            (snapshot.data ?? const <ParentActivity>[])
                // Legacy records may not have groupId. Keep those visible because
                // the old document does not contain enough data to assign a group.
                .where(
                  (activity) =>
                      activity.groupId == null ||
                      activity.groupId!.isEmpty ||
                      activity.groupId == group.id,
                )
                .toList()
              ..sort((a, b) => (b.date ?? '').compareTo(a.date ?? ''));
        if (records.isEmpty) {
          return const Center(
            child: Text(
              'لا توجد سجلات لهذه المجموعة بعد',
              style: TextStyle(fontFamily: 'cairo', color: _kHint),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: records.length,
          separatorBuilder: (_, index) => const SizedBox(height: 10),
          itemBuilder: (context, index) =>
              _ActivityCard(activity: records[index]),
        );
      },
    );
  }
}

class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.activity});
  final ParentActivity activity;

  @override
  Widget build(BuildContext context) {
    final isExam = activity.type == 'exam';
    final today = _isToday(activity.date);
    final date = activity.date == null
        ? null
        : DateTime.tryParse(activity.date!);
    final dateLabel = date == null
        ? 'تاريخ غير معروف'
        : DateFormat('EEEE، d MMMM yyyy', 'ar').format(date.toLocal());
    final status = isExam
        ? 'الدرجة: ${activity.currentDegree ?? '—'} / ${activity.maxDegree ?? '—'}'
        : activity.attendancePresent == true
        ? 'حاضر'
        : 'غائب';

    return Card(
      elevation: 0,
      color: today ? _kPrimaryLight : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: today ? _kPrimary : _kCardBorder,
          width: today ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isExam ? Icons.quiz_outlined : Icons.event_available_outlined,
                  color: today ? _kPrimary : _kHint,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isExam ? (activity.examName ?? 'امتحان') : 'سجل حضور',
                    style: const TextStyle(
                      fontFamily: 'cairo',
                      fontWeight: FontWeight.bold,
                      color: _kNavy,
                    ),
                  ),
                ),
                if (today)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'سجل اليوم',
                      style: TextStyle(
                        fontFamily: 'cairo',
                        color: _kPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              dateLabel,
              style: const TextStyle(
                fontFamily: 'cairo',
                color: _kHint,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              status,
              style: TextStyle(
                fontFamily: 'cairo',
                color: isExam
                    ? _kPrimary
                    : activity.attendancePresent == true
                    ? _kSuccess
                    : Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (activity.isParentNoteVisible &&
                activity.parentNote != null &&
                activity.parentNote!.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'ملاحظة: ${activity.parentNote}',
                style: const TextStyle(fontFamily: 'cairo', color: _kNavy),
              ),
            ],
            if ((activity.studentRating ?? 0) > 0) ...[
              const SizedBox(height: 6),
              Text(
                'التقييم: ${activity.studentRating!.toStringAsFixed(activity.studentRating! % 1 == 0 ? 0 : 1)}',
                style: const TextStyle(fontFamily: 'cairo', color: _kHint),
              ),
            ],
          ],
        ),
      ),
    );
  }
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
