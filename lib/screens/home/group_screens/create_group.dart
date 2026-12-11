import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:seba/core/firestore_batch_writer.dart';
import 'package:seba/core/student_follower_view.dart';
import 'package:seba/core/time_utils.dart';
import 'package:seba/features/auth/firestore_path.dart';
import 'package:seba/model/group_model.dart';
import 'package:seba/model/grade_model.dart';
import 'package:seba/model/subject_model.dart';

const List<String> _weekDays = [
  "السبت",
  "الأحد",
  "الاثنين",
  "الثلاثاء",
  "الأربعاء",
  "الخميس",
  "الجمعة",
];
const List<int> _numberOfWeekDays = [1, 2, 3, 4, 5, 6, 7];

// ================== نظام الألوان الحديث والموحد ==================
const _kPrimary = Color(0xFF4F46E5); // بنفسجي نيلي عصري
const _kPrimaryLight = Color(0xFFEEF2FF); // خلفية زاهية خفيفة
const _kNavy = Color(0xFF0F172A); // نصوص وداكن
const _kNavyLight = Color(0xFF334155); // نصوص فرعية
const _kIconBg = Color(0xFFF1F5F9); // خلفية الأيقونات
const _kPageBg = Color(0xFFF8FAFC); // خلفية الصفحة
const _kHint = Color(0xFF64748B); // التلميحات
const _kCardBorder = Color(0xFFE2E8F0); // الحدود الناعمة
const _kWarning = Color(0xFFF59E0B); // تحذير كهرماني
const _kWarningBg = Color(0xFFFEF3C7); // خلفية التحذير الناعمة

class CreateGroupScreen extends StatefulWidget {
  final GroupModel? group;
  const CreateGroupScreen({super.key, this.group});

  @override
  State<CreateGroupScreen> createState() => _CreateGroupScreenState();
}

class _CreateGroupScreenState extends State<CreateGroupScreen> {
  final TextEditingController groupNameController = TextEditingController();

  String? selectedSubject;
  String? selectedGrade;

  int selectedNumOfDays = 2;
  List<String> selectedDaysName = ["السبت", "الأحد"];

  TimeOfDay? startTime;
  TimeOfDay? endTime;

  Future<void> pickStartTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: startTime ?? TimeOfDay.now(),
    );
    if (time != null) setState(() => startTime = time);
  }

  Future<void> pickEndTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: endTime ?? TimeOfDay.now(),
    );
    if (time != null) setState(() => endTime = time);
  }

  bool _validate() {
    if (groupNameController.text.trim().isEmpty) {
      _showSnack("اكتب اسم المجموعة");
      return false;
    }
    if (selectedSubject == null) {
      _showSnack("اختر المادة");
      return false;
    }
    if (selectedGrade == null) {
      _showSnack("اختر الصف");
      return false;
    }
    if (selectedDaysName.isEmpty) {
      _showSnack("اختر أيام المجموعة");
      return false;
    }
    if (startTime == null || endTime == null) {
      _showSnack("حدد وقت الحصة");
      return false;
    }
    return true;
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'cairo')),
      ),
    );
  }

  Future<void> saveGroup() async {
    if (!_validate()) return;

    final doc = await FirestorePaths.groups.add({
      "name": groupNameController.text.trim(),
      "subject": selectedSubject,
      "grade": selectedGrade,
      "daysName": selectedDaysName,
      "startTime": startTime!.format(context),
      "endTime": endTime!.format(context),
      "createdAt": DateTime.now().toIso8601String(),
    });
    await doc.get();

    if (!mounted) return;
    _showSnack("تم إنشاء المجموعة بنجاح");
    Navigator.pop(context);
  }

  Future<void> updateGroup(String groupId) async {
    if (!_validate()) return;

    final name = groupNameController.text.trim();
    await FirestorePaths.groups.doc(groupId).update({
      "name": name,
      "subject": selectedSubject,
      "grade": selectedGrade,
      "daysName": selectedDaysName,
      "startTime": startTime!.format(context),
      "endTime": endTime!.format(context),
    });
    final synced = await _syncNameToStudents(groupId, name);

    if (!mounted) return;
    _showSnack(
      synced
          ? "تم تعديل المجموعة بنجاح"
          : "اتعدل اسم المجموعة، بس مش اتحدّث عند كل طلابها",
    );
    Navigator.pop(context);
  }

  /// ولي الأمر اللي بيتابع طالب مش مسموح له يقرا مستند المجموعة، فاسم
  /// المجموعة متخزن كوبي على مستند كل طالب. أي تعديل في الاسم لازم
  /// يحدّث الكوبي عند طلاب المجموعة، وإلا الاسم اللي ولي الأمر شايفه
  /// يفضل قديم.
  Future<bool> _syncNameToStudents(String groupId, String name) async {
    try {
      final snapshot = await FirestorePaths.students
          .where('groupIds', arrayContains: groupId)
          .get();
      if (snapshot.docs.isEmpty) return true;
      final writer = FirestoreBatchWriter();
      for (final doc in snapshot.docs) {
        await writer.set(
          StudentFollowerView.refFor(doc.reference),
          StudentFollowerView.viewFromStudentData(
            doc.data(),
            extra: {
              'groupNames': {groupId: name},
            },
          ),
          merge: true,
        );
      }
      await writer.commit();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// بيرجّع null لو الوقت المخزّن مش مفهوم، بدل ما يرمي استثناء ويقفل
  /// الشاشة على المدرس. التفسير نفسه في TimeUtils عشان يتغطى 12 ساعة
  /// و24 ساعة والأرقام العربية.
  TimeOfDay? _parseTime(String time) {
    final minutes = TimeUtils.parseToMinutes(time);
    if (minutes == null) return null;
    return TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);
  }

  @override
  void initState() {
    super.initState();

    if (widget.group != null) {
      groupNameController.text = widget.group!.name ?? "";
      selectedSubject = widget.group!.subject;
      selectedGrade = widget.group!.grade;

      selectedDaysName = List<String>.from(widget.group!.daysName ?? []);
      selectedNumOfDays = selectedDaysName.length;

      final storedStart = widget.group!.startTime;
      if (storedStart != null) {
        startTime = _parseTime(storedStart);
      }
      final storedEnd = widget.group!.endTime;
      if (storedEnd != null) {
        endTime = _parseTime(storedEnd);
      }
    } else {
      selectedNumOfDays = 2;
      selectedDaysName = List.generate(
        selectedNumOfDays,
        (index) => _weekDays[index],
      );
    }
  }

  @override
  void dispose() {
    groupNameController.dispose();
    super.dispose();
  }

  // ================== بوتوم شيت اختيار عام (مادة/صف/يوم) ==================
  Future<void> _showPicker({
    required String title,
    required List<String> options,
    required String? currentValue,
    required ValueChanged<String> onSelected,
    CollectionReference<Map<String, dynamic>>? addToCollection,
    String? addHint,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _GroupOptionPickerSheet(
        title: title,
        options: options,
        selectedValue: currentValue,
        onSelected: onSelected,
        collection: addToCollection,
        addHint: addHint,
        onMessage: _showSnack,
      ),
    );
  }

  // ================== عنصر البطاقة العام لكل حقل ==================
  Widget _fieldCard({
    required IconData icon,
    required String label,
    required String? valueText,
    required String placeholder,
    Widget? trailing,
    VoidCallback? onTap,
    Widget? customChild,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _kCardBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                ?trailing,
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child:
                        customChild ??
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              label,
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontFamily: 'cairo',
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: _kNavy,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              valueText ?? placeholder,
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontFamily: 'cairo',
                                fontSize: 12.5,
                                color: valueText == null ? _kHint : _kNavyLight,
                                fontWeight: valueText == null
                                    ? FontWeight.normal
                                    : FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                  ),
                ),
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: _kPrimaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: _kPrimary, size: 20),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        backgroundColor: _kPageBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        foregroundColor: _kNavy,
        title: Text(
          widget.group == null ? "إنشاء مجموعة" : "تعديل المجموعة",
          style: const TextStyle(
            fontFamily: 'cairo',
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: _kNavy,
          ),
        ),
        centerTitle: false,
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 16),
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _kPrimaryLight,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Image.asset(
                  "assets/icon/sapeel.png",
                  width: 28,
                  height: 28,
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // ================== اسم المجموعة ==================
          _fieldCard(
            icon: Icons.groups_2_rounded,
            label: "اسم المجموعة",
            valueText: null,
            placeholder: "",
            customChild: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text(
                  "اسم المجموعة",
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'cairo',
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: _kNavy,
                  ),
                ),
                const SizedBox(height: 2),
                TextField(
                  controller: groupNameController,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'cairo',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _kNavy,
                  ),
                  decoration: const InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    border: InputBorder.none,
                    hintText: "اكتب اسم المجموعة",
                    hintStyle: TextStyle(
                      fontFamily: 'cairo',
                      fontSize: 12.5,
                      color: _kHint,
                      fontWeight: FontWeight.normal,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ================== المادة ==================
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirestorePaths.subjects.snapshots(),
            builder: (context, snapshot) {
              final subjects = (snapshot.data?.docs ?? [])
                  .map((d) => SubjectModel.fromFirestore(d).name)
                  .toList();

              return _fieldCard(
                icon: Icons.menu_book_rounded,
                label: "المادة",
                valueText: selectedSubject,
                placeholder: "اختر المادة",
                trailing: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _kHint,
                ),
                onTap: () => _showPicker(
                  title: "اختر المادة",
                  options: subjects,
                  currentValue: selectedSubject,
                  onSelected: (v) => setState(() => selectedSubject = v),
                  addToCollection: FirestorePaths.subjects,
                  addHint: 'اسم المادة الجديدة',
                ),
              );
            },
          ),

          // ================== الصف الدراسي ==================
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirestorePaths.grades.snapshots(),
            builder: (context, snapshot) {
              final grades = (snapshot.data?.docs ?? [])
                  .map((d) => GradeModel.fromFirestore(d).name)
                  .toList();

              return _fieldCard(
                icon: Icons.school_rounded,
                label: "الصف الدراسي",
                valueText: selectedGrade,
                placeholder: "اختر الصف",
                trailing: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: _kHint,
                ),
                onTap: () => _showPicker(
                  title: "اختر الصف الدراسي",
                  options: grades,
                  currentValue: selectedGrade,
                  onSelected: (v) => setState(() => selectedGrade = v),
                  addToCollection: FirestorePaths.grades,
                  addHint: 'اسم الصف الجديد',
                ),
              );
            },
          ),

          // ================== عدد أيام المجموعة ==================
          _fieldCard(
            icon: Icons.calendar_month_rounded,
            label: "عدد أيام المجموعة",
            valueText: "$selectedNumOfDays أيام",
            placeholder: "",
            trailing: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: _kHint,
            ),
            onTap: () => _showPicker(
              title: "اختر عدد أيام المجموعة",
              options: _numberOfWeekDays.map((e) => e.toString()).toList(),
              currentValue: selectedNumOfDays.toString(),
              onSelected: (v) {
                setState(() {
                  selectedNumOfDays = int.parse(v);

                  if (selectedDaysName.length < selectedNumOfDays) {
                    while (selectedDaysName.length < selectedNumOfDays) {
                      selectedDaysName.add(_weekDays[0]);
                    }
                  } else {
                    selectedDaysName = selectedDaysName.sublist(
                      0,
                      selectedNumOfDays,
                    );
                  }
                });
              },
            ),
          ),

          // ================== أيام الدرس ==================
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: selectedNumOfDays,
            itemBuilder: (context, index) => _fieldCard(
              icon: Icons.event_repeat_rounded,
              label: 'اليوم ${index + 1}',
              valueText: selectedDaysName[index],
              placeholder: "اختر اليوم",
              trailing: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _kHint,
              ),
              onTap: () => _showPicker(
                title: "اختر اليوم",
                options: _weekDays,
                currentValue: selectedDaysName[index],
                onSelected: (v) => setState(() => selectedDaysName[index] = v),
              ),
            ),
          ),

          // ================== وقت البداية ==================
          _fieldCard(
            icon: Icons.schedule_rounded,
            label: "وقت البداية",
            valueText: startTime?.format(context),
            placeholder: "حدد وقت بداية المجموعة",
            onTap: pickStartTime,
          ),

          // ================== وقت النهاية ==================
          _fieldCard(
            icon: Icons.timer_off_rounded,
            label: "وقت النهاية",
            valueText: endTime?.format(context),
            placeholder: "حدد وقت نهاية المجموعة",
            onTap: pickEndTime,
          ),

          const SizedBox(height: 8),

          // ================== زر الحفظ ==================
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                if (widget.group == null) {
                  saveGroup();
                } else {
                  updateGroup(widget.group!.id!);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.group == null ? "حفظ المجموعة" : "تعديل المجموعة",
                    style: const TextStyle(
                      fontFamily: 'cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.check_circle_rounded, size: 20),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          // ================== تنبيه وتوجيه للإعدادات ==================
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kWarningBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _kWarning.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'لإضافة مواد أو صفوف دراسية جديدة، انتقل إلى صفحة الإعدادات من القائمة الرئيسية، ثم اضغط على صفحة "المواد والصفوف".',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontFamily: 'cairo',
                      fontSize: 12.5,
                      color: Colors.amber.shade900,
                      height: 1.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _kWarning.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lightbulb_rounded,
                    color: _kWarning,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupOptionPickerSheet extends StatefulWidget {
  const _GroupOptionPickerSheet({
    required this.title,
    required this.options,
    required this.selectedValue,
    required this.onSelected,
    required this.onMessage,
    this.collection,
    this.addHint,
  });

  final String title;
  final List<String> options;
  final String? selectedValue;
  final ValueChanged<String> onSelected;
  final CollectionReference<Map<String, dynamic>>? collection;
  final String? addHint;
  final ValueChanged<String> onMessage;

  @override
  State<_GroupOptionPickerSheet> createState() =>
      _GroupOptionPickerSheetState();
}

class _GroupOptionPickerSheetState extends State<_GroupOptionPickerSheet> {
  late final TextEditingController _controller;
  late final List<String> _options;
  late String? _selectedValue;
  bool _isAdding = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _options = List<String>.of(widget.options);
    _selectedValue = widget.selectedValue;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _addOption() async {
    final collection = widget.collection;
    final name = _controller.text.trim();
    if (collection == null || name.isEmpty || _isAdding) return;
    if (_options.any((item) => item.toLowerCase() == name.toLowerCase())) {
      widget.onMessage('هذا الاسم مضاف بالفعل');
      return;
    }

    setState(() => _isAdding = true);
    try {
      final existing = await collection
          .where('name', isEqualTo: name)
          .limit(1)
          .get();
      if (existing.docs.isNotEmpty) {
        widget.onMessage('هذا الاسم مضاف بالفعل');
        return;
      }
      await collection.add({'name': name});
      if (!mounted) return;
      setState(() {
        _options.insert(0, name);
        _selectedValue = name;
      });
      widget.onSelected(name);
      _controller.clear();
      widget.onMessage('تمت إضافة "$name"');
    } catch (error) {
      widget.onMessage('تعذرت الإضافة: $error');
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final availableHeight = (screenHeight - keyboardInset)
        .clamp(0.0, screenHeight)
        .toDouble();
    final optionsHeight = (availableHeight * 0.35)
        .clamp(80.0, 220.0)
        .toDouble();

    return SafeArea(
      top: false,
      child: AnimatedPadding(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: availableHeight * 0.85),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _kCardBorder,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    widget.title,
                    style: const TextStyle(
                      fontFamily: 'cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _kNavy,
                    ),
                  ),
                  if (widget.collection != null) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            textAlign: TextAlign.right,
                            decoration: InputDecoration(
                              hintText: widget.addHint,
                              isDense: true,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onSubmitted: (_) => _addOption(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          onPressed: _isAdding ? null : _addOption,
                          icon: _isAdding
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.add_rounded),
                          label: const Text('إضافة'),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  SizedBox(
                    height: optionsHeight,
                    child: _options.isEmpty
                        ? const Center(
                            child: Text(
                              'لا توجد خيارات مضافة بعد',
                              style: TextStyle(
                                fontFamily: 'cairo',
                                color: _kHint,
                              ),
                            ),
                          )
                        : ListView.separated(
                            itemCount: _options.length,
                            separatorBuilder: (_, _) => const Divider(
                              height: 1,
                              color: _kCardBorder,
                            ),
                            itemBuilder: (context, index) {
                              final option = _options[index];
                              final isSelected = option == _selectedValue;
                              return ListTile(
                                title: Text(
                                  option,
                                  style: TextStyle(
                                    fontFamily: 'cairo',
                                    fontWeight: isSelected
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                    color: isSelected ? _kPrimary : _kNavy,
                                  ),
                                ),
                                trailing: isSelected
                                    ? const Icon(
                                        Icons.check_circle_rounded,
                                        color: _kPrimary,
                                      )
                                    : null,
                                onTap: () {
                                  widget.onSelected(option);
                                  Navigator.pop(context);
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
