import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:seba/core/student_follower_view.dart';
import 'package:seba/features/auth/auth_service.dart';
import 'package:seba/features/assistant/app_session.dart';
import 'package:seba/features/assistant/teacher_logo_storage.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  bool _isUploadingImage = false;
  bool _isSavingName = false;
  Uint8List? _teacherLogoBytes;

  @override
  void initState() {
    super.initState();
    _loadTeacherLogo();
  }

  Future<void> _loadTeacherLogo() async {
    final bytes = await TeacherLogoStorage.readBytes(AppSession.effectiveTeacherId);
    if (mounted) setState(() => _teacherLogoBytes = bytes);
  }

  Future<void> _pickTeacherLogo() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;
    setState(() => _isUploadingImage = true);
    try {
      final bytes = await FlutterImageCompress.compressWithFile(picked.path, minWidth: 400, minHeight: 400, quality: 65);
      if (bytes == null) throw StateError('تعذر تجهيز الصورة');
      await TeacherLogoStorage.save(AppSession.effectiveTeacherId, bytes);
      if (mounted) setState(() => _teacherLogoBytes = bytes);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم حفظ شعار المدرس')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تعذر حفظ الشعار: $e')));
    } finally { if (mounted) setState(() => _isUploadingImage = false); }
  }

  Future<void> _pickAndUploadImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70, // ضغط مبدئي للصورة
    );

    if (pickedFile == null) return;

    final file = File(pickedFile.path);

    setState(() {
      _isUploadingImage = true; // إظهار المؤشر
    });

    try {
      final authService = AuthService();
      await authService.updateProfileImage(file);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تحديث الصورة الشخصية بنجاح')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('حدث خطأ أثناء رفع الصورة: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingImage = false; // إخفاء المؤشر
        });
      }
    }
  }

  Future<void> _editTeacherName(String currentName) async {
    var editedName = currentName;
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تعديل اسم المدرس'),
        content: TextFormField(
          autofocus: true,
          initialValue: currentName,
          textAlign: TextAlign.right,
          decoration: const InputDecoration(
            labelText: 'اسم المدرس',
            border: OutlineInputBorder(),
          ),
          onChanged: (value) => editedName = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, editedName.trim()),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (!mounted ||
        newName == null ||
        newName.isEmpty ||
        newName == currentName) {
      return;
    }

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    setState(() => _isSavingName = true);
    var profileNameSaved = false;
    try {
      final firestore = FirebaseFirestore.instance;
      await firestore.collection('users').doc(userId).update({'name': newName});
      profileNameSaved = true;

      // Parent cards read the teacher name cached on each linked student.
      final students = await firestore
          .collection('users')
          .doc(userId)
          .collection('students')
          .get();
      for (var start = 0; start < students.docs.length; start += 400) {
        final batch = firestore.batch();
        final remaining = students.docs.length - start;
        final end = start + (remaining < 400 ? remaining : 400);
        for (final student in students.docs.sublist(start, end)) {
          batch.update(student.reference, {'teacherName': newName});
          batch.set(
            StudentFollowerView.refFor(student.reference),
            StudentFollowerView.viewFromStudentData(
              student.data(),
              teacherName: newName,
            ),
            SetOptions(merge: true),
          );
        }
        await batch.commit();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تم تحديث اسم المدرس')),
        );
      }
    } catch (error) {
      if (mounted) {
        final message = profileNameSaved
            ? 'تم حفظ الاسم، لكن تعذر تحديثه في بعض بطاقات الطلاب.'
            : 'تعذر تحديث الاسم: $error';
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _isSavingName = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';

    return Scaffold(
      appBar: AppBar(title: const Text("الصفحة الشخصية"), centerTitle: true),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text("لم يتم العثور على بيانات المستخدم"),
            );
          }

          final userData = snapshot.data!.data()!;
          final String name = userData['name'] ?? 'بدون اسم';
          final String email = userData['email'] ?? '';
          final String photoUrl = userData['photoUrl'] ?? '';

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                const SizedBox(height: 20),

                // 🖼️ عرض الصورة مع زري التحميل والكاميرا بتنسيق مظبوط
                Center(
                  child: SizedBox(
                    width: 120,
                    height: 120,
                    child: Stack(
                      alignment: Alignment.center,
                      clipBehavior:
                          Clip.none, // ليظهر زر الكاميرا خارج الحدود برتابة
                      children: [
                        // 1. الصورة الشخصية
                        buildProfileAvatar(
                          photoUrl,
                          isUploading: _isUploadingImage,
                        ),

                        // 2. مؤشر التحميل عند التحديث
                        if (_isUploadingImage)
                          Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.4),
                              shape: BoxShape.circle,
                            ),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            ),
                          ),

                        // 3. زر إضافة/تغيير الصورة (الكاميرا)
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: CircleAvatar(
                            backgroundColor: Theme.of(context).primaryColor,
                            radius: 18,
                            child: IconButton(
                              padding: EdgeInsets.zero,
                              icon: const Icon(
                                Icons.camera_alt,
                                size: 18,
                                color: Colors.white,
                              ),
                              onPressed: _isUploadingImage
                                  ? null
                                  : _pickAndUploadImage,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (userData['role'] == 'teacher')
                      _isSavingName
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            )
                          : IconButton(
                              tooltip: 'تعديل اسم المدرس',
                              onPressed: () => _editTeacherName(name),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  email,
                  style: const TextStyle(fontSize: 16, color: Colors.grey),
                ),

                const SizedBox(height: 30),
                const Divider(),

                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('شعار المدرس على بطاقات QR'),
                  subtitle: const Text('اختر الشعار الذي يظهر على بطاقات الطلاب'),
                  trailing: _isUploadingImage ? const CircularProgressIndicator() : const Icon(Icons.upload_rounded),
                  onTap: _isUploadingImage ? null : _pickTeacherLogo,
                ),

                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'معاينة كارت الطالب',
                    style: TextStyle(
                      fontFamily: 'cairo',
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: Colors.blueGrey.shade900,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Builder(
                  builder: (context) {
                    final logoBytes = _teacherLogoBytes;
                    return AspectRatio(
                      aspectRatio: 1.58,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x120F172A),
                              blurRadius: 14,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Center(
                                      child: logoBytes == null
                                          ? const Text(
                                              'ارفع الشعار لمعاينته',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontFamily: 'cairo',
                                                fontSize: 11,
                                                color: Colors.blueGrey,
                                              ),
                                            )
                                          : Image.memory(
                                              logoBytes,
                                              fit: BoxFit.contain,
                                              width: 90,
                                              height: 90,
                                            ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Center(
                                      child: QrImageView(
                                        data: 'SAPEEL-STUDENT:preview',
                                        version: QrVersions.auto,
                                        size: 82,
                                        backgroundColor: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Text(
                              'اسم الطالب',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'cairo',
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const Text(
                              'اسم المادة - الصف الدراسي',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: 'cairo',
                                color: Colors.blueGrey,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

                // باقي بيانات ومعلومات المدرس...
              ],
            ),
          );
        },
      ),
    );
  }
}

/// دالة مساعدة معالجة لصورة الـ Base64 ورابط الـ HTTP
Widget buildProfileAvatar(String photoUrl, {required bool isUploading}) {
  ImageProvider? imageProvider;

  if (photoUrl.isNotEmpty) {
    if (photoUrl.startsWith('http')) {
      // 🌐 صورة قادمة من جوجل أو رابط عادي
      imageProvider = NetworkImage(photoUrl);
    } else if (photoUrl.startsWith('data:image')) {
      // 🔤 صورة Base64 مخزنة في Firestore
      try {
        final base64Data = photoUrl.split(',').last;
        final bytes = base64Decode(base64Data);
        imageProvider = MemoryImage(bytes);
      } catch (e) {

      }
    }
  }

  return CircleAvatar(
    radius: 60,
    backgroundColor: Colors.grey[300],
    backgroundImage: imageProvider,
    child: (imageProvider == null && !isUploading)
        ? const Icon(Icons.person, size: 60, color: Colors.grey)
        : null,
  );
}
